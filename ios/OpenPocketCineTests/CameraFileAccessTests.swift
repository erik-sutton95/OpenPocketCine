import Foundation
import OpenCineDJIApple
import OpenCineMedia
import OpenPocketViewCore
import XCTest
import os

@testable import OpenPocketCine

/// SIMULATED camera HTTP on a router or hotspot (a TEST-NET address). Every file request goes to
/// the connected camera's address, and a camera that does not serve files there is asked once.
@MainActor final class CameraFileAccessTests: XCTestCase {
    private let station = "192.0.2.50"

    func testAStationThatServesFilesPlaysFromItsOwnAddress() async throws {
        let fixture = FileAccessFixture(host: station)
        defer { fixture.close() }
        FileAccessURLProtocol.state.withLock { $0 = .init(status: 200) }
        let bytes = await fixture.session.thumbnailBytes(for: fixture.file)
        XCTAssertEqual(bytes, FileAccessURLProtocol.body)
        XCTAssertFalse(fixture.session.cameraHoldsFiles)
        XCTAssertNil(fixture.session.heldFilesReason)
        XCTAssertTrue(fixture.offersCameraPlayback)
        let again = await fixture.session.thumbnailBytes(for: fixture.file)
        XCTAssertNotNil(again)
        let requests = FileAccessURLProtocol.state.withLock { $0.requests }
        XCTAssertEqual(requests.map { $0.url?.host }, [station, station, station], "One question, then two thumbnails")
        XCTAssertEqual(requests.first?.value(forHTTPHeaderField: "Range"), "bytes=0-0")
        XCTAssertLessThanOrEqual(try XCTUnwrap(requests.first).timeoutInterval, 5)
        fixture.session.beginMediaBrowse()
        XCTAssertEqual(fixture.session.mediaLibrary.visibility, .allRecords)
    }

    func testAStationThatRefusesIsAskedOnceAndSaysWhyAtOnce() async throws {
        let fixture = FileAccessFixture(host: station)
        defer { fixture.close() }
        FileAccessURLProtocol.state.withLock { $0 = .init(status: 503) }
        let bytes = await fixture.session.thumbnailBytes(for: fixture.file)
        XCTAssertNil(bytes)
        XCTAssertTrue(fixture.session.cameraHoldsFiles)
        XCTAssertNotNil(fixture.session.heldFilesReason)
        XCTAssertFalse(fixture.offersCameraPlayback, "The player fails at once with the reason instead of buffering")
        XCTAssertEqual(fixture.session.galleryAccess(for: fixture.file), .init(download: false, share: false))
        XCTAssertTrue(fixture.session.canReachCameraMedia, "Delete and favorites travel the control link")
        await fixture.session.ensureThumbnail(for: fixture.file)
        await fixture.session.download(file: fixture.file)
        XCTAssertEqual(fixture.session.mediaNote, fixture.session.heldFilesReason, "The download names the reason")
        XCTAssertEqual(FileAccessURLProtocol.state.withLock { $0.requests.count }, 1)

        // A clip already on this device still opens and shares.
        let original = fixture.media.fileCacheURL(cameraID: fixture.session.mediaCameraID, file: fixture.file)
        try FileManager.default.createDirectory(at: original.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data([1, 2, 3, 4]).write(to: original)
        XCTAssertTrue(fixture.session.isAvailableOffline(fixture.file))
        XCTAssertEqual(fixture.session.galleryAccess(for: fixture.file), .init(download: false, share: true))
        fixture.session.beginMediaBrowse()
        XCTAssertEqual(fixture.session.mediaLibrary.visibility, .cachedOnly, "Opening Media again lists only clips on this device")
    }

    func testARecordingCameraIsNotAsked() async {
        let fixture = FileAccessFixture(host: station)
        defer { fixture.close() }
        FileAccessURLProtocol.state.withLock { $0 = .init(status: 200) }
        fixture.session.status.isRecording = true
        let bytes = await fixture.session.thumbnailBytes(for: fixture.file)
        XCTAssertNil(bytes)
        XCTAssertFalse(fixture.session.cameraHoldsFiles)
        XCTAssertEqual(FileAccessURLProtocol.state.withLock { $0.requests.count }, 0)
    }

    func testTheCamerasOwnWiFiKeepsItsAddressAndIsNeverAsked() async {
        let fixture = FileAccessFixture(host: nil)
        defer { fixture.close() }
        FileAccessURLProtocol.state.withLock { $0 = .init(status: 200) }
        _ = await fixture.session.thumbnailBytes(for: fixture.file)
        let requests = FileAccessURLProtocol.state.withLock { $0.requests }
        XCTAssertEqual(requests.map { $0.url?.host }, [CameraSoftAP.host])
        XCTAssertNil(requests.first?.value(forHTTPHeaderField: "Range"))
    }
}

@MainActor private final class FileAccessFixture {
    let file = MediaFile(path: "DCIM/DJI_001/DJI_ROUTE.MP4", thumbPath: "ROUTE.scr", sizeBytes: 4, storageKnown: true)
    let manager = FileAccessFileManager()
    let media: CameraMedia
    let session: CameraSession
    init(host: String?) {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [FileAccessURLProtocol.self]
        media = CameraMedia(fileManager: manager, httpConfiguration: configuration)
        session = CameraSession(borrowing: HevcDecoder(), cameraMedia: media)
        if let host { media.route = { .init(host: host, addressing: .storageQuery) } }
        session.datalink = DjiAppleDatalink(port: 9004, tcpPoke: false, pairingToken: "")
        session.phase = .live
    }
    var offersCameraPlayback: Bool {
        let codec = PocketMediaCatalogCodec(source: { nil }, sourceOwnsFavorites: { false }, shotColor: { _ in nil })
        return session.playbackCandidates(codec.record(file)).contains {
            if case .hostDownload = $0 { return true }
            return false
        }
    }
    func close() {
        session.disconnect()
        session.decoder.close()
        try? FileManager.default.removeItem(at: manager.support)
        FileAccessURLProtocol.state.withLock { $0 = .init() }
    }
}

private final class FileAccessFileManager: FileManager, @unchecked Sendable {
    let support = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    override func urls(for directory: SearchPathDirectory, in domainMask: SearchPathDomainMask) -> [URL] { [support] }
}

private final class FileAccessURLProtocol: URLProtocol, @unchecked Sendable {
    struct State {
        var status = 200
        var requests: [URLRequest] = []
    }
    static let body = Data([1, 2, 3])
    static let state = OSAllocatedUnfairLock(initialState: State())
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        let request = request
        let status = Self.state.withLock { $0.requests.append(request); return $0.status }
        guard let url = request.url,
            let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: nil)
        else { return }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Self.body)
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}

import Foundation
import MonitorPresentation
import MonitorUI
import OpenCineAppKit
import OpenCineCameraControls
import OpenCineCore
import OpenCineMedia
import OpenPocketViewCore

/// When the open Media page asks whether the camera serves its files: once clips are listed, and
/// again only for a new connection or after a recording stops.
struct MediaFilesQuestion: Equatable {
    var host: String
    var ready: Bool
    var revision: UInt64
}

/// Where this connection's camera serves its files, and whether it does. Listing, delete and
/// favorites travel the control link and never depend on it.
extension CameraSession {
    /// The address every file request of this connection goes to: the camera's own access point,
    /// or where it answered on the network a Wi-Fi or Hotspot setup moved it onto.
    var mediaRoute: MediaHTTP.Route {
        guard connectionSetup.movesCamera, let stationHost else { return .cameraSoftAP }
        return .init(host: stationHost, addressing: .storageQuery)
    }

    var mediaFilesQuestion: MediaFilesQuestion {
        .init(host: mediaRoute.host,
            ready: canReachCameraMedia && !status.isRecording && !mediaFetchInProgress && listedCount > 0,
            revision: mediaFileAnswerRevision)
    }

    private var listedCount: Int { mediaLibraryOwner?.records.count ?? 0 }

    /// The camera was asked on this connection and does not serve its files here.
    var cameraHoldsFiles: Bool {
        _ = mediaFileAnswerRevision
        switch cameraMedia.httpSource.answer {
        case .refused, .noAnswer: return true
        case .served, nil: return false
        }
    }

    /// A file request can go to the camera now, as far as this connection knows.
    var canReachCameraFiles: Bool { canReachCameraMedia && !cameraHoldsFiles }

    /// Whether the camera serves `file`'s bytes. Its own Wi-Fi answers at once; on another network
    /// the first caller asks it once (3 s, headers only) and later callers read the answer.
    func cameraServesFiles(_ file: MediaFile? = nil) async -> Bool {
        guard canReachCameraFiles else { return false }
        if cameraMedia.httpSource.answer == .served { return true }
        // Nothing new goes to a camera that is recording; the page asks again when it stops.
        guard !status.isRecording else { return false }
        let connection = control.id, camera = connectedCamera?.id, driver = datalink
        let library = mediaLibraryOwner
        let listed = library?.binding != nil && library?.fetching == false
        let source = cameraMedia
        let started = Date()
        let answer = await source.httpSource.askWhetherServed(
            files: filesToAsk(first: file, listed: listed), listed: listed, singleSDStorage: usesSingleSdStorage,
            ifCurrent: { [weak self] in
                guard let self else { return false }
                return self.control.id == connection && self.connectedCamera?.id == camera && self.datalink === driver
            }, status: { try await source.fileStatus(url: $0.url) })
        if answer != nil { noteFileAnswer(since: started) }
        return answer == .served && canReachCameraFiles
    }

    /// The clip the caller wants, then the newest, middle and oldest listed ones.
    private func filesToAsk(first: MediaFile?, listed: Bool) -> [MediaFile] {
        let records = mediaLibraryOwner?.records.map(\.payload) ?? []
        var files = first.map { [$0] } ?? []
        if listed || files.isEmpty, let newest = records.first, let oldest = records.last {
            files += [newest, records[records.count / 2], oldest]
        }
        var seen = Set<String>()
        return files.filter { seen.insert($0.path).inserted }
    }

    /// Logs a kept answer once, for diagnostics. The address stays out of the log.
    private func noteFileAnswer(since started: Date) {
        guard cameraMedia.fileAnswerLogged != cameraMedia.httpSource.answer else { return }
        cameraMedia.fileAnswerLogged = cameraMedia.httpSource.answer
        mediaFileAnswerRevision &+= 1
        let answer = switch cameraMedia.httpSource.answer {
        case .served: "served"
        case .refused(let status): "refused http=\(status)"
        case .noAnswer: "no-answer"
        case nil: "unknown"
        }
        ControlLiveLog.line(
            "media: camera files on \(connectionSetup.rawValue) \(answer) in \(Int(Date().timeIntervalSince(started) * 1000)) ms")
    }

    /// What the operator reads when a clip that is only on the camera cannot play here.
    var heldFilesReason: String? {
        cameraHoldsFiles ? MonitorMediaGalleryCopy.filesHeldClip(computer: HostDevice.current.isComputer) : nil
    }

    /// Share needs the original's bytes, Save too: while the camera holds its files, only an
    /// original already on this phone shares.
    func galleryAccess(for file: MediaFile) -> MonitorMediaGalleryAccess {
        cameraHoldsFiles ? .init(download: false, share: isDownloaded(file)) : .init()
    }
}

extension AppModel {
    /// Reconnects the connected camera over its saved Camera Wi-Fi setup, as its chip on the
    /// cameras page does. Nil without one, and on a computer, which cannot join a camera's Wi-Fi.
    var useCameraWiFi: (@MainActor () -> Void)? {
        guard !HostDevice.current.isComputer, !session.isMultiviewBorrowed,
            let id = session.connectedCamera?.id.uuidString,
            let camera = cameras.saved.first(where: { $0.id == id }),
            let route = camera.routes.first(where: { $0.kind == .cameraAccessPoint })
        else { return nil }
        return { [weak self] in
            guard let self else { return }
            // Leave Media as Back does, so the camera is out of playback before the link moves. A
            // camera that does not answer the exit is reconnected anyway after the deadline.
            self.shell.dismissCover()
            Task { @MainActor [weak self] in
                for _ in 0..<60 {
                    try? await Task.sleep(for: .milliseconds(100))
                    guard let session = self?.session, session.isBrowsingMedia || session.status.inPlayback else { break }
                }
                guard let self, self.session.connectedCamera?.id.uuidString == id else { return }
                self.cameras.connect(camera, route: route.id)
            }
        }
    }
}

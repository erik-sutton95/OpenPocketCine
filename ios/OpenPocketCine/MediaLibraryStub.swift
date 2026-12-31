import AVFoundation
import ImageIO
import MonitorPresentation
import MonitorUI
import OpenCineAppKit
import OpenCineCameraControls
import OpenCineCore
import OpenCineDJIApple
import OpenCineMedia
import OpenPocketViewCore
import SwiftUI
import UIKit

extension ColorMode {
    var localizedMediaLabel: String {
        self == .normal ? String(localized: "Normal") : label
    }
}

enum MediaClipPresentation {
    static let resolutionLevels = MonitorMediaResolutionLevel.standard.filter { $0.minimumWidth <= 3840 && $0.minimumWidth != 2880 }
}

typealias MediaLibraryCopy = MonitorMediaGalleryCopy

struct MediaLibraryView: View {
    var safeArea: EdgeInsets = .init()
    var onClose: (() -> Void)? = nil
    @Environment(AppModel.self) private var model
    @State private var presented: MonitorMediaGalleryOpen<MediaFile>?
    @State private var deliveryFiles: [MediaFile]?
    private var session: CameraSession { model.session }
    private var library: MonitorMediaLibraryModel<MediaFile> { session.mediaLibrary }
    private var isLive: Bool { if case .live = session.phase { return true }; return false }
    private var operations: MonitorMediaGalleryOperations<MediaFile> {
        if isLive {
            let session = session
            return .init(download: { record in await session.download(file: record.payload) },
                delete: { record in await session.deleteMedia(record.payload) },
                favorite: { record in session.toggleFavorite(record.payload) },
                access: { record in session.galleryAccess(for: record.payload) },
                openNotice: { record in session.isAvailableOffline(record.payload) ? nil : session.heldFilesReason })
        }
        return .init(favorite: { record in session.toggleFavorite(record.payload) })
    }
    /// While the camera does not serve its files on this network, the page lists only clips on this
    /// device and says so, with the way to the rest.
    private var notice: MonitorMediaSourceNotice? {
        guard isLive, session.cameraHoldsFiles else { return nil }
        let device = HostDevice.current, action = model.useCameraWiFi
        return .init(message: MonitorMediaGalleryCopy.filesHeldNotice(device: device.thisDevice,
                hidden: library.hiddenCount(), computer: device.isComputer),
            actionTitle: action == nil ? nil : MonitorMediaGalleryCopy.useCameraWiFi, holdsFiles: true, action: action)
    }
    var body: some View {
        MonitorOperatorCatalogScreen(library: library,
            brand: session.connectedCamera?.name ?? "OpenPocketCine", safeArea: safeArea,
            sourceAvailable: isLive, operations: operations,
            colorChoices: ColorMode.allCases.map { .init(id: String($0.rawValue), label: $0.localizedMediaLabel) },
            resolutionLevels: MediaClipPresentation.resolutionLevels,
            facts: { record in
                let file = session.libraryFile(record)
                return .init(resolution: file.resolution, byteCount: file.sizeBytes,
                    durationSeconds: file.durationSeconds, dateKey: file.dateKey,
                    colorLabel: record.facts.color.flatMap(UInt8.init).flatMap { ColorMode(rawValue: $0) }
                        .map { $0.localizedMediaLabel }, progress: session.mediaDownloadProgress[file.path])
            }, begin: { session.beginMediaBrowse() }, refresh: { session.refreshMedia() }, close: dismiss,
            open: { presented = $0 }, share: { records, token in
                guard library.isCurrent(token) else { return }
                deliveryFiles = records.map { record in session.libraryFile(record) }
            }, cachingActive: { !(session.mediaLibraryOwner?.hostProgress.isEmpty ?? true) }, notice: notice,
            thumbnail: { context in
                let record = context.record
                let file = session.libraryFile(record)
                let grade = MediaCacheGrade.resolve(hasOriginal: context.cached?.originalURL != nil,
                    hasProxy: context.cached?.proxyURL != nil)
                MonitorMediaCatalogThumbnail(cameraID: session.mediaCameraID, assetID: DjiAppleMediaAssets.asset(for: file).id.rawValue, file: file,
                    cacheGrade: grade, localURL: context.cached?.originalURL, thumbnailURL: context.cached?.thumbnailURL,
                    isCurrent: context.isCurrent, onDuration: context.duration, source: { model.session })
            })
            .coveredBySharePopup(deliveryFiles != nil)
            .fullScreenCover(item: $presented) { request in
                if (request.record.facts.presentationKind ?? request.record.asset.kind) == .photo {
                    MediaPhotoViewer(opening: request, library: library, session: session).environment(model)
                } else {
                    MediaPlayerView(opening: request).environment(model)
                }
            }
            .overlay { MonitorOperatorDeliveryChrome(model: model.delivery.lifetime, scope: .surface, remoteDisplayName: "Frame.io") }
            .overlay {
                if let deliveryFiles {
                    MediaDeliveryPopupOverlay(files: deliveryFiles) { self.deliveryFiles = nil }
                }
            }
            .onChange(of: library.lifetimeToken) { _, _ in deliveryFiles = nil }
            .task(id: session.mediaFilesQuestion) {
                if session.mediaFilesQuestion.ready { _ = await session.cameraServesFiles() }
            }
            #if DEBUG && targetEnvironment(simulator)
                .task(id: library.displayedRecords.first?.asset.id) {
                    // `ReviewLaunch(screen: .playback)`: open the first staged clip as a tap would.
                    guard MonitorUIReview.opensFirstClip, let record = library.displayedRecords.first else { return }
                    MonitorUIReview.opensFirstClip = false
                    presented = .init(record: record, playlist: library.displayedRecords, admission: library.actionToken)
                }
            #endif
    }
    private func dismiss() {
        if let onClose { onClose() } else { model.shell.dismissCover() }
    }
}

/// The shared gallery cell reads this session's cached and camera thumbnails.
extension CameraSession: MonitorMediaThumbnailSource {}


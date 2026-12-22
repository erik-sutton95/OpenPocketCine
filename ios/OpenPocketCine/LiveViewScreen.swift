import MonitorPresentation
import MonitorUI
import OpenCineAppKit
import OpenCineAppKitApple
import OpenCineCameraControls
import OpenCineCore
import OpenPocketViewCore
import SwiftUI

/// The shared complete operator surface (OpenCineCameraControls) over this app's session.
typealias LiveViewScreen = MonitorOperatorLiveScreen<AppModel>

extension AppModel: MonitorLiveScreenHost {
    static func headphoneBridge() -> HeadphoneMotionBridge { .appBridge() }
    var liveCapabilities: MonitorLayoutCapabilities { OsmoMonitorPresentation.capabilities(session) }
    var liveVoiceControl: MonitorVoiceTool? {
        .init(control: voiceControl, target: voiceMonitorTarget, settingsOpen: shell.cover == .settings,
            execute: executeVoiceCommand)
    }
    var liveZoomCaption: String { OsmoMonitorPresentation.zoomCaption(session) }
    var simulatorLiveColorMode: ColorMode? {
        #if targetEnvironment(simulator)
            MonitorUIReview.isActive ? nil : .dLog2
        #else
            nil
        #endif
    }
    func liveLevelDisplay(_ mode: LevelReading.Mode) -> MonitorLevelDisplay { LevelAssist.display(mode) }
    var livePictureEV: (() -> EvComp?)? { nil }
    var liveReference: MonitorLiveReferenceSource? {
        guard let referenceStore else { return nil }
        let captured = session
        return .init(store: referenceStore, capture: { [weak self, weak captured] in
            guard let self, let captured, self.session === captured,
                let frame = await captured.decoder.referenceFrame(), self.session === captured
            else { return nil }
            return frame
        }, mirrored: { [weak captured] in
            captured?.decoder.presentedPictureFlip ?? false
        })
    }
    func lutPicker() -> some View { LUTPicker(assist: assist) }
}

extension CameraSession: MonitorLiveScreenSession {
    var liveLevelReading: LevelReading { gimbal.levelReading }
    func cancelProgrammedGimbalMove() { gimbal.cancelProgrammedMove() }
    func takeLivePhoto() { control.shutter() }
}

extension HevcDecoder: MonitorOperatorLiveScreenDecoder {}

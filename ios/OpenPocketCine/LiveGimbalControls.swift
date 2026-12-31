import Foundation
import OpenCineCameraControls
import OpenPocketViewCore

/// The shared gimbal sheet, motion control panel and button, on this app's model and palette.
typealias LiveGimbalButton = OpenCineCameraControls.LiveGimbalButton<AppModel, LiveDesign>
typealias LiveGimbalOverlay = OpenCineCameraControls.LiveGimbalOverlay<AppModel, LiveDesign>
typealias LiveGimbalSheetHost = OpenCineCameraControls.LiveGimbalSheetHost<AppModel>

/// The shared gimbal sheet and motion control panel driving this app's camera session.
extension AppModel: GimbalPanelHost {
    var cameraLabelProfile: CameraLabelProfile { .standard }
    var assistMirrorsHorizontally: Bool { assist.mirrorsHorizontally }
    var connectedCameraID: UUID? { session.connectedCamera?.id }
    var connectionPhaseLabel: String { session.phase.label }
    var gimbalProgram: GimbalProgram { session.gimbalProgram }
    var overlayGimbalWaypoint: GimbalWaypoint? { session.gimbal.overlayWaypoint }
    var waypointOverlayHFovDeg: Double { GimbalWaypointOverlay.wideHFovDeg }
    var gimbalPoseInvertPan: Bool { session.gimbalPoseInvertPan }
    var programmedZoomUnavailableReason: String? { session.gimbal.programmedZoomUnavailableReason }
    var canSetGimbalConfiguration: Bool { session.gimbal.canSetConfiguration }
    var canRunProgrammedMove: Bool { session.gimbal.canRunProgrammedMove }
    var gimbalMoveRunning: Bool { session.gimbalMoveRunning }
    var gimbalMovePaused: Bool { session.gimbalMovePaused }
    var gimbalMoveCanPause: Bool { session.gimbalMoveCanPause }
    var gimbalStartCountdown: Int? { session.gimbalStartCountdown }
    var gimbalMode: GimbalMode { session.gimbalMode }
    var gimbalSpeed: GimbalSpeed { session.gimbalSpeed }
    func setGimbalSpeed(_ speed: GimbalSpeed) { session.gimbal.setSpeed(speed) }
    func setGimbalWaypoint(_ slot: GimbalWaypointSlot) { session.gimbal.setWaypoint(slot) }
    func clearGimbalWaypoint(_ slot: GimbalWaypointSlot) { session.gimbal.clearWaypoint(slot) }
    func setGimbalLegDuration(ab: TimeInterval?, bc: TimeInterval?) {
        session.gimbal.setLegDuration(ab: ab, bc: bc)
    }
    func setGimbalSmoothness(_ value: Double) { session.gimbal.setSmoothness(value) }
    func setGimbalLoop(_ enabled: Bool) { session.gimbal.setLoop(enabled) }
    func runProgrammedMove() { session.gimbal.runProgrammedMove() }
    func pauseOrResumeProgrammedMove() { session.gimbal.pauseOrResumeProgrammedMove() }
    func restartProgrammedMove() { session.gimbal.restartProgrammedMove() }
    func clearGimbalProgram() { session.gimbal.clearProgram() }
}

extension AppModel: TeachRepeatHost {
    var teachController: TeachRepeatController? {
        motionCapabilities != nil && !session.isMultiviewBorrowed ? session.teachRepeat : nil
    }

    var motionCapabilities: MotionCapabilities? { session.connectedModel?.motion }
    var teachSessionID: ObjectIdentifier? { session.datalink.map(ObjectIdentifier.init) }
    /// The datalink sends the newest target in its own slot, so every sample may replace the last.
    var teachTargetInterval: TimeInterval { 0.02 }

    var teachFeedback: GimbalWaypoint? {
        guard gamepadCanDrive, !headTrackingEnabled, !session.isTrackingActive,
            !session.gimbalMoveRunning, !session.gimbal.stickHeld,
            session.gimbal.canSetConfiguration,
            let link = session.datalink, !link.isRebuilding, var pose = session.gimbal.phoneMotionWaypoint
        else { return nil }
        pose.zoom = link.freshNativeZoom?.factor ?? 1
        return pose
    }

    /// The gates of `teachFeedback`, by name.
    var teachRefusal: MotionRefusal? {
        guard gamepadCanDrive, let link = session.datalink, !link.isRebuilding else { return .liveView }
        if session.isTrackingActive { return .subjectTracking }
        return session.gimbal.phoneMotionRefusal
    }

    /// The phone takes the gimbal from the headphones, as a mode choice does.
    func stopHeadTracking() { headTrackingEnabled = false }

    func requestFollowMode() -> Bool {
        guard session.gimbal.canSetConfiguration else { return false }
        setGimbalMode(.follow)
        return true
    }

    func logTeach(_ event: String) {
        session.gimbalLog("phone-control: \(event) \(session.gimbal.phoneMotionDiagnostics)")
    }

    var motionSubjectTracking: Bool {
        session.isTracking || session.searchBox != nil || session.subjectBox != nil
    }
    func stopMotionSubjectTracking() { session.cancelSubjectTracking() }
    func preparePhoneFacing(selfie: Bool, send: Bool) -> Bool? {
        session.gimbal.preparePhoneFacing(selfie: selfie, send: send)
    }

    var teachZoomReceivedAt: Double? { session.datalink?.freshNativeZoom?.receivedAt }

    var teachZoomLimit: Double? {
        let camera = session.cameraReportedCapture
        guard session.supportsZoom, !session.zoomColorHopPending,
            let color = camera.colorMode, color != .dLog2,
            let limit = session.cameraModel?.activeZoomStops(
                resolution: camera.videoResolution, shootingMode: camera.shootingMode).last,
            limit > 1, let live = session.datalink?.freshNativeZoom?.factor, (1...limit).contains(live)
        else { return nil }
        return limit
    }

    func beginTeachTargets(zoom: Bool) -> UInt64? {
        guard teachFeedback != nil else { return nil }
        if zoom && (teachZoomLimit == nil || !session.retireZoomForProgrammedMove()) { return nil }
        return session.gimbal.beginPhoneTargets()
    }

    func sendTeachTarget(_ target: GimbalWaypoint, zoom: Double?, token: UInt64) -> Bool {
        guard session.gimbal.updateNativeHeadTrack(target: target, token: token) else { return false }
        guard let zoom else { return true }
        guard let limit = teachZoomLimit, (1...limit).contains(zoom) else { return false }
        return session.datalink?.noteNativeZoom(zoom, token: token) == true
    }

    func endTeachTargets(token: UInt64) { session.gimbal.endNativeHeadTrack(token: token) }
}

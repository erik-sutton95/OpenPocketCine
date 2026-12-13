package com.opencapture.openpocketcine

import com.opencapture.opencine.appkitnative.MonitorLiveFeedDisplay
import com.opencapture.opencine.appkitnative.MonitorLiveFeedOwners
import com.opencapture.opencine.appkitnative.MonitorLiveFeedHost
import com.opencapture.opencine.appkitnative.MonitorLiveFeedSource
import com.opencapture.opencine.appkitnative.MonitorFaceReadbackEpoch
import com.opencapture.opencine.core.ConnectionState
import com.opencapture.opencine.dji.PocketCameraSession
import com.opencapture.opencine.appkitnative.LiveStreamOverlay
import com.opencapture.opencine.appkitnative.rememberMonitorVoiceTool
import com.opencapture.opencine.appkit.VoiceControlTarget
import com.opencapture.opencine.appkit.ShellModel
import com.opencapture.monitorui.isRunning


import com.opencapture.opencine.cameracontrols.*

import com.opencapture.opencine.appkit.FollowCameraGallery
import com.opencapture.opencine.appkit.MonitorInputBlock

import com.opencapture.opencine.appkit.LocalOperatorHaptics
import com.opencapture.opencine.platform.LocalVPNProbe
import android.graphics.Bitmap
import android.view.Surface
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.platform.LocalContext
import com.opencapture.opencine.vocabulary.CameraCommands
import com.opencapture.openpocketcine.feed.rememberLiveFeedEffectsPlan
import com.opencapture.openpocketcine.session.LiveFaceDetector
import kotlinx.coroutines.isActive

/** The actual live adapter; native fixtures exercise its frame factories and discard owner. */
internal fun monitorLiveFeedSource(sessionOwner: () -> PocketCameraSession): MonitorLiveFeedSource<LiveFaceDetector.Frame> =
    object : MonitorLiveFeedSource<LiveFaceDetector.Frame> {
        private val session get() = sessionOwner()
        override val decoder get() = session.decoder
        override val pictureIdentity: Any get() = session.connectedCamera ?: session
        override val faceReadbackEpoch: MonitorFaceReadbackEpoch?
            get() {
                if (session.phaseFlow.value != com.opencapture.opencine.vocabulary.ConnectionPhase.LIVE ||
                    session.connectedCamera == null) return null
                val current = session.control.current
                if (current.connection != ConnectionState.Ready) return null
                return MonitorFaceReadbackEpoch(current.session, current.epoch)
            }
        override val cameraName get() = session.connectedCamera?.name
        override val connection get() = session.phaseFlow.value
        override val recoveryState get() = session.recoveryState
        override val isFeedRecovering get() = session.isFeedRecovering
        override val isFocusResetAvailable get() = session.isFocusResetAvailable
        override val wantsFaceDetect get() = session.wantsFaceDetect
        override fun attachSurface(surface: Surface?) = session.attachSurface(surface)
        override fun noteLiveFrame() = session.noteLiveFrame()
        override fun retrySessionRecovery() = session.retrySessionRecovery()
        override fun wantsFaceFrame() = session.wantsFaceFrame()
        override fun faceFrame(bitmap: Bitmap) = LiveFaceDetector.Frame.of(bitmap)
        override fun discardUnsubmittedFaceFrame(frame: LiveFaceDetector.Frame, bitmap: Bitmap) = frame.release()
        override fun faceFrame(nv21: ByteArray, width: Int, height: Int) = LiveFaceDetector.Frame.nv21(nv21, width, height)
        override fun considerFaceFrame(frame: LiveFaceDetector.Frame) = session.considerFaceFrame(frame)
    }

@Composable
fun LiveViewScreen(model: AppModel) {
    val cover = model.shellState.cover
    val voiceStream = model.liveStream?.coordinator
    val voicePreferences = model.voicePreferences
    val voice = if (voicePreferences != null && voiceStream != null) {
        val stream by voiceStream.state.collectAsState()
        val controls by model.control.state.collectAsState()
        val settingsOpen = cover == ShellModel.Cover.SETTINGS
        val available = (cover == null || settingsOpen) &&
            model.voiceControlAvailable(allowSettings = true) && !stream.phase.isRunning
        rememberMonitorVoiceTool(
            target = VoiceControlTarget.from(controls.snapshot).takeIf { available },
            stream = voiceStream,
            preferences = voicePreferences,
            settingsOpen = settingsOpen,
            canListen = { model.voiceControlAvailable() },
            execute = model::executePocketVoiceCommand,
        )
    } else null
    val status by model.session.chromeStatus.collectAsState()
    val capabilities = model.monitorLayout()
    val cameraGalleryOpen by model.session.cameraGalleryOpen.collectAsState()
    FollowCameraGallery(cameraGalleryOpen, model.shell)
    val controlNote by model.session.controlNote.collectAsState()
    val controlBusy by model.session.controlBusy.collectAsState()
    val focusPoint by model.session.focusPoint.collectAsState()
    val trackingHud by model.session.trackingHud.collectAsState()
    val aeLock by model.session.aeLock.collectAsState()
    val poseViewFlip by model.session.gimbalPoseViewFlip.collectAsState()
    val poseInvertPan by model.session.gimbalPoseInvertPan.collectAsState()
    val gimbalLimitPulse by model.session.gimbalLimitPulse.collectAsState()
    val operatorHaptics = LocalOperatorHaptics.current
    val liveState = remember(model) { MonitorOperatorLiveState() }
    val context = LocalContext.current
    val assist = model.assist
    LaunchedEffect(gimbalLimitPulse) {
        if (gimbalLimitPulse == 0) return@LaunchedEffect
        model.gimbalGamepad.pulseLimit(model, operatorHaptics)
    }
    val session = model.session
    val source = remember(session) { monitorLiveFeedSource { session } }
    val plan = rememberLiveFeedEffectsPlan(assist = assist, lutSelection = model.lutSelection, status = status,
        family = session.connectedCamera?.model?.family.orEmpty(), cameraName = session.connectedCamera?.name)
    MonitorLiveFeedHost(model.liveFeed, source,
        owners = MonitorLiveFeedOwners(assist, model.scopeBus, model.inspectorPreview),
        display = MonitorLiveFeedDisplay(plan, CameraCommands.liveViewFlip(poseViewFlip, assist.mirrorsHorizontally),
            model::chromeSectionMounts, model.portraitFeedAspect, model.virtualJoystickSize, model.hdrDisplayActive),
        cover = cover,
        reference = model.monitorReferenceStore,
        onOperatorMenu = { model.disconnect() },
        // The camera holds its overlay chrome while a cover hides the live picture.
        onCover = { session.setOperatorOverlayHeld(it != null) }) {
        // Current scene observations, precision and operator actions remain app-owned.
        val flipV = assist.flipsVertically
        val focusOffCenter = session.isFocusResetAvailable
        val metering: MonitorOperatorMeteringTile? = null
        val chrome = rememberOperatorChromeSource(model, status, capabilities)
        val focus = MonitorOperatorFocusObservation(focusPoint, trackingHud, session.supportsTapFocus,
            aeLock != null, model.focusBoxLocked, focusOffCenter)
        val focusActions = MonitorOperatorFocusActions(
            { x, y -> session.handleFeedTap(x, y); Unit },
            { box -> session.startTracking(box); Unit }, session::lockAutoExposure,
            { session.canLockAutoExposure }, { session.unlockAutoExposure() },
            { model.focusBoxLocked = !model.focusBoxLocked; model.focusBoxLocked },
            model::resetFocusPoint, { session.cancelSubjectTracking() }, session::presentControlNote)
        MonitorOperatorLiveSurface(chrome,
            geometry, liveState,
            cameraStatusLiveSource(chrome, geometry, liveState, link.label, link.bars, hasPicture, verticalPicture,
                mirrored = mirrored, recovering = recovering, busy = controlBusy, note = controlNote,
                clearNote = session::clearControlNoteIf, readExposure = { status.meteredEv },
                exposureAvailable = !recovering && !session.isFeedRecovering,
                level = session.levelReading,
                levelViewFlip = CameraCommands.liveInvertPan(poseInvertPan, assist.mirrorsHorizontally) != flipV,
                vpnActive = { LocalVPNProbe.isActive(context) }, metering = metering),
            rememberOperatorAssistSource(model, status), focus, focusActions, nativeInputBlocked = { reason ->
                model.gimbalGamepad.noteBlocked(model)
                model.endGimbalStick()
                if (reason == MonitorInputBlock.LOCK) session.cancelProgrammedMove()
            }, modifier = modifier, reference = reference, voice = voice, picture = picture)
        // Go live, its status, notice and warnings under the timecode block (top right); they
        // step aside while the zoom ruler is open.
        model.liveStream?.let { LiveStreamOverlay(it.coordinator, hidden = chrome.session.zoomDialOpen, teleprompter = model.teleprompter) }
    }
}

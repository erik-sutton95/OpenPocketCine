package com.opencapture.openpocketcine

import com.opencapture.opencine.dji.CMD_PARAM
import com.opencapture.opencine.dji.DjiNative
import com.opencapture.opencine.dji.MultiviewFailure
import kotlinx.coroutines.runBlocking
import kotlin.test.assertFailsWith
import com.opencapture.opencine.appkit.MultiviewSettingsCategory
import com.opencapture.opencine.core.SupportStatus
import android.os.SystemClock
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import com.opencapture.opencine.dji.PID_AUDIO_CHANNEL
import com.opencapture.opencine.vocabulary.CameraCommands
import com.opencapture.opencine.vocabulary.CameraModel
import com.opencapture.opencine.vocabulary.CameraStatus
import com.opencapture.opencine.vocabulary.FoundCamera
import com.opencapture.openpocketcine.bridge.SwiftCore
import com.opencapture.openpocketcine.multiview.MultiviewSession
import com.opencapture.openpocketcine.multiview.multiviewSettingsCategories
import com.opencapture.opencine.dji.CameraNetworkPath
import com.opencapture.opencine.dji.DatalinkDriver
import com.opencapture.opencine.dji.DatalinkHandshakeException
import com.opencapture.opencine.dji.DumlFrame
import java.net.DatagramSocket
import java.net.Socket
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertSame
import kotlin.test.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/** Exercises the real native SET mailbox and ACK handling; no socket or camera is opened. */
@RunWith(AndroidJUnit4::class)
class MultiviewControlSessionTest {
    /** SIMULATED tile uses the real borrowed native session; its endpoint must never open a socket. */
    @Test fun audioAdmissionUsesTheTileModel() {
        main {
            assertTrue(SwiftCore.isAvailable)
            val tile = tile(0)
            try {
                val camera = assertNotNull(tile.camera)
                val editor = assertNotNull(tile.openControls { true })
                val sheet = pocketCaptureSessionState({ editor.session.aeLock.value }, { editor.session.awbLockKelvin.value },
                    { false }, { editor.session.isFormatPinActive }, controls = { editor.controlCapabilities() })
                val video = CameraStatus(shootingMode = CameraCommands.SHOOT_VIDEO)
                val originalCommandAt = tile.lastCommandAt
                assertEquals(SupportStatus.SUPPORTED, editor.controlCapabilities().audio.support)
                assertEquals(editor.controlCapabilities(), sheet.controlCapabilities)
                assertTrue(MultiviewSettingsCategory.AUDIO in multiviewSettingsCategories(camera.model, video, editor.controlCapabilities()))
                assertFalse(MultiviewSettingsCategory.AUDIO in multiviewSettingsCategories(camera.model,
                    video.copy(shootingMode = CameraCommands.SHOOT_PHOTO), editor.controlCapabilities()))
                // The tile still has its last identity while the borrowed session loses its body.
                // A saved category list must not invent AUDIO for the now-unknown control model.
                editor.session.updateMultiview(null, tile.driver, video)
                assertEquals(SupportStatus.UNKNOWN, editor.controlCapabilities().audio.support)
                assertEquals(SupportStatus.UNKNOWN, sheet.controlCapabilities.audio.support)
                assertFalse(MultiviewSettingsCategory.AUDIO in multiviewSettingsCategories(camera.model, video, editor.controlCapabilities()))
                editor.session.updateMultiview(camera, tile.driver, video)
                assertTrue(MultiviewSettingsCategory.AUDIO in multiviewSettingsCategories(camera.model, video, editor.controlCapabilities()))
                assertEquals(0, editor.session.pendingCameraSetCount)
                assertEquals(originalCommandAt, tile.lastCommandAt, "Reading admission sends no command")
            } finally {
                tile.reset()
            }
        }
    }

    private val instrumentation = InstrumentationRegistry.getInstrumentation()
    private fun main(action: () -> Unit) = instrumentation.runOnMainSync(action)
    private fun tile(index: Int): MultiviewSession.Tile =
        MultiviewSession.Tile(index, instrumentation.targetContext).apply {
            camera = FoundCamera("camera-$index", "unused", "Camera $index", CameraModel("Osmo Pocket 4"), null)
            driver = endpoint()
            latestSettings = CameraStatus(isoIndex = 3)
        }
    private fun endpoint() = DatalinkDriver(object : CameraNetworkPath {
        override fun bindSocket(socket: DatagramSocket) = error("Test must not open a socket")
        override fun bindSocket(socket: Socket) = error("Test must not open a socket")
        override fun isProcessBound() = false
        override fun cameraLocalIPv4(): String? = null
    }, 9004, false, "osmo")

    @Test fun rediscoveryRevokesPendingEditsAndRejectsControlsUntilTheRightCameraIsRegistered() {
        main {
            val tile = tile(0)
            val previous = assertNotNull(tile.driver)
            val borrowed = AppModel(instrumentation.targetContext, borrowing = tile.decoder)
            tile.liveModel = borrowed
            val session = borrowed.session
            try {
                session.updateMultiview(tile.camera, previous, tile.latestSettings)
                session.setIsoIndex(4)
                session.setIsoIndex(5)
                assertEquals(2, session.pendingCameraSetCount)
                val other = endpoint()
                val identity = byteArrayOf(1, 2)
                runBlocking {
                    assertFailsWith<MultiviewFailure.Message> {
                        tile.identifyCandidate(other, identity) {
                            assertTrue(previous.isClosed)
                            assertNull(tile.driver)
                            assertFalse(session.controlState().linkReady)
                            session.setRecording(true, null)
                            session.setIsoIndex(6)
                            assertEquals(0, session.pendingCameraSetCount)
                            byteArrayOf(3, 4)
                        }
                    }
                    assertTrue(other.isClosed)
                    assertNull(tile.openControls { true })
                    val unregistered = endpoint()
                    tile.identifyCandidate(unregistered, identity) { identity }
                    assertFalse(session.controlState().linkReady, "Identity alone does not complete registration")
                    assertFailsWith<DatalinkHandshakeException> { tile.startPreview(assertNotNull(tile.camera)) }
                    assertTrue(unregistered.isClosed)
                    assertNull(tile.driver)
                    assertFalse(session.controlState().linkReady)
                }
                tile.close()
                tile.driver = endpoint()
                assertTrue(session.controlState().linkReady)
                assertEquals(0, session.pendingCameraSetCount)
                session.setIsoIndex(7)
                assertEquals(1, session.pendingCameraSetCount)
                val retired = assertNotNull(tile.driver)
                tile.driver = endpoint()
                retired.close()
                assertEquals(0, session.pendingCameraSetCount)
            } finally {
                tile.liveModel = null
                session.releaseMultiview()
                borrowed.close()
                tile.reset()
            }
        }
    }

    private fun isoAck(): DumlFrame {
        val key = DjiNative.waitKey(DjiNative.CMD_SET_ISO_INDEX)
        return DumlFrame(0x08, 0x02, 1, 0x80, key shr 8, key and 0xff, byteArrayOf(0))
    }

    @Test fun cameraTabsRouteAcksSeparatelyAndRetirePendingWritesWithoutClosingFeeds() {
        val cleanup = mutableListOf<MultiviewSession.Tile>()
        lateinit var a: MultiviewSession.Tile
        lateinit var b: MultiviewSession.Tile
        lateinit var first: AppModel
        lateinit var second: AppModel
        val callback: () -> Unit = {}
        var sentAt = 0L
        try {
            main {
                assertTrue(SwiftCore.isAvailable)
                a = tile(0).also(cleanup::add)
                b = tile(1).also(cleanup::add)
                a.decoder.onParameterSetsChanged = callback
                first = assertNotNull(a.openControls { true })
                second = assertNotNull(b.openControls { true })
                assertTrue(first.session.isMultiviewControlOnly)
                assertSame(a.decoder, first.session.decoder)
                assertNull(a.liveModel)
                first.session.setIsoIndex(4)
                second.session.setIsoIndex(5)
                assertEquals(1, first.session.pendingCameraSetCount)
                assertEquals(1, second.session.pendingCameraSetCount)
                first.session.receiveMultiview(isoAck())
                assertEquals(0, first.session.pendingCameraSetCount)
                assertEquals(1, second.session.pendingCameraSetCount)
                first.session.setIsoIndex(6)
                first.session.setIsoIndex(7) // Latest-wins pending edit must retire with its tab.
                assertEquals(2, first.session.pendingCameraSetCount)
                sentAt = a.lastCommandAt
                a.closeControls()
                assertEquals(0, first.session.pendingCameraSetCount)
                assertFalse(assertNotNull(a.driver).isClosed)
                assertSame(callback, a.decoder.onParameterSetsChanged)
                first.session.receiveMultiview(isoAck())
                first.session.setIsoIndex(8)
                assertEquals(0, first.session.pendingCameraSetCount)
                assertEquals(1, second.session.pendingCameraSetCount)
                second.session.receiveMultiview(isoAck())
                assertEquals(0, second.session.pendingCameraSetCount)
            }
            SystemClock.sleep(380) // Cross the actual mailbox retransmission delay.
            main { assertEquals(sentAt, a.lastCommandAt, "Closed tab cannot retransmit on the retained endpoint") }
        } finally {
            main { cleanup.forEach { it.reset() } }
        }
    }

    @Test fun recordingReconnectAndRemovalInvalidateTheOldCommandBinding() {
        val cleanup = mutableListOf<MultiviewSession.Tile>()
        lateinit var tile: MultiviewSession.Tile
        lateinit var retired: AppModel
        var commandAt = 0L
        try {
            main {
                tile = tile(0).also(cleanup::add)
                retired = assertNotNull(tile.openControls { true })
                retired.session.setIsoIndex(4)
                commandAt = tile.lastCommandAt
                // Even before Compose disposes the old picker, its recording snapshot has expired.
                tile.latestSettings = tile.latestSettings.copy(isRecording = true)
                retired.session.setIsoIndex(5)
                assertEquals(1, retired.session.pendingCameraSetCount)
            }
            SystemClock.sleep(380)
            main {
                assertEquals(commandAt, tile.lastCommandAt)
                val previousDriver = assertNotNull(tile.driver)
                tile.driver = endpoint()
                assertNull(tile.controlsModel)
                assertEquals(0, retired.session.pendingCameraSetCount)
                assertFalse(previousDriver.isClosed, "Controls never close the tile transport")
                previousDriver.close()
                val next = assertNotNull(tile.openControls { true })
                tile.camera = null // Removal is rejected before composition observes it.
                next.session.setIsoIndex(6)
                assertEquals(0, next.session.pendingCameraSetCount)
            }
        } finally { main { cleanup.forEach { it.reset() } } }
    }

    @Test fun freshTilesEnableLutAndExplicitChoiceSurvivesControlRebinding() {
        main {
            val tile = tile(0)
            try {
                assertTrue(tile.lutEnabled)
                tile.toggleLUT()
                assertFalse(tile.lutEnabled)
                tile.openControls { true }
                tile.closeControls()
                assertFalse(tile.lutEnabled)
                tile.reset()
                assertTrue(tile.lutEnabled)
            } finally { tile.reset() }
        }
    }

    @Test fun audioControlsKeepNativePinsUntilTheCameraConfirmsTheEdit() {
        main {
            val tile = tile(0)
            try {
                tile.latestSettings = CameraStatus(audioChannel = CameraCommands.AUDIO_STEREO)
                val controls = assertNotNull(tile.openControls { true })
                fun report(value: Int) = DumlFrame(0x08, 0x02, 1, 0x80, 0x02, CameraCommands.CMD_PARAM,
                    byteArrayOf(0, 0, 0, CameraCommands.PID_AUDIO_CHANNEL.toByte(), 0, 1, value.toByte()))
                controls.session.setAudioChannel(CameraCommands.AUDIO_SPATIAL)
                assertEquals(CameraCommands.AUDIO_SPATIAL, controls.session.status.value.audioChannel)
                controls.session.receiveMultiview(report(CameraCommands.AUDIO_STEREO))
                assertEquals(CameraCommands.AUDIO_SPATIAL, controls.session.status.value.audioChannel,
                    "A stale report must not undo an in-flight native audio edit")
                controls.session.receiveMultiview(report(CameraCommands.AUDIO_SPATIAL))
                controls.session.receiveMultiview(report(CameraCommands.AUDIO_STEREO))
                assertEquals(CameraCommands.AUDIO_STEREO, controls.session.status.value.audioChannel,
                    "Once confirmed, later camera-side changes must be visible")
            } finally { tile.reset() }
        }
    }

    /** iOS's rule: the editor stays open in the background, and no change reaches the camera until the return. */
    @Test fun backgroundKeepsTheEditorAndTheFourFeedOwnersButSendsNothing() {
        lateinit var stage: MultiviewSession
        lateinit var controls: AppModel
        var commandAt = 0L
        main {
            stage = MultiviewSession(instrumentation.targetContext, saveStage = { true })
            // Enter the already-connected stage state without discovery, provisioning, or sockets.
            val tile = stage.tiles[0]
            tile.camera = FoundCamera("first", "unused", "First", CameraModel("Osmo Pocket 4"), null)
            tile.driver = endpoint()
            tile.controlHost = "unused"
            tile.recordingAvailable = true // fresh record state, as the stage's 1 s monitor reports it
            controls = assertNotNull(tile.openControls { stage.controlsAvailable(tile) })
            val decoder = tile.decoder
            val driver = tile.driver
            stage.setApplicationActive(false)
            assertSame(controls, tile.controlsModel, "the editor stays open, as on iOS")
            assertFalse(stage.controlsAvailable(tile))
            commandAt = tile.lastCommandAt
            controls.session.setIsoIndex(4)
            assertEquals(0, controls.session.pendingCameraSetCount, "no change is admitted while away")
            assertSame(decoder, tile.decoder)
            assertSame(driver, tile.driver)
            assertFalse(assertNotNull(driver).isClosed)
            assertEquals(4, stage.tiles.size)
        }
        try {
            SystemClock.sleep(380)
            main {
                assertEquals(commandAt, stage.tiles[0].lastCommandAt)
                stage.setApplicationActive(true)
                assertTrue(stage.controlsAvailable(stage.tiles[0]))
                assertSame(controls, stage.tiles[0].controlsModel)
                controls.session.setIsoIndex(5)
                assertEquals(1, controls.session.pendingCameraSetCount, "the same editor admits changes again")
            }
        } finally { main { stage.dispose() } }
    }
}

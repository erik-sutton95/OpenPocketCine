package com.opencapture.openpocketcine.multiview

import com.opencapture.opencine.appkit.MultiviewCoordinator
import com.opencapture.opencine.appkit.MultiviewJournalStorage
import com.opencapture.opencine.appkit.MultiviewMember
import com.opencapture.opencine.appkit.MultiviewNetworkStorage
import com.opencapture.opencine.appkit.record
import com.opencapture.opencine.appkit.recordContext
import com.opencapture.opencine.appkit.recordPlan
import com.opencapture.opencine.core.CommandRejection
import com.opencapture.opencine.core.MonotonicInstant
import com.opencapture.opencine.core.MulticamQualification
import com.opencapture.opencine.core.MultiviewCameraPolicy
import com.opencapture.opencine.core.MultiviewMemberLink
import com.opencapture.opencine.core.MultiviewRecordReport
import com.opencapture.opencine.core.testing.FakeMemberLink
import com.opencapture.opencine.core.testing.FakeStationCamera
import com.opencapture.opencine.core.testing.FakeStationHostPath
import com.opencapture.opencine.dji.DjiCameraSessionAdapter
import com.opencapture.opencine.multicam.Exclusion
import com.opencapture.opencine.multicam.ExclusionReason
import com.opencapture.opencine.multicam.RecordAll
import com.opencapture.opencine.multicam.RecordDirection
import com.opencapture.opencine.multicam.TargetPolicy
import com.opencapture.opencine.vocabulary.CameraCommands
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.launch
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotEquals
import kotlin.test.assertNotNull
import kotlin.test.assertTrue
import kotlin.time.Duration.Companion.milliseconds
import kotlin.time.Duration.Companion.seconds

@OptIn(ExperimentalCoroutinesApi::class)
class MultiviewRecordingTest {
    /** Use the shipping tile port and DJI adapter on a simulated camera link. */
    private class Tile(test: TestScope, camera: FakeStationCamera) :
        MultiviewMemberLink<FakeStationCamera> by FakeMemberLink() {
        val member = MultiviewMember<FakeStationCamera>().apply {
            this.camera = camera
            controlHost = camera.id
            recordingAvailable = true
        }
        private var link = Any()
        var batteryPercent = 80
        var storageFreeMb = 64_000
        override var recordReport = MultiviewRecordReport(false, 0)
        var reply: Pair<Boolean, Long>? = null
        val sent = mutableListOf<Boolean>()

        private val port = MultiviewTileControl(
            state = {
                TileRecordState(
                    link = link, controlHost = member.controlHost != null, cameraId = member.camera?.id,
                    shootingMode = CameraCommands.SHOOT_VIDEO, recordingBusy = member.recordingBusy,
                    observation = recordReport.recording to recordReport.receivedAtMillis,
                    recordingAvailable = member.recordingAvailable, batteryPercent = batteryPercent,
                    storageFreeMb = storageFreeMb, storageTotalMb = 128_000,
                )
            },
            send = { start -> sent.add(start) },
            reply = { since -> reply?.takeIf { it.second >= since }?.first },
            setBusy = { member.recordingBusy = it },
            setNote = { member.recordingNote = it },
            scope = test,
            clock = { test.testScheduler.currentTime },
        )
        override val session = DjiCameraSessionAdapter(port, test) {
            MonotonicInstant(test.testScheduler.currentTime.milliseconds)
        }.apply {
            wireTimeout = 9.seconds
            readbackTimeout = 9.seconds
        }

        fun replaceLink() {
            link = Any()
            session.linkDidChange()
        }
    }

    private fun TestScope.stage(count: Int): MultiviewCoordinator<FakeStationCamera, Tile> {
        val tiles = List(count) { Tile(this, FakeStationCamera("Camera $it")) }
        return MultiviewCoordinator(
            links = tiles,
            members = tiles.map { it.member },
            policy = MultiviewCameraPolicy(
                qualification = { _, _ -> MulticamQualification.Qualified },
                hasPreview = { true },
            ),
            commissioner = null,
            scanner = null,
            hostPath = FakeStationHostPath(),
            describe = { it.record },
            journal = MultiviewJournalStorage(load = { null }, save = { true }),
            networks = MultiviewNetworkStorage(password = { _, _ -> null }, save = {}),
            scope = backgroundScope,
            clock = { testScheduler.currentTime },
            monotonic = { MonotonicInstant(testScheduler.currentTime.milliseconds) },
        )
    }

    @Test
    fun reconnectDuringConfirmationInvalidatesTheApprovedPlan() = runTest {
        val stage = stage(2)
        val approved = stage.recordPlan(null)
        assertTrue(approved.isExecutable)
        stage.links[1].replaceLink()
        assertNotEquals(approved, stage.recordPlan(null))

        stage.record(approved, together = true)
        assertTrue(stage.links.all { it.sent.isEmpty() })
        assertEquals(RecordAll.CHANGED, stage.groupRecordingNote)
        assertFalse(stage.groupRecordingBusy)
    }

    @Test
    fun routineTelemetryKeepsApprovalValidButARecordingChangeRequiresANewPlan() = runTest {
        val stage = stage(3)
        val approved = stage.recordPlan(null)
        advanceTimeBy(500)
        for (tile in stage.links) {
            tile.batteryPercent = 61
            tile.storageFreeMb = 12_000
            tile.recordReport = MultiviewRecordReport(false, testScheduler.currentTime)
        }
        assertEquals(approved, stage.recordPlan(null))

        val rolling = stage.links.last()
        rolling.recordReport = MultiviewRecordReport(true, testScheduler.currentTime)
        stage.record(approved, together = true)
        assertTrue(stage.links.all { it.sent.isEmpty() })
        val stop = stage.recordPlan(null)
        assertEquals(RecordDirection.STOP, stop.direction)
        val recording = launch { stage.record(stop, together = true) }
        advanceTimeBy(150)
        rolling.recordReport = MultiviewRecordReport(false, testScheduler.currentTime)
        recording.join()
        assertEquals(listOf(emptyList(), emptyList(), listOf(false)), stage.links.map { it.sent.toList() })
        assertEquals("Recording stopped", stage.groupRecordingNote)
    }

    @Test
    fun staleReportBlocksRecordAllButOtherMembersCanRecordIndividually() = runTest {
        val stage = stage(3)
        val stale = stage.members[2]
        stale.recordingAvailable = false
        val strict = stage.recordPlan(null)
        assertEquals(TargetPolicy.STRICT, strict.policy)
        assertTrue(strict.isRefused)
        val exclusion = Exclusion(stale.entryID, ExclusionReason.Rejected(CommandRejection.RecordingStateUnknown))
        assertEquals(listOf(exclusion), strict.exclusions)
        assertEquals("Waiting for a camera's record state.", stage.recordContext(null).refusal)
        stage.record(strict, together = true)
        assertTrue(stage.links.all { it.sent.isEmpty() })

        val single = stage.recordPlan(1)
        val recording = launch { stage.record(single, together = false) }
        advanceTimeBy(150)
        stage.links[1].recordReport = MultiviewRecordReport(true, testScheduler.currentTime)
        recording.join()
        assertEquals(listOf(emptyList(), listOf(true), emptyList()), stage.links.map { it.sent.toList() })
        assertEquals("Recording", stage.members[1].recordingNote)
    }

    @Test
    fun partialConfirmationReportsEachOutcomeWithoutRollingBackSuccessfulStarts() = runTest {
        val stage = stage(4)
        val (a, b, _, d) = stage.links
        val plan = stage.recordPlan(null)
        assertEquals(RecordDirection.START, plan.direction)
        val recording = launch { stage.record(plan, together = true) }
        runCurrent()
        assertTrue(stage.groupRecordingBusy)
        assertTrue(stage.members.all { it.recordingBusy && it.recordingNote == RecordAll.WAITING })
        advanceTimeBy(150)
        val now = testScheduler.currentTime
        a.reply = true to now
        b.recordReport = MultiviewRecordReport(true, now)
        d.reply = false to now
        advanceTimeBy(100)
        assertTrue(a.member.recordingBusy, "An ACK alone cannot confirm the take")
        a.recordReport = MultiviewRecordReport(true, testScheduler.currentTime)
        recording.join()

        assertEquals(
            listOf("Recording", "Recording", "No confirmation · check camera", "Recording command rejected · check camera"),
            stage.members.map { it.recordingNote },
        )
        assertEquals("2 of 4 confirmed · check camera tiles", stage.groupRecordingNote)
        assertFalse(stage.groupRecordingBusy)
        assertTrue(stage.links.all { it.sent == listOf(true) && !it.member.recordingBusy })
    }

    @Test
    fun switchingCameraRetiresTheEditorLease() = runTest {
        val stage = stage(2)
        val first = assertNotNull(stage.openEditorLease(0))
        assertTrue(stage.editorAdmits(first, 0))
        val second = assertNotNull(stage.openEditorLease(1))
        assertFalse(stage.editorAdmits(first, 0))
        assertTrue(stage.editorAdmits(second, 1))
        stage.links[1].replaceLink()
        assertFalse(stage.editorAdmits(second, 1))
    }
}

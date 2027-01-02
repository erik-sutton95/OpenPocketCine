package com.opencapture.openpocketcine.multiview

import com.opencapture.opencine.dji.LiveViewEnablePolicy

/** A retained image and a newly opened station link can have different lifetimes. */
internal class MultiviewPreview(
    private val now: Long, private val startedAt: Long,
    packetAt: Long?, accessUnitAt: Long?, nativeOutputAt: Long?, presentedAt: Long?,
    nativeOutputExpected: Boolean, referencesLost: Boolean,
) {
    private fun fresh(at: Long?) = at != null && at > startedAt && now - at in 0 until LiveViewEnablePolicy.STALL_MS

    val fresh = !referencesLost && fresh(packetAt) && fresh(accessUnitAt) &&
        (!nativeOutputExpected || fresh(nativeOutputAt)) && fresh(presentedAt)

    /** Missing stages start their own clock at registration. Only the tile watchdog may act. */
    private fun expired(at: Long?) =
        now - maxOf(startedAt, at ?: startedAt) >= LiveViewEnablePolicy.ENDPOINT_PICTURE_GRACE_MS

    val expired = expired(accessUnitAt) || (nativeOutputExpected && expired(nativeOutputAt)) || expired(presentedAt)
}

package com.opencapture.openpocketcine.multiview

import kotlin.test.assertFalse
import kotlin.test.assertTrue
import org.junit.Test

class MultiviewPreviewTest {
    private fun sample(
        start: Long = 1_000, au: Long? = 16_990, native: Long? = 16_990, presented: Long? = 16_990,
        expected: Boolean = true, lost: Boolean = false,
    ) = MultiviewPreview(17_000, start, 16_990, au, native, presented, expected, lost)

    @Test fun fragmentDeliveryCannotExtendMissingStagesOrSpendANewHandshakesBudget() {
        assertTrue(sample(au = null, native = null, presented = null).expired)
        assertTrue(sample(native = null).expired)
        assertTrue(sample(presented = 900).expired)
        assertFalse(sample(start = 16_000, au = null, native = null, presented = 900).expired)
    }

    @Test fun onlyFreshPresentationAndIntactReferencesRestoreHealth() {
        assertFalse(sample(presented = 900).fresh)
        assertFalse(sample(lost = true).fresh)
        assertFalse(sample(au = null).fresh)
        assertFalse(sample(native = null).fresh)
        assertTrue(sample(native = null, expected = false).fresh)
        assertTrue(sample().fresh)
    }
}

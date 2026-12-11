package com.andgroupco.andvpn_mobile

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class V2RayTrafficStatsAccumulatorTest {
    @Test
    fun accumulatesResetOnReadDeltasAndCalculatesRates() {
        val accumulator = V2RayTrafficStatsAccumulator()

        val first = accumulator.record(rxDeltaBytes = 100, txDeltaBytes = 50, sampleTimeMs = 1_000)
        val second = accumulator.record(rxDeltaBytes = 300, txDeltaBytes = 150, sampleTimeMs = 2_000)

        assertEquals(100L, first.rxBytes)
        assertEquals(50L, first.txBytes)
        assertEquals(0L, first.rxRateBps)
        assertEquals(400L, second.rxBytes)
        assertEquals(200L, second.txBytes)
        assertEquals(300L, second.rxRateBps)
        assertEquals(150L, second.txRateBps)
        assertTrue(second.available)
    }

    @Test
    fun resetStartsANewSessionAndNegativeDeltasAreIgnored() {
        val accumulator = V2RayTrafficStatsAccumulator()
        accumulator.record(rxDeltaBytes = 100, txDeltaBytes = 50, sampleTimeMs = 1_000)

        accumulator.reset()
        val fresh = accumulator.record(rxDeltaBytes = -5, txDeltaBytes = 10, sampleTimeMs = 5_000)

        assertEquals(0L, fresh.rxBytes)
        assertEquals(10L, fresh.txBytes)
        assertEquals(0L, fresh.rxRateBps)
        assertTrue(fresh.available)
    }
}

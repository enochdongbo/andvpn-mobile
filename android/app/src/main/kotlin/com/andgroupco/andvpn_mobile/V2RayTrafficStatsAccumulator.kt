package com.andgroupco.andvpn_mobile

internal data class V2RayTrafficStats(
    val rxBytes: Long,
    val txBytes: Long,
    val rxRateBps: Long,
    val txRateBps: Long,
    val available: Boolean,
)

internal class V2RayTrafficStatsAccumulator {
    private var totalRxBytes = 0L
    private var totalTxBytes = 0L
    private var rxRateBps = 0L
    private var txRateBps = 0L
    private var lastSampleTimeMs: Long? = null
    private var available = false

    fun reset() {
        totalRxBytes = 0L
        totalTxBytes = 0L
        rxRateBps = 0L
        txRateBps = 0L
        lastSampleTimeMs = null
        available = false
    }

    fun record(rxDeltaBytes: Long, txDeltaBytes: Long, sampleTimeMs: Long): V2RayTrafficStats {
        val rxDelta = rxDeltaBytes.coerceAtLeast(0L)
        val txDelta = txDeltaBytes.coerceAtLeast(0L)
        val elapsedMs = lastSampleTimeMs
            ?.let { sampleTimeMs - it }
            ?.takeIf { it > 0L }

        totalRxBytes = totalRxBytes.addSaturated(rxDelta)
        totalTxBytes = totalTxBytes.addSaturated(txDelta)
        rxRateBps = elapsedMs?.let { rxDelta.bytesPerSecond(it) } ?: 0L
        txRateBps = elapsedMs?.let { txDelta.bytesPerSecond(it) } ?: 0L
        lastSampleTimeMs = sampleTimeMs
        available = true
        return snapshot()
    }

    private fun snapshot() = V2RayTrafficStats(
        rxBytes = totalRxBytes,
        txBytes = totalTxBytes,
        rxRateBps = rxRateBps,
        txRateBps = txRateBps,
        available = available,
    )

    private fun Long.addSaturated(delta: Long): Long =
        if (delta > Long.MAX_VALUE - this) Long.MAX_VALUE else this + delta

    private fun Long.bytesPerSecond(elapsedMs: Long): Long =
        (toDouble() * 1000.0 / elapsedMs).toLong().coerceAtLeast(0L)
}

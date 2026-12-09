package com.andgroupco.andvpn_mobile

import android.os.ParcelFileDescriptor
import android.util.Log
import java.io.FileInputStream
import java.io.IOException
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicLong

/**
 * Drains the VPN TUN so the interface stays alive and byte counters advance.
 *
 * Default route is only safe when an engine owns a dup'd TUN fd
 * ([ENV_TUN_FD]) and processes packets. Without that, [AndVpnTunnelService]
 * must not add `0.0.0.0/0`.
 */
class TunPacketLoop(
    private val tun: ParcelFileDescriptor,
) {
    private val running = AtomicBoolean(false)
    private val rx = AtomicLong(0)
    private val tx = AtomicLong(0)
    private var lastRx = 0L
    private var lastTx = 0L
    private var lastSampleMs = System.currentTimeMillis()
    @Volatile private var rxRate = 0L
    @Volatile private var txRate = 0L

    private var reader: Thread? = null

    val rxBytes: Long get() = rx.get()
    val txBytes: Long get() = tx.get()
    val rxRateBps: Long get() = rxRate
    val txRateBps: Long get() = txRate

    /** Engine / writer path can report TX separately. */
    fun addTx(bytes: Long) {
        if (bytes > 0) tx.addAndGet(bytes)
    }

    fun start() {
        if (!running.compareAndSet(false, true)) return
        reader = Thread({ loop() }, "andvpn-tun-loop").apply {
            isDaemon = true
            start()
        }
    }

    fun stop() {
        running.set(false)
        reader?.interrupt()
        reader = null
    }

    fun snapshot(): Map<String, Any> {
        sampleRates()
        return mapOf(
            "rxBytes" to rxBytes,
            "txBytes" to txBytes,
            "rxRateBps" to rxRateBps,
            "txRateBps" to txRateBps,
            "available" to true,
        )
    }

    private fun sampleRates() {
        val now = System.currentTimeMillis()
        val dt = now - lastSampleMs
        if (dt < 400) return
        val curRx = rx.get()
        val curTx = tx.get()
        val secs = dt / 1000.0
        if (secs > 0) {
            rxRate = ((curRx - lastRx) / secs).toLong().coerceAtLeast(0)
            txRate = ((curTx - lastTx) / secs).toLong().coerceAtLeast(0)
        }
        lastRx = curRx
        lastTx = curTx
        lastSampleMs = now
    }

    private fun loop() {
        val input = FileInputStream(tun.fileDescriptor)
        val buf = ByteArray(32767)
        try {
            while (running.get()) {
                val n = try {
                    input.read(buf)
                } catch (e: IOException) {
                    if (running.get()) Log.w(TAG, "tun read: ${e.message}")
                    break
                }
                if (n < 0) break
                if (n == 0) continue
                rx.addAndGet(n.toLong())
            }
        } finally {
            try {
                input.close()
            } catch (_: Exception) {
            }
            running.set(false)
        }
    }

    companion object {
        private const val TAG = "AndVpnTunLoop"
        const val ENV_TUN_FD = "ANDVPN_TUN_FD"

        /** Dup TUN fd for a child process; returns -1 on failure. */
        fun dupFd(tun: ParcelFileDescriptor): Int {
            return try {
                ParcelFileDescriptor.dup(tun.fileDescriptor).detachFd()
            } catch (e: Exception) {
                Log.w(TAG, "dup TUN fd failed: ${e.message}")
                -1
            }
        }

        fun closeDup(fd: Int) {
            if (fd < 0) return
            try {
                ParcelFileDescriptor.adoptFd(fd).close()
            } catch (_: Exception) {
            }
        }
    }
}

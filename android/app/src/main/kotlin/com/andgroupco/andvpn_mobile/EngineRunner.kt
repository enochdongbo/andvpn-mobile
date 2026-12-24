package com.andgroupco.andvpn_mobile

import android.net.VpnService
import android.util.Log
import java.io.BufferedReader
import java.io.File
import java.io.InputStreamReader
import java.net.DatagramSocket
import java.net.InetSocketAddress
import java.net.Socket
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Starts a dropped engine binary, protects VPN-bound sockets, watches for ready.
 *
 * Ready contract: process stdout contains a line with [EnginePaths.READY_MARKER].
 * Test engines can be a tiny executable that prints that line and sleeps.
 */
class EngineRunner(private val vpn: VpnService) {
    @Volatile
    private var process: Process? = null

    private val ready = AtomicBoolean(false)

    val isReady: Boolean get() = ready.get()

    fun start(
        binary: File,
        workDir: File,
        protocol: String,
        config: String,
        endpoint: String,
        port: Int,
        tunFd: Int = -1,
    ): Boolean {
        stop()
        ready.set(false)
        if (!binary.isFile) return false

        // Sidecar drops may lack +x; ProcessBuilder still needs an executable bit.
        binary.setExecutable(true, true)

        val configFile = File(workDir, "engine-config.txt")
        configFile.writeText(config)

        return try {
            val args = mutableListOf(
                binary.absolutePath,
                "--protocol", protocol,
                "--config", configFile.absolutePath,
                "--endpoint", endpoint,
                "--port", port.toString(),
            )
            if (tunFd >= 0) {
                args.add("--tun-fd")
                args.add(tunFd.toString())
            }
            val pb = ProcessBuilder(args)
                .directory(workDir)
                .redirectErrorStream(true)

            val env = pb.environment()
            env["ANDVPN_PROTOCOL"] = protocol
            env["ANDVPN_ENDPOINT"] = endpoint
            env["ANDVPN_PORT"] = port.toString()
            if (tunFd >= 0) {
                env[TunPacketLoop.ENV_TUN_FD] = tunFd.toString()
            }

            val proc = pb.start()
            process = proc
            Thread({ watchReady(proc) }, "andvpn-engine-stdout").apply {
                isDaemon = true
                start()
            }
            true
        } catch (e: Exception) {
            Log.w(TAG, "engine start failed: ${e.message}")
            process = null
            false
        }
    }

    /**
     * Protect sockets that must leave via the physical network (not TUN).
     * Always protects a UDP socket; also TCP toward [endpoint]:[port] when set.
     */
    fun protectSockets(endpoint: String, port: Int): Boolean {
        var ok = true
        try {
            DatagramSocket().use { ds ->
                if (!vpn.protect(ds)) ok = false
            }
        } catch (e: Exception) {
            Log.w(TAG, "protect UDP failed: ${e.message}")
            ok = false
        }
        if (endpoint.isNotBlank() && port > 0) {
            try {
                Socket().use { socket ->
                    if (!vpn.protect(socket)) {
                        ok = false
                    } else {
                        try {
                            socket.connect(InetSocketAddress(endpoint, port), 1500)
                        } catch (_: Exception) {
                            // Endpoint may be unreachable in tests; protect still applied.
                        }
                    }
                }
            } catch (e: Exception) {
                Log.w(TAG, "protect TCP failed: ${e.message}")
                ok = false
            }
        }
        return ok
    }

    fun awaitReady(timeoutMs: Long): Boolean {
        val deadline = System.currentTimeMillis() + timeoutMs
        while (System.currentTimeMillis() < deadline) {
            if (ready.get()) return true
            val proc = process
            if (proc != null && !isRunning(proc)) return false
            try {
                Thread.sleep(50)
            } catch (_: InterruptedException) {
                return ready.get()
            }
        }
        return ready.get()
    }

    fun stop() {
        val proc = process
        process = null
        ready.set(false)
        if (proc == null) return
        try {
            // On Android this ends the process at once.
            proc.destroy()
        } catch (_: Exception) {
        }
    }

    /** `Process.isAlive` needs Android 8. */
    private fun isRunning(proc: Process): Boolean = try {
        proc.exitValue()
        false
    } catch (_: IllegalThreadStateException) {
        true
    }

    private fun watchReady(proc: Process) {
        try {
            BufferedReader(InputStreamReader(proc.inputStream)).use { reader ->
                var line: String?
                while (reader.readLine().also { line = it } != null) {
                    if (line!!.contains(EnginePaths.READY_MARKER)) {
                        ready.set(true)
                        break
                    }
                }
            }
        } catch (_: Exception) {
        }
    }

    companion object {
        private const val TAG = "AndVpnEngine"
    }
}

package com.andgroupco.andvpn_mobile

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.VpnService
import android.os.Build
import android.os.ParcelFileDescriptor
import java.io.File
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicReference

/**
 * Android VpnService: TUN + optional engine process when a binary is dropped.
 *
 * ## Paths
 * - **No engine** → TUN stub (no default route; clear messaging). Same as M4.
 * - **Engine present** (filesDir/engines or jniLibs) → start process, [VpnService.protect]
 *   outbound sockets, wait for [EnginePaths.READY_MARKER], then add intentional
 *   DNS + non-default routes. Still **no** `0.0.0.0/0` until a packet loop exists.
 *
 * See docs/ENGINE_DROP.md.
 */
class AndVpnTunnelService : VpnService() {
    companion object {
        const val ACTION_START = "com.andgroupco.andvpn_mobile.vpn.START"
        const val ACTION_STOP = "com.andgroupco.andvpn_mobile.vpn.STOP"
        private const val CHANNEL_ID = "andvpn_tunnel"
        private const val NOTIFICATION_ID = 0xA7D2
        private const val TUN_ADDRESS = "10.7.0.2"
        private const val TUN_PREFIX = 32
        private const val TUN_MTU = 1500
        private const val TUN_DNS = "1.1.1.1"
        /** Intentional non-default route (tunnel subnet) — not a black-hole default. */
        private const val TUN_ROUTE = "10.7.0.0"
        private const val TUN_ROUTE_PREFIX = 24
        private const val ENGINE_READY_MS = 6_000L
        private const val START_WAIT_MS = 10_000L

        @Volatile
        var currentState: String = "disconnected"
            private set

        @Volatile
        var currentMessage: String = "Tunnel idle"
            private set

        /** `stub` | `engine` */
        @Volatile
        var currentMode: String = "stub"
            private set

        /** Byte counters — stay at 0 until a TUN↔engine packet loop exists. */
        @Volatile
        var rxBytes: Long = 0
            private set

        @Volatile
        var txBytes: Long = 0
            private set

        private val readyLatch = AtomicReference<CountDownLatch?>(null)

        /** Map for Flutter `getTrafficStats`. `available` flips true when counters are real. */
        fun trafficStats(): Map<String, Any> = mapOf(
            "rxBytes" to rxBytes,
            "txBytes" to txBytes,
            "rxRateBps" to 0L,
            "txRateBps" to 0L,
            // false until packet loop increments counters
            "available" to false,
        )

        fun start(
            context: Context,
            protocol: String,
            endpoint: String,
            port: Int,
            config: String,
        ): Boolean {
            val latch = CountDownLatch(1)
            readyLatch.set(latch)
            val intent = Intent(context, AndVpnTunnelService::class.java).apply {
                action = ACTION_START
                putExtra("protocol", protocol)
                putExtra("endpoint", endpoint)
                putExtra("port", port)
                putExtra("config", config)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
            val ok = latch.await(START_WAIT_MS, TimeUnit.MILLISECONDS)
            readyLatch.compareAndSet(latch, null)
            return ok && currentState == "connected"
        }

        fun stop(context: Context) {
            val intent = Intent(context, AndVpnTunnelService::class.java).apply {
                action = ACTION_STOP
            }
            context.startService(intent)
        }

        private fun signalReady() {
            readyLatch.get()?.countDown()
        }
    }

    private var tunFd: ParcelFileDescriptor? = null
    private var engineRunner: EngineRunner? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                tearDown("Stopped by client")
                stopSelf()
                return START_NOT_STICKY
            }
            ACTION_START, null -> {
                val protocol = intent?.getStringExtra("protocol") ?: "V2RAY"
                val endpoint = intent?.getStringExtra("endpoint") ?: ""
                val port = intent?.getIntExtra("port", 0) ?: 0
                val config = intent?.getStringExtra("config") ?: ""
                ensureChannel()
                startForeground(NOTIFICATION_ID, buildNotification(protocol))
                if (!bringUp(protocol, endpoint, port, config)) {
                    stopForegroundCompat()
                    stopSelf()
                    return START_NOT_STICKY
                }
            }
        }
        return START_STICKY
    }

    override fun onDestroy() {
        tearDown("Service destroyed")
        super.onDestroy()
    }

    private fun bringUp(
        protocol: String,
        endpoint: String,
        port: Int,
        config: String,
    ): Boolean {
        stopEngineQuietly()
        closeTunQuietly()

        val binary = EnginePaths.resolve(
            filesDir = filesDir,
            nativeLibraryDir = File(applicationInfo.nativeLibraryDir),
            protocol = protocol,
        )

        if (binary == null) {
            return establishTun(
                protocol = protocol,
                withEngineRoutes = false,
                mode = "stub",
                message =
                    "TUN up (passthrough stub). No engine / no default route — not production VPN.",
            )
        }

        val runner = EngineRunner(this)
        engineRunner = runner
        val workDir = File(cacheDir, "engine").apply { mkdirs() }
        if (!runner.start(binary, workDir, protocol, config, endpoint, port)) {
            currentState = "failed"
            currentMode = "engine"
            currentMessage = "Engine binary found but process failed to start: ${binary.name}"
            signalReady()
            return false
        }

        runner.protectSockets(endpoint, port)

        if (!runner.awaitReady(ENGINE_READY_MS)) {
            stopEngineQuietly()
            currentState = "failed"
            currentMode = "engine"
            currentMessage =
                "Engine started but never reported ${EnginePaths.READY_MARKER} (see ENGINE_DROP.md)"
            signalReady()
            return false
        }

        return establishTun(
            protocol = protocol,
            withEngineRoutes = true,
            mode = "engine",
            message =
                "Engine up (${binary.name}); intentional DNS + ${TUN_ROUTE}/$TUN_ROUTE_PREFIX. " +
                    "No default route / packet loop yet.",
        )
    }

    /**
     * Opens TUN via [Builder.establish].
     * [withEngineRoutes]: DNS + intentional tunnel-subnet route (never 0.0.0.0/0 here).
     */
    private fun establishTun(
        protocol: String,
        withEngineRoutes: Boolean,
        mode: String,
        message: String,
    ): Boolean {
        closeTunQuietly()
        return try {
            val builder = Builder()
                .setSession("AndVPN ($protocol)")
                .setMtu(TUN_MTU)
                .addAddress(TUN_ADDRESS, TUN_PREFIX)
            if (withEngineRoutes) {
                builder.addDnsServer(TUN_DNS)
                builder.addRoute(TUN_ROUTE, TUN_ROUTE_PREFIX)
            } else {
                // Stub keeps DNS for UI/parity with M4; still no default route.
                builder.addDnsServer(TUN_DNS)
            }
            // No addRoute("0.0.0.0", 0): avoid black-hole until packet loop exists.
            val fd = builder.establish()
            if (fd == null) {
                stopEngineQuietly()
                currentState = "failed"
                currentMode = mode
                currentMessage =
                    "Builder.establish() returned null (permission revoked or unsupported)"
                signalReady()
                return false
            }
            tunFd = fd
            currentState = "connected"
            currentMode = mode
            currentMessage = message
            startForeground(NOTIFICATION_ID, buildNotification(protocol, up = true, mode = mode))
            signalReady()
            true
        } catch (e: Exception) {
            stopEngineQuietly()
            currentState = "failed"
            currentMode = mode
            currentMessage = e.message ?: "TUN establish failed"
            signalReady()
            false
        }
    }

    private fun tearDown(message: String) {
        stopEngineQuietly()
        closeTunQuietly()
        currentState = "disconnected"
        currentMode = "stub"
        currentMessage = message
        stopForegroundCompat()
        signalReady()
    }

    private fun stopEngineQuietly() {
        try {
            engineRunner?.stop()
        } catch (_: Exception) {
        }
        engineRunner = null
    }

    private fun closeTunQuietly() {
        try {
            tunFd?.close()
        } catch (_: Exception) {
        }
        tunFd = null
    }

    private fun stopForegroundCompat() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
    }

    private fun ensureChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val mgr = getSystemService(NotificationManager::class.java) ?: return
        val channel = NotificationChannel(
            CHANNEL_ID,
            "AndVPN tunnel",
            NotificationManager.IMPORTANCE_LOW,
        ).apply {
            description = "Shows while the VPN TUN interface is up"
        }
        mgr.createNotificationChannel(channel)
    }

    private fun buildNotification(
        protocol: String,
        up: Boolean = false,
        mode: String = currentMode,
    ): Notification {
        val launch = packageManager.getLaunchIntentForPackage(packageName)
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_IMMUTABLE
            } else {
                0
            }
        val pi = PendingIntent.getActivity(this, 0, launch, flags)
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        val text = when {
            !up -> "Starting tunnel ($protocol)…"
            mode == "engine" -> "TUN + engine ($protocol)"
            else -> "TUN up ($protocol) — engine stub"
        }
        return builder
            .setContentTitle("AndVPN")
            .setContentText(text)
            .setSmallIcon(android.R.drawable.ic_lock_lock)
            .setContentIntent(pi)
            .setOngoing(true)
            .build()
    }
}

package com.andgroupco.andvpn_mobile

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.VpnService
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.util.Log
import com.wireguard.android.backend.GoBackend
import com.wireguard.android.backend.Tunnel as WgTunnel
import java.io.BufferedReader
import java.io.File
import java.io.StringReader
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicReference

/**
 * Android VpnService: engine-backed TUN lifecycle.
 *
 * ## Paths
 * - **No engine** → fail before establishing TUN; never claim a stub is connected.
 * - **WireGuard** → wireguard-android GoBackend owns the TUN and peer handshake.
 * - **Other engine present** → start process, [VpnService.protect], wait ready
 *   marker, pass the TUN fd via [TunPacketLoop.ENV_TUN_FD].
 * - **Default route `0.0.0.0/0`** only when engine mode **and**
 *   `enforceRoutes` extra is true (Settings → Tunnel). Without a real engine
 *   that processes the TUN fd, that setting will black-hole traffic — documented.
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
        private const val TUN_DNS_DEFAULT = "1.1.1.1"
        private const val TUN_ROUTE = "10.7.0.0"
        private const val TUN_ROUTE_PREFIX = 24
        private const val ENGINE_READY_MS = 6_000L
        private const val START_WAIT_MS = 20_000L
        private const val WIREGUARD_HANDSHAKE_MS = 14_000L
        private const val TAG = "AndVpnTunnelService"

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

        @Volatile
        var rxBytes: Long = 0
            private set

        @Volatile
        var txBytes: Long = 0
            private set

        private val activeLoop = AtomicReference<TunPacketLoop?>(null)
        private val readyLatch = AtomicReference<CountDownLatch?>(null)
        private val stopLatch = AtomicReference<CountDownLatch?>(null)
        private val wireGuardStatsLock = Any()

        @Volatile
        private var sharedWireGuardBackend: GoBackend? = null

        @Volatile
        private var activeWireGuardBackend: GoBackend? = null

        @Volatile
        private var activeWireGuardTunnel: WgTunnel? = null

        fun trafficStats(): Map<String, Any> {
            val wireGuardStats = synchronized(wireGuardStatsLock) {
                val backend = activeWireGuardBackend
                val tunnel = activeWireGuardTunnel
                if (backend == null || tunnel == null) {
                    null
                } else {
                    val statistics = backend.getStatistics(tunnel)
                    val peers = statistics.peers()
                    val rx = peers.sumOf { statistics.peer(it)?.rxBytes() ?: 0L }
                    val tx = peers.sumOf { statistics.peer(it)?.txBytes() ?: 0L }
                    mapOf(
                        "rxBytes" to rx,
                        "txBytes" to tx,
                        "rxRateBps" to 0L,
                        "txRateBps" to 0L,
                        "available" to true,
                    )
                }
            }
            if (wireGuardStats != null) return wireGuardStats
            val loop = activeLoop.get()
            if (loop != null) return loop.snapshot()
            return mapOf(
                "rxBytes" to rxBytes,
                "txBytes" to txBytes,
                "rxRateBps" to 0L,
                "txRateBps" to 0L,
                "available" to false,
            )
        }

        fun start(
            context: Context,
            protocol: String,
            endpoint: String,
            port: Int,
            config: String,
            extras: Map<String, Any?> = emptyMap(),
        ): Boolean {
            val latch = CountDownLatch(1)
            readyLatch.set(latch)
            currentState = "connecting"
            currentMode = "stub"
            currentMessage = "Starting VPN tunnel ($protocol)"
            val intent = Intent(context, AndVpnTunnelService::class.java).apply {
                action = ACTION_START
                putExtra("protocol", protocol)
                putExtra("endpoint", endpoint)
                putExtra("port", port)
                putExtra("config", config)
                putExtra("enforceRoutes", extras["enforceRoutes"] as? Boolean ?: false)
                putExtra("killSwitch", extras["killSwitch"] as? Boolean ?: false)
                putExtra("includeAllNetworks", extras["includeAllNetworks"] as? Boolean ?: true)
                putExtra("includeLocalNetworks", extras["includeLocalNetworks"] as? Boolean ?: false)
                putExtra("dnsServer", extras["dnsServer"] as? String ?: TUN_DNS_DEFAULT)
                putExtra("fakeDns", extras["fakeDns"] as? Boolean ?: false)
            }
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(intent)
                } else {
                    context.startService(intent)
                }
            } catch (e: Exception) {
                currentState = "failed"
                currentMessage =
                    "Could not start VPN service (${e.javaClass.simpleName}): ${e.message ?: "no details"}"
                Log.e(TAG, "Could not start VPN service for $protocol", e)
                readyLatch.compareAndSet(latch, null)
                return false
            }
            val ready = try {
                latch.await(START_WAIT_MS, TimeUnit.MILLISECONDS)
            } catch (e: InterruptedException) {
                Thread.currentThread().interrupt()
                currentState = "failed"
                currentMessage = "VPN service startup was interrupted"
                Log.e(TAG, currentMessage, e)
                readyLatch.compareAndSet(latch, null)
                context.stopService(Intent(context, AndVpnTunnelService::class.java))
                return false
            }
            readyLatch.compareAndSet(latch, null)
            if (!ready) {
                currentState = "failed"
                currentMessage = "Timed out waiting for VPN service startup"
                Log.e(TAG, "$currentMessage for $protocol")
                context.stopService(Intent(context, AndVpnTunnelService::class.java))
                return false
            }
            return currentState == "connected"
        }

        fun stop(context: Context) {
            val intent = Intent(context, AndVpnTunnelService::class.java).apply {
                action = ACTION_STOP
            }
            context.startService(intent)
        }

        fun stopAndWait(context: Context, timeoutMs: Long): Boolean {
            if (currentState == "disconnected") return true

            val latch = CountDownLatch(1)
            if (!stopLatch.compareAndSet(null, latch)) return false
            try {
                stop(context)
                return latch.await(timeoutMs, TimeUnit.MILLISECONDS)
            } finally {
                stopLatch.compareAndSet(latch, null)
            }
        }

        private fun signalReady() {
            readyLatch.get()?.countDown()
        }
    }

    private var tunFd: ParcelFileDescriptor? = null
    private var engineRunner: EngineRunner? = null
    private var packetLoop: TunPacketLoop? = null
    private var engineTunDup: Int = -1
    private var wireGuardBackend: GoBackend? = null
    private var wireGuardTunnel: WgTunnel? = null
    @Volatile
    private var stopRequested = false
    private val tunnelExecutor = Executors.newSingleThreadExecutor { task ->
        Thread(task, "AndVPN-TunnelService").apply { isDaemon = true }
    }
    private val mainThreadHandler = Handler(Looper.getMainLooper())

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                tunnelExecutor.execute {
                    tearDown("Stopped by client")
                    mainThreadHandler.post {
                        stopForegroundCompat()
                        stopSelf(startId)
                        stopLatch.getAndSet(null)?.countDown()
                    }
                }
                return START_NOT_STICKY
            }
            ACTION_START, null -> {
                val protocol = intent?.getStringExtra("protocol") ?: "V2RAY"
                val endpoint = intent?.getStringExtra("endpoint") ?: ""
                val port = intent?.getIntExtra("port", 0) ?: 0
                val config = intent?.getStringExtra("config") ?: ""
                val enforceRoutes = intent?.getBooleanExtra("enforceRoutes", false) ?: false
                val includeAll = intent?.getBooleanExtra("includeAllNetworks", true) ?: true
                val includeLocal = intent?.getBooleanExtra("includeLocalNetworks", false) ?: false
                val dnsServer = intent?.getStringExtra("dnsServer")?.takeIf { it.isNotBlank() }
                    ?: TUN_DNS_DEFAULT
                currentState = "connecting"
                currentMode = "stub"
                currentMessage = "Preparing VPN tunnel ($protocol)"
                try {
                    ensureChannel()
                    startForeground(NOTIFICATION_ID, buildNotification(protocol))
                } catch (e: Exception) {
                    currentState = "failed"
                    currentMode = "stub"
                    currentMessage =
                        "Tunnel startup failed (${e.javaClass.simpleName}): ${e.message ?: "no details"}"
                    Log.e(TAG, "Tunnel startup failed for $protocol", e)
                    signalReady()
                    stopSelf()
                    return START_NOT_STICKY
                }
                tunnelExecutor.execute {
                    try {
                        if (!bringUp(
                                protocol = protocol,
                                endpoint = endpoint,
                                port = port,
                                config = config,
                                enforceRoutes = enforceRoutes,
                                includeAllNetworks = includeAll,
                                includeLocalNetworks = includeLocal,
                                dnsServer = dnsServer,
                            )
                        ) {
                            mainThreadHandler.post {
                                stopForegroundCompat()
                                stopSelf(startId)
                            }
                        }
                    } catch (e: Exception) {
                        currentState = "failed"
                        currentMode = "stub"
                        currentMessage =
                            "Tunnel startup failed (${e.javaClass.simpleName}): ${e.message ?: "no details"}"
                        Log.e(TAG, "Tunnel startup failed for $protocol", e)
                        stopLoopQuietly()
                        stopEngineQuietly()
                        stopWireGuardQuietly()
                        closeTunQuietly()
                        signalReady()
                        mainThreadHandler.post {
                            stopForegroundCompat()
                            stopSelf(startId)
                        }
                    }
                }
                return START_STICKY
            }
        }
        return START_STICKY
    }

    override fun onDestroy() {
        tunnelExecutor.shutdownNow()
        tearDown("Service destroyed", preserveFailure = currentState == "failed")
        super.onDestroy()
    }

    private fun bringUp(
        protocol: String,
        endpoint: String,
        port: Int,
        config: String,
        enforceRoutes: Boolean,
        includeAllNetworks: Boolean,
        includeLocalNetworks: Boolean,
        dnsServer: String,
    ): Boolean {
        stopLoopQuietly()
        stopEngineQuietly()
        stopWireGuardQuietly()
        closeTunQuietly()

        if (protocol.equals("WIREGUARD", ignoreCase = true)) {
            return startWireGuard(config)
        }

        val binary = EnginePaths.resolve(
            filesDir = filesDir,
            nativeLibraryDir = File(applicationInfo.nativeLibraryDir),
            protocol = protocol,
        )

        if (binary == null) {
            val engineName = when (protocol.uppercase()) {
                "V2RAY" -> "V2Ray"
                "OPENVPN" -> "OpenVPN"
                "XRAY", "VMESS", "VLESS", "SHADOWSOCKS", "SS", "SSR",
                "TROJAN", "HYSTERIA", "HYSTERIA2", "HY2", "TUIC" -> "Xray"
                else -> protocol
            }
            currentState = "failed"
            currentMode = "stub"
            currentMessage = if (EnginePaths.specFor(protocol) == null) {
                "$protocol is not implemented on Android. Traffic cannot be routed."
            } else {
                "$engineName engine is not installed. Traffic cannot be routed."
            }
            signalReady()
            return false
        }

        return establishTun(
            protocol = protocol,
            withEngineRoutes = true,
            addDefaultRoute = enforceRoutes,
            includeAllNetworks = includeAllNetworks,
            includeLocalNetworks = includeLocalNetworks,
            dnsServer = dnsServer,
            mode = "engine",
            message = "",
            startLoop = true,
            handTunToEngine = true,
            endpoint = endpoint,
            port = port,
            config = config,
            binary = binary,
        )
    }

    private fun establishTun(
        protocol: String,
        withEngineRoutes: Boolean,
        addDefaultRoute: Boolean,
        includeAllNetworks: Boolean,
        includeLocalNetworks: Boolean,
        dnsServer: String,
        mode: String,
        message: String,
        startLoop: Boolean,
        handTunToEngine: Boolean,
        endpoint: String,
        port: Int,
        config: String,
        binary: File?,
    ): Boolean {
        closeTunQuietly()
        return try {
            val builder = Builder()
                .setSession("AndVPN ($protocol)")
                .setMtu(TUN_MTU)
                .addAddress(TUN_ADDRESS, TUN_PREFIX)
                .addDnsServer(dnsServer)

            if (withEngineRoutes) {
                builder.addRoute(TUN_ROUTE, TUN_ROUTE_PREFIX)
            }
            if (addDefaultRoute && withEngineRoutes) {
                builder.addRoute("0.0.0.0", 0)
                // IPv6 default when the platform allows — best-effort.
                try {
                    builder.addRoute("::", 0)
                } catch (_: Exception) {
                }
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                builder.setMetered(false)
            }
            // includeLocalNetworks: when false, disallow private LAN bypass later;
            // Builder has no direct API — documented as preference for engines.
            @Suppress("UNUSED_VARIABLE")
            val localPref = includeLocalNetworks
            @Suppress("UNUSED_VARIABLE")
            val allPref = includeAllNetworks

            val fd = builder.establish()
            if (fd == null) {
                currentState = "failed"
                currentMode = mode
                currentMessage =
                    "Builder.establish() returned null (permission revoked or unsupported)"
                signalReady()
                return false
            }
            tunFd = fd

            if (handTunToEngine && binary != null) {
                val dup = TunPacketLoop.dupFd(fd)
                engineTunDup = dup
                val runner = EngineRunner(this)
                engineRunner = runner
                val workDir = File(cacheDir, "engine").apply { mkdirs() }
                if (!runner.start(
                        binary = binary,
                        workDir = workDir,
                        protocol = protocol,
                        config = config,
                        endpoint = endpoint,
                        port = port,
                        tunFd = dup,
                    )
                ) {
                    stopEngineQuietly()
                    closeTunQuietly()
                    currentState = "failed"
                    currentMode = "engine"
                    currentMessage =
                        "Engine binary found but process failed to start: ${binary.name}"
                    signalReady()
                    return false
                }
                runner.protectSockets(endpoint, port)
                if (!runner.awaitReady(ENGINE_READY_MS)) {
                    stopEngineQuietly()
                    closeTunQuietly()
                    currentState = "failed"
                    currentMode = "engine"
                    currentMessage =
                        "Engine started but never reported ${EnginePaths.READY_MARKER} (see ENGINE_DROP.md)"
                    signalReady()
                    return false
                }
            }

            if (startLoop && !handTunToEngine) {
                // Never drain an engine-owned TUN: duplicate descriptors share
                // the same packet queue, so a second reader would steal traffic.
                val loop = TunPacketLoop(fd)
                packetLoop = loop
                activeLoop.set(loop)
                loop.start()
            }

            val routeNote = when {
                addDefaultRoute -> "default route ON (enforceRoutes)"
                withEngineRoutes -> "intentional ${TUN_ROUTE}/$TUN_ROUTE_PREFIX"
                else -> "no default route"
            }
            val msg = if (message.isNotBlank()) {
                message
            } else {
                "Engine up (${binary?.name}); packet loop; $routeNote."
            }

            currentState = "connected"
            currentMode = mode
            currentMessage = msg
            startForeground(NOTIFICATION_ID, buildNotification(protocol, up = true, mode = mode))
            signalReady()
            true
        } catch (e: Exception) {
            stopLoopQuietly()
            stopEngineQuietly()
            closeTunQuietly()
            currentState = "failed"
            currentMode = mode
            currentMessage = e.message ?: "TUN establish failed"
            signalReady()
            false
        }
    }

    private fun tearDown(message: String, preserveFailure: Boolean = false) {
        stopLoopQuietly()
        stopEngineQuietly()
        stopWireGuardQuietly()
        closeTunQuietly()
        if (!preserveFailure || currentState != "failed") {
            currentState = "disconnected"
            currentMode = "stub"
            currentMessage = message
        }
        rxBytes = 0
        txBytes = 0
        stopForegroundCompat()
        signalReady()
    }

    private fun startWireGuard(configContent: String): Boolean {
        stopRequested = false
        val config = parseWireGuardConfig(configContent)
        val backend = getOrCreateWireGuardBackend()
        val tunnel = object : WgTunnel {
            override fun getName() = "andvpn0"

            override fun onStateChange(newState: WgTunnel.State) {
                if (newState != WgTunnel.State.DOWN) return
                if (stopRequested) return
                synchronized(wireGuardStatsLock) {
                    if (activeWireGuardTunnel?.getName() == getName()) {
                        activeWireGuardBackend = null
                        activeWireGuardTunnel = null
                    }
                }
                currentState = "failed"
                currentMode = "engine"
                currentMessage = "WireGuard tunnel stopped unexpectedly"
                Log.e(TAG, currentMessage)
                signalReady()
                mainThreadHandler.post { stopSelf() }
            }
        }

        wireGuardBackend = backend
        wireGuardTunnel = tunnel
        backend.setState(tunnel, WgTunnel.State.UP, config)
        synchronized(wireGuardStatsLock) {
            activeWireGuardBackend = backend
            activeWireGuardTunnel = tunnel
        }
        awaitWireGuardHandshake(backend, tunnel)
        currentState = "connected"
        currentMode = "engine"
        currentMessage = "WireGuard peer handshake confirmed"
        startForeground(
            NOTIFICATION_ID,
            buildNotification("WIREGUARD", up = true, mode = "engine"),
        )
        signalReady()
        return true
    }

    private fun awaitWireGuardHandshake(backend: GoBackend, tunnel: WgTunnel) {
        val deadline = System.currentTimeMillis() + WIREGUARD_HANDSHAKE_MS
        while (System.currentTimeMillis() < deadline) {
            if (currentState == "failed") {
                throw IllegalStateException(currentMessage)
            }
            val statistics = backend.getStatistics(tunnel)
            for (peer in statistics.peers()) {
                val peerStats = statistics.peer(peer) ?: continue
                if (peerStats.latestHandshakeEpochMillis() > 0L || peerStats.rxBytes() > 0L) {
                    return
                }
            }
            Thread.sleep(250L)
        }
        throw IllegalStateException("WireGuard peer handshake timed out (network may block UDP)")
    }

    private fun getOrCreateWireGuardBackend(): GoBackend {
        return sharedWireGuardBackend ?: synchronized(AndVpnTunnelService::class.java) {
            sharedWireGuardBackend ?: GoBackend(applicationContext)
                .also { sharedWireGuardBackend = it }
        }
    }

    private fun stopWireGuardQuietly() {
        stopRequested = true
        val backend = wireGuardBackend
        val tunnel = wireGuardTunnel
        if (backend != null && tunnel != null) {
            synchronized(wireGuardStatsLock) {
                if (activeWireGuardTunnel === tunnel) {
                    activeWireGuardBackend = null
                    activeWireGuardTunnel = null
                }
            }
            try {
                backend.setState(tunnel, WgTunnel.State.DOWN, null)
            } catch (e: Exception) {
                Log.w(TAG, "Could not stop WireGuard backend cleanly", e)
            }
        }
        wireGuardBackend = null
        wireGuardTunnel = null
    }

    private fun stopLoopQuietly() {
        try {
            packetLoop?.let {
                rxBytes = it.rxBytes
                txBytes = it.txBytes
                it.stop()
            }
        } catch (_: Exception) {
        }
        packetLoop = null
        activeLoop.set(null)
    }

    private fun stopEngineQuietly() {
        try {
            engineRunner?.stop()
        } catch (_: Exception) {
        }
        engineRunner = null
        TunPacketLoop.closeDup(engineTunDup)
        engineTunDup = -1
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
            getString(R.string.tunnel_channel_name),
            NotificationManager.IMPORTANCE_LOW,
        ).apply {
            description = getString(R.string.tunnel_channel_desc)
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
            mode == "engine" && protocol.equals("WIREGUARD", ignoreCase = true) ->
                "WireGuard GoBackend ($protocol)"
            mode == "engine" -> "TUN + engine + packet loop ($protocol)"
            else -> "TUN up ($protocol) — engine stub"
        }
        return builder
            .setContentTitle(getString(R.string.tunnel_notification_title))
            .setContentText(text)
            .setSmallIcon(android.R.drawable.ic_lock_lock)
            .setContentIntent(pi)
            .setOngoing(true)
            .build()
    }
}

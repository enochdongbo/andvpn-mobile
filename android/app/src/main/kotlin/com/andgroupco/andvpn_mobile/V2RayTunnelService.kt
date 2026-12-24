package com.andgroupco.andvpn_mobile

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.VpnService
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.os.SystemClock
import android.util.Base64
import androidx.core.app.NotificationCompat
import go.Seq
import java.io.File
import java.net.InetAddress
import java.net.UnknownHostException
import java.security.SecureRandom
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledFuture
import java.util.concurrent.TimeUnit
import libv2ray.CoreController
import libv2ray.Libv2ray
import libv2ray.SocketProtector

class V2RayTunnelService : VpnService() {
    companion object {
        const val ACTION_START = "com.andgroupco.andvpn_mobile.vpn.V2RAY_START"
        const val ACTION_STOP = "com.andgroupco.andvpn_mobile.vpn.V2RAY_STOP"
        const val ACTION_STATE_CHANGED = "com.andgroupco.andvpn_mobile.vpn.V2RAY_STATE_CHANGED"
        const val ACTION_TRAFFIC_STATS = "com.andgroupco.andvpn_mobile.vpn.V2RAY_TRAFFIC_STATS"
        const val EXTRA_STATE = "state"
        const val EXTRA_MESSAGE = "message"
        const val EXTRA_RX_BYTES = "rxBytes"
        const val EXTRA_TX_BYTES = "txBytes"
        const val EXTRA_RX_RATE_BPS = "rxRateBps"
        const val EXTRA_TX_RATE_BPS = "txRateBps"
        const val EXTRA_STATS_AVAILABLE = "available"

        private const val CHANNEL_ID = "andvpn_v2ray"
        private const val CHANNEL_NAME = "V2Ray VPN"
        private const val NOTIFICATION_ID = 0xA7D3
        private const val TUN_ADDRESS = "10.7.0.2"
        private const val TUN_PREFIX = 32
        private const val TUN_MTU = 1500
        private const val TUN_ROUTE = "10.7.0.0"
        private const val TUN_ROUTE_PREFIX = 24
        @Volatile
        private var coreEnvironmentInitialized = false
    }

    private val serviceHandler = Handler(Looper.getMainLooper())
    private val coreLock = Any()
    private val stopExecutor = Executors.newSingleThreadExecutor { task ->
        Thread(task, "AndVPN-V2Ray-stop").apply { isDaemon = true }
    }
    private val trafficExecutor = Executors.newSingleThreadScheduledExecutor { task ->
        Thread(task, "AndVPN-V2Ray-stats").apply { isDaemon = true }
    }
    private val trafficStats = V2RayTrafficStatsAccumulator()

    @Volatile
    private var stopRequested = false

    @Volatile
    private var currentState = "disconnected"

    private var currentController: CoreController? = null
    private var tunDescriptor: ParcelFileDescriptor? = null
    private var trafficStatsTask: ScheduledFuture<*>? = null
    private var trafficStatsFailureLogged = false

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            requestStop(startId)
            return START_NOT_STICKY
        }
        if (intent?.action != ACTION_START) {
            stopSelf(startId)
            return START_NOT_STICKY
        }

        stopRequested = false
        synchronized(coreLock) {
            trafficStats.reset()
            trafficStatsFailureLogged = false
            trafficStatsTask?.cancel(false)
            trafficStatsTask = null
        }
        currentState = "connecting"
        startForegroundCompat(buildNotification("Starting V2Ray..."))
        publishState("connecting")
        val config = intent.getStringExtra("config").orEmpty()
        val extras = intent.extras ?: return failStartup(
            startId,
            "V2Ray connection settings are missing.",
        )

        Thread({
            try {
                startV2Ray(config, extras)
                if (!stopRequested) {
                    sampleAndPublishTrafficStats()
                    startTrafficPolling()
                    currentState = "connected"
                    publishState("connected", "V2Ray core is ready.")
                    updateNotification("Connected - V2Ray")
                } else {
                    finishStop(startId)
                }
            } catch (error: IllegalArgumentException) {
                failStartup(startId, error.message ?: "Invalid V2Ray profile.", error)
            } catch (error: Exception) {
                failStartup(startId, "V2Ray could not start its tunnel.", error)
            }
        }, "AndVPN-V2Ray-start").apply {
            isDaemon = true
            start()
        }
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        stopRequested = true
        closeCore()
        serviceHandler.removeCallbacksAndMessages(null)
        stopExecutor.shutdownNow()
        trafficExecutor.shutdownNow()
        if (currentState != "failed") {
            currentState = "disconnected"
            publishState("disconnected")
        }
        super.onDestroy()
    }

    override fun onRevoke() {
        stopRequested = true
        stopExecutor.execute {
            closeCore()
            currentState = "failed"
            publishState("failed", "VPN permission was revoked.")
            serviceHandler.post {
                stopForegroundCompat(remove = true)
                stopSelf()
            }
        }
    }

    private fun startV2Ray(configContent: String, extras: android.os.Bundle) {
        VpnDiagnostics.event("V2RAY", "profile_parse_started")
        val profile = XrayProfileParser.parse(configContent)
        VpnDiagnostics.event(
            "V2RAY",
            "profile_parse_succeeded",
            "protocol=${profile.protocol} transport=${profile.network} security=${profile.security}",
        )

        val manageRules = extras.getBoolean("manageRules", false)
        val routingRulesJson = extras.getString("routingRulesJson").orEmpty().ifBlank { "[]" }
        val requiredAssets = if (manageRules) {
            XrayConfigBuilder.requiredGeoAssets(routingRulesJson)
        } else {
            emptySet()
        }
        requireGeoAssets(requiredAssets)

        val serverAddress = try {
            InetAddress.getAllByName(profile.address).firstOrNull()?.hostAddress
                ?: throw UnknownHostException()
        } catch (_: UnknownHostException) {
            throw IllegalArgumentException(
                "Could not resolve the V2Ray server before starting the VPN.",
            )
        }
        VpnDiagnostics.event("V2RAY", "server_address_resolved")

        val dnsServer = extras.getString("dnsServer").orEmpty().ifBlank { "1.1.1.1" }
        val xrayConfig = XrayConfigBuilder.build(
            profile = profile.copy(address = serverAddress),
            dnsServer = dnsServer,
            // Android 7.0 does not know the authority behind our certificates.
            extraRootsPem = if (Build.VERSION.SDK_INT <= Build.VERSION_CODES.N) {
                resources.openRawResource(R.raw.isrg_roots).bufferedReader().use { it.readText() }
            } else {
                null
            },
            domainStrategy = extras.getString("domainStrategy").orEmpty().ifBlank { "AsIs" },
            manageRules = manageRules,
            routingRulesJson = routingRulesJson,
        )
        initializeCoreEnvironment()
        if (stopRequested) return

        val fullTunnel = extras.getBoolean("enforceRoutes", false)
        val builder = Builder()
            .setSession("AndVPN (V2Ray)")
            .setMtu(TUN_MTU)
            .addAddress(TUN_ADDRESS, TUN_PREFIX)
            .addDnsServer(dnsServer)
        if (fullTunnel) {
            builder.addRoute("0.0.0.0", 0)
            try {
                builder.addRoute("::", 0)
            } catch (error: Exception) {
                VpnDiagnostics.failure("V2RAY", "ipv6_route_unavailable", error)
            }
        } else {
            builder.addRoute(TUN_ROUTE, TUN_ROUTE_PREFIX)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            builder.setMetered(false)
        }

        tunDescriptor = builder.establish()
            ?: throw IllegalStateException("Android did not create the V2Ray tunnel.")
        VpnDiagnostics.event(
            "V2RAY",
            "tun_established",
            "defaultRoute=$fullTunnel",
        )

        val controller = Libv2ray.newCoreController(CoreCallbacks())
        val protector = object : SocketProtector {
            override fun protect(socket: Long): Boolean {
                return this@V2RayTunnelService.protect(socket.toInt())
            }
        }
        synchronized(coreLock) {
            if (stopRequested) {
                tunDescriptor?.close()
                tunDescriptor = null
                return
            }
            currentController = controller
        }
        try {
            controller.registerSocketProtector(protector)
            VpnDiagnostics.event("V2RAY", "socket_protector_registered")
            if (stopRequested) {
                closeCore()
                return
            }
            controller.startLoop(xrayConfig, tunDescriptor!!.fd)
        } catch (error: Exception) {
            closeCore()
            VpnDiagnostics.failure("V2RAY", "core_start_failed", error)
            throw IllegalStateException("Xray core failed to initialize.")
        }
        VpnDiagnostics.event("V2RAY", "core_started")
    }

    private fun initializeCoreEnvironment() {
        if (coreEnvironmentInitialized) return
        synchronized(V2RayTunnelService::class.java) {
            if (coreEnvironmentInitialized) return
            val geoAssets = File(filesDir, "geo-assets")
            if (!geoAssets.isDirectory && !geoAssets.mkdirs()) {
                throw IllegalStateException("Could not create the V2Ray geodata directory.")
            }
            Seq.setContext(applicationContext)
            Libv2ray.initCoreEnv(geoAssets.absolutePath, clientIdForCore())
            coreEnvironmentInitialized = true
            VpnDiagnostics.event("V2RAY", "core_environment_initialized")
        }
    }

    private fun clientIdForCore(): String {
        val keyFile = File(filesDir, "xray-client-key")
        val key = if (keyFile.isFile && keyFile.length() == 32L) {
            keyFile.readBytes()
        } else {
            ByteArray(32).also { bytes ->
                SecureRandom().nextBytes(bytes)
                keyFile.writeBytes(bytes)
            }
        }
        return Base64.encodeToString(key, Base64.URL_SAFE or Base64.NO_PADDING or Base64.NO_WRAP)
    }

    private fun requireGeoAssets(requiredAssets: Set<String>) {
        for (name in requiredAssets) {
            val asset = File(File(filesDir, "geo-assets"), name)
            if (!asset.isFile || asset.length() <= 0L) {
                throw IllegalArgumentException(
                    "Import $name in Settings > Geo assets before using this routing rule.",
                )
            }
        }
    }

    private fun requestStop(startId: Int) {
        stopRequested = true
        currentState = "stopping"
        publishState("stopping")
        stopExecutor.execute {
            closeCore()
            finishStop(startId)
        }
    }

    private fun finishStop(startId: Int) {
        currentState = "disconnected"
        publishState("disconnected")
        serviceHandler.post {
            stopForegroundCompat(remove = true)
            stopSelf(startId)
        }
    }

    private fun failStartup(startId: Int, message: String, error: Exception? = null): Int {
        if (error != null) {
            VpnDiagnostics.failure("V2RAY", "startup_failed", error)
        } else {
            VpnDiagnostics.event("V2RAY", "startup_failed")
        }
        currentState = "failed"
        closeCore()
        publishState("failed", message)
        serviceHandler.post {
            stopForegroundCompat(remove = true)
            stopSelf(startId)
        }
        return START_NOT_STICKY
    }

    private fun closeCore() {
        stopTrafficPolling()
        var finalStats: V2RayTrafficStats? = null
        synchronized(coreLock) {
            val controller = currentController
            if (controller != null) {
                finalStats = try {
                    queryAndAccumulateTrafficStats(controller)
                } catch (error: Exception) {
                    logTrafficStatsFailure(error)
                    null
                }
            }
            currentController = null
            if (controller != null) {
                try {
                    controller.stopLoop()
                } catch (error: Exception) {
                    VpnDiagnostics.failure("V2RAY", "core_stop_failed", error)
                }
                try {
                    controller.unregisterSocketProtector()
                } catch (error: Exception) {
                    VpnDiagnostics.failure("V2RAY", "socket_protector_unregister_failed", error)
                }
            }
            try {
                tunDescriptor?.close()
            } catch (error: Exception) {
                VpnDiagnostics.failure("V2RAY", "tun_close_failed", error)
            }
            tunDescriptor = null
        }
        finalStats?.let(::publishTrafficStats)
    }

    private fun startTrafficPolling() {
        synchronized(coreLock) {
            if (currentController == null) return
            trafficStatsTask?.cancel(false)
            trafficStatsTask = trafficExecutor.scheduleWithFixedDelay(
                ::sampleAndPublishTrafficStats,
                1,
                1,
                TimeUnit.SECONDS,
            )
        }
    }

    private fun stopTrafficPolling() {
        val task = synchronized(coreLock) {
            trafficStatsTask.also { trafficStatsTask = null }
        }
        task?.cancel(false)
    }

    private fun sampleAndPublishTrafficStats() {
        val snapshot = try {
            synchronized(coreLock) {
                val controller = currentController ?: return
                queryAndAccumulateTrafficStats(controller)
            }
        } catch (error: Exception) {
            logTrafficStatsFailure(error)
            return
        }
        publishTrafficStats(snapshot)
    }

    private fun queryAndAccumulateTrafficStats(
        controller: CoreController,
    ): V2RayTrafficStats {
        val rxDelta = controller.queryStats("proxy", "downlink") +
            controller.queryStats("direct", "downlink")
        val txDelta = controller.queryStats("proxy", "uplink") +
            controller.queryStats("direct", "uplink")
        return trafficStats.record(
            rxDeltaBytes = rxDelta,
            txDeltaBytes = txDelta,
            sampleTimeMs = SystemClock.elapsedRealtime(),
        )
    }

    private fun logTrafficStatsFailure(error: Exception) {
        val shouldLog = synchronized(coreLock) {
            if (trafficStatsFailureLogged) {
                false
            } else {
                trafficStatsFailureLogged = true
                true
            }
        }
        if (shouldLog) {
            VpnDiagnostics.failure("V2RAY", "traffic_stats_query_failed", error)
        }
    }

    private fun publishTrafficStats(stats: V2RayTrafficStats) {
        sendBroadcast(
            Intent(ACTION_TRAFFIC_STATS)
                .setPackage(packageName)
                .putExtra(EXTRA_RX_BYTES, stats.rxBytes)
                .putExtra(EXTRA_TX_BYTES, stats.txBytes)
                .putExtra(EXTRA_RX_RATE_BPS, stats.rxRateBps)
                .putExtra(EXTRA_TX_RATE_BPS, stats.txRateBps)
                .putExtra(EXTRA_STATS_AVAILABLE, stats.available),
        )
    }

    private inner class CoreCallbacks : libv2ray.CoreCallbackHandler {
        override fun startup(): Long = 0L

        override fun shutdown(): Long {
            if (!stopRequested) {
                stopExecutor.execute {
                    closeCore()
                    currentState = "failed"
                    publishState("failed", "The V2Ray core stopped unexpectedly.")
                    serviceHandler.post {
                        stopForegroundCompat(remove = true)
                        stopSelf()
                    }
                }
            }
            return 0L
        }

        override fun onEmitStatus(level: Long, status: String): Long = 0L
    }

    private fun publishState(state: String, message: String = "") {
        VpnDiagnostics.event("V2RAY", "service_state", "state=$state")
        val intent = Intent(ACTION_STATE_CHANGED)
            .setPackage(packageName)
            .putExtra(EXTRA_STATE, state)
        if (message.isNotBlank()) {
            intent.putExtra(EXTRA_MESSAGE, message)
        }
        sendBroadcast(intent)
    }

    private fun startForegroundCompat(notification: Notification) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE,
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                CHANNEL_NAME,
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                setShowBadge(false)
            }
            getSystemService(NotificationManager::class.java)
                ?.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(text: String): Notification {
        val pendingIntent = PendingIntent.getActivity(
            this,
            0,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("AndVPN")
            .setContentText(text)
            .setSmallIcon(android.R.drawable.ic_lock_idle_lock)
            .setContentIntent(pendingIntent)
            .setOngoing(true)
            .build()
    }

    private fun updateNotification(text: String) {
        getSystemService(NotificationManager::class.java)
            ?.notify(NOTIFICATION_ID, buildNotification(text))
    }

    private fun stopForegroundCompat(remove: Boolean = false) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(
                if (remove) STOP_FOREGROUND_REMOVE else STOP_FOREGROUND_DETACH,
            )
        } else {
            @Suppress("DEPRECATION")
            stopForeground(remove)
        }
    }
}

package com.andgroupco.andvpn_mobile

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.net.VpnService
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

/**
 * MethodChannel for Android VPN permission + tunnel lifecycle.
 *
 * ## Real
 * - `requestVpnPermission` → [VpnService.prepare]
 * - `startTunnel` → bundled OpenVPN, isolated Xray, or [AndVpnTunnelService]
 * - `stopTunnel` / `tunnelStatus` / `getDataDir`
 *
 * Android Xray runs in its isolated service; WireGuard and OpenVPN use their
 * dedicated backends. Other protocols fail before a TUN is established unless
 * their engine is explicitly supported.
 * See docs/PLATFORM_CHANNELS.md + docs/ENGINE_DROP.md
 */
object VpnMethodChannel {
    const val CHANNEL = "com.andgroupco.andvpn/vpn"
    const val PREPARE_VPN_REQUEST = 0xA7D1
    private const val TAG = "VpnMethodChannel"

    private var pendingPrepare: MethodChannel.Result? = null
    private val tunnelStartExecutor = Executors.newSingleThreadExecutor { task ->
        Thread(task, "AndVPN-TunnelStart").apply { isDaemon = true }
    }
    private val mainThreadHandler = Handler(Looper.getMainLooper())

    fun register(activity: Activity, flutterEngine: FlutterEngine) {
        OpenVpnProtocolEngine.attach(activity.applicationContext)
        V2RayProtocolEngine.attach(activity.applicationContext)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestVpnPermission" -> prepareVpn(activity, result)
                    "startTunnel" -> startTunnel(activity, call.arguments, result)
                    "stopTunnel" -> {
                        stopTunnel(activity.applicationContext, result)
                    }
                    "tunnelStatus" -> {
                        result.success(currentStatus(activity.applicationContext))
                    }
                    "unsupportedTypes" -> {
                        result.success(unsupportedTypes(activity.applicationContext))
                    }
                    "getDataDir" -> {
                        result.success(activity.applicationContext.filesDir.absolutePath)
                    }
                    "getTrafficStats" -> {
                        val context = activity.applicationContext
                        result.success(
                            if (Ikev2ProtocolEngine.shouldHandle()) {
                                // Android owns this tunnel and gives no byte counts.
                                mapOf("available" to false)
                            } else if (LoginVpnEngine.shouldHandle()) {
                                LoginVpnEngine.trafficStats()
                            } else if (OpenVpnProtocolEngine.shouldHandle(context)) {
                                OpenVpnProtocolEngine.trafficStats(context)
                            } else if (V2RayProtocolEngine.shouldHandle()) {
                                V2RayProtocolEngine.trafficStats()
                            } else {
                                AndVpnTunnelService.trafficStats()
                            },
                        )
                    }
                    "openExternal" -> {
                        val url = (call.arguments as? Map<*, *>)?.get("url") as? String
                        if (url.isNullOrBlank()) {
                            result.error("bad_args", "url required", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url))
                            activity.startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("open_failed", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    fun onActivityResult(requestCode: Int, resultCode: Int): Boolean {
        if (requestCode != PREPARE_VPN_REQUEST) return false
        val pending = pendingPrepare
        pendingPrepare = null
        pending?.success(resultCode == Activity.RESULT_OK)
        return true
    }

    private fun prepareVpn(activity: Activity, result: MethodChannel.Result) {
        val intent = VpnService.prepare(activity)
        if (intent == null) {
            result.success(true)
            return
        }
        if (pendingPrepare != null) {
            result.error("busy", "VPN permission request already in flight", null)
            return
        }
        pendingPrepare = result
        activity.startActivityForResult(intent, PREPARE_VPN_REQUEST)
    }

    @Suppress("UNCHECKED_CAST")
    private fun startTunnel(activity: Activity, args: Any?, result: MethodChannel.Result) {
        val map = args as? Map<*, *>
        val protocol = (map?.get("protocol") as? String) ?: "V2RAY"
        val endpoint = (map?.get("endpoint") as? String) ?: ""
        val port = when (val p = map?.get("port")) {
            is Number -> p.toInt()
            else -> 0
        }
        val config = (map?.get("config") as? String) ?: ""
        val extras = mutableMapOf<String, Any?>()
        fun boolExtra(key: String) {
            when (val v = map?.get(key)) {
                is Boolean -> extras[key] = v
            }
        }
        boolExtra("enforceRoutes")
        boolExtra("killSwitch")
        boolExtra("includeAllNetworks")
        boolExtra("includeLocalNetworks")
        boolExtra("fakeDns")
        boolExtra("applyDns")
        boolExtra("manageRules")
        boolExtra("proxyShareEnabled")
        boolExtra("onDemandEnabled")
        (map?.get("dnsServer") as? String)?.let { extras["dnsServer"] = it }
        (map?.get("domainStrategy") as? String)?.let { extras["domainStrategy"] = it }
        (map?.get("routingRules") as? List<*>)?.let { extras["routingRules"] = it }
        when (val p = map?.get("proxySharePort")) {
            is Number -> extras["proxySharePort"] = p.toInt()
        }

        val prepare = VpnService.prepare(activity)
        if (prepare != null) {
            result.error(
                "permission_required",
                "Call requestVpnPermission before startTunnel",
                null,
            )
            return
        }

        val appContext = activity.applicationContext
        // Longer when this type alone was chosen: slow networks need it. Short
        // when Automatic is waiting to try the next one.
        val waitMs =
            ((map?.get("connectWaitSeconds") as? Number)?.toInt() ?: 18).coerceIn(10, 60) * 1000L
        val isOpenVpn = protocol.equals("OPENVPN", ignoreCase = true)
        val isIkev2 = protocol.equals("IPSEC", ignoreCase = true)
        val isV2Ray = protocol.uppercase() in setOf(
            "V2RAY",
            "XRAY",
            "VMESS",
            "VLESS",
            "SHADOWSOCKS",
            "SS",
            "SSR",
            "TROJAN",
            "HYSTERIA",
            "HYSTERIA2",
            "HY2",
            "TUIC",
        )
        VpnDiagnostics.event(protocol, "method_channel_start_received")
        val openVpnStartId = if (isOpenVpn) {
            OpenVpnProtocolEngine.beginStart()
        } else {
            OpenVpnProtocolEngine.requestStop()
            0L
        }
        AndVpnTunnelService.cancelRequested = false
        tunnelStartExecutor.execute {
            val status = try {
                if (!isIkev2) Ikev2ProtocolEngine.stopIfRunning(appContext)
                LoginVpnEngine.stopIfRunning(appContext)
                if (LoginVpnEngine.handles(protocol)) {
                    OpenVpnProtocolEngine.stopIfRunning(appContext)
                    OpenVpnProtocolEngine.markOtherProtocolSelected(appContext)
                    V2RayProtocolEngine.stopIfRunning(appContext)
                    V2RayProtocolEngine.markOtherProtocolSelected()
                    check(AndVpnTunnelService.stopAndWait(appContext, 15_000L)) {
                        "Timed out stopping the previous VPN tunnel."
                    }
                    check(LoginVpnEngine.start(appContext, protocol, config, waitMs)) {
                        LoginVpnEngine.status()["message"].toString()
                    }
                    LoginVpnEngine.status()
                } else if (isIkev2) {
                    OpenVpnProtocolEngine.stopIfRunning(appContext)
                    OpenVpnProtocolEngine.markOtherProtocolSelected(appContext)
                    V2RayProtocolEngine.stopIfRunning(appContext)
                    V2RayProtocolEngine.markOtherProtocolSelected()
                    if (!AndVpnTunnelService.stopAndWait(appContext, 15_000L)) {
                        throw IllegalStateException("Timed out stopping the previous VPN tunnel.")
                    }
                    if (!Ikev2ProtocolEngine.start(activity, config, waitMs)) {
                        val failedStatus = Ikev2ProtocolEngine.status()
                        VpnDiagnostics.event(protocol, "method_channel_start_failed", "engine=IKEV2")
                        mainThreadHandler.post {
                            result.error(
                                "tun_failed",
                                failedStatus["message"]?.toString() ?: "IKEv2 connection failed",
                                failedStatus,
                            )
                        }
                        return@execute
                    }
                    Ikev2ProtocolEngine.status()
                } else if (isOpenVpn) {
                    V2RayProtocolEngine.stopIfRunning(appContext)
                    V2RayProtocolEngine.markOtherProtocolSelected()
                    if (!AndVpnTunnelService.stopAndWait(appContext, 15_000L)) {
                        throw IllegalStateException("Timed out stopping the previous VPN tunnel.")
                    }
                    if (!OpenVpnProtocolEngine.start(appContext, config, endpoint, openVpnStartId)) {
                        val failedStatus = OpenVpnProtocolEngine.status(appContext)
                        VpnDiagnostics.event(protocol, "method_channel_start_failed", "engine=OPENVPN")
                        mainThreadHandler.post {
                            result.error(
                                "tun_failed",
                                failedStatus["message"]?.toString() ?: "OpenVPN connection failed",
                                failedStatus,
                            )
                        }
                        return@execute
                    }
                    OpenVpnProtocolEngine.status(appContext)
                } else {
                    OpenVpnProtocolEngine.stopIfRunning(appContext)
                    OpenVpnProtocolEngine.markOtherProtocolSelected(appContext)
                    val ok = if (isV2Ray) {
                        if (!AndVpnTunnelService.stopAndWait(appContext, 15_000L)) {
                            throw IllegalStateException("Timed out stopping the previous VPN tunnel.")
                        }
                        V2RayProtocolEngine.stopIfRunning(appContext)
                        V2RayProtocolEngine.start(appContext, config, extras)
                    } else {
                        V2RayProtocolEngine.stopIfRunning(appContext)
                        V2RayProtocolEngine.markOtherProtocolSelected()
                        AndVpnTunnelService.start(
                            appContext,
                            protocol = protocol,
                            endpoint = endpoint,
                            port = port,
                            config = config,
                            extras = extras,
                        )
                    }
                    if (!ok) {
                        val failedStatus = currentStatus(appContext)
                        VpnDiagnostics.event(
                            protocol,
                            "method_channel_start_failed",
                            "state=${failedStatus["state"]}",
                        )
                        mainThreadHandler.post {
                            result.error(
                                "tun_failed",
                                failedStatus["message"]?.toString() ?: "Tunnel startup failed",
                                failedStatus,
                            )
                        }
                        return@execute
                    }
                    currentStatus(appContext)
                }
            } catch (e: Exception) {
                Log.e(TAG, "Tunnel startup worker failed for $protocol (${e.javaClass.simpleName})")
                VpnDiagnostics.failure(protocol, "method_channel_start_exception", e)
                val failedStatus = currentStatus(appContext)
                mainThreadHandler.post {
                    result.error(
                        "tun_failed",
                        e.message ?: "Tunnel startup failed",
                        failedStatus,
                    )
                }
                return@execute
            }
            VpnDiagnostics.event(protocol, "method_channel_start_succeeded")
            mainThreadHandler.post {
                result.success(status + ("protocol" to protocol))
            }
        }
    }

    private fun stopTunnel(context: android.content.Context, result: MethodChannel.Result) {
        OpenVpnProtocolEngine.requestStop()
        AndVpnTunnelService.cancelRequested = true
        tunnelStartExecutor.execute {
            try {
                Ikev2ProtocolEngine.stopIfRunning(context)
                LoginVpnEngine.stopIfRunning(context)
                OpenVpnProtocolEngine.stopIfRunning(context)
                V2RayProtocolEngine.stopIfRunning(context)
                if (!AndVpnTunnelService.stopAndWait(context, 15_000L)) {
                    throw IllegalStateException("Timed out stopping VPN tunnel")
                }
                mainThreadHandler.post {
                    result.success(
                        mapOf(
                            "state" to "disconnected",
                            "message" to "VPN disconnected",
                            "mode" to "engine",
                        ),
                    )
                }
            } catch (error: Exception) {
                Log.e(TAG, "Tunnel stop failed (${error.javaClass.simpleName})")
                mainThreadHandler.post {
                    result.error("stop_failed", error.message ?: "Tunnel stop failed", null)
                }
            }
        }
    }

    private fun currentStatus(context: android.content.Context): Map<String, Any> {
        return if (Ikev2ProtocolEngine.shouldHandle()) {
            Ikev2ProtocolEngine.status()
        } else if (LoginVpnEngine.shouldHandle()) {
            LoginVpnEngine.status()
        } else if (OpenVpnProtocolEngine.shouldHandle(context)) {
            OpenVpnProtocolEngine.status(context)
        } else if (V2RayProtocolEngine.shouldHandle()) {
            V2RayProtocolEngine.status()
        } else {
            mapOf(
                "state" to AndVpnTunnelService.currentState,
                "message" to AndVpnTunnelService.currentMessage,
                "mode" to AndVpnTunnelService.currentMode,
            )
        }
    }
}

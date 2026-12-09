package com.andgroupco.andvpn_mobile

import android.app.Activity
import android.net.VpnService
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * MethodChannel skeleton for Android VPN permission + tunnel lifecycle.
 *
 * This does **not** claim a production packet tunnel. Engines (Xray/OpenVPN)
 * drop in later under jniLibs/<abi>/ — see docs/ENGINE_DROP.md.
 */
object VpnMethodChannel {
    const val CHANNEL = "com.andgroupco.andvpn/vpn"
    const val PREPARE_VPN_REQUEST = 0xA7D1

    private var pendingPrepare: MethodChannel.Result? = null

    fun register(activity: Activity, flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestVpnPermission" -> prepareVpn(activity, result)
                    "startTunnel" -> startTunnel(activity, call.arguments, result)
                    "stopTunnel" -> {
                        AndVpnTunnelService.stop(activity)
                        result.success(mapOf("state" to "disconnected"))
                    }
                    "tunnelStatus" -> {
                        result.success(
                            mapOf(
                                "state" to AndVpnTunnelService.currentState,
                                "message" to AndVpnTunnelService.currentMessage,
                            ),
                        )
                    }
                    "getDataDir" -> {
                        result.success(activity.applicationContext.filesDir.absolutePath)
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
        // Config string is accepted for the channel contract; engine not wired yet.
        val config = (map?.get("config") as? String) ?: ""

        val prepare = VpnService.prepare(activity)
        if (prepare != null) {
            result.error(
                "permission_required",
                "Call requestVpnPermission before startTunnel",
                null,
            )
            return
        }

        AndVpnTunnelService.start(
            activity,
            protocol = protocol,
            endpoint = endpoint,
            port = port,
            config = config,
        )
        result.success(
            mapOf(
                "state" to AndVpnTunnelService.currentState,
                "message" to AndVpnTunnelService.currentMessage,
                "protocol" to protocol,
            ),
        )
    }
}

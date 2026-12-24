package com.andgroupco.andvpn_mobile

import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.Ikev2VpnProfile
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.net.VpnManager
import android.os.Build
import android.annotation.TargetApi
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/** Connection types this phone's system cannot run. */
internal fun unsupportedTypes(context: Context): List<String> {
    val ikev2 = Build.VERSION.SDK_INT >= Build.VERSION_CODES.R &&
        context.packageManager.hasSystemFeature(PackageManager.FEATURE_IPSEC_TUNNELS)
    return if (ikev2) emptyList() else listOf("IPSEC")
}

/**
 * IKEv2 through the VPN client built into Android 11 and later, so no extra
 * engine or licence is needed. The system owns the tunnel; this object only
 * provisions the profile and watches for the VPN network to appear.
 */
object Ikev2ProtocolEngine {
    private const val CONNECT_WAIT_MS = 18_000L

    @Volatile private var selected = false
    @Volatile private var state = "disconnected"
    @Volatile private var message = "IKEv2 is disconnected"
    private var callback: ConnectivityManager.NetworkCallback? = null

    fun shouldHandle(): Boolean = selected

    fun status(): Map<String, Any> =
        mapOf("state" to state, "message" to message, "mode" to "engine")

    /** Returns true only once Android reports a working VPN network. */
    fun start(activity: Activity, config: String, waitMs: Long = CONNECT_WAIT_MS): Boolean {
        selected = true
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R || "IPSEC" in unsupportedTypes(activity)) {
            return fail("IKEv2 is not implemented on Android before version 11.")
        }
        return startOnSupportedDevice(activity, config, waitMs)
    }

    @TargetApi(Build.VERSION_CODES.R)
    private fun startOnSupportedDevice(activity: Activity, config: String, waitMs: Long): Boolean {
        val context = activity.applicationContext
        return try {
            val parsed = parseIkev2Profile(config)
            val builder = Ikev2VpnProfile.Builder(parsed.server, parsed.identity)
            if (parsed.username != null && parsed.password != null) {
                // No own root certificate: the server must have a public one.
                builder.setAuthUsernamePassword(parsed.username, parsed.password, null)
            } else {
                builder.setAuthPsk(parsed.preSharedKey.orEmpty().toByteArray(Charsets.UTF_8))
            }
            val profile = builder.build()
            val manager = context.getSystemService(VpnManager::class.java)
            val consent = manager.provisionVpnProfile(profile)
            if (consent != null) {
                activity.runOnUiThread { activity.startActivity(consent) }
                return fail("VPN permission denied. Allow AndVPN, then tap Connect again.")
            }

            state = "connecting"
            message = "Connecting"
            val connected = watch(context)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                manager.startProvisionedVpnProfileSession()
            } else {
                @Suppress("DEPRECATION")
                manager.startProvisionedVpnProfile()
            }

            val deadline = System.currentTimeMillis() + waitMs
            while (System.currentTimeMillis() < deadline) {
                if (AndVpnTunnelService.cancelRequested) break
                if (connected.await(250L, TimeUnit.MILLISECONDS)) {
                    state = "connected"
                    message = "IKEv2 connected"
                    return true
                }
            }
            stopIfRunning(context)
            selected = true
            fail("Timed out waiting for the IKEv2 server.")
        } catch (e: IllegalArgumentException) {
            fail(e.message ?: "Import a complete IKEv2 profile from your AndVPN account.")
        } catch (e: Exception) {
            stopIfRunning(context)
            selected = true
            fail("IKEv2 could not start (${e.javaClass.simpleName}).")
        }
    }

    fun stopIfRunning(context: Context) {
        if (!selected) return
        unwatch(context)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            try {
                context.getSystemService(VpnManager::class.java).stopProvisionedVpnProfile()
            } catch (_: Exception) {
                // Nothing was provisioned, or the system already stopped it.
            }
        }
        state = "disconnected"
        message = "IKEv2 disconnected"
        selected = false
    }

    private fun fail(reason: String): Boolean {
        state = "failed"
        message = reason
        return false
    }

    /** Ignores VPN networks that already existed, such as one still closing. */
    private fun watch(context: Context): CountDownLatch {
        unwatch(context)
        val connectivity = context.getSystemService(ConnectivityManager::class.java)
        @Suppress("DEPRECATION")
        val existing = connectivity.allNetworks.toSet()
        val latch = CountDownLatch(1)
        var ours: Network? = null
        val listener = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) {
                if (network in existing) return
                ours = network
                latch.countDown()
            }

            override fun onLost(network: Network) {
                if (network != ours) return
                state = "failed"
                message = "IKEv2 disconnected unexpectedly"
            }
        }
        val request = NetworkRequest.Builder()
            .addTransportType(NetworkCapabilities.TRANSPORT_VPN)
            .removeCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN)
            .build()
        connectivity.registerNetworkCallback(request, listener)
        callback = listener
        return latch
    }

    private fun unwatch(context: Context) {
        val listener = callback ?: return
        callback = null
        try {
            context.getSystemService(ConnectivityManager::class.java)
                .unregisterNetworkCallback(listener)
        } catch (_: Exception) {
        }
    }
}

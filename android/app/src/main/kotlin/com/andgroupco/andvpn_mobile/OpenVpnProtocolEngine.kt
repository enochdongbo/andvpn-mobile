package com.andgroupco.andvpn_mobile

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.ServiceConnection
import android.os.IBinder
import android.os.SystemClock
import android.util.Log
import de.blinkt.openvpn.VpnProfile
import de.blinkt.openvpn.core.ConnectionStatus
import de.blinkt.openvpn.core.IOpenVPNServiceInternal
import de.blinkt.openvpn.core.OpenVPNService
import de.blinkt.openvpn.core.ProfileManager
import de.blinkt.openvpn.core.VPNLaunchHelper
import de.blinkt.openvpn.core.keepVPNAlive
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicLong
import java.util.concurrent.atomic.AtomicReference

object OpenVpnProtocolEngine {
    private const val TAG = "OpenVpnProtocolEngine"
    private const val PREFS = "openvpn_connection_state"
    private const val START_TIMEOUT_MS = 60_000L
    private const val STATUS_BIND_TIMEOUT_MS = 10_000L
    private const val SERVICE_STOP_TIMEOUT_MS = 5_000L

    private val lock = Any()
    private val cancelRequested = AtomicBoolean(false)
    private val startGeneration = AtomicLong(0L)
    private val appContext = AtomicReference<Context?>()
    private var loaded = false
    private var launchRequested = false
    private var restoring = false
    private var serviceStarted = false
    private var selected = false
    private var active = false
    private var state = "disconnected"
    private var message = "OpenVPN is disconnected"
    private var rxBytes = 0L
    private var txBytes = 0L
    private var lastRawRx = 0L
    private var lastRawTx = 0L

    fun attach(context: Context) {
        synchronized(lock) {
            if (loaded) return
            val app = context.applicationContext
            appContext.set(app)
            val preferences = app.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            selected = preferences.getBoolean("selected", false)
            active = preferences.getBoolean("active", false)
            rxBytes = preferences.getLong("rxBytes", 0L)
            txBytes = preferences.getLong("txBytes", 0L)
            lastRawRx = preferences.getLong("rawRxBytes", 0L)
            lastRawTx = preferences.getLong("rawTxBytes", 0L)
            state = if (active) "connecting" else preferences.getString("state", "disconnected") ?: "disconnected"
            message = if (active) {
                "Restoring OpenVPN connection status"
            } else {
                preferences.getString("message", "OpenVPN is disconnected") ?: "OpenVPN is disconnected"
            }
            restoring = active
            loaded = true
        }
    }

    fun beginStart(): Long {
        cancelRequested.set(false)
        return startGeneration.incrementAndGet()
    }

    fun start(context: Context, config: String, endpoint: String, requestId: Long): Boolean {
        val app = context.applicationContext
        attach(app)
        val previouslyRunning = isRunning()
        val profile = try {
            OpenVpnConfigParser.parse(config, endpoint.ifBlank { "AndVPN OpenVPN" })
        } catch (error: OpenVpnConfigException) {
            setState("failed", error.message ?: "Invalid OpenVPN configuration", selected = true, active = false)
            throw error
        }

        synchronized(lock) {
            launchRequested = false
            restoring = false
        }
        if (isCancelled(requestId)) return false

        OpenVpnStatusBridge.ensureBound(app)
        if (!OpenVpnStatusBridge.awaitService(STATUS_BIND_TIMEOUT_MS)) {
            setState("failed", "OpenVPN status service is unavailable", selected = true, active = false)
            return false
        }
        if (isCancelled(requestId)) return false

        if (previouslyRunning) {
            stopOpenVpnService(app)
        }
        if (AndVpnTunnelService.currentState != "disconnected" &&
            !AndVpnTunnelService.stopAndWait(app, SERVICE_STOP_TIMEOUT_MS)
        ) {
            setState("failed", "The previous VPN tunnel did not stop", selected = true, active = false)
            return false
        }

        val baseline = OpenVpnStatusBridge.currentByteCounts() ?: Pair(0L, 0L)
        synchronized(lock) {
            rxBytes = 0L
            txBytes = 0L
            lastRawRx = baseline.first
            lastRawTx = baseline.second
            launchRequested = true
            selected = true
            active = true
            state = "connecting"
            message = "Connecting with OpenVPN"
            persistLocked()
        }
        if (isCancelled(requestId)) return false

        try {
            ProfileManager.setTemporaryProfile(app, profile)
            VPNLaunchHelper.startOpenVpn(profile, app, "AndVPN", false)
            serviceStarted = true
        } catch (error: RuntimeException) {
            setState("failed", "OpenVPN could not start", selected = true, active = false)
            Log.e(TAG, "OpenVPN service startup failed (${error.javaClass.simpleName})")
            return false
        }

        val deadline = SystemClock.elapsedRealtime() + START_TIMEOUT_MS
        while (SystemClock.elapsedRealtime() < deadline) {
            if (isCancelled(requestId)) return false
            val currentState = synchronized(lock) { state }
            when (currentState) {
                "connected" -> return true
                "failed" -> {
                    stopOpenVpnService(app)
                    return false
                }
            }
            try {
                Thread.sleep(200L)
            } catch (error: InterruptedException) {
                Thread.currentThread().interrupt()
                setState("failed", "OpenVPN startup was interrupted", selected = true, active = false)
                stopOpenVpnService(app)
                return false
            }
        }

        setState("failed", "OpenVPN did not connect before the timeout", selected = true, active = false)
        stopOpenVpnService(app)
        return false
    }

    fun requestStop() {
        cancelRequested.set(true)
        startGeneration.incrementAndGet()
    }

    fun stopIfRunning(context: Context) {
        attach(context)
        if (!isRunning()) {
            synchronized(lock) {
                selected = false
                state = "disconnected"
                message = "OpenVPN disconnected"
                persistLocked()
            }
            return
        }
        requestStop()
        stopOpenVpnService(context.applicationContext)
        ProfileManager.setConntectedVpnProfileDisconnected(context.applicationContext)
        synchronized(lock) {
            launchRequested = false
            restoring = false
            selected = false
            active = false
            serviceStarted = false
            state = "disconnected"
            message = "OpenVPN disconnected"
            persistLocked()
        }
    }

    fun markOtherProtocolSelected(context: Context) {
        attach(context)
        synchronized(lock) {
            selected = false
            persistLocked()
        }
    }

    fun shouldHandle(context: Context): Boolean {
        attach(context)
        synchronized(lock) {
            return selected || active || serviceStarted
        }
    }

    fun status(context: Context): Map<String, Any> {
        attach(context)
        val needsRestore = synchronized(lock) { active && restoring }
        if (needsRestore) OpenVpnStatusBridge.ensureBound(context.applicationContext)
        synchronized(lock) {
            return mapOf(
                "state" to state,
                "message" to message,
                "mode" to "engine",
                "protocol" to "OPENVPN",
            )
        }
    }

    fun trafficStats(context: Context): Map<String, Any> {
        attach(context)
        synchronized(lock) {
            return mapOf(
                "rxBytes" to rxBytes,
                "txBytes" to txBytes,
                "rxRateBps" to 0L,
                "txRateBps" to 0L,
                "available" to (selected || active || serviceStarted),
            )
        }
    }

    fun onState(openVpnState: String, level: ConnectionStatus) {
        synchronized(lock) {
            if (!active || (!launchRequested && !restoring)) return

            when {
                level == ConnectionStatus.LEVEL_CONNECTED -> {
                    state = "connected"
                    message = "OpenVPN connected"
                }
                level == ConnectionStatus.LEVEL_AUTH_FAILED -> {
                    state = "failed"
                    message = "OpenVPN authentication failed"
                    active = false
                }
                openVpnState == "EXITING" || openVpnState == "DISCONNECTED" -> {
                    state = "failed"
                    message = "OpenVPN disconnected unexpectedly"
                    active = false
                }
                level == ConnectionStatus.LEVEL_CONNECTING_NO_SERVER_REPLY_YET ||
                    level == ConnectionStatus.LEVEL_CONNECTING_SERVER_REPLIED ||
                    level == ConnectionStatus.LEVEL_START -> {
                    state = "connecting"
                    message = "Connecting with OpenVPN"
                }
            }
            persistLocked()
        }
    }

    fun onByteCount(rawRx: Long, rawTx: Long) {
        synchronized(lock) {
            if (!active) return
            rxBytes += if (rawRx >= lastRawRx) rawRx - lastRawRx else rawRx
            txBytes += if (rawTx >= lastRawTx) rawTx - lastRawTx else rawTx
            lastRawRx = rawRx
            lastRawTx = rawTx
            persistLocked()
        }
    }

    fun onBridgeDisconnected() {
        synchronized(lock) {
            if (!active) return
            state = "failed"
            message = "OpenVPN status service disconnected"
            active = false
            persistLocked()
        }
    }

    private fun isRunning(): Boolean = synchronized(lock) {
        active || serviceStarted
    }

    private fun isCancelled(requestId: Long): Boolean {
        return cancelRequested.get() || requestId != startGeneration.get()
    }

    private fun setState(
        nextState: String,
        nextMessage: String,
        selected: Boolean,
        active: Boolean,
    ) {
        synchronized(lock) {
            state = nextState
            message = nextMessage
            this.selected = selected
            this.active = active
            persistLocked()
        }
    }

    private fun persistLocked() {
        appContext.get()?.getSharedPreferences(PREFS, Context.MODE_PRIVATE)?.edit()
            ?.putBoolean("selected", selected)
            ?.putBoolean("active", active)
            ?.putString("state", state)
            ?.putString("message", message)
            ?.putLong("rxBytes", rxBytes)
            ?.putLong("txBytes", txBytes)
            ?.putLong("rawRxBytes", lastRawRx)
            ?.putLong("rawTxBytes", lastRawTx)
            ?.apply()
    }

    private fun stopOpenVpnService(context: Context) {
        val intent = Intent(context, OpenVPNService::class.java).apply {
            action = OpenVPNService.START_SERVICE
        }
        val latch = CountDownLatch(1)
        val failure = AtomicReference<Exception?>()
        val connection = object : ServiceConnection {
            override fun onServiceConnected(name: ComponentName?, binder: IBinder?) {
                try {
                    val service = IOpenVPNServiceInternal.Stub.asInterface(binder)
                        ?: throw IllegalStateException("OpenVPN service returned no binder")
                    service.stopVPN(false)
                } catch (error: Exception) {
                    failure.set(error)
                } finally {
                    latch.countDown()
                }
            }

            override fun onServiceDisconnected(name: ComponentName?) {
                latch.countDown()
            }
        }

        var bound = false
        try {
            bound = context.bindService(intent, connection, Context.BIND_AUTO_CREATE)
            if (!bound || !latch.await(SERVICE_STOP_TIMEOUT_MS, TimeUnit.MILLISECONDS)) {
                throw IllegalStateException("Timed out stopping OpenVPN service")
            }
            failure.get()?.let { throw IllegalStateException("OpenVPN service stop failed") }
        } finally {
            if (bound) context.unbindService(connection)
            keepVPNAlive.unscheduleKeepVPNAliveJobService(context)
            context.stopService(Intent(context, OpenVPNService::class.java))
            serviceStarted = false
        }
    }
}

package com.andgroupco.andvpn_mobile

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

internal object V2RayProtocolEngine {
    private const val START_TIMEOUT_MS = 30_000L
    private const val STOP_TIMEOUT_MS = 15_000L

    private val lock = Any()

    @Volatile
    private var selected = false

    @Volatile
    private var currentState = "disconnected"

    @Volatile
    private var currentMessage = "V2Ray idle"

    private var startLatch: CountDownLatch? = null
    private var stopLatch: CountDownLatch? = null
    private var registeredContext: Context? = null
    private var rxBytes = 0L
    private var txBytes = 0L
    private var rxRateBps = 0L
    private var txRateBps = 0L
    private var statsAvailable = false

    private val stateReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (intent.action == V2RayTunnelService.ACTION_TRAFFIC_STATS) {
                synchronized(lock) {
                    rxBytes = intent.getLongExtra(V2RayTunnelService.EXTRA_RX_BYTES, 0L)
                    txBytes = intent.getLongExtra(V2RayTunnelService.EXTRA_TX_BYTES, 0L)
                    rxRateBps = intent.getLongExtra(V2RayTunnelService.EXTRA_RX_RATE_BPS, 0L)
                    txRateBps = intent.getLongExtra(V2RayTunnelService.EXTRA_TX_RATE_BPS, 0L)
                    statsAvailable = intent.getBooleanExtra(
                        V2RayTunnelService.EXTRA_STATS_AVAILABLE,
                        false,
                    )
                }
                return
            }
            if (intent.action != V2RayTunnelService.ACTION_STATE_CHANGED) return
            val state = intent.getStringExtra(V2RayTunnelService.EXTRA_STATE) ?: return
            synchronized(lock) {
                currentState = state
                currentMessage = intent.getStringExtra(V2RayTunnelService.EXTRA_MESSAGE)
                    ?: defaultMessage(state)
                if (state in setOf("connected", "failed", "disconnected")) {
                    startLatch?.countDown()
                }
                if (state == "disconnected" || state == "failed") {
                    stopLatch?.countDown()
                }
            }
        }
    }

    fun attach(context: Context) {
        synchronized(lock) {
            if (registeredContext != null) return
            val appContext = context.applicationContext
            val filter = IntentFilter().apply {
                addAction(V2RayTunnelService.ACTION_STATE_CHANGED)
                addAction(V2RayTunnelService.ACTION_TRAFFIC_STATS)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                appContext.registerReceiver(
                    stateReceiver,
                    filter,
                    Context.RECEIVER_NOT_EXPORTED,
                )
            } else {
                @Suppress("DEPRECATION")
                appContext.registerReceiver(stateReceiver, filter)
            }
            registeredContext = appContext
        }
    }

    fun start(context: Context, config: String, extras: Map<String, Any?>): Boolean {
        attach(context)
        val routingRules = routingRulesJson(extras["routingRules"])
        val latch = CountDownLatch(1)
        synchronized(lock) {
            selected = true
            currentState = "connecting"
            currentMessage = "Starting V2Ray tunnel"
            rxBytes = 0L
            txBytes = 0L
            rxRateBps = 0L
            txRateBps = 0L
            statsAvailable = false
            startLatch = latch
        }

        val intent = Intent(context, V2RayTunnelService::class.java).apply {
            action = V2RayTunnelService.ACTION_START
            putExtra("config", config)
            putExtra("dnsServer", extras["dnsServer"] as? String ?: "1.1.1.1")
            putExtra("domainStrategy", extras["domainStrategy"] as? String ?: "AsIs")
            putExtra("manageRules", extras["manageRules"] as? Boolean ?: false)
            putExtra("enforceRoutes", extras["enforceRoutes"] as? Boolean ?: false)
            putExtra("routingRulesJson", routingRules)
        }

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        } catch (error: Exception) {
            synchronized(lock) {
                currentState = "failed"
                currentMessage = "Android could not start the V2Ray service."
                startLatch = null
            }
            VpnDiagnostics.failure("V2RAY", "service_start_failed", error)
            return false
        }

        val completed = try {
            latch.await(START_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        } catch (error: InterruptedException) {
            Thread.currentThread().interrupt()
            false
        } finally {
            synchronized(lock) {
                if (startLatch === latch) startLatch = null
            }
        }

        if (!completed) {
            synchronized(lock) {
                currentState = "failed"
                currentMessage = "Timed out waiting for the V2Ray core to start."
            }
            context.stopService(Intent(context, V2RayTunnelService::class.java))
            VpnDiagnostics.event("V2RAY", "service_start_timeout")
            return false
        }
        return currentState == "connected"
    }

    fun stopIfRunning(context: Context) {
        attach(context)
        val shouldStop = synchronized(lock) {
            currentState in setOf("connecting", "connected", "stopping")
        }
        if (!shouldStop) return

        val latch = CountDownLatch(1)
        synchronized(lock) {
            stopLatch = latch
        }
        try {
            context.startService(
                Intent(context, V2RayTunnelService::class.java)
                    .setAction(V2RayTunnelService.ACTION_STOP),
            )
            val stopped = try {
                latch.await(STOP_TIMEOUT_MS, TimeUnit.MILLISECONDS)
            } catch (error: InterruptedException) {
                Thread.currentThread().interrupt()
                false
            }
            if (!stopped) {
                throw IllegalStateException("Timed out stopping the V2Ray tunnel.")
            }
        } finally {
            synchronized(lock) {
                if (stopLatch === latch) stopLatch = null
            }
        }
    }

    fun markOtherProtocolSelected() {
        selected = false
    }

    fun shouldHandle(): Boolean = selected

    fun status(): Map<String, Any> = mapOf(
        "state" to currentState,
        "message" to currentMessage,
        "mode" to "engine",
    )

    fun trafficStats(): Map<String, Any> = synchronized(lock) {
        mapOf(
            "rxBytes" to rxBytes,
            "txBytes" to txBytes,
            "rxRateBps" to rxRateBps,
            "txRateBps" to txRateBps,
            "available" to statsAvailable,
        )
    }

    private fun routingRulesJson(rawRules: Any?): String {
        val rules = rawRules as? List<*> ?: return "[]"
        val result = JSONArray()
        for (rawRule in rules) {
            val source = rawRule as? Map<*, *>
                ?: throw IllegalArgumentException("Invalid V2Ray routing rule.")
            val rule = JSONObject()
            for ((key, value) in source) {
                if (key is String) rule.put(key, value)
            }
            result.put(rule)
        }
        return result.toString()
    }

    private fun defaultMessage(state: String): String = when (state) {
        "connecting" -> "Starting V2Ray tunnel"
        "connected" -> "V2Ray core is ready"
        "stopping" -> "Stopping V2Ray tunnel"
        "disconnected" -> "V2Ray disconnected"
        "failed" -> "V2Ray connection failed"
        else -> "V2Ray state: $state"
    }
}

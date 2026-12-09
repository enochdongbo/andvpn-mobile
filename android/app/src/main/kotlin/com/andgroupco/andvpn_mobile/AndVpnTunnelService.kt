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
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicReference

/**
 * Android VpnService with a **real TUN establish** path.
 *
 * ## Real (this milestone)
 * - VPN permission already granted (`VpnService.prepare` null)
 * - Foreground service + notification
 * - `Builder.establish()` opens a TUN fd (OS VPN key icon)
 *
 * ## Still stub / not production
 * - No Xray / OpenVPN process
 * - No packet read/write loop on the TUN fd
 * - **No default route** (`0.0.0.0/0`) — avoids black-holing device traffic until
 *   an engine can forward packets (see docs/ENGINE_DROP.md)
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

        @Volatile
        var currentState: String = "disconnected"
            private set

        @Volatile
        var currentMessage: String = "Tunnel idle"
            private set

        private val readyLatch = AtomicReference<CountDownLatch?>(null)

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
            val ok = latch.await(4, TimeUnit.SECONDS)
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

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                tearDown("Stopped by client")
                stopSelf()
                return START_NOT_STICKY
            }
            ACTION_START, null -> {
                val protocol = intent?.getStringExtra("protocol") ?: "V2RAY"
                // Config / endpoint accepted for channel contract; engine not started yet.
                ensureChannel()
                startForeground(NOTIFICATION_ID, buildNotification(protocol))
                if (!establishTun(protocol)) {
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

    /**
     * Opens TUN via [Builder.establish]. Does **not** add a default route or start
     * an engine — interface-up / permission path only.
     */
    private fun establishTun(protocol: String): Boolean {
        closeTunQuietly()
        return try {
            val builder = Builder()
                .setSession("AndVPN ($protocol)")
                .setMtu(TUN_MTU)
                .addAddress(TUN_ADDRESS, TUN_PREFIX)
                .addDnsServer(TUN_DNS)
            // No addRoute("0.0.0.0", 0): engine stub must not capture all traffic.
            val fd = builder.establish()
            if (fd == null) {
                currentState = "failed"
                currentMessage =
                    "Builder.establish() returned null (permission revoked or unsupported)"
                signalReady()
                return false
            }
            tunFd = fd
            currentState = "connected"
            currentMessage =
                "TUN up (passthrough stub). No engine / no default route — not production VPN."
            startForeground(NOTIFICATION_ID, buildNotification(protocol, up = true))
            signalReady()
            true
        } catch (e: Exception) {
            currentState = "failed"
            currentMessage = e.message ?: "TUN establish failed"
            signalReady()
            false
        }
    }

    private fun tearDown(message: String) {
        closeTunQuietly()
        currentState = "disconnected"
        currentMessage = message
        stopForegroundCompat()
        signalReady()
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

    private fun buildNotification(protocol: String, up: Boolean = false): Notification {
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
        val text = if (up) {
            "TUN up ($protocol) — engine stub"
        } else {
            "Starting tunnel ($protocol)…"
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

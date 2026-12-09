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

/**
 * VpnService skeleton — prepares the OS VPN surface but does **not** claim a
 * production packet tunnel. Engine binaries are dropped later (see docs/ENGINE_DROP.md).
 *
 * Current behavior: foreground notification + status flags for the MethodChannel.
 * No TUN establish / no Xray or OpenVPN process yet (avoids black-holing traffic).
 */
class AndVpnTunnelService : VpnService() {
    companion object {
        const val ACTION_START = "com.andgroupco.andvpn_mobile.vpn.START"
        const val ACTION_STOP = "com.andgroupco.andvpn_mobile.vpn.STOP"
        private const val CHANNEL_ID = "andvpn_tunnel"
        private const val NOTIFICATION_ID = 0xA7D2

        @Volatile
        var currentState: String = "disconnected"
            private set

        @Volatile
        var currentMessage: String = "Tunnel idle"
            private set

        fun start(
            context: Context,
            protocol: String,
            endpoint: String,
            port: Int,
            config: String,
        ) {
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
        }

        fun stop(context: Context) {
            val intent = Intent(context, AndVpnTunnelService::class.java).apply {
                action = ACTION_STOP
            }
            context.startService(intent)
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
                ensureChannel()
                startForeground(NOTIFICATION_ID, buildNotification(protocol))
                currentState = "stub"
                currentMessage =
                    "VpnService running (stub). Engine not wired — no packet tunnel yet."
            }
        }
        return START_STICKY
    }

    override fun onDestroy() {
        tearDown("Service destroyed")
        super.onDestroy()
    }

    private fun tearDown(message: String) {
        try {
            tunFd?.close()
        } catch (_: Exception) {
        }
        tunFd = null
        currentState = "disconnected"
        currentMessage = message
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
            description = "Shows while the VPN service skeleton is active"
        }
        mgr.createNotificationChannel(channel)
    }

    private fun buildNotification(protocol: String): Notification {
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
        return builder
            .setContentTitle("AndVPN")
            .setContentText("Tunnel stub ($protocol) — engine not wired")
            .setSmallIcon(android.R.drawable.ic_lock_lock)
            .setContentIntent(pi)
            .setOngoing(true)
            .build()
    }
}

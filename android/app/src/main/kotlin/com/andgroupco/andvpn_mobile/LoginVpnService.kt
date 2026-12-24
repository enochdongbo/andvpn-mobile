package com.andgroupco.andvpn_mobile

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.VpnService
import android.os.Build
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import kotlin.concurrent.thread

/** Holds the tunnel for the types that sign in with a name and password. */
class LoginVpnService : VpnService() {
    @Volatile private var session: LoginVpnSession? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val request = LoginVpnEngine.takeRequest()
        if (request == null) {
            stopSelf()
            return START_NOT_STICKY
        }
        startForeground(NOTIFICATION_ID, notification("Connecting…"))
        thread(name = "AndVPN-LoginVpn") {
            val running = try {
                request.create(this)
            } catch (e: IllegalArgumentException) {
                finish(request, e.message)
                return@thread
            }
            session = running
            LoginVpnEngine.attach(request, running)
            val reason = try {
                running.run {
                    getSystemService(NotificationManager::class.java)
                        .notify(NOTIFICATION_ID, notification("Connected"))
                    LoginVpnEngine.onConnected(request)
                }
            } catch (e: Exception) {
                VpnDiagnostics.failure(request.protocol, "session_failed", e)
                "The connection stopped (${e.javaClass.simpleName})."
            }
            finish(request, reason)
        }
        return START_NOT_STICKY
    }

    private fun finish(request: LoginVpnEngine.Request, reason: String?) {
        session = null
        @Suppress("DEPRECATION")
        stopForeground(true)
        stopSelf()
        LoginVpnEngine.onEnded(request, reason)
    }

    override fun onRevoke() {
        session?.cancel()
    }

    override fun onDestroy() {
        session?.cancel()
        super.onDestroy()
    }

    private fun notification(text: String): Notification {
        val open = PendingIntent.getActivity(
            this,
            0,
            packageManager.getLaunchIntentForPackage(packageName),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel(
                    CHANNEL_ID,
                    getString(R.string.tunnel_channel_name),
                    NotificationManager.IMPORTANCE_LOW,
                ),
            )
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return builder
            .setContentTitle(getString(R.string.tunnel_notification_title))
            .setContentText(text)
            .setSmallIcon(android.R.drawable.ic_lock_lock)
            .setContentIntent(open)
            .setOngoing(true)
            .build()
    }

    private companion object {
        const val CHANNEL_ID = "andvpn_tunnel"
        const val NOTIFICATION_ID = 0xA7D3
    }
}

/** Starts, stops and reports on [LoginVpnService] for the app. */
object LoginVpnEngine {
    private const val CONNECT_WAIT_MS = 18_000L
    private const val STOP_WAIT_MS = 8_000L

    internal class Request(val protocol: String, private val config: String) {
        val answered = CountDownLatch(1)
        val ended = CountDownLatch(1)

        @Volatile var session: LoginVpnSession? = null

        internal fun create(service: VpnService): LoginVpnSession = when (protocol) {
            "OPENCONNECT" -> OpenConnectSession(service, parseOpenConnectProfile(config))
            else -> SoftEtherSession(service, parseSoftEtherProfile(config))
        }
    }

    private val lock = Any()
    private var pending: Request? = null
    private var current: Request? = null

    @Volatile private var selected = false
    @Volatile private var state = "disconnected"
    @Volatile private var message = "Disconnected"

    fun handles(protocol: String): Boolean =
        protocol.uppercase() in setOf("OPENCONNECT", "SOFTETHER")

    fun shouldHandle(): Boolean = selected

    fun status(): Map<String, Any> =
        mapOf("state" to state, "message" to message, "mode" to "engine")

    fun trafficStats(): Map<String, Any> {
        val session = synchronized(lock) { current }?.session
            ?: return mapOf("available" to false)
        (session as? OpenConnectSession)?.refreshStats()
        return mapOf(
            "rxBytes" to session.receivedBytes,
            "txBytes" to session.sentBytes,
            "available" to (state == "connected"),
        )
    }

    /** Returns true once the server accepted the login and the tunnel is open. */
    fun start(
        context: Context,
        protocol: String,
        config: String,
        waitMs: Long = CONNECT_WAIT_MS,
    ): Boolean {
        stopIfRunning(context)
        val request = Request(protocol.uppercase(), config)
        synchronized(lock) {
            pending = request
            current = request
        }
        selected = true
        state = "connecting"
        message = "Connecting"
        val intent = Intent(context, LoginVpnService::class.java)
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        } catch (e: Exception) {
            state = "failed"
            message = "Android could not start the VPN service."
            return false
        }
        val deadline = System.currentTimeMillis() + waitMs
        while (System.currentTimeMillis() < deadline && !AndVpnTunnelService.cancelRequested) {
            if (request.answered.await(250L, TimeUnit.MILLISECONDS)) return state == "connected"
        }
        stopIfRunning(context)
        selected = true
        state = "failed"
        message = "Timed out waiting for the server."
        return false
    }

    fun stopIfRunning(context: Context) {
        val request = synchronized(lock) { current } ?: run {
            selected = false
            return
        }
        request.session?.cancel()
        if (request.session == null) {
            context.stopService(Intent(context, LoginVpnService::class.java))
        }
        request.ended.await(STOP_WAIT_MS, TimeUnit.MILLISECONDS)
        synchronized(lock) {
            pending = null
            if (current === request) current = null
        }
        state = "disconnected"
        message = "Disconnected"
        selected = false
    }

    internal fun takeRequest(): Request? = synchronized(lock) { pending.also { pending = null } }

    internal fun attach(request: Request, session: LoginVpnSession) {
        request.session = session
        // Stopped before the session existed.
        if (synchronized(lock) { current !== request }) session.cancel()
    }

    internal fun onConnected(request: Request) {
        if (synchronized(lock) { current !== request }) return
        state = "connected"
        message = "Connected"
        request.answered.countDown()
    }

    internal fun onEnded(request: Request, reason: String?) {
        synchronized(lock) {
            if (current === request) {
                current = null
                state = if (reason == null) "disconnected" else "failed"
                message = reason ?: "Disconnected"
            }
        }
        request.answered.countDown()
        request.ended.countDown()
    }
}

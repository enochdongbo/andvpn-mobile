package com.andgroupco.andvpn_mobile

import android.net.VpnService
import android.net.http.X509TrustManagerExtensions
import java.security.KeyStore
import java.security.cert.CertificateFactory
import java.security.cert.X509Certificate
import java.util.concurrent.CountDownLatch
import javax.net.ssl.TrustManagerFactory
import javax.net.ssl.X509TrustManager
import kittoku.mvc.SharedBridge
import kittoku.mvc.control.Controller
import kotlinx.coroutines.CoroutineExceptionHandler
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import org.infradead.libopenconnect.LibOpenConnect

/** One connection. [run] blocks until it ends and returns why, or null if asked to stop. */
internal interface LoginVpnSession {
    val receivedBytes: Long
    val sentBytes: Long

    fun run(onConnected: () -> Unit): String?

    fun cancel()
}

internal class SoftEtherSession(
    private val service: VpnService,
    private val profile: LoginVpnProfile,
) : LoginVpnSession {
    private val scope = CoroutineScope(Dispatchers.IO + SupervisorJob())
    private val ended = CountDownLatch(1)

    @Volatile private var failure: String? = null

    private lateinit var controller: Controller
    private val bridge = SharedBridge(
        scope,
        CoroutineExceptionHandler { _, error -> controller.kill(error) },
    )

    init {
        controller = Controller(bridge)
    }

    override val receivedBytes: Long get() = bridge.receivedBytes.get()
    override val sentBytes: Long get() = bridge.sentBytes.get()

    override fun run(onConnected: () -> Unit): String? {
        bridge.service = service
        bridge.onConnected = onConnected
        bridge.onClosed = { message ->
            failure = message
            ended.countDown()
        }
        bridge.prepareParameters(
            hostname = profile.server,
            port = profile.port,
            hub = profile.hub,
            username = profile.username,
            password = profile.password,
        )
        controller.run()
        ended.await()
        scope.cancel()
        return failure
    }

    override fun cancel() = controller.kill(null)
}

internal class OpenConnectSession(
    private val service: VpnService,
    private val profile: LoginVpnProfile,
) : LoginVpnSession {
    @Volatile private var library: Library? = null
    @Volatile private var cancelled = false
    @Volatile private var failure: String? = null

    @Volatile override var receivedBytes = 0L
        private set

    @Volatile override var sentBytes = 0L
        private set

    override fun run(onConnected: () -> Unit): String? {
        try {
            System.loadLibrary("openconnect")
        } catch (_: UnsatisfiedLinkError) {
            return "OpenConnect engine is not installed."
        }
        val vpn = Library(onConnected)
        library = vpn
        return try {
            vpn.setSystemTrust(true)
            vpn.setReportedOS("android")
            val ready = !cancelled &&
                vpn.setProtocol("anyconnect") == 0 &&
                vpn.parseURL("https://${profile.server}:${profile.port}") == 0 &&
                vpn.obtainCookie() == 0 &&
                vpn.makeCSTPConnection() == 0
            if (ready) {
                // UDP is faster but optional; the TLS connection works without it.
                vpn.setupDTLS(60)
                vpn.mainloop(RECONNECT_SECONDS, LibOpenConnect.RECONNECT_INTERVAL_MIN)
            }
            when {
                cancelled -> null
                failure != null -> failure
                ready -> "The OpenConnect server closed the connection."
                else -> "The OpenConnect server could not be reached."
            }
        } finally {
            library = null
            vpn.destroy()
            vpn.closeTunnel()
        }
    }

    override fun cancel() {
        cancelled = true
        library?.cancel()
    }

    /** Asks for fresh byte counts; they arrive in [Library.onStatsUpdate]. */
    fun refreshStats() {
        library?.takeIf { it.connected }?.requestStats()
    }

    private inner class Library(
        private val onConnected: () -> Unit,
    ) : LibOpenConnect("AndVPN") {
        @Volatile var connected = false
            private set
        private var passwordSent = false
        private var tunnel: android.os.ParcelFileDescriptor? = null

        override fun onProcessAuthForm(form: AuthForm): Int {
            if (cancelled) return OC_FORM_RESULT_CANCELLED
            for (field in form.opts) {
                if (field.flags and OC_FORM_OPT_IGNORE.toLong() != 0L) continue
                when (field.type) {
                    OC_FORM_OPT_TEXT -> field.value = profile.username
                    OC_FORM_OPT_PASSWORD -> {
                        // Asked again means the login was refused.
                        if (passwordSent) {
                            failure = "OpenConnect authentication failed."
                            return OC_FORM_RESULT_ERR
                        }
                        passwordSent = true
                        field.value = profile.password
                    }
                }
            }
            return OC_FORM_RESULT_OK
        }

        /** Called whenever the library cannot vouch for the server by itself. */
        override fun onValidatePeerCert(reason: String?): Int = try {
            val factory = CertificateFactory.getInstance("X.509")
            val chain = peerCertChain
                .map { factory.generateCertificate(it.inputStream()) as X509Certificate }
                .toTypedArray()
            val own = chain.first()
            val trust = TrustManagerFactory.getInstance(TrustManagerFactory.getDefaultAlgorithm())
            trust.init(null as KeyStore?)
            X509TrustManagerExtensions(trust.trustManagers.filterIsInstance<X509TrustManager>().first())
                .checkServerTrusted(chain, own.publicKey.algorithm, profile.server)
            // The check above covers who signed it, not whose certificate it is.
            val names = own.subjectAlternativeNames.orEmpty()
                .filter { it[0] == SAN_DNS || it[0] == SAN_IP }
                .map { it[1].toString() }
            check(hostMatches(profile.server, names))
            0
        } catch (_: Exception) {
            failure = "The OpenConnect server's certificate was not accepted."
            -1
        }

        override fun onProtectSocket(fd: Int) {
            service.protect(fd)
        }

        override fun onSetupTun() {
            if (connected || cancelled) return
            try {
                val info = ipInfo
                val builder = service.Builder().setSession("AndVPN OpenConnect")
                if (info.addr != null) {
                    builder.addAddress(info.addr, 32).addRoute("0.0.0.0", 0)
                }
                if (info.netmask6 != null) {
                    val (address, prefix) = info.netmask6.split('/')
                    builder.addAddress(address, prefix.toInt()).addRoute("::", 0)
                }
                if (info.MTU in 1280..1500) builder.setMtu(info.MTU)
                info.DNS.ifEmpty { listOf("1.1.1.1") }.forEach { builder.addDnsServer(it) }
                val descriptor = checkNotNull(builder.establish())
                // The library uses this descriptor but leaves closing it to us.
                tunnel = descriptor
                check(setupTunFD(descriptor.fd) == 0)
                connected = true
                onConnected()
            } catch (_: Exception) {
                failure = "Android could not open the OpenConnect tunnel."
                cancel()
            }
        }

        override fun onStatsUpdate(stats: VPNStats) {
            receivedBytes = stats.rxBytes
            sentBytes = stats.txBytes
        }

        // Server messages can hold login details, so they are not logged.
        override fun onProgress(level: Int, message: String?) = Unit

        fun closeTunnel() {
            tunnel?.close()
            tunnel = null
        }
    }

    private companion object {
        const val RECONNECT_SECONDS = 60
        const val SAN_DNS = 2
        const val SAN_IP = 7
    }
}

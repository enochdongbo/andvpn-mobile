package com.andgroupco.andvpn_mobile

import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import kittoku.mvc.SharedBridge
import kittoku.mvc.control.Controller
import kotlinx.coroutines.CoroutineExceptionHandler
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.ConscryptMode

/**
 * Signs in to a real SoftEther server. Runs only where one is prepared: see
 * scripts/prepare-softether-android-test.sh. There is no Android tunnel in a
 * unit test, so it ends once the server has given an address and its gateway
 * has answered; moving traffic needs a phone.
 */
@RunWith(RobolectricTestRunner::class)
@Config(manifest = Config.NONE, sdk = [35])
@ConscryptMode(ConscryptMode.Mode.OFF)
class SoftEtherServerTest {
    private val folder: String? = System.getenv("SOFTETHER_TEST_DIR")

    @Before
    fun trustTheTestServer() {
        assumeTrue("no test server", folder != null)
        System.setProperty("javax.net.ssl.trustStore", "$folder/trust.p12")
        System.setProperty("javax.net.ssl.trustStorePassword", "testing")
    }

    private fun connect(server: String, password: String): Pair<SharedBridge, String?> {
        lateinit var controller: Controller
        val bridge = SharedBridge(
            CoroutineScope(Dispatchers.IO + SupervisorJob()),
            CoroutineExceptionHandler { _, error -> controller.kill(error) },
        )
        val finished = CountDownLatch(1)
        var reason: String? = null
        bridge.service = Robolectric.buildService(LoginVpnService::class.java).get()
        bridge.onConnected = { finished.countDown() }
        bridge.onClosed = {
            reason = it
            finished.countDown()
        }
        bridge.prepareParameters(server, 5555, "DEFAULT", "device-1", password)
        controller = Controller(bridge)
        controller.run()
        assertTrue("no result in time", finished.await(60, TimeUnit.SECONDS))
        controller.kill(null)
        return bridge to reason
    }

    @Test
    fun signsInAndGetsAnAddress() {
        val (bridge, reason) = connect("localhost", "right")
        val address = bridge.assignedIpAddress.joinToString(".") { "${it.toInt() and 0xff}" }
        assertTrue("address $address, ended with: $reason", address.startsWith("192.168.30."))
        assertTrue("the gateway did not answer", bridge.defaultGatewayMacAddress.any { it != 0.toByte() })
    }

    @Test
    fun refusesAWrongPassword() {
        val (_, reason) = connect("localhost", "wrong")
        assertTrue("$reason", reason.orEmpty().contains("authentication failed"))
    }

    @Test
    fun refusesACertificateForAnotherServer() {
        // The certificate is trusted, but it is for "localhost".
        val (_, reason) = connect("127.0.0.1", "right")
        assertTrue("$reason", reason.orEmpty().contains("certificate was not accepted"))
    }
}

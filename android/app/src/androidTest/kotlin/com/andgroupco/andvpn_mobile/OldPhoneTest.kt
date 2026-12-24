package com.andgroupco.andvpn_mobile

import android.util.Log
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import java.net.ConnectException
import java.net.HttpURLConnection
import java.net.SocketTimeoutException
import java.net.URL
import java.net.UnknownHostException
import org.amnezia.awg.backend.GoBackend
import org.infradead.libopenconnect.LibOpenConnect
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeNoException
import org.junit.Test
import org.junit.runner.RunWith

/** Runs on an emulator with the oldest Android we support; see android.yml. */
@RunWith(AndroidJUnit4::class)
class OldPhoneTest {
    private val context = InstrumentationRegistry.getInstrumentation().targetContext

    @Test
    fun wireGuardEngineLoads() {
        val version = GoBackend(context).version
        assertTrue("version: $version", version.isNotBlank())
    }

    @Test
    fun openConnectEngineLoads() {
        System.loadLibrary("openconnect")
        assertTrue(LibOpenConnect.getVersion().startsWith("v9"))
    }

    @Test
    fun trustsOurWebsite() {
        // A certificate this phone does not trust fails the test. A site that
        // cannot be reached from the test machine says nothing about that, so
        // after three tries the test is skipped and says why.
        var unreachable: Exception? = null
        repeat(3) {
            try {
                val connection =
                    URL("https://vpn.andgroupco.com/").openConnection() as HttpURLConnection
                connection.connectTimeout = 20_000
                connection.readTimeout = 20_000
                assertTrue("status ${connection.responseCode}", connection.responseCode in 200..399)
                return
            } catch (error: SocketTimeoutException) {
                unreachable = error
            } catch (error: ConnectException) {
                unreachable = error
            } catch (error: UnknownHostException) {
                unreachable = error
            }
        }
        Log.w("OldPhoneTest", "vpn.andgroupco.com could not be reached", unreachable)
        assumeNoException("vpn.andgroupco.com could not be reached", unreachable)
    }

    @Test
    fun saysWhichTypesThisPhoneCannotUse() {
        val missing = unsupportedTypes(context)
        val old = android.os.Build.VERSION.SDK_INT < android.os.Build.VERSION_CODES.R
        assertTrue("$missing", !old || "IPSEC" in missing)
    }
}

package com.andgroupco.andvpn_mobile

import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import java.net.HttpURLConnection
import java.net.URL
import org.amnezia.awg.backend.GoBackend
import org.infradead.libopenconnect.LibOpenConnect
import org.junit.Assert.assertTrue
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
        val connection = URL("https://vpn.andgroupco.com/").openConnection() as HttpURLConnection
        connection.connectTimeout = 20_000
        connection.readTimeout = 20_000
        assertTrue("status ${connection.responseCode}", connection.responseCode in 200..399)
    }

    @Test
    fun saysWhichTypesThisPhoneCannotUse() {
        val missing = unsupportedTypes(context)
        val old = android.os.Build.VERSION.SDK_INT < android.os.Build.VERSION_CODES.R
        assertTrue("$missing", !old || "IPSEC" in missing)
    }
}

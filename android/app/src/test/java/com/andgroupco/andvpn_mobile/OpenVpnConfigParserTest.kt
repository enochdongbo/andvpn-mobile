package com.andgroupco.andvpn_mobile

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.robolectric.annotation.Config
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

@RunWith(RobolectricTestRunner::class)
@Config(manifest = Config.NONE, sdk = [35])
class OpenVpnConfigParserTest {
    @Test
    fun parsesClientProfileAndAppliesDisplayName() {
        val profile = OpenVpnConfigParser.parse(
            """
                client
                dev tun
                proto udp
                remote vpn.example.test 1194
                nobind
            """.trimIndent(),
            "Phone profile",
        )

        assertEquals("Phone profile", profile.mName)
        assertTrue(profile.mUsePull)
        assertEquals(1, profile.mConnections.size)
        assertEquals("vpn.example.test", profile.mConnections[0].mServerName)
    }

    @Test
    fun rejectsMalformedInlineCertificateWithoutExposingProfileContents() {
        try {
            OpenVpnConfigParser.parse(
                """
                    client
                    remote vpn.example.test 1194
                    <ca>
                    private profile data
                """.trimIndent(),
                "Phone profile",
            )
            throw AssertionError("Expected malformed inline certificate to be rejected")
        } catch (error: OpenVpnConfigException) {
            assertEquals("Invalid OpenVPN configuration", error.message)
        }
    }
}

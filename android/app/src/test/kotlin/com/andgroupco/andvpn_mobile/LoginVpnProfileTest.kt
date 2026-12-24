package com.andgroupco.andvpn_mobile

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

class LoginVpnProfileTest {
    private val openConnect = """
        # Server Configuration
        server = vpn.example
        port = 8443
        protocol = anyconnect
        # user = not-this-one
        user = device-1
        password = not=a real password
        setenv DNS 1.1.1.1
    """.trimIndent()

    private val softEther = """
        declare root
        {
          string AccountName My phone
          declare ClientOption
          {
            string Hostname vpn.example
            uint Port 5555
            string HubName DEFAULT
          }
          declare ClientAuth
          {
            uint AuthType 1
            string Username device-1
            string PlainPassword not-a-real-password
          }
        }
        # Password: not-this-one
    """.trimIndent()

    @Test
    fun readsAnOpenConnectProfile() {
        assertEquals(
            LoginVpnProfile("vpn.example", 8443, "device-1", "not=a real password"),
            parseOpenConnectProfile(openConnect),
        )
    }

    @Test
    fun readsASoftEtherProfile() {
        val expected =
            LoginVpnProfile("vpn.example", 5555, "device-1", "not-a-real-password", "DEFAULT")
        assertEquals(expected, parseSoftEtherProfile(softEther))
        assertEquals(expected, parseSoftEtherProfile(softEther.replace("\n", "\\n")))
    }

    @Test
    fun refusesProfilesWithoutALogin() {
        assertThrows(IllegalArgumentException::class.java) {
            parseOpenConnectProfile("server = vpn.example\nport = 443\nuser = device-1")
        }
        assertThrows(IllegalArgumentException::class.java) {
            parseSoftEtherProfile(softEther.replace("PlainPassword", "HashedPassword"))
        }
    }

    @Test
    fun aCertificateMustBelongToTheServer() {
        assertTrue(hostMatches("vpn.example.com", listOf("other.example", "VPN.example.com")))
        assertTrue(hostMatches("vpn.example.com", listOf("*.example.com")))
        assertTrue(hostMatches("192.0.2.1", listOf("192.0.2.1")))
        assertFalse(hostMatches("vpn.example.com", emptyList()))
        assertFalse(hostMatches("vpn.example.com", listOf("example.com", "*.com")))
        assertFalse(hostMatches("a.vpn.example.com", listOf("*.example.com")))
        assertFalse(hostMatches("vpn.example.com.evil.test", listOf("vpn.example.com")))
    }
}

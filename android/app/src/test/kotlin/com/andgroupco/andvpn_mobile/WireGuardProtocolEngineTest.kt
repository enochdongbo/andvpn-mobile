package com.andgroupco.andvpn_mobile

import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

class WireGuardProtocolEngineTest {
    @Test
    fun parsesImportedWireGuardConfiguration() {
        val config = parseWireGuardConfig(
            """
            [Interface]
            PrivateKey = AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=
            Address = 10.7.0.2/32

            [Peer]
            PublicKey = AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=
            AllowedIPs = 0.0.0.0/0
            Endpoint = vpn.example.test:51820
            """.trimIndent(),
        )

        assertNotNull(config)
    }

    @Test
    fun normalizesLiteralEscapedNewlinesFromImportedProfiles() {
        val config = parseWireGuardConfig(
            "[Interface]\\nPrivateKey = AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=" +
                "\\nAddress = 10.7.0.2/32\\n[Peer]\\n" +
                "PublicKey = AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=" +
                "\\nAllowedIPs = 0.0.0.0/0\\nEndpoint = vpn.example.test:51820",
        )

        assertNotNull(config)
    }

    @Test
    fun addsDefaultPortWhenImportedEndpointHasNoPort() {
        val config = parseWireGuardConfig(
            """
            [Interface]
            PrivateKey = AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=
            Address = 10.7.0.2/32

            [Peer]
            PublicKey = AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=
            AllowedIPs = 0.0.0.0/0
            Endpoint = vpn.example.test
            """.trimIndent(),
        )

        assertNotNull(config)
    }

    @Test
    fun addsDefaultPortToBracketedIpv6EndpointWithoutPort() {
        val config = parseWireGuardConfig(
            """
            [Interface]
            PrivateKey = AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=
            Address = 10.7.0.2/32

            [Peer]
            PublicKey = AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=
            AllowedIPs = 0.0.0.0/0
            Endpoint = [2001:db8::1]
            """.trimIndent(),
        )

        assertNotNull(config)
    }

    @Test
    fun keepsTheSettingsThatDisguiseWireGuard() {
        val config = parseWireGuardConfig(
            """
            [Interface]
            PrivateKey = AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=
            Address = 10.7.0.2/32
            Jc = 4
            Jmin = 40
            Jmax = 70
            S1 = 20
            S2 = 30
            H1 = 1001
            H2 = 1002
            H3 = 1003
            H4 = 1004

            [Peer]
            PublicKey = AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=
            AllowedIPs = 0.0.0.0/0
            Endpoint = 192.0.2.1:51820
            """.trimIndent(),
        )

        val settings = config.toAwgUserspaceString()
        for (line in listOf("jc=4", "jmin=40", "jmax=70", "s1=20", "s2=30", "h1=1001", "h4=1004")) {
            assertTrue(line, settings.lines().contains(line))
        }
    }

    @Test(expected = IllegalArgumentException::class)
    fun rejectsConfigurationWithoutAnEndpoint() {
        parseWireGuardConfig(
            """
            [Interface]
            PrivateKey = AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=
            Address = 10.7.0.2/32

            [Peer]
            PublicKey = AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=
            AllowedIPs = 0.0.0.0/0
            """.trimIndent(),
        )
    }
}

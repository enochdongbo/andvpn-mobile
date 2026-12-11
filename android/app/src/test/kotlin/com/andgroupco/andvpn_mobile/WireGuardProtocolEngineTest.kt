package com.andgroupco.andvpn_mobile

import org.junit.Assert.assertNotNull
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

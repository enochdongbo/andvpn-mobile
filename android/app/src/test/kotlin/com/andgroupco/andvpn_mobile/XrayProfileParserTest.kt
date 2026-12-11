package com.andgroupco.andvpn_mobile

import java.util.Base64
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(manifest = Config.NONE, sdk = [35])
class XrayProfileParserTest {
    @Test
    fun parsesVmessWebSocketTlsProfile() {
        val source = JSONObject()
            .put("add", "vpn.example.test")
            .put("port", "443")
            .put("id", "11111111-2222-3333-4444-555555555555")
            .put("aid", "0")
            .put("scy", "auto")
            .put("net", "ws")
            .put("host", "cdn.example.test")
            .put("path", "/tunnel")
            .put("tls", "tls")
            .toString()
        val link = "vmess://${Base64.getEncoder().encodeToString(source.toByteArray())}"

        val profile = XrayProfileParser.parse(link)

        assertEquals("vmess", profile.protocol)
        assertEquals("vpn.example.test", profile.address)
        assertEquals(443, profile.port)
        assertEquals("ws", profile.network)
        assertEquals("cdn.example.test", profile.serverName)
        assertEquals("/tunnel", profile.path)
    }

    @Test
    fun parsesVlessRealityGrpcProfile() {
        val link = "vless://11111111-2222-3333-4444-555555555555@vpn.example.test:8443" +
            "?encryption=none&security=reality&sni=front.example.test&fp=chrome" +
            "&pbk=AQIDBAUGBwgJCgsMDQ4PEBESExQVFhcYGRobHB0eHyA&sid=1234&spx=%2F" +
            "&type=grpc&serviceName=tunnel&flow=xtls-rprx-vision"

        val profile = XrayProfileParser.parse(link)

        assertEquals("vless", profile.protocol)
        assertEquals("reality", profile.security)
        assertEquals("grpc", profile.network)
        assertEquals("front.example.test", profile.serverName)
        assertEquals("/", profile.spiderX)
        assertEquals("tunnel", profile.serviceName)
        assertEquals("xtls-rprx-vision", profile.flow)
    }

    @Test
    fun buildsValidXrayTunAndProxyConfiguration() {
        val link = "vless://11111111-2222-3333-4444-555555555555@vpn.example.test:443" +
            "?encryption=none&security=tls&sni=front.example.test&type=ws&host=front.example.test&path=%2Fedge"
        val profile = XrayProfileParser.parse(link)

        val config = JSONObject(XrayConfigBuilder.build(profile))
        val inbounds = config.getJSONArray("inbounds")
        val outbounds = config.getJSONArray("outbounds")
        val routing = config.getJSONObject("routing")
        val statsPolicy = config.getJSONObject("policy").getJSONObject("system")
        val proxy = (0 until outbounds.length())
            .map(outbounds::getJSONObject)
            .first { it.getString("tag") == "proxy" }

        assertEquals("tun", inbounds.getJSONObject(0).getString("protocol"))
        assertEquals("vless", proxy.getString("protocol"))
        assertEquals("front.example.test", proxy.getJSONObject("streamSettings")
            .getJSONObject("tlsSettings").getString("serverName"))
        assertEquals("proxy", routing.getJSONArray("rules").getJSONObject(0)
            .getString("outboundTag"))
        assertTrue(config.has("stats"))
        assertTrue(statsPolicy.getBoolean("statsOutboundUplink"))
        assertTrue(statsPolicy.getBoolean("statsOutboundDownlink"))
        assertFalse(config.toString().contains("geoip:"))
    }

    @Test
    fun managedGeoRulesRequireTheMatchingAssets() {
        val profile = XrayProfileParser.parse(
            "vmess://${Base64.getEncoder().encodeToString(
                JSONObject()
                    .put("add", "vpn.example.test")
                    .put("port", 443)
                    .put("id", "11111111-2222-3333-4444-555555555555")
                    .toString()
                    .toByteArray(),
            )}",
        )
        val rules = """
            [{
              "enabled": true,
              "action": "direct",
              "domains": ["example.test"],
              "geosite": ["cn"],
              "geoip": ["private"]
            }]
        """.trimIndent()

        val config = JSONObject(
            XrayConfigBuilder.build(
                profile,
                manageRules = true,
                routingRulesJson = rules,
            ),
        )
        val customRule = config.getJSONObject("routing")
            .getJSONArray("rules")
            .getJSONObject(0)

        assertEquals("direct", customRule.getString("outboundTag"))
        assertEquals("geosite:cn", customRule.getJSONArray("domain").getString(1))
        assertEquals("geoip:private", customRule.getJSONArray("ip").getString(0))
        assertEquals(
            setOf("geosite.dat", "geoip.dat"),
            XrayConfigBuilder.requiredGeoAssets(rules),
        )
    }

    @Test
    fun recognizesGeodataSelectorsInDomainAndIpFields() {
        val rules = """
            [{
              "enabled": true,
              "action": "direct",
              "domains": ["geosite:category-ads-all"],
              "ips": ["geoip:private"]
            }]
        """.trimIndent()

        assertEquals(
            setOf("geosite.dat", "geoip.dat"),
            XrayConfigBuilder.requiredGeoAssets(rules),
        )
    }

    @Test
    fun rejectsUnsupportedProfilesWithoutEchoingTheInput() {
        val secret = "trojan://private-password@vpn.example.test:443"

        val error = try {
            XrayProfileParser.parse(secret)
            throw AssertionError("Expected unsupported profile to be rejected")
        } catch (expected: IllegalArgumentException) {
            expected
        }

        assertTrue(error.message!!.contains("VMess or VLESS"))
        assertFalse(error.message!!.contains("private-password"))
        assertFalse(error.message!!.contains("vpn.example.test"))
    }
}

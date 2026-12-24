package com.andgroupco.andvpn_mobile

import org.json.JSONArray
import org.json.JSONObject

internal object XrayConfigBuilder {
    private val domainStrategies = setOf("AsIs", "IPIfNonMatch", "IPOnDemand")

    fun build(
        profile: XrayServerProfile,
        dnsServer: String = "1.1.1.1",
        domainStrategy: String = "AsIs",
        manageRules: Boolean = false,
        routingRulesJson: String = "[]",
        extraRootsPem: String? = null,
    ): String {
        require(domainStrategy in domainStrategies) {
            "Unsupported V2Ray domain strategy."
        }
        val routingRules = parseRoutingRules(routingRulesJson)
        val inbounds = JSONArray().put(
            JSONObject()
                .put("tag", "tun")
                .put("protocol", "tun")
                .put(
                    "settings",
                    JSONObject()
                        .put("name", "xray0")
                        .put("MTU", 1500)
                        .put("userLevel", 8),
                )
                .put(
                    "sniffing",
                    JSONObject()
                        .put("enabled", true)
                        .put("destOverride", JSONArray().put("http").put("tls")),
                ),
        )
        val outbounds = JSONArray()
            .put(buildProxyOutbound(profile, extraRootsPem))
            .put(
                JSONObject()
                    .put("tag", "direct")
                    .put("protocol", "freedom")
                    .put("settings", JSONObject().put("domainStrategy", "UseIP")),
            )
            .put(
                JSONObject()
                    .put("tag", "block")
                    .put("protocol", "blackhole")
                    .put("settings", JSONObject().put("response", JSONObject().put("type", "http"))),
            )
        val routes = JSONArray()
        if (manageRules) {
            routingRules.forEach { rule ->
                buildRoutingRule(rule)?.let { routes.put(it) }
            }
        }
        routes.put(
            JSONObject()
                .put("type", "field")
                .put("outboundTag", "proxy")
                .put("network", "tcp,udp"),
        )

        return JSONObject()
            .put("log", JSONObject().put("loglevel", "warning"))
            .put("inbounds", inbounds)
            .put("outbounds", outbounds)
            .put(
                "routing",
                JSONObject()
                .put("domainStrategy", domainStrategy)
                    .put("rules", routes),
            )
            .put("dns", JSONObject().put("servers", JSONArray().put(dnsServer)))
            .put("stats", JSONObject())
            .put(
                "policy",
                JSONObject().put(
                    "system",
                    JSONObject()
                        .put("statsOutboundUplink", true)
                        .put("statsOutboundDownlink", true),
                ),
            )
            .toString()
    }

    fun requiredGeoAssets(routingRulesJson: String): Set<String> {
        val required = mutableSetOf<String>()
        parseRoutingRules(routingRulesJson).forEach { rule ->
            if (rule.optBoolean("enabled", true)) {
                if (values(rule, "geosite").isNotEmpty() ||
                    values(rule, "domains").any { it.startsWith("geosite:") }
                ) {
                    required += "geosite.dat"
                }
                if (values(rule, "geoip").isNotEmpty() ||
                    values(rule, "ips").any { it.startsWith("geoip:") }
                ) {
                    required += "geoip.dat"
                }
            }
        }
        return required
    }

    private fun buildProxyOutbound(
        profile: XrayServerProfile,
        extraRootsPem: String?,
    ): JSONObject {
        val user = JSONObject()
            .put("id", profile.id)
            .put("level", 8)
        val serverSettings = when (profile.protocol) {
            "vmess" -> {
                user.put("alterId", profile.alterId)
                    .put("security", profile.encryption)
                JSONObject().put(
                    "vnext",
                    JSONArray().put(
                        JSONObject()
                            .put("address", profile.address)
                            .put("port", profile.port)
                            .put("users", JSONArray().put(user)),
                    ),
                )
            }
            "vless" -> {
                user.put("encryption", profile.encryption)
                if (profile.flow.isNotBlank()) user.put("flow", profile.flow)
                JSONObject().put(
                    "vnext",
                    JSONArray().put(
                        JSONObject()
                            .put("address", profile.address)
                            .put("port", profile.port)
                            .put("users", JSONArray().put(user)),
                    ),
                )
            }
            else -> throw IllegalArgumentException("Unsupported V2Ray profile.")
        }

        val streamSettings = JSONObject().put("network", profile.network)
        when (profile.security) {
            "tls" -> {
                val tls = JSONObject()
                    .put("serverName", profile.serverName)
                    .put("allowInsecure", false)
                if (profile.fingerprint.isNotBlank()) {
                    tls.put("fingerprint", profile.fingerprint)
                }
                if (extraRootsPem != null) {
                    tls.put(
                        "certificates",
                        JSONArray().put(
                            JSONObject()
                                .put("usage", "verify")
                                .put("certificate", JSONArray(extraRootsPem.trim().lines())),
                        ),
                    )
                }
                streamSettings
                    .put("security", "tls")
                    .put("tlsSettings", tls)
            }
            "reality" -> {
                val reality = JSONObject()
                    .put("serverName", profile.serverName)
                    .put("fingerprint", profile.fingerprint.ifBlank { "chrome" })
                    .put("publicKey", profile.publicKey)
                    .put("shortId", profile.shortId)
                    .put("spiderX", profile.spiderX)
                streamSettings
                    .put("security", "reality")
                    .put("realitySettings", reality)
            }
        }
        when (profile.network) {
            "ws" -> {
                val headers = JSONObject()
                if (profile.host.isNotBlank()) headers.put("Host", profile.host)
                streamSettings.put(
                    "wsSettings",
                    JSONObject()
                        .put("path", profile.path.ifBlank { "/" })
                        .put("headers", headers),
                )
            }
            "grpc" -> streamSettings.put(
                "grpcSettings",
                JSONObject().put("serviceName", profile.serviceName),
            )
        }

        return JSONObject()
            .put("tag", "proxy")
            .put("protocol", profile.protocol)
            .put("settings", serverSettings)
            .put("streamSettings", streamSettings)
            .put("mux", JSONObject().put("enabled", false))
    }

    private fun buildRoutingRule(source: JSONObject): JSONObject? {
        val rule = JSONObject()
            .put("type", "field")
            .put(
                "outboundTag",
                when (source.optString("action", "proxy").lowercase()) {
                    "proxy" -> "proxy"
                    "direct" -> "direct"
                    "block" -> "block"
                    else -> throw IllegalArgumentException("Invalid V2Ray routing action.")
                },
            )

        val domains = JSONArray()
        values(source, "domains").forEach { value ->
            domains.put(
                if (listOf("domain:", "full:", "regexp:", "keyword:", "geosite:")
                        .any(value::startsWith)
                ) {
                    value
                } else {
                    "domain:$value"
                },
            )
        }
        values(source, "geosite").forEach { value ->
            domains.put(if (value.startsWith("geosite:")) value else "geosite:$value")
        }
        if (domains.length() > 0) rule.put("domain", domains)

        val ips = JSONArray()
        values(source, "ips").forEach(ips::put)
        values(source, "geoip").forEach { value ->
            ips.put(if (value.startsWith("geoip:")) value else "geoip:$value")
        }
        if (ips.length() > 0) rule.put("ip", ips)

        source.optString("port").takeIf(String::isNotBlank)?.let { rule.put("port", it) }
        source.optString("network").takeIf(String::isNotBlank)?.let { rule.put("network", it) }
        val protocols = source.optString("protocol").split(',')
            .map(String::trim)
            .filter(String::isNotEmpty)
        if (protocols.isNotEmpty()) rule.put("protocol", JSONArray(protocols))

        return rule.takeIf {
            it.has("domain") || it.has("ip") || it.has("port") ||
                it.has("network") || it.has("protocol")
        }
    }

    private fun parseRoutingRules(routingRulesJson: String): List<JSONObject> {
        val array = try {
            JSONArray(routingRulesJson)
        } catch (_: Exception) {
            throw IllegalArgumentException("Invalid V2Ray routing rules.")
        }
        return (0 until array.length()).map { index ->
            array.optJSONObject(index)
                ?: throw IllegalArgumentException("Invalid V2Ray routing rule.")
        }
    }

    private fun values(rule: JSONObject, key: String): List<String> {
        val value = rule.opt(key)
        return when (value) {
            is JSONArray -> (0 until value.length())
                .map { index ->
                    value.opt(index) as? String
                        ?: throw IllegalArgumentException("Invalid V2Ray routing rule.")
                }
                .filter(String::isNotBlank)
            is String -> value.split(',')
                .map(String::trim)
                .filter(String::isNotEmpty)
            null -> emptyList()
            else -> throw IllegalArgumentException("Invalid V2Ray routing rule.")
        }
    }
}

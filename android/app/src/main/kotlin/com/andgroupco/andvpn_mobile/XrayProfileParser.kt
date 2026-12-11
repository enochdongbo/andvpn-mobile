package com.andgroupco.andvpn_mobile

import java.net.URI
import java.net.URLDecoder
import java.nio.charset.StandardCharsets
import android.util.Base64
import org.json.JSONObject

internal data class XrayServerProfile(
    val protocol: String,
    val address: String,
    val port: Int,
    val id: String,
    val alterId: Int = 0,
    val encryption: String = "auto",
    val network: String = "tcp",
    val security: String = "none",
    val serverName: String = address,
    val host: String = "",
    val path: String = "",
    val spiderX: String = "",
    val flow: String = "",
    val fingerprint: String = "",
    val publicKey: String = "",
    val shortId: String = "",
    val serviceName: String = "",
)

internal object XrayProfileParser {
    private const val MAX_CONFIG_CHARS = 1_048_576

    fun parse(config: String): XrayServerProfile {
        require(config.isNotBlank() && config.length <= MAX_CONFIG_CHARS) {
            "V2Ray profile is empty or too large."
        }

        val link = config.lineSequence()
            .map(String::trim)
            .firstOrNull { it.startsWith("vmess://", ignoreCase = true) ||
                it.startsWith("vless://", ignoreCase = true) }
            ?: throw IllegalArgumentException(
                "Android currently supports VMess or VLESS share links.",
            )

        return when {
            link.startsWith("vmess://", ignoreCase = true) -> parseVmess(link)
            else -> parseVless(link)
        }
    }

    private fun parseVmess(link: String): XrayServerProfile {
        val encoded = link.substringAfter("://").substringBefore('#').trim()
        val decoded = try {
            val normalized = encoded.replace('-', '+').replace('_', '/')
            val bytes = Base64.decode(normalized, Base64.DEFAULT or Base64.NO_WRAP)
            JSONObject(String(bytes, StandardCharsets.UTF_8))
        } catch (_: Exception) {
            throw IllegalArgumentException("Invalid VMess share link.")
        }

        val address = decoded.optString("add").trim()
        val id = decoded.optString("id").trim()
        val port = decoded.optString("port").toIntOrNull()
        require(address.isNotEmpty() && id.isNotEmpty() && port != null && port in 1..65535) {
            "VMess profile is missing a valid server or user."
        }

        return XrayServerProfile(
            protocol = "vmess",
            address = address,
            port = port,
            id = id,
            alterId = decoded.optString("aid", "0").toIntOrNull() ?: 0,
            encryption = decoded.optString("scy", "auto").ifBlank { "auto" },
            network = normalizeNetwork(decoded.optString("net", "tcp")),
            security = normalizeSecurity(decoded.optString("tls", "")),
            serverName = decoded.optString("sni")
                .ifBlank { decoded.optString("host").ifBlank { address } },
            host = decoded.optString("host"),
            path = decoded.optString("path"),
            fingerprint = decoded.optString("fp"),
            serviceName = decoded.optString("serviceName")
                .ifBlank { decoded.optString("path") },
        )
    }

    private fun parseVless(link: String): XrayServerProfile {
        val uri = try {
            URI(link)
        } catch (_: Exception) {
            throw IllegalArgumentException("Invalid VLESS share link.")
        }
        val address = uri.host?.trim().orEmpty()
        val id = uri.rawUserInfo?.let(::decodeQueryValue).orEmpty().trim()
        require(address.isNotEmpty() && id.isNotEmpty() && uri.port in 1..65535) {
            "VLESS profile is missing a valid server or user."
        }

        val query = parseQuery(uri.rawQuery.orEmpty())
        val encryption = query["encryption"].orEmpty().ifBlank { "none" }
        require(encryption == "none") {
            "Unsupported VLESS encryption setting."
        }

        val security = normalizeSecurity(query["security"].orEmpty())
        val publicKey = query["pbk"].orEmpty()
        require(security != "reality" || publicKey.isNotBlank()) {
            "VLESS Reality profile is missing its public key."
        }

        return XrayServerProfile(
            protocol = "vless",
            address = address,
            port = uri.port,
            id = id,
            encryption = encryption,
            network = normalizeNetwork(query["type"].orEmpty()),
            security = security,
            serverName = query["sni"].orEmpty().ifBlank { query["host"].orEmpty().ifBlank { address } },
            host = query["host"].orEmpty(),
            path = query["path"].orEmpty(),
            spiderX = query["spx"].orEmpty(),
            flow = query["flow"].orEmpty(),
            fingerprint = query["fp"].orEmpty(),
            publicKey = publicKey,
            shortId = query["sid"].orEmpty(),
            serviceName = query["serviceName"].orEmpty().ifBlank { query["path"].orEmpty() },
        )
    }

    private fun parseQuery(rawQuery: String): Map<String, String> {
        if (rawQuery.isBlank()) return emptyMap()
        return rawQuery.split('&').mapNotNull { part ->
            if (part.isBlank()) return@mapNotNull null
            val keyValue = part.split('=', limit = 2)
            val key = decodeQueryValue(keyValue[0])
            val value = decodeQueryValue(keyValue.getOrElse(1) { "" })
            key to value
        }.toMap()
    }

    private fun decodeQueryValue(value: String): String {
        return try {
            URLDecoder.decode(value, StandardCharsets.UTF_8.name())
        } catch (_: IllegalArgumentException) {
            throw IllegalArgumentException("Invalid V2Ray share link.")
        }
    }

    private fun normalizeNetwork(value: String): String {
        val network = value.trim().lowercase().ifBlank { "tcp" }
        return when (network) {
            "websocket" -> "ws"
            "tcp", "ws", "grpc" -> network
            else -> throw IllegalArgumentException(
                "Unsupported V2Ray transport: $network.",
            )
        }
    }

    private fun normalizeSecurity(value: String): String {
        return when (value.trim().lowercase()) {
            "", "none" -> "none"
            "tls" -> "tls"
            "reality" -> "reality"
            else -> throw IllegalArgumentException(
                "Unsupported V2Ray security mode.",
            )
        }
    }
}

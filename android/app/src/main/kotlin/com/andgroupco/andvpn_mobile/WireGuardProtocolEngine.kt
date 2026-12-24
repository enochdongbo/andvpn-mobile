package com.andgroupco.andvpn_mobile

import org.amnezia.awg.config.Config
import java.io.BufferedReader
import java.io.StringReader

internal fun parseWireGuardConfig(configContent: String): Config {
    val normalized = if (!configContent.contains('\n') && configContent.contains("\\n")) {
        configContent.replace("\\n", "\n")
    } else {
        configContent
    }

    val endpointMatch = Regex("(?m)^(\\s*Endpoint\\s*=\\s*)(\\S+)(\\s*)$")
        .find(normalized)
        ?: throw IllegalArgumentException("WireGuard config missing Endpoint line")
    val endpoint = endpointMatch.groupValues[2]
    val hasPort = if (endpoint.startsWith("[")) {
        Regex("^\\[[^]]+]:\\d+$").matches(endpoint)
    } else {
        endpoint.count { it == ':' } == 1 &&
            endpoint.substringAfterLast(':').toIntOrNull() != null
    }
    val needsDefaultPort = endpoint.none { it == ':' } ||
        (endpoint.startsWith("[") && Regex("^\\[[^]]+]$").matches(endpoint))
    val endpointWithPort = when {
        hasPort -> endpoint
        needsDefaultPort -> "$endpoint:51820"
        else -> endpoint
    }
    val normalizedEndpoint = endpointMatch.groupValues[1] +
        endpointWithPort +
        endpointMatch.groupValues[3]
    val parsedContent = normalized.replaceRange(
        endpointMatch.range,
        normalizedEndpoint,
    )

    return Config.parse(BufferedReader(StringReader(parsedContent)))
}

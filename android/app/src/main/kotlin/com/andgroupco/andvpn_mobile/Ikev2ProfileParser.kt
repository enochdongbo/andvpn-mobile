package com.andgroupco.andvpn_mobile

import java.util.Base64

/** The parts of an AndVPN IKEv2 profile that Android needs. */
internal data class Ikev2Profile(
    val server: String,
    val identity: String,
    val preSharedKey: String,
)

private val PEM = Regex("-----BEGIN [A-Z0-9 ]+-----([A-Za-z0-9+/=\\s]+)-----END [A-Z0-9 ]+-----")

/**
 * Reads the Apple `.mobileconfig` the AndVPN site makes for IKEv2. The site may
 * sign it, which wraps the same XML in a PKCS#7 envelope.
 */
internal fun parseIkev2Profile(content: String): Ikev2Profile {
    var text = if (!content.contains('\n') && content.contains("\\n")) {
        content.replace("\\n", "\n")
    } else {
        content
    }
    PEM.find(text)?.let { match ->
        text = String(Base64.getMimeDecoder().decode(match.groupValues[1]), Charsets.UTF_8)
    }

    fun value(key: String): String? =
        Regex("<key>$key</key>\\s*<string>([^<]*)</string>")
            .find(text)
            ?.groupValues
            ?.get(1)
            ?.replace("&lt;", "<")
            ?.replace("&gt;", ">")
            ?.replace("&quot;", "\"")
            ?.replace("&apos;", "'")
            ?.replace("&amp;", "&")
            ?.trim()
            ?.takeIf { it.isNotEmpty() }

    // Android checks the server's identity against the address it is given.
    val server = value("RemoteIdentifier") ?: value("RemoteAddress")
    val identity = value("LocalIdentifier")
    val key = value("SharedSecret")
    require(server != null && identity != null && key != null) {
        "Import a complete IKEv2 profile from your AndVPN account."
    }
    return Ikev2Profile(server, identity, key)
}

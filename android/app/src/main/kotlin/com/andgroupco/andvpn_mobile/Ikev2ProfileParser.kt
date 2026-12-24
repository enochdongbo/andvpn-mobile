package com.andgroupco.andvpn_mobile

import android.annotation.TargetApi
import android.os.Build
import java.util.Base64

/** The parts of an AndVPN IKEv2 profile that Android needs: a login or a key. */
internal data class Ikev2Profile(
    val server: String,
    val identity: String,
    val preSharedKey: String? = null,
    val username: String? = null,
    val password: String? = null,
)

private val PEM = Regex("-----BEGIN [A-Z0-9 ]+-----([A-Za-z0-9+/=\\s]+)-----END [A-Z0-9 ]+-----")

/**
 * Reads the Apple `.mobileconfig` the AndVPN site makes for IKEv2. The site may
 * sign it, which wraps the same XML in a PKCS#7 envelope.
 */
@TargetApi(Build.VERSION_CODES.R) // only used where IKEv2 exists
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
    val username = value("AuthName")
    val password = value("AuthPassword")
    val hasLogin = username != null && password != null
    val identity = value("LocalIdentifier") ?: username
    val key = value("SharedSecret")
    require(server != null && identity != null && (hasLogin || key != null)) {
        "Import a complete IKEv2 profile from your AndVPN account."
    }
    return if (hasLogin) {
        Ikev2Profile(server, identity, username = username, password = password)
    } else {
        Ikev2Profile(server, identity, preSharedKey = key)
    }
}

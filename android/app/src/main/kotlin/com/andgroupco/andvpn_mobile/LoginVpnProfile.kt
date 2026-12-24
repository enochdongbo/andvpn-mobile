package com.andgroupco.andvpn_mobile

/** A server and a login: what OpenConnect and SoftEther need. */
internal data class LoginVpnProfile(
    val server: String,
    val port: Int,
    val username: String,
    val password: String,
    val hub: String = "",
)

private fun unescape(content: String): String =
    if (!content.contains('\n') && content.contains("\\n")) content.replace("\\n", "\n") else content

private fun complete(profile: LoginVpnProfile?, name: String): LoginVpnProfile =
    requireNotNull(
        profile?.takeIf {
            it.server.isNotBlank() && it.port in 1..65535 &&
                it.username.isNotBlank() && it.password.isNotBlank()
        },
    ) { "Import a complete $name profile from your AndVPN account." }

/** Reads `server = `, `port = `, `user = ` and `password = ` lines. */
internal fun parseOpenConnectProfile(content: String): LoginVpnProfile {
    val values = unescape(content).lineSequence()
        .map(String::trim)
        .filter { !it.startsWith("#") && it.contains('=') }
        .associate { it.substringBefore('=').trim().lowercase() to it.substringAfter('=').trim() }
    return complete(
        LoginVpnProfile(
            server = values["server"].orEmpty(),
            port = values["port"]?.toIntOrNull() ?: 443,
            username = values["user"].orEmpty(),
            password = values["password"].orEmpty(),
        ),
        "OpenConnect",
    )
}

/** Reads the `string Name value` and `uint Name value` lines of a `.vpn` file. */
internal fun parseSoftEtherProfile(content: String): LoginVpnProfile {
    val field = Regex("^(?:string|uint)\\s+(\\w+)\\s+(.+)$")
    val values = unescape(content).lineSequence()
        .mapNotNull { field.find(it.trim())?.destructured }
        .associate { (name, value) -> name to value.trim() }
    return complete(
        LoginVpnProfile(
            server = values["Hostname"].orEmpty(),
            port = values["Port"]?.toIntOrNull() ?: 443,
            username = values["Username"].orEmpty(),
            password = values["PlainPassword"].orEmpty(),
            hub = values["HubName"] ?: "DEFAULT",
        ),
        "SoftEther",
    )
}

/** Whether one of a certificate's names is this host. `*` stands for one label. */
internal fun hostMatches(host: String, names: Collection<String>): Boolean {
    val wanted = host.trimEnd('.').lowercase()
    return names.any { raw ->
        val name = raw.trimEnd('.').lowercase()
        name == wanted || (
            name.startsWith("*.") && name.count { it == '.' } >= 2 &&
                wanted.substringAfter('.', "") == name.drop(2) &&
                wanted.substringBefore('.').isNotEmpty()
            )
    }
}

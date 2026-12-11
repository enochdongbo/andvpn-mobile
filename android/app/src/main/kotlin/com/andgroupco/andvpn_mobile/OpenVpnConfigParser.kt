package com.andgroupco.andvpn_mobile

import de.blinkt.openvpn.VpnProfile
import de.blinkt.openvpn.core.ConfigParser
import de.blinkt.openvpn.core.ConfigParser.ConfigParseError
import java.io.IOException
import java.io.StringReader

class OpenVpnConfigException(message: String) : Exception(message)

object OpenVpnConfigParser {
    private const val MAX_CONFIG_CHARS = 1_048_576
    private const val INVALID_CONFIG = "Invalid OpenVPN configuration"

    fun parse(config: String, displayName: String): VpnProfile {
        if (config.isBlank() || config.length > MAX_CONFIG_CHARS) {
            throw OpenVpnConfigException(INVALID_CONFIG)
        }

        val profile = try {
            ConfigParser().run {
                parseConfig(StringReader(config))
                convertProfile()
            }
        } catch (_: ConfigParseError) {
            throw OpenVpnConfigException(INVALID_CONFIG)
        } catch (_: IOException) {
            throw OpenVpnConfigException(INVALID_CONFIG)
        } catch (_: IllegalArgumentException) {
            throw OpenVpnConfigException(INVALID_CONFIG)
        }

        if (profile.mConnections.none {
                !it.mServerName.isNullOrBlank() && it.mServerName != "unknown"
            }
        ) {
            throw OpenVpnConfigException(INVALID_CONFIG)
        }
        if (hasExternalFiles(profile)) {
            throw OpenVpnConfigException(
                "OpenVPN profiles with external certificate or key files are not supported",
            )
        }
        if (profile.needUserPWInput(null, null) != 0) {
            throw OpenVpnConfigException(
                "This OpenVPN profile requires credentials that are not included",
            )
        }

        profile.mName = displayName
            .replace(Regex("[\\r\\n]"), " ")
            .trim()
            .take(80)
            .ifBlank { "AndVPN OpenVPN" }
        return profile
    }

    private fun hasExternalFiles(profile: VpnProfile): Boolean {
        return listOf(
            profile.mCaFilename,
            profile.mClientCertFilename,
            profile.mClientKeyFilename,
            profile.mPKCS12Filename,
            profile.mTLSAuthFilename,
            profile.mCrlFilename,
        ).any { filename ->
            !filename.isNullOrBlank() && !VpnProfile.isEmbedded(filename)
        }
    }
}

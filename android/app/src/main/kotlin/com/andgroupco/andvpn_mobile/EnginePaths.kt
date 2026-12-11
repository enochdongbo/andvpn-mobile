package com.andgroupco.andvpn_mobile

import java.io.File

/**
 * Resolves optional Xray / OpenVPN drop-ins (filesDir sidecar or jniLibs).
 * Never downloads. See docs/ENGINE_DROP.md.
 */
object EnginePaths {
    const val READY_MARKER = "ANDVPN_ENGINE_READY"

    data class Spec(val folder: String, val binary: String)

    fun specFor(protocol: String): Spec? {
        return when (protocol.uppercase()) {
            "OPENVPN" -> Spec("openvpn", "libopenvpn.so")
            "V2RAY", "XRAY", "VMESS", "VLESS", "SHADOWSOCKS", "SS", "SSR",
            "TROJAN", "HYSTERIA", "HYSTERIA2", "HY2", "TUIC" ->
                Spec("xray", "libxray.so")
            else -> null
        }
    }

    /**
     * Preference: filesDir/engines/<name>/<binary>, then nativeLibraryDir/<binary>.
     */
    fun resolve(filesDir: File, nativeLibraryDir: File?, protocol: String): File? {
        val spec = specFor(protocol) ?: return null
        val sidecar = File(File(filesDir, "engines/${spec.folder}"), spec.binary)
        if (sidecar.isFile) return sidecar
        if (nativeLibraryDir != null) {
            val bundled = File(nativeLibraryDir, spec.binary)
            if (bundled.isFile) return bundled
        }
        return null
    }
}

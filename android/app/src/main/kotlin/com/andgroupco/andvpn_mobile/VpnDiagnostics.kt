package com.andgroupco.andvpn_mobile

import android.util.Log
import java.util.Locale

internal object VpnDiagnostics {
    private const val TAG = "AndVpnProtocol"

    fun event(protocol: String, name: String, fields: String = "") {
        val message = buildString {
            append("protocol=")
            append(normalize(protocol))
            append(" event=")
            append(normalize(name))
            if (fields.isNotBlank()) {
                append(' ')
                append(fields.replace(Regex("[\\r\\n]"), " ").take(256))
            }
        }
        Log.i(TAG, message)
    }

    fun failure(protocol: String, name: String, error: Throwable) {
        event(protocol, name, "errorType=${error.javaClass.simpleName}")
    }

    private fun normalize(value: String): String {
        return value.uppercase(Locale.ROOT).replace(Regex("[^A-Z0-9_.-]"), "_")
    }
}

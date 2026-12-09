package com.andgroupco.andvpn_mobile

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.OpenableColumns
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.BufferedReader
import java.io.InputStreamReader
import java.nio.charset.Charset
import java.util.concurrent.CopyOnWriteArrayList

/**
 * Opens `.andvpn` / `andvpn://` / shared text into Flutter Profiles import.
 *
 * Channels:
 * - Method `com.andgroupco.andvpn/import` → `consumeIncoming`
 * - Event `com.andgroupco.andvpn/import_events` → live pushes
 */
object IncomingShare {
    const val CHANNEL = "com.andgroupco.andvpn/import"
    const val EVENTS = "com.andgroupco.andvpn/import_events"

    @Volatile
    private var pending: Map<String, Any?>? = null

    private val listeners = CopyOnWriteArrayList<EventChannel.EventSink>()

    fun register(activity: Activity, flutterEngine: FlutterEngine) {
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "consumeIncoming" -> {
                    val payload = pending
                    pending = null
                    result.success(payload)
                }
                else -> result.notImplemented()
            }
        }
        EventChannel(messenger, EVENTS).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    if (events != null) listeners.add(events)
                    pending?.let { events?.success(it) }
                }

                override fun onCancel(arguments: Any?) {
                    listeners.clear()
                }
            },
        )
        // Cold start: activity.intent is already available.
        handleIntent(activity, activity.intent, fromNewIntent = false)
    }

    fun onNewIntent(activity: Activity, intent: Intent?) {
        handleIntent(activity, intent, fromNewIntent = true)
    }

    private fun handleIntent(activity: Activity, intent: Intent?, fromNewIntent: Boolean) {
        if (intent == null) return
        val action = intent.action ?: return
        val payload = when (action) {
            Intent.ACTION_VIEW -> fromView(activity, intent)
            Intent.ACTION_SEND -> fromSend(activity, intent)
            Intent.ACTION_SEND_MULTIPLE -> fromSend(activity, intent)
            else -> null
        } ?: return

        pending = payload
        for (sink in listeners) {
            try {
                sink.success(payload)
            } catch (_: Exception) {
                /* ignore dead sinks */
            }
        }
        if (fromNewIntent) {
            // Clear so the same intent is not re-imported after rotate.
            intent.action = null
        }
    }

    private fun fromView(activity: Activity, intent: Intent): Map<String, Any?>? {
        val uri = intent.data ?: return null
        val scheme = uri.scheme?.lowercase() ?: ""
        if (scheme == "andvpn") {
            return mapOf(
                "kind" to "uri",
                "text" to uri.toString(),
                "source" to "view",
            )
        }
        val text = readUriText(activity, uri) ?: return null
        return mapOf(
            "kind" to "file",
            "text" to text,
            "name" to displayName(activity, uri),
            "uri" to uri.toString(),
            "source" to "view",
        )
    }

    private fun fromSend(activity: Activity, intent: Intent): Map<String, Any?>? {
        val stream = intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)
        if (stream != null) {
            val text = readUriText(activity, stream) ?: return null
            return mapOf(
                "kind" to "file",
                "text" to text,
                "name" to displayName(activity, stream),
                "uri" to stream.toString(),
                "source" to "send",
            )
        }
        val shared = intent.getStringExtra(Intent.EXTRA_TEXT)?.trim().orEmpty()
        if (shared.isNotEmpty()) {
            return mapOf(
                "kind" to "text",
                "text" to shared,
                "source" to "send",
            )
        }
        return null
    }

    private fun displayName(activity: Activity, uri: Uri): String? {
        if (uri.scheme == "content") {
            activity.contentResolver.query(uri, null, null, null, null)?.use { c ->
                val idx = c.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                if (idx >= 0 && c.moveToFirst()) {
                    return c.getString(idx)
                }
            }
        }
        return uri.lastPathSegment
    }

    private fun readUriText(activity: Activity, uri: Uri): String? {
        return try {
            activity.contentResolver.openInputStream(uri)?.use { input ->
                BufferedReader(InputStreamReader(input, Charset.forName("UTF-8"))).use { br ->
                    br.readText()
                }
            }
        } catch (e: Exception) {
            null
        }
    }
}

package com.andgroupco.andvpn_mobile

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.OpenableColumns
import androidx.core.content.FileProvider
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.BufferedReader
import java.io.File
import java.io.InputStreamReader
import java.nio.charset.Charset

/**
 * Document / image pick + share-file for Profiles import/export.
 * Channel: `com.andgroupco.andvpn/files`
 */
object FilePickChannel {
    const val CHANNEL = "com.andgroupco.andvpn/files"
    private const val REQ_CONFIG = 0xA7F1
    private const val REQ_IMAGE = 0xA7F2

    private var pending: MethodChannel.Result? = null
    private var pendingKind: String? = null

    fun register(activity: Activity, flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pickConfigFile" -> {
                        if (pending != null) {
                            result.error("busy", "Picker already open", null)
                            return@setMethodCallHandler
                        }
                        pending = result
                        pendingKind = "config"
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "*/*"
                            putExtra(
                                Intent.EXTRA_MIME_TYPES,
                                arrayOf(
                                    "application/json",
                                    "application/octet-stream",
                                    "text/plain",
                                    "application/x-andvpn",
                                    "application/vnd.andgroupco.andvpn",
                                    "application/x-openvpn-profile",
                                    "*/*",
                                ),
                            )
                        }
                        activity.startActivityForResult(intent, REQ_CONFIG)
                    }
                    "pickQrImage" -> {
                        if (pending != null) {
                            result.error("busy", "Picker already open", null)
                            return@setMethodCallHandler
                        }
                        pending = result
                        pendingKind = "image"
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "image/*"
                        }
                        activity.startActivityForResult(intent, REQ_IMAGE)
                    }
                    "shareTextFile" -> {
                        val args = call.arguments as? Map<*, *>
                        val filename = (args?.get("filename") as? String)?.ifBlank { null }
                            ?: "profile.andvpn"
                        val text = args?.get("text") as? String
                        if (text.isNullOrEmpty()) {
                            result.error("bad_args", "text required", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val dir = File(activity.cacheDir, "share").apply { mkdirs() }
                            val safe = filename.replace(Regex("[^a-zA-Z0-9._-]"), "_")
                            val file = File(dir, safe)
                            file.writeText(text, Charsets.UTF_8)
                            val uri = FileProvider.getUriForFile(
                                activity,
                                "${activity.packageName}.fileprovider",
                                file,
                            )
                            val send = Intent(Intent.ACTION_SEND).apply {
                                type = "application/x-andvpn"
                                putExtra(Intent.EXTRA_STREAM, uri)
                                putExtra(Intent.EXTRA_SUBJECT, safe)
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            }
                            activity.startActivity(Intent.createChooser(send, "Share AndVPN"))
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("share_failed", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    fun onActivityResult(
        activity: Activity,
        requestCode: Int,
        resultCode: Int,
        data: Intent?,
    ): Boolean {
        if (requestCode != REQ_CONFIG && requestCode != REQ_IMAGE) return false
        val reply = pending
        val kind = pendingKind
        pending = null
        pendingKind = null
        if (reply == null) return true
        if (resultCode != Activity.RESULT_OK || data?.data == null) {
            reply.success(null)
            return true
        }
        val uri = data.data!!
        try {
            when (kind) {
                "image" -> {
                    val path = copyToCache(activity, uri, "qr-image")
                    reply.success(path)
                }
                else -> {
                    val text = readUriText(activity, uri)
                    reply.success(
                        mapOf(
                            "text" to text,
                            "name" to displayName(activity, uri),
                        ),
                    )
                }
            }
        } catch (e: Exception) {
            reply.error("read_failed", e.message, null)
        }
        return true
    }

    private fun copyToCache(activity: Activity, uri: Uri, prefix: String): String {
        val name = displayName(activity, uri) ?: "$prefix.bin"
        val dir = File(activity.cacheDir, "picks").apply { mkdirs() }
        val out = File(dir, "${System.currentTimeMillis()}-$name")
        activity.contentResolver.openInputStream(uri)?.use { input ->
            out.outputStream().use { output -> input.copyTo(output) }
        } ?: throw IllegalStateException("Could not open image")
        return out.absolutePath
    }

    private fun displayName(activity: Activity, uri: Uri): String? {
        if (uri.scheme == "content") {
            activity.contentResolver.query(uri, null, null, null, null)?.use { c ->
                val idx = c.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                if (idx >= 0 && c.moveToFirst()) return c.getString(idx)
            }
        }
        return uri.lastPathSegment
    }

    private fun readUriText(activity: Activity, uri: Uri): String {
        activity.contentResolver.openInputStream(uri)?.use { input ->
            return BufferedReader(InputStreamReader(input, Charset.forName("UTF-8")))
                .use { it.readText() }
        }
        throw IllegalStateException("Could not open file")
    }
}

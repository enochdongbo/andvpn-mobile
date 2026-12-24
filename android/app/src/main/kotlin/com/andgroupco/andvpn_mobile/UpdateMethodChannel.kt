package com.andgroupco.andvpn_mobile

import android.app.Activity
import android.content.ClipData
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import kotlin.concurrent.thread

object UpdateMethodChannel {
    private const val CHANNEL = "com.andvpn/update"
    private const val UPDATE_DIRECTORY = "andvpn-updates"

    fun register(activity: Activity, flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getSupportedAbis" -> result.success(Build.SUPPORTED_ABIS.toList())
                    "getUpdateCacheDirectory" -> {
                        val directory = File(activity.cacheDir, UPDATE_DIRECTORY)
                        if (!directory.exists() && !directory.mkdirs()) {
                            result.error(
                                "update_cache_failed",
                                "Could not create the APK update cache.",
                                null,
                            )
                        } else {
                            result.success(directory.absolutePath)
                        }
                    }
                    "installApk" -> installApk(activity, call.arguments, result)
                    "unmetered" -> result.success(SelfUpdate.unmetered(activity))
                    "installQuietly" -> installQuietly(activity, call.arguments, result)
                    else -> result.notImplemented()
                }
            }
    }

    /** Only ever an APK this app downloaded into its own cache. */
    private fun cachedApk(activity: Activity, arguments: Any?): File? {
        val path = (arguments as? Map<*, *>)?.get("path") as? String ?: return null
        val apk = File(path).canonicalFile
        val updates = File(activity.cacheDir, UPDATE_DIRECTORY).canonicalFile
        return apk.takeIf { it.parentFile == updates && it.isFile }
    }

    private fun installQuietly(
        activity: Activity,
        arguments: Any?,
        result: MethodChannel.Result,
    ) {
        val context = activity.applicationContext
        val apk = cachedApk(activity, arguments)
        if (apk == null || !SelfUpdate.canBeQuiet(context) || SelfUpdate.vpnActive(context)) {
            result.success(false)
            return
        }
        thread {
            val started = runCatching { SelfUpdate.commit(context, apk, quiet = true) }.isSuccess
            activity.runOnUiThread { result.success(started) }
        }
    }

    private fun installApk(
        activity: Activity,
        arguments: Any?,
        result: MethodChannel.Result,
    ) {
        val path = (arguments as? Map<*, *>)?.get("path") as? String
        if (path.isNullOrBlank()) {
            result.error("bad_args", "APK path is required.", null)
            return
        }

        try {
            val updateDirectory = File(activity.cacheDir, UPDATE_DIRECTORY).canonicalFile
            val apk = File(path).canonicalFile
            if (apk.parentFile != updateDirectory) {
                result.error("bad_args", "APK must be in the update cache.", null)
                return
            }

            val handoff = UpdateInstallCoordinator(
                AndroidUpdateInstallGateway(activity),
            ).installApk(apk.absolutePath)
            val state = when (handoff) {
                ApkInstallHandoff.PERMISSION_REQUIRED -> "permission_required"
                ApkInstallHandoff.INSTALLER_OPENED -> "installer_opened"
            }
            result.success(mapOf("state" to state))
        } catch (error: Exception) {
            result.error(
                "update_install_failed",
                error.message ?: "Could not open the Android package installer.",
                null,
            )
        }
    }

    private class AndroidUpdateInstallGateway(
        private val activity: Activity,
    ) : UpdateInstallGateway {
        override fun canRequestPackageInstalls(): Boolean =
            Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
                activity.packageManager.canRequestPackageInstalls()

        override fun openInstallPermissionSettings() {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val intent = Intent(
                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:${activity.packageName}"),
                )
                activity.startActivity(intent)
            }
        }

        override fun launchInstaller(apk: File) {
            // Android 12 can update without a further prompt. With a VPN up the
            // system's own screen is kept, so nothing is cut off unannounced.
            val context = activity.applicationContext
            if (SelfUpdate.canBeQuiet(context) && !SelfUpdate.vpnActive(context)) {
                thread {
                    if (runCatching { SelfUpdate.commit(context, apk, quiet = false) }.isFailure) {
                        activity.runOnUiThread { openSystemInstaller(apk) }
                    }
                }
                return
            }
            openSystemInstaller(apk)
        }

        private fun openSystemInstaller(apk: File) {
            val uri = FileProvider.getUriForFile(
                activity,
                "${activity.packageName}.fileprovider",
                apk,
            )
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                clipData = ClipData.newRawUri("AndVPN update", uri)
            }
            activity.startActivity(intent)
        }
    }
}

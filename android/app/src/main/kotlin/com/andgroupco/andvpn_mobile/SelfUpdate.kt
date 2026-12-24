package com.andgroupco.andvpn_mobile

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.Build
import android.util.Log
import java.io.File

/**
 * Updates this app through Android's package installer. From Android 12 an app
 * may replace itself without asking, once the person has allowed installs from
 * it. Android checks that the new package carries the same signing key.
 */
internal object SelfUpdate {
    const val EXTRA_QUIET = "quiet"

    fun canBeQuiet(context: Context): Boolean =
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
            context.packageManager.canRequestPackageInstalls()

    /** Any VPN on the phone, ours or another. Installing would cut ours off. */
    fun vpnActive(context: Context): Boolean {
        val manager = context.getSystemService(ConnectivityManager::class.java)
        @Suppress("DEPRECATION")
        return manager.allNetworks.any {
            manager.getNetworkCapabilities(it)
                ?.hasTransport(NetworkCapabilities.TRANSPORT_VPN) == true
        }
    }

    fun unmetered(context: Context): Boolean =
        !context.getSystemService(ConnectivityManager::class.java).isActiveNetworkMetered

    /**
     * Hands [apk] to the installer. With [quiet], an install that would need a
     * tap is dropped instead of asking.
     */
    fun commit(context: Context, apk: File, quiet: Boolean) {
        val installer = context.packageManager.packageInstaller
        val params = PackageInstaller.SessionParams(
            PackageInstaller.SessionParams.MODE_FULL_INSTALL,
        )
        params.setAppPackageName(context.packageName)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            params.setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_NOT_REQUIRED)
        }
        val id = installer.createSession(params)
        try {
            installer.openSession(id).use { session ->
                session.openWrite("app", 0, apk.length()).use { out ->
                    apk.inputStream().use { it.copyTo(out) }
                    session.fsync(out)
                }
                val answer = Intent(context, UpdateStatusReceiver::class.java)
                    .putExtra(EXTRA_QUIET, quiet)
                // The installer adds its answer to the intent, so it must be mutable.
                val mutable =
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                        PendingIntent.FLAG_MUTABLE
                    } else {
                        0
                    }
                val flags = PendingIntent.FLAG_UPDATE_CURRENT or mutable
                session.commit(PendingIntent.getBroadcast(context, id, answer, flags).intentSender)
            }
        } catch (error: Exception) {
            installer.abandonSession(id)
            throw error
        }
    }
}

/** The installer's answer. A successful update ends this process instead. */
class UpdateStatusReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val status = intent.getIntExtra(PackageInstaller.EXTRA_STATUS, -999)
        if (status != PackageInstaller.STATUS_PENDING_USER_ACTION) {
            Log.i("SelfUpdate", "Installer status $status")
            return
        }
        if (intent.getBooleanExtra(SelfUpdate.EXTRA_QUIET, false)) {
            val id = intent.getIntExtra(PackageInstaller.EXTRA_SESSION_ID, -1)
            runCatching { context.packageManager.packageInstaller.abandonSession(id) }
            return
        }
        @Suppress("DEPRECATION")
        val confirm = intent.getParcelableExtra<Intent>(Intent.EXTRA_INTENT) ?: return
        context.startActivity(confirm.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
    }
}

package com.andgroupco.andvpn_mobile

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import java.io.File
import kotlin.concurrent.thread

/**
 * Test builds only: lets scripts/check-self-update.sh start the quiet update of
 * the package it placed in the app's cache.
 */
class DebugUpdateReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val apk = File(context.cacheDir, "andvpn-updates/next.apk")
        if (!apk.isFile) return
        val pending = goAsync()
        thread {
            SelfUpdate.commit(context.applicationContext, apk, quiet = true)
            pending.finish()
        }
    }
}

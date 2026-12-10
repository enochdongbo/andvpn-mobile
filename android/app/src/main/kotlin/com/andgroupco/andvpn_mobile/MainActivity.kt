package com.andgroupco.andvpn_mobile

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        VpnMethodChannel.register(this, flutterEngine)
        IncomingShare.register(this, flutterEngine)
        FilePickChannel.register(this, flutterEngine)
        UpdateMethodChannel.register(this, flutterEngine)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        IncomingShare.onNewIntent(this, intent)
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (VpnMethodChannel.onActivityResult(requestCode, resultCode)) {
            return
        }
        if (FilePickChannel.onActivityResult(this, requestCode, resultCode, data)) {
            return
        }
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
    }
}

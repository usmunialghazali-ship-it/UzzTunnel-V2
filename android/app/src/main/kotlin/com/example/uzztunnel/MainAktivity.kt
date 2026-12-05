package com.example.uzztunnel

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "uzz_tunnel/vpn"
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "connect") {
                val link = call.argument<String>("config") ?: ""
                val intent = Intent(this, UzzVpnService::class.java)
                intent.putExtra("LINK", link)
                startService(intent)
                result.success(true)
            } else if (call.method == "disconnect") {
                stopService(Intent(this, UzzVpnService::class.java))
                result.success(true)
            } else result.notImplemented()
        }
    }
}

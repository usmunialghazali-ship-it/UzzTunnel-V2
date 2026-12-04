package com.example.uzztunnel

import android.content.Intent
import android.net.VpnService
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "uzz_vpn"
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "startVpn") {
                val prepare = VpnService.prepare(this)
                if (prepare != null) {
                    startActivityForResult(prepare, 100)
                } else {
                    startService(Intent(this, UzzVpnService::class.java))
                }
                result.success(true)
            } else if (call.method == "stopVpn") {
                stopService(Intent(this, UzzVpnService::class.java))
                result.success(true)
            } else {
                result.notImplemented()
            }
        }
    }
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == 100 && resultCode == RESULT_OK) {
            startService(Intent(this, UzzVpnService::class.java))
        }
    }
}

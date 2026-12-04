package com.example.uzztunnel

import android.content.Intent
import android.net.VpnService
import android.os.ParcelFileDescriptor

class UzzVpnService : VpnService() {
    private var tun: ParcelFileDescriptor? = null
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val builder = Builder()
        builder.setSession("UZZ TUNNEL")
        builder.addAddress("10.0.0.2", 32)
        builder.addRoute("0.0.0.0", 0)
        builder.addDnsServer("8.8.8.8")
        builder.addDnsServer("1.1.1.1")
        tun = builder.establish()
        return START_STICKY
    }
    override fun onDestroy() {
        tun?.close()
        super.onDestroy()
    }
}

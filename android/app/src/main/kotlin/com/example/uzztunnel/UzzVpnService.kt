/package com.example.uzztunnel

import android.app.Service
import android.content.Intent
import android.net.VpnService
import android.os.ParcelFileDescriptor

class UzzVpnService : VpnService() {
    private var tun: ParcelFileDescriptor? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val builder = Builder()
        builder.setSession("UzzTunnel")
            .addAddress("10.0.0.2", 32)
            .addRoute("0.0.0.0", 0)
            .addDnsServer("8.8.8.8")
            .setMtu(1500)

        tun = builder.establish()
        return Service.START_STICKY
    }

    override fun onDestroy() {
        tun?.close()
        super.onDestroy()
    }
}

package com.example.uzztunnel

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Intent
import android.net.VpnService
import android.os.ParcelFileDescriptor
import io.nekohasekai.libbox.CommandServer
import io.nekohasekai.libbox.CommandServerHandler
import io.nekohasekai.libbox.InterfaceUpdateListener
import io.nekohasekai.libbox.Libbox
import io.nekohasekai.libbox.LocalDNSTransport
import io.nekohasekai.libbox.NetworkInterfaceIterator
import io.nekohasekai.libbox.PlatformInterface
import io.nekohasekai.libbox.SetupOptions
import io.nekohasekai.libbox.SystemProxyStatus
import io.nekohasekai.libbox.TunOptions
import io.nekohasekai.libbox.WIFIState
import io.nekohasekai.libbox.ConnectionOwner

class UzzVpnService : VpnService() {

    private var tunFd: ParcelFileDescriptor? = null
    private var commandServer: CommandServer? = null

    private val platformInterface = object : PlatformInterface {
        override fun localDNSTransport(): LocalDNSTransport? = null
        override fun usePlatformAutoDetectInterfaceControl(): Boolean = false
        override fun autoDetectInterfaceControl(fd: Int) {}
        override fun openTun(options: TunOptions): Int {
            val builder = Builder()
                .setSession("UzzTunnel")
                .setMtu(options.mtu)
                .addAddress("172.19.0.1", 30)
                .addRoute("0.0.0.0", 0)
            tunFd = builder.establish()
            return tunFd!!.detachFd()
        }
        override fun useProcFS(): Boolean = false
        override fun findConnectionOwner(
            ipProtocol: Int, sourceAddress: String, sourcePort: Int,
            destinationAddress: String, destinationPort: Int
        ): ConnectionOwner? = null
        override fun startDefaultInterfaceMonitor(listener: InterfaceUpdateListener) {}
        override fun closeDefaultInterfaceMonitor(listener: InterfaceUpdateListener) {}
        override fun getInterfaces(): NetworkInterfaceIterator? = null
        override fun underNetworkExtension(): Boolean = false
        override fun includeAllNetworks(): Boolean = false
        override fun readWIFIState(): WIFIState? = null
        override fun systemProxyStatus(): SystemProxyStatus? = null
    }

    private val commandHandler = object : CommandServerHandler {
        override fun serviceReload() {}
        override fun postServiceClose() {}
        override fun getSystemProxyStatus(): SystemProxyStatus? = null
        override fun setSystemProxyEnabled(isEnabled: Boolean) {}
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        startForeground(1, makeNotification())
        Thread {
            try {
                val setup = SetupOptions()
                setup.setBasePath(filesDir.absolutePath)
                setup.setWorkingPath(filesDir.absolutePath)
                setup.setTempPath(cacheDir.absolutePath)
                Libbox.setup(setup)

                val config = intent?.getStringExtra("config") ?: return@Thread
                commandServer = Libbox.newCommandServer(commandHandler, platformInterface)
                commandServer?.start()
                commandServer?.startOrReloadService(config, null)
            } catch (e: Exception) {
                e.printStackTrace()
            }
        }.start()
        return START_STICKY
    }

    override fun onDestroy() {
        try { commandServer?.closeService() } catch (_: Exception) {}
        try { commandServer?.close() } catch (_: Exception) {}
        try { tunFd?.close() } catch (_: Exception) {}
        super.onDestroy()
    }

    private fun makeNotification(): Notification {
        val ch = NotificationChannel("uzz", "UzzTunnel", NotificationManager.IMPORTANCE_LOW)
        (getSystemService(NOTIFICATION_SERVICE) as NotificationManager).createNotificationChannel(ch)
        return Notification.Builder(this, "uzz")
            .setContentTitle("UzzTunnel aktif")
            .setSmallIcon(android.R.drawable.ic_lock_lock)
            .build()
    }
}

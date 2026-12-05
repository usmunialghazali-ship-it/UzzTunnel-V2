package com.example.uzztunnel

import android.content.Intent
import android.net.VpnService
import android.os.ParcelFileDescriptor
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.FileInputStream
import java.io.FileOutputStream
import java.net.InetSocketAddress
import java.nio.ByteBuffer
import java.nio.channels.SocketChannel
import java.util.concurrent.atomic.AtomicLong

class MainActivity : FlutterActivity() {
    companion object {
        var upBytes = AtomicLong(0)
        var downBytes = AtomicLong(0)
        var running = false
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "vpn").setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> {
                    val server = call.argument<String>("server") ?: ""
                    val port = call.argument<Int>("port") ?: 443
                    val intent = Intent(this, MyVpnService::class.java).apply {
                        putExtra("server", server)
                        putExtra("port", port)
                    }
                    startService(intent)
                    running = true
                    result.success(null)
                }
                "stop" -> {
                    stopService(Intent(this, MyVpnService::class.java))
                    running = false
                    result.success(null)
                }
                "getTraffic" -> {
                    result.success(mapOf("up" to upBytes.get(), "down" to downBytes.get()))
                }
                else -> result.notImplemented()
            }
        }
    }
}

class MyVpnService : VpnService() {
    private var vpnInterface: ParcelFileDescriptor? = null
    private var thread: Thread? = null
    @Volatile private var stop = false

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val server = intent?.getStringExtra("server") ?: return START_NOT_STICKY
        val port = intent.getIntExtra("port", 443)
        thread = Thread {
            try {
                val builder = Builder()
                    .addAddress("10.8.0.2", 24)
                    .addRoute("0.0.0.0", 0)
                    .addDnsServer("8.8.8.8")
                    .addDnsServer("1.1.1.1")
                    .setSession("UzzTunnel")
                    .setMtu(1500)
                vpnInterface = builder.establish()
                val fd = vpnInterface?.fileDescriptor ?: return@Thread
                val input = FileInputStream(fd)
                val output = FileOutputStream(fd)
                val socket = SocketChannel.open()
                socket.connect(InetSocketAddress(server, port))
                protect(socket.socket())
                val buffer = ByteBuffer.allocate(32767)
                stop = false
                while (!stop) {
                    buffer.clear()
                    val len = input.channel.read(buffer)
                    if (len > 0) {
                        MainActivity.upBytes.addAndGet(len.toLong())
                        buffer.flip()
                        while (buffer.hasRemaining()) socket.write(buffer)
                    }
                    buffer.clear()
                    val r = socket.read(buffer)
                    if (r > 0) {
                        MainActivity.downBytes.addAndGet(r.toLong())
                        buffer.flip()
                        val bytes = ByteArray(r)
                        buffer.get(bytes)
                        output.write(bytes)
                    }
                    if (r == -1) break
                }
                socket.close()
            } catch (e: Exception) { e.printStackTrace() }
        }
        thread?.start()
        return START_STICKY
    }

    override fun onDestroy() {
        stop = true
        try { vpnInterface?.close() } catch (e: Exception) {}
        super.onDestroy()
    }
}

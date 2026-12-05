package com.example.uzztunnel

import android.content.Intent
import android.net.VpnService
import android.os.ParcelFileDescriptor
import android.util.Base64
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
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
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "uzztunnel/vpn").setMethodCallHandler { call, result ->
            when (call.method) {
                "startVpn" -> {
                    val config = call.argument<String>("config") ?: ""
                    val (server, port) = parseConfig(config)
                    if (server.isEmpty()) { result.error("BAD_CONFIG", "Config tidak valid", null); return@setMethodCallHandler }
                    val intent = Intent(this, MyVpnService::class.java).apply {
                        putExtra("server", server)
                        putExtra("port", port)
                    }
                    startService(intent)
                    result.success(null)
                }
                "stopVpn" -> {
                    stopService(Intent(this, MyVpnService::class.java))
                    result.success(null)
                }
                "getTraffic" -> {
                    result.success(mapOf("up" to upBytes.get(), "down" to downBytes.get()))
                }
                else -> result.notImplemented()
            }
        }
    }

    // vmess://base64json | vless://uuid@host:port | trojan://pass@host:port
    fun parseConfig(link: String): Pair<String, Int> {
        return try {
            when {
                link.startsWith("vmess://") -> {
                    val json = String(Base64.decode(link.removePrefix("vmess://"), Base64.DEFAULT))
                    val o = JSONObject(json)
                    Pair(o.optString("add"), o.optInt("port", 443))
                }
                link.startsWith("vless://") || link.startsWith("trojan://") -> {
                    val after = link.substringAfter("://").substringBefore("?")
                    val hostPort = after.substringAfter("@")
                    val host = hostPort.substringBefore(":")
                    val port = hostPort.substringAfter(":", "443").toIntOrNull() ?: 443
                    Pair(host, port)
                }
                else -> Pair("", 443)
            }
        } catch (e: Exception) { Pair("", 443) }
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

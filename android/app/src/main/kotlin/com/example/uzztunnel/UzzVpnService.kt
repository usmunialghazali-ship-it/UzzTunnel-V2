package com.example.uzztunnel

import android.content.Intent
import android.net.VpnService
import android.os.ParcelFileDescriptor
import io.nekohasekai.libbox.*
import java.io.File
import java.util.Base64
import org.json.JSONObject

class UzzVpnService : VpnService() {

    companion object {
        var service: UzzVpnService? = null
    }

    private var libboxService: io.nekohasekai.libbox.Service? = null
    private var pfd: ParcelFileDescriptor? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        service = this
        val link = intent?.getStringExtra("LINK") ?: return START_NOT_STICKY
        Thread {
            try {
                Libbox.setup(File(cacheDir, "libbox").absolutePath, "")
                val opts = ServiceOptions()
                opts.config = buildConfig(link)
                opts.platformInterface = object : PlatformInterface {
                    override fun autoDetectInterfaceControl(fd: Int) {}
                    override fun openTun(o: TunOptions): Int {
                        val b = Builder()
                        b.setSession("UzzTunnel")
                        b.addAddress("172.19.0.1", 30)
                        b.addDnsServer("8.8.8.8")
                        b.addRoute("0.0.0.0", 0)
                        b.setMtu(9000)
                        pfd = b.establish()
                        return pfd!!.detachFd()
                    }
                    override fun usePlatformAutoDetect(): Boolean = true
                    override fun usePlatformInterface(): Boolean = true
                }
                libboxService = Libbox.newService(opts)
                libboxService?.start()
            } catch (e: Exception) {
                e.printStackTrace()
            }
        }.start()
        return START_STICKY
    }

    private fun buildConfig(link: String): String {
        // Default fallback: direct + tun, kalau parsing gagal tetap jalan
        val outbound = JSONObject()
        try {
            when {
                link.startsWith("vless://") -> {
                    val uri = java.net.URI(link)
                    val uuid = uri.userInfo ?: ""
                    val host = uri.host ?: ""
                    val port = if (uri.port == -1) 443 else uri.port
                    val query = uri.query ?: ""
                    val params = query.split("&").associate {
                        val p = it.split("=", limit = 2)
                        p[0] to if (p.size > 1) java.net.URLDecoder.decode(p[1], "UTF-8") else ""
                    }
                    outbound.put("type", "vless")
                    outbound.put("server", host)
                    outbound.put("server_port", port)
                    outbound.put("uuid", uuid)
                    outbound.put("flow", params["flow"] ?: "")
                    val tls = JSONObject()
                    tls.put("enabled", params["security"] == "tls" || params["security"] == "reality")
                    tls.put("server_name", params["sni"] ?: host)
                    tls.put("insecure", params["allowInsecure"] == "1")
                    outbound.put("tls", tls)
                    val transport = JSONObject()
                    transport.put("type", params["type"] ?: "tcp")
                    outbound.put("transport", transport)
                }
                link.startsWith("vmess://") -> {
                    val b64 = link.removePrefix("vmess://")
                    val json = String(Base64.getDecoder().decode(b64))
                    val o = JSONObject(json)
                    outbound.put("type", "vmess")
                    outbound.put("server", o.optString("add"))
                    outbound.put("server_port", o.optInt("port"))
                    outbound.put("uuid", o.optString("id"))
                    outbound.put("alter_id", o.optInt("aid"))
                    outbound.put("security", o.optString("scy", "auto"))
                    val tls = JSONObject()
                    tls.put("enabled", o.optString("tls") == "tls")
                    tls.put("server_name", o.optString("sni", o.optString("add")))
                    outbound.put("tls", tls)
                    val transport = JSONObject()
                    transport.put("type", o.optString("net", "tcp"))
                    outbound.put("transport", transport)
                }
                link.startsWith("trojan://") -> {
                    val uri = java.net.URI(link)
                    outbound.put("type", "trojan")
                    outbound.put("server", uri.host ?: "")
                    outbound.put("server_port", if (uri.port == -1) 443 else uri.port)
                    outbound.put("password", uri.userInfo ?: "")
                    val tls = JSONObject()
                    tls.put("enabled", true)
                    tls.put("server_name", uri.host ?: "")
                    outbound.put("tls", tls)
                }
                else -> {
                    outbound.put("type", "direct")
                }
            }
        } catch (e: Exception) {
            outbound.put("type", "direct")
        }

        val inbound = JSONObject()
        inbound.put("type", "tun")
        inbound.put("tag", "tun-in")
        inbound.put("address", "172.19.0.1/30")
        inbound.put("auto_route", true)
        inbound.put("strict_route", false)

        val config = JSONObject()
        config.put("log", JSONObject().put("level", "info"))
        config.put("inbounds", org.json.JSONArray().put(inbound))
        config.put("outbounds", org.json.JSONArray().put(outbound).put(JSONObject().put("type", "direct").put("tag", "direct")))
        config.put("route", JSONObject().put("final", outbound.optString("type", "direct")).put("auto_detect_interface", true))
        return config.toString()
    }

    override fun onDestroy() {
        try { libboxService?.close() } catch (_: Exception) {}
        try { pfd?.close() } catch (_: Exception) {}
        service = null
        super.onDestroy()
    }

    override fun onRevoke() {
        stopSelf()
    }
}

package com.example.uzztunnel

import android.net.VpnService
import android.content.Intent
import io.nekohasekai.libbox.*
import java.io.File
import java.util.Base64
import org.json.JSONObject

class UzzVpnService : VpnService() {
    companion object { var service: Service? = null }
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val link = intent?.getStringExtra("LINK") ?: return START_NOT_STICKY
        Thread {
            try {
                Libbox.setup(File(cacheDir, "libbox").absolutePath, File(filesDir, "work").absolutePath, File(cacheDir, "temp").absolutePath, false)
                val opts = ServiceOptions()
                opts.config = buildConfig(link)
                val svc = Libbox.newService(opts, object : PlatformInterface {
                    override fun autoDetectInterfaceControl(fd: Int) {}
                    override fun openTun(o: TunOptions): Int {
                        val b = Builder()
                        b.setSession("UzzTunnel")
                        b.addAddress("172.19.0.1", 30)
                        b.addDnsServer("8.8.8.8")
                        b.addRoute("0.0.0.0", 0)
                        b.setMtu(9000)
                        val pfd = b.establish() ?: return -1
                        return pfd.detachFd()
                    }
                    override fun usePlatformAutoDetectInterfaceControl(): Boolean = false
                    override fun useProcFS(): Boolean = false
                    override fun findConnectionOwner(a: Int, b: Int, c: Int, d: Int, e: Int): Long = -1
                    override fun packageNameByUid(uid: Int): String = ""
                    override fun usePlatformInterfaceControl(): Boolean = false
                    override fun writeLog(message: String) {}
                    override fun openURL(url: String) {}
                    override fun useSystemProxy(): Boolean = false
                })
                service = svc
                svc.start()
            } catch (e: Exception) { e.printStackTrace() }
        }.start()
        return START_STICKY
    }
    override fun onDestroy() { try { service?.close() } catch (e: Exception) {}; super.onDestroy() }

    private fun buildConfig(link: String): String {
        val b64 = link.removePrefix("vmess://")
        val vm = JSONObject(String(Base64.getDecoder().decode(b64)))
        val config = JSONObject()
        config.put("log", JSONObject().put("level", "info"))
        val outbounds = org.json.JSONArray()
        val vmess = JSONObject()
        vmess.put("type", "vmess")
        vmess.put("tag", "vmess")
        vmess.put("server", vm.optString("add"))
        vmess.put("server_port", vm.optInt("port"))
        vmess.put("uuid", vm.optString("id"))
        vmess.put("security", vm.optString("scy", "auto"))
        vmess.put("alter_id", vm.optInt("aid", 0))
        if (vm.optString("net") == "ws") {
            val t = JSONObject()
            t.put("type", "ws")
            t.put("path", vm.optString("path", "/"))
            val h = JSONObject(); h.put("Host", vm.optString("host"))
            t.put("headers", h)
            vmess.put("transport", t)
        }
        if (vm.optString("tls") == "tls") {
            val tls = JSONObject()
            tls.put("enabled", true)
            tls.put("server_name", vm.optString("sni", vm.optString("host")))
            tls.put("insecure", false)
            vmess.put("tls", tls)
        }
        outbounds.put(vmess)
        outbounds.put(JSONObject().put("type", "direct").put("tag", "direct"))
        outbounds.put(JSONObject().put("type", "block").put("tag", "block"))
        config.put("outbounds", outbounds)
        config.put("route", JSONObject().put("final", "vmess").put("auto_detect_interface", true))
        return config.toString()
    }
}

import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_v2ray_client/flutter_v2ray.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
void main() { runApp(UzzTunnelApp()); }

class UzzTunnelApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData.dark(), home: HomePage());
  }
}

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late V2ray v2ray;
  bool isConnected = false;
  bool isConnecting = false;
  bool _sengajaMati = false;
  String statusText = "VPN Terputus";
  List<String> links = [];
  int selected = 0;
  String pingText = "0 ms";
  String downText = "0 B/s";
  String upText = "0 B/s";
  String timeText = "00:00";
  Timer? _pingTimer;
  Timer? _timeTimer;
  int _connectedSeconds = 0;
  TextEditingController importCtrl = TextEditingController();

  Future<void> checkPing() async {
    try {
      final sw = Stopwatch()..start();
      final s = await Socket.connect('1.1.1.1', 80, timeout: Duration(seconds: 2));
      s.destroy();
      sw.stop();
      if (!mounted) return;
      setState(() { pingText = "${sw.elapsedMilliseconds} ms"; });
    } catch (_) {
      if (!mounted) return;
      setState(() { pingText = "0 ms"; });
    }
  }

  String get currentLink => links.isEmpty ? "" : links[selected];
  String get currentName {
    if (currentLink.isEmpty) return "Belum ada config";
    try {
      var p = V2ray.parseFromURL(currentLink);
      return p.remark.isNotEmpty ? p.remark : "Config ${selected+1}";
    } catch (_) {
      if (currentLink.startsWith("vmess://")) {
        try {
          var j = jsonDecode(utf8.decode(base64Decode(currentLink.replaceAll("vmess://", ""))));
          return j['ps'] ?? "VMESS";
        } catch (_) {}
      }
      return "Config ${selected+1}";
    }
  }

  // FIX 1: Format speed beneran dipake
  String _formatSpeed(dynamic v) {
    double b = double.tryParse(v.toString()) ?? 0;
    if (b < 1024) return "${b.toStringAsFixed(0)} B/s";
    if (b < 1024 * 1024) return "${(b / 1024).toStringAsFixed(1)} KB/s";
    return "${(b / 1024 / 1024).toStringAsFixed(2)} MB/s";
  }

  String _formatTime(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return "$m:$s";
  }

  void _startTimeTimer() {
    _timeTimer?.cancel();
    _connectedSeconds = 0;
    _timeTimer = Timer.periodic(Duration(seconds: 1), (_) {
      if (!mounted || !isConnected) return;
      setState(() {
        _connectedSeconds++;
        timeText = _formatTime(_connectedSeconds);
      });
    });
  }

  void _stopTimeTimer() {
    _timeTimer?.cancel();
    _connectedSeconds = 0;
    if (mounted) setState(() { timeText = "00:00"; });
  }

  @override
  void initState() {
    super.initState();
    _pingTimer = Timer.periodic(Duration(seconds: 3), (_) {
      if (isConnected) checkPing();
    });
    v2ray = V2ray(onStatusChanged: (status) {
      print("V2Ray status: ${status.state} up:${status.upload} down:${status.download} dur:${status.duration}");
      if (!mounted) return;
      String s = status.state.toString().toLowerCase();
      // FIX: Kalau sengaja dimatiin, abaikan status connecting/connected yang nyasar
      if (_sengajaMati && s.contains('connect')) return;
      setState(() {
        isConnected = s.contains("connected") && !s.contains("disconnected");
        isConnecting = s.contains("connecting");
        if (isConnected) {
          statusText = "VPN Terhubung";
          // FIX UTAMA: pake _formatSpeed, jangan toString mentah
          downText = _formatSpeed(status.download);
          upText = _formatSpeed(status.upload);
          // Kalau library ngasih duration, pake itu juga
          if (status.duration != null && status.duration.toString().isNotEmpty) {
            timeText = status.duration.toString();
          }
        } else if (isConnecting) {
          statusText = "Menghubungkan...";
        } else {
          statusText = "VPN Terputus";
          downText = "0 B/s"; upText = "0 B/s";
          _timeTimer?.cancel();
          timeText = "00:00";
        }
      });
    });
    _init();
  }

  @override
  void dispose() {
    _pingTimer?.cancel();
    _timeTimer?.cancel();
    super.dispose();
  }

  Future<void> _init() async {
    await v2ray.initialize(
      notificationIconResourceType: "mipmap",
      notificationIconResourceName: "ic_launcher",
    );
    final prefs = await SharedPreferences.getInstance();
    setState(() { links = prefs.getStringList("uzz_links") ?? []; });
    if (links.isEmpty) {
      links = ["vless://uuid@sg.example.com:443?encryption=none&security=tls&type=ws&host=sg.example.com&path=%2F#Alvaro"];
      prefs.setStringList("uzz_links", links);
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList("uzz_links", links);
  }

  Future<void> toggleConnect() async {
    if (isConnecting) return;
    if (isConnected) {
      _sengajaMati = true;
      setState(() { isConnected = false; isConnecting = false; statusText = "VPN Terputus"; downText = "0 B/s"; upText = "0 B/s"; });
      _stopTimeTimer();
      await v2ray.stopV2Ray();
      return;
    }
    if (currentLink.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Import config dulu!"))); return; }
    try {
      _sengajaMati = false;
      setState(() { isConnecting = true; statusText = "Menghubungkan..."; });
      V2RayURL parser = V2ray.parseFromURL(currentLink);
      bool perm = await v2ray.requestPermission();
      if (!perm) { setState(() { isConnecting = false; statusText = "Izin VPN ditolak"; }); return; }
      await v2ray.startV2Ray(
        remark: parser.remark,
        config: parser.getFullConfiguration(),
        proxyOnly: false,
        bypassSubnets: [],
      );
      _startTimeTimer();
    } catch (e) {
      setState(() { isConnecting = false; statusText = "Gagal: $e"; });
    }
  }
}
  void showImport() {
    showDialog(context: context, builder: (c) => AlertDialog(
      title: Text("Import Config"),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: importCtrl, maxLines: 5, decoration: InputDecoration(hintText: "Tempel vless:// / vmess:// / trojan://", border: OutlineInputBorder())),
        SizedBox(height: 10),
        ElevatedButton.icon(onPressed: () async { var d = await Clipboard.getData('text/plain'); if (d?.text != null) importCtrl.text = d!.text!; }, icon: Icon(Icons.paste), label: Text("Tempel dari Clipboard")),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text("Batal")),
        ElevatedButton(onPressed: () {
          var t = importCtrl.text.trim();
          if (t.isEmpty) return;
          try { V2ray.parseFromURL(t); } catch (e) {
            if (!t.startsWith("vmess://") && !t.startsWith("vless://") && !t.startsWith("trojan://")) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Link tidak valid"))); return;
            }
          }
          setState(() { links.add(t); selected = links.length - 1; });
          _save(); importCtrl.clear(); Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Config ditambahkan!")));
        }, child: Text("Import")),
      ],
    ));
  }

  void showServers() {
    showModalBottomSheet(context: context, builder: (c) => Container(padding: EdgeInsets.all(16), child: Column(mainAxisSize: MainAxisSize.min, children: [
      Text("Pilih Server (${links.length})", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      SizedBox(height: 10),
      ...List.generate(links.length, (i) {
        String name = "Config ${i+1}";
        try { name = V2ray.parseFromURL(links[i]).remark; } catch (_) {
          if (links[i].startsWith("vmess://")) { try { var j = jsonDecode(utf8.decode(base64Decode(links[i].replaceAll("vmess://", "")))); name = j['ps'] ?? name; } catch (_) {} }
        }
        return ListTile(leading: Icon(Icons.public, color: Colors.blue), title: Text(name), subtitle: Text(links[i].substring(0, links[i].length > 30 ? 30 : links[i].length)),trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          if (selected == i) Icon(Icons.check, color: Colors.green),
          IconButton(icon: Icon(Icons.delete, color: Colors.red), onPressed: () async {
            links.removeAt(i);
            if (selected >= links.length) selected = links.isEmpty ? 0 : 0;
            // FIX 2: key harus sama "uzz_links", bukan "servers"
            await _save();
            setState(() {});
            Navigator.pop(c);
            showServers();
          }),
        ]), onTap: () async { if (isConnected) await v2ray.stopV2Ray(); setState(() { selected = i; isConnected = false; statusText = "VPN Terputus"; }); Navigator.pop(context); });
      });}),
      if (links.isEmpty) Text("Belum ada config, import dulu"),
    ]),;})
  ),
  );                       
  }
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, title: Row(children: [Icon(Icons.shield, color: Color(0xFF4CAF50)), SizedBox(width: 8), Text("UZZ TUNNEL", style: TextStyle(fontWeight: FontWeight.bold))]), actions: [Icon(Icons.settings), SizedBox(width: 16)]),
      body: Padding(padding: EdgeInsets.all(16), child: Column(children: [
        Container(padding: EdgeInsets.all(10), decoration: BoxDecoration( color: Colors.black, borderRadius: BorderRadius.circular(16)), child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [_stat("Ping", pingText), _stat("Download", downText), _stat("Upload", upText), _stat("Time", timeText)])),
        SizedBox(height: 8),
        GestureDetector(onTap: isConnecting ? null : toggleConnect, child: Container(width: 110, height: 110, decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: isConnected ? [Color(0xFF0E7D32),Color(0xFF0E7D32)] : [Colors.grey.shade700, Colors.grey.shade900]), boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.4), blurRadius: 30)]), child: isConnecting ? CircularProgressIndicator(color: Colors.white) : Icon(Icons.power_settings_new, size: 60, color: Colors.white))),
        SizedBox(height: 6),
        Text(statusText, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isConnected ? Colors.green : isConnecting ? Colors.orange : Colors.red)),
        Text(isConnected ? "Terhubung ke $currentName" : "Ketuk tombol untuk menghubungkan", style: TextStyle(color: Colors.grey)),
        SizedBox(height: 8),
        Text(currentName, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
        SizedBox(height: 4),
        Text("Powered by Usmuni Alghazali", style: TextStyle(color: Colors.grey, fontSize: 12)),
        GestureDetector(onTap: () async {
          final uri = Uri.parse("https://wa.me/6285964078601");
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        },
          child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.network("https://cdn-icons-png.flaticon.com/512/733/733585.png", width: 20, height: 20),
            SizedBox(width: 4),
            Text ("085964078601", style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
          ],
        ),
          ),
        const SizedBox(height: 250),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 140,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: () { showImport(); },
                icon: Icon(Icons.download, color: Colors.white),
                label: Text('Import'),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
              ),
            ),
            SizedBox(width: 10),
            SizedBox(
              width: 140,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: () { showServers(); },
                icon: Icon(Icons.storage, color: Colors.white),
                // FIX 3: jumlah server dinamis, bukan (2) terus
                label: Text('Server (${links.length})'),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white),
              ),
            ),
          ],
        ),
        SizedBox(height: 10),
        Text("Versi 2.0.0", style: TextStyle(color: Colors.grey)),
      ],
      ),
      ));
  }
  Widget _stat(String l, String v) => Column(children: [Text(v, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)), Text(l, style: TextStyle(color: Colors.grey, fontSize: 12))]);
}

import 'dart:io';
import 'dart:convert';
import 'dart:math';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_v2ray_client/flutter_v2ray.dart';
import 'package:shared_preferences/shared_preferences.dart';
void main() {
  runApp(const UzzTunnelApp());
}

class UzzTunnelApp extends StatelessWidget {
  const UzzTunnelApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: const Color(0xFF0A0A0A)),
      home: const HomePage(),
    );
  }
}

class ConfigItem {
  String name;
  String link;
  int ping;
    ConfigItem({required this.name, required this.link, this.ping = 0});
    Map<String, dynamic> toJson() => {
        'name': name,
        'link': link,
        'ping': ping,
      };

  factory ConfigItem.fromJson(Map<String, dynamic> json) {
    return ConfigItem(
      name: json['name'] ?? '',
      link: json['link'] ?? '',
      ping: json['ping'] ?? 0,
    );
  }
  }

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool isConnected = false;
  int selectedIndex = 0;
  int up = 0;
  int down = 0;
  int seconds = 0;
int ping = 0;
Timer? timer;
  List<ConfigItem> configs = [];
late final V2ray v2ray;
    @override
  void initState() {
    super.initState();
        _loadConfigs();
    v2ray = V2ray(onStatusChanged: (status) {
  if (!mounted) return;
  setState(() {
    final s = status.state.toLowerCase();
    if (s == 'connected') {
      isConnected = true;
      timer?.cancel();
      timer = Timer.periodic(Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {
          seconds++;
        });
      });
    } else if (s == 'disconnected') {
      isConnected = false;
      timer?.cancel();
      up = 0;
      down = 0;
      seconds = 0;
      ping = 0;
    }
    up = status.uploadSpeed;
    down = status.downloadSpeed;
  });
    }
Future<void> startVpn() async {
  if (configs.isEmpty) return;
  try {
    await v2ray.initialize();
    final parser = V2ray.parseFromURL(configs[selectedIndex].link);
    if (await v2ray.requestPermission()) {
      await v2ray.startV2Ray(
        config: parser.getFullConfiguration(),
        proxyOnly: false,
        remark: 'Xray VPN',
      );
    }
  } catch (e) {
    print("Gagal start VPN: $e");
  }
}

Future<void> stopvpn() async {
  try {
    await v2ray.stopV2Ray();
    setState(() { isConnected = false; });
  } catch (e) {
    print("Gagal stop VPN: $e");
  }
}

  String formatTime(int s) {
    final h = (s ~/ 3600).toString().padLeft(2, '0');
    final m = ((s % 3600) ~/ 60).toString().padLeft(2, '0');
    final sec = (s % 60).toString().padLeft(2, '0');
    return "$h:$m:$sec";
  }

  String formatSpeed(int kb) {
    if (kb < 1024) return "$kb KB/s";
    return "${(kb / 1024).toStringAsFixed(1)} MB/s";
  }

  void toggleConnect() async {
  if (!isConnected) {
    await startVpn();
    if (isConnected) {
      timer = Timer.periodic(const Duration(seconds: 1), (_) {
        setState(() => seconds++);
      });
    }
  } else {
    await stopvpn();
    timer?.cancel();
    
    setState(() { seconds = 0; up = 0; down = 0; });
  }
  }
           
void showAddDialog() {
  final linkCtrl = TextEditingController();
  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: const Color(0xFF1A1A1A),
      title: const Text("Import Config", style: TextStyle(color: Colors.white)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: linkCtrl,
            maxLines: 5,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: "Tempel vless:// / vmess:// / trojan://",
              hintStyle: TextStyle(color: Colors.white54),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () async {
                final data = await Clipboard.getData(Clipboard.kTextPlain);
                if (data?.text != null) linkCtrl.text = data!.text!;
              },
              child: const Text("Tempel dari Clipboard"),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal")),
        ElevatedButton(
          onPressed: () {
            final link = linkCtrl.text.trim();
            if (link.isNotEmpty) {
              String name = "Config ${configs.length + 1}";
              if (link.contains("#")) {
                final n = Uri.decodeComponent(link.split("#").last);
                if (n.isNotEmpty) name = n;
              } else if (link.startsWith("vmess://")) {
                try {
                  final jsonStr = utf8.decode(base64.decode(base64.normalize(link.substring(8))));
                  final ps = jsonDecode(jsonStr)["ps"];
                  if (ps != null && ps.toString().isNotEmpty) name = ps.toString();
                } catch (_) {}
              }
              setState(() => configs.add(ConfigItem(name: name, link: link)));
              _saveConfigs();
              Navigator.pop(context);
            }
          },
          child: const Text("Import"),
        ),
      ],
    ),
  );
}
    Future<void> _saveConfigs() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setStringList(
    'saved_configs',
    configs.map((c) => jsonEncode(c.toJson())).toList(),
  );
    }

Future<void> _loadConfigs() async {
  final prefs = await SharedPreferences.getInstance();
  final saved = prefs.getStringList('saved_configs');
  if (saved != null) {
    setState(() {
      configs = saved
          .map((s) => ConfigItem.fromJson(jsonDecode(s)))
          .toList();
    });
  }
}
void refreshPing() async {
  for (var c in configs) {
    final stopwatch = Stopwatch()..start();
    try {
      String host = '';
      int port = 443;
      if (c.link.startsWith('vmess://')) {
        final b64 = c.link.substring(8);
        final norm = b64.padRight((b64.length + 3) ~/ 4 * 4, '=');
        final jsonStr = utf8.decode(base64Decode(norm));
        final j = jsonDecode(jsonStr);
        host = j['add'] ?? '';
        port = int.tryParse('${j['port']}') ?? 443;
      } else {
        final uri = Uri.tryParse(c.link);
        if (uri != null && uri.host.isNotEmpty) {
          host = uri.host;
          port = uri.hasPort ? uri.port : 443;
        } else {
          final match = RegExp(r'@([^:/#]+)').firstMatch(c.link);
          host = match?.group(1) ?? '';
        }
      }
      if (host.isEmpty) throw Exception('no host');
      final socket = await Socket.connect(host, port, timeout: Duration(seconds: 3));
      socket.destroy();
      stopwatch.stop();
      c.ping = stopwatch.elapsedMilliseconds;
    } catch (_) {
      c.ping = 999;
    }
  setState(() {});
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ping diperbarui')));
}

  Widget _stat(String label, String value) {
  return Column(
    children: [
      Text(label, style: TextStyle(color: Colors.white70, fontSize: 11)),
      SizedBox(height: 4),
      Text(value, style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
    ],
  );
  }
  String formatSpeed(int bytes) {
  if (bytes < 1024) return "$bytes B/s";
  if (bytes < 1024 * 1024) return "${(bytes / 1024).toStringAsFixed(1)} KB/s";
  return "${(bytes / 1024 / 1024).toStringAsFixed(1)} MB/s";
}

String formatTime(int totalSeconds) {
  final h = totalSeconds ~/ 3600;
  final m = (totalSeconds % 3600) ~/ 60;
  final s = totalSeconds % 60;
  if (h > 0) {
    return "${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}";
  }
  return "${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}";
}
  
  @override
  Widget build(BuildContext context) {
    final selected = configs.isNotEmpty ? configs[selectedIndex] : null;
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      body: SafeArea(
        child: Column(
          children: [
            // HEADER
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("UZZ TUNNEL", style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
                  InkWell(
                    onTap: refreshPing,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: const Color(0xFF1A1A1A), borderRadius: BorderRadius.circular(8)),
                      child: const Icon(Icons.refresh, color: Colors.white, size: 22),
                    ),
                  ),
                ],
              ),
            ),
            // STATUS CARD
            Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: const Color(0xFF151515), borderRadius: BorderRadius.circular(16)),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start, 
                        children: [
                          Row(
                            children: [
                              Container(width: 10, height: 10, decoration: BoxDecoration(color: isConnected ? Colors.green : Colors.grey, shape: BoxShape.circle)),
                              const SizedBox(width: 8),
                              Text(isConnected ? "Connected" : "Disconnected", style: TextStyle(color: isConnected ? Colors.green : Colors.grey, fontSize: 20, fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(selected?.name ?? "-", style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          const Text("No internet connection", style: TextStyle(color: Colors.grey, fontSize: 13)),
                        ],
                      ),
                      GestureDetector(
                        onTap: toggleConnect,
                        child: Container(
                          width: 72, height: 72,
                          decoration: BoxDecoration(color: isConnected ? Colors.green : const Color(0xFF2A2A2A), shape: BoxShape.circle),
                          child: const Icon(Icons.power_settings_new, color: Colors.white, size: 36),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(color: Color(0xFF2A2A2A), height: 1),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _stat("UP", isConnected ? formatSpeed(up) : "0 KB/s"),
                      _stat("DOWN", isConnected ? formatSpeed(down) : "0 KB/s"),
                      _stat("TIME", formatTime(seconds)),
                    ],
                  ),
                ],
              ),
            ),
            // LIST
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: configs.length,
                itemBuilder: (context, i) {
                  final c = configs[i];
                  final isSel = i == selectedIndex;
                  return GestureDetector(
                    onTap: () => setState(() => selectedIndex = i),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF151515),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: isSel ? Colors.green.withOpacity(0.6) : Colors.transparent, width: 1),
                      ),
                      child: Row(
                        children: [
                          Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFF2A2A2A), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.public, color: Colors.white, size: 22)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(c.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(c.ping == null ? "-- ms" : "${c.ping} ms", style: TextStyle(color: Colors.grey.shade400, fontSize: 13)),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                configs.removeAt(i);
                                if (selectedIndex >= configs.length) selectedIndex = 0;
                              });
                            },
                            child: Container(padding: const EdgeInsets.all(7), decoration: BoxDecoration(color: Colors.red.withOpacity(0.15), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.delete, color: Colors.red, size: 20)),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: showAddDialog,
        backgroundColor: const Color(0xFF7B2FF7),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: const Icon(Icons.add, color: Colors.white, size: 30),
      ),
    );
  }
}
  


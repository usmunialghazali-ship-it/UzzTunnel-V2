import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
  Timer? timer;
  Timer? trafficTimer;

    static const platform = MethodChannel('uzztunnel/vpn');

  Future<void> startVpn() async {
    try {
      await platform.invokeMethod('startVpn', {
        'config': configs[selectedIndex].link,
      });
    } catch (e) {
      print("Gagal start VPN: $e");
    }
  }

  Future<void> stopVpn() async {
    try {
      await platform.invokeMethod('stopVpn');
    } catch (e) {
      print("Gagal stop VPN: $e");
    }
  }

  List<ConfigItem> configs = [
    ConfigItem(name: "MERY", link: "vmess:// eyJhZGRyZXNzIjoiMTk0LjE1OC4xNjcuNDgiLCJhaWQiOiIwIiwiaWQiOiJkZjk0NDVlNS02MjQwLTRhYmUtODU2ZS04OTNkYTIwYzI1OGEiLCJuZXQiOiJ3cyIsInBhdGgiOiIva2F5YSIsInBvcnQiOiI0NDMiLCJwcyI6Ik1FUlkiLCJzY3kiOiJhdXRvIiwic25pIjoiYW1kLmJpdC5seSIsInRscyI6IndzIiwidHlwZSI6Im5vbmUiLCJ2IjoiMiJ9", ping: 0),
  ];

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
  setState(() => isConnected = !isConnected);
  if (isConnected) {
    await startVpn();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => seconds++);
    });
  } else {
    await stopVpn();
    timer?.cancel();
    trafficTimer?.cancel();
    setState(() { seconds = 0; up = 0; down = 0; });
  }
  }
          void toggleConnect() async {
  setState(() => isConnected = !isConnected);
  if (isConnected) {
    await startVpn();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => seconds++);
    });
  } else {
    await stopVpn();
    timer?.cancel();
    trafficTimer?.cancel();
    setState(() { seconds = 0; up = 0; down = 0; });
  }
} // <- ini baris 93, berhenti di sini

  void showAddDialog() {
    final nameCtrl = TextEditingController();
    final linkCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: const Text("Tambah Config", style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(hintText: "Nama, contoh: MERY", hintStyle: TextStyle(color: Colors.grey))),
            const SizedBox(height: 12),
            TextField(controller: linkCtrl, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(hintText: "vmess:// / vless:// ...", hintStyle: TextStyle(color: Colors.grey))),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF7B2FF7)),
            onPressed: () {
              if (nameCtrl.text.isNotEmpty && linkCtrl.text.isNotEmpty) {
                setState(() => configs.add(ConfigItem(name: nameCtrl.text, link: linkCtrl.text, ping: Random().nextInt(100) + 20)));
                Navigator.pop(context);
              }
            },
            child: const Text("Simpan"),
          ),
        ],
      ),
    );
  }

  void refreshPing() {
    setState(() {
      for (var c in configs) { c.ping = Random().nextInt(150) + 10; }
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Ping diperbarui")));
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
                                const SizedBox(height: 4),
                                Text(c.link.length > 32 ? "${c.link.substring(0, 32)}..." : c.link, style: const TextStyle(color: Colors.grey, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text("-- ms", style: TextStyle(color: Colors.grey.shade400, fontSize: 13)),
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

  Widget _stat(String label, String value) {
    return Column(children: [Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)), const SizedBox(height: 4), Text(value, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold))]);
  }
}

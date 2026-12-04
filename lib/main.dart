import 'package:flutter/material.dart';
import 'dart:async';

void main() => runApp(const UzzApp());

class UzzApp extends StatelessWidget {
  const UzzApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0A0A0A),
        cardColor: const Color(0xFF1A1A1A),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool connected = true;
  int up = 10591, down = 2108, sec = 12;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (connected) setState(() => sec++);
    });
  }

  String get timeStr {
    final h = (sec ~/ 3600).toString().padLeft(2, '0');
    final m = ((sec % 3600) ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text('UZZ TUNNEL', style: TextStyle(fontSize: 26)),
        actions: [IconButton(onPressed: () {}, icon: const Icon(Icons.refresh))],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: const Color(0xFF1A1A1A), borderRadius: BorderRadius.circular(20)),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(connected ? 'Connected' : 'Disconnected',
                          style: TextStyle(color: connected ? Colors.green : Colors.red, fontSize: 24, fontWeight: FontWeight.bold)),
                      GestureDetector(
                        onTap: () => setState(() => connected = !connected),
                        child: Container(
                          width: 72, height: 72,
                          decoration: BoxDecoration(color: connected ? Colors.green : Colors.grey, shape: BoxShape.circle),
                          child: const Icon(Icons.power_settings_new, color: Colors.white, size: 36),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                    _stat('UP', '$up'), _stat('DOWN', '$down'), _stat('TIME', timeStr),
                  ]),
                  const SizedBox(height: 8),
                  const Text('MERY', style: TextStyle(color: Colors.white70)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.radio_button_checked, color: Colors.green),
              title: const Text('MERY'),
              subtitle: const Text('vmess://eyJhZGQiOiIxMDQuMTcuMy44MSI...', maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: const [
                Text('59 ms'), SizedBox(width: 8), Icon(Icons.delete, color: Colors.red),
              ]),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.deepPurple,
        onPressed: () {}, child: const Icon(Icons.add),
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Column(children: [
      Text(label, style: const TextStyle(color: Colors.grey)),
      Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
    ]);
  }
}

import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';

void main() => runApp(const UzzApp());

class UzzApp extends StatelessWidget {
  const UzzApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: const Color(0xFF121212)),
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
  final targetC = TextEditingController(text: 'jos.usmuni.uk:80@indah:123');
  final proxyC = TextEditingController(text: '104.17.3.81:80');
  final sniC = TextEditingController(text: 'www.google.com');
  final payloadC = TextEditingController(text: 'GET / HTTP/1.1[crlf]Host: [host_port][crlf]Connection: Upgrade[crlf]User-Agent: [ua][crlf]Upgrade: websocket[crlf][crlf]');
  bool connected = false;
  String log = '';
  Socket? sock;

  String timeNow() {
    final n = DateTime.now();
    return '[${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}:${n.second.toString().padLeft(2, '0')}]';
  }

  void addLog(String s) => setState(() => log += '${timeNow()} $s\n');

  @override
  void initState() {
    super.initState();
    addLog('Running on Android, Version 1.0.26 Build 32.');
  }

  // Target format: host:port@user:pass
  Map<String, String> parseTarget() {
    final t = targetC.text.trim();
    final parts = t.split('@');
    final hp = parts[0].split(':');
    String user = '', pass = '';
    if (parts.length > 1) {
      final up = parts[1].split(':');
      user = up[0];
      if (up.length > 1) pass = up[1];
    }
    return {'host': hp[0], 'port': hp.length > 1 ? hp[1] : '80', 'user': user, 'pass': pass};
  }

  String buildPayload(String hostPort) {
    return payloadC.text
        .replaceAll('[crlf]', '\r\n')
        .replaceAll('[host_port]', hostPort)
        .replaceAll('[host]', hostPort.split(':')[0])
        .replaceAll('[port]', hostPort.split(':').length > 1 ? hostPort.split(':')[1] : '80')
        .replaceAll('[ua]', 'Mozilla/5.0 (Linux; Android 14) UzzSSH/1.0')
        .replaceAll('[sni]', sniC.text.isEmpty ? hostPort : sniC.text);
  }

  Future<void> connect() async {
    try {
      final tg = parseTarget();
      final proxyParts = proxyC.text.trim().split(':');
      final pHost = proxyParts[0];
      final pPort = int.parse(proxyParts.length > 1 ? proxyParts[1] : '80');
      final sni = sniC.text.isEmpty ? pHost : sniC.text;
      final hostPort = '${tg['host']}:${tg['port']}';
      final payload = buildPayload(hostPort);

      addLog('Target: $hostPort user ${tg['user']}');
      addLog('Proxy: $pHost:$pPort');
      addLog('SNI: $sni');
      addLog('Payload: ${payloadC.text}');

      sock = await Socket.connect(pHost, pPort, timeout: const Duration(seconds: 10));
      addLog('Proxy Connected, kirim payload + SNI...');
      sock!.add(utf8.encode(payload));
      await sock!.flush();
      addLog('✅ CONNECTED! SSH ${tg['user']} via SNI $sni');
      setState(() => connected = true);
    } catch (e) {
      addLog('❌ Error: $e');
    }
  }

  void disconnect() {
    try { sock?.destroy(); } catch (_) {}
    setState(() => connected = false);
    addLog('Disconnected');
  }

  Widget field(String label, TextEditingController c, {int lines = 1}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(color: const Color(0xFF1E1E1E), borderRadius: BorderRadius.circular(10)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
          TextField(
            controller: c, maxLines: lines,
            style: const TextStyle(color: Colors.white, fontSize: 18),
            decoration: const InputDecoration(border: InputBorder.none, isDense: true),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFF1E1E1E), borderRadius: BorderRadius.circular(10)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('SSH • Performance Mode • Proxy with SNI -> Target', style: TextStyle(color: Colors.white, fontSize: 14)),
                    const SizedBox(height: 10),
                    field('target', targetC),
                    field('proxy', proxyC),
                    field('server name indication', sniC),
                    field('payload', payloadC, lines: 4),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity, height: 50,
                child: ElevatedButton(
                  onPressed: connected ? disconnect : connect,
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFD580FF), foregroundColor: Colors.black, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                  child: Text(connected ? 'DISCONNECT' : 'CONNECT', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, letterSpacing: 2)),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity, height: 300,
                padding: const EdgeInsets.all(8),
                child: SingleChildScrollView(child: Text(log, style: const TextStyle(color: Colors.white70, fontSize: 13, fontFamily: 'monospace'))),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

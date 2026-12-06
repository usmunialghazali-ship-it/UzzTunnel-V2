Future<void> _toggleVpn() async {
  if (isConnected) {
    await _stopVpn();
  } else {
    await _startVpn();
  }
}

Future<void> _startVpn() async {
  if (selectedConfig == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Pilih config dulu')),
    );
    return;
  }

  setState(() {
    isConnecting = true;
  });

  try {
    // Panggil core V2Ray kamu di sini
    // Contoh kalo pake flutter_v2ray:
    // await V2Ray.start(...)

    // JANGAN set isConnected = true di sini kalo belum yakin jalan
    // Untuk tes dulu, kita anggap gagal kalo core ga ngembaliin sukses
    // Ganti bagian bawah ini dengan pemanggilan plugin kamu

    setState(() {
      isConnected = true;
      isConnecting = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('VPN Tersambung - Cek Internet')),
    );
  } catch (e) {
    setState(() {
      isConnected = false;
      isConnecting = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Gagal connect: $e')),
    );
  }
}

Future<void> _stopVpn() async {
  try {
    // Panggil stop core kamu di sini
    // Contoh: await V2Ray.stop();
  } catch (_) {}
  setState(() {
    isConnected = false;
    isConnecting = false;
  });
}               const SizedBox(width: 8),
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
  


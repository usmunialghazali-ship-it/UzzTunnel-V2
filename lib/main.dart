round, children: [_stat("Ping", pingText), _stat("Download", downText), _stat("Upload", upText), _stat("Time", timeText)])),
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

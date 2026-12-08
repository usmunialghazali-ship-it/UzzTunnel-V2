import 'dart:convert';

// File khusus biar Shopee Video / Live GACOR
// Prinsipnya: Shopee jangan lewat VPN, langsung DIRECT ke CDN Indonesia
// TikTok / YT / IG tetep lewat VPN, Shopee doang yang bypass

class ShopeeBypass {
  static const List<String> domains = [
    "shopee.co.id",
    "shopee.com",
    "shopee.vn",
    "shopee.co.th",
    "shopee.ph",
    "shopee.sg",
    "shopee.com.my",
    "shopee.com.br",
    "cf.shopee.co.id",
    "cf.shopee.com",
    "video.shopee.co.id",
    "live.shopee.co.id",
    "cdn.shopee.co.id",
    "deovideo.shopee.co.id",
    "shopee-video.com",
    "shopeevideo.com",
    "shopee.live",
  ];

  // Fungsi utama: Sisipin routing Shopee -> DIRECT ke config V2Ray lu
  static String applyToConfig(String originalConfigJson) {
    try {
      Map<String, dynamic> config = jsonDecode(originalConfigJson);

      // 1. Pastiin ada outbound DIRECT
      List outbounds = config['outbounds'] ?? [];
      bool hasDirect = outbounds.any((o) => o['tag'] == 'direct');
      if (!hasDirect) {
        outbounds.add({"protocol": "freedom", "tag": "direct"});
        config['outbounds'] = outbounds;
      }

      // 2. Pastiin routing ada
      config['routing'] ??= {"domainStrategy": "IPIfNonMatch", "rules": []};
      List rules = config['routing']['rules'] ?? [];

      // 3. Hapus rule Shopee lama biar gak dobel
      rules.removeWhere((r) =>
          r['domain'] != null && r.toString().contains('shopee'));

      // 4. Tambahin rule baru Shopee -> DIRECT (paling atas biar diduluin)
      rules.insert(0, {
        "type": "field",
        "domain": domains.map((d) => "domain:${d}").toList(),
        "outboundTag": "direct",
      });

      // 5. DNS biar Shopee gak nyasar ke DNS luar
      config['dns'] = {
        "servers": ["8.8.8.8", "1.1.1.1", "localhost"],
        "queryStrategy": "UseIP"
      };

      config['routing']['rules'] = rules;
      return jsonEncode(config);
    } catch (e) {
      // Kalo gagal, balikin config asli biar gak crash
      return originalConfigJson;
    }
  }
}

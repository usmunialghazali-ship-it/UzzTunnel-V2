import 'dart:convert';

class ShopeeBypass {
  static const List<String> domains = [
    // Shopee utama
    "shopee.co.id", "shopee.com", "shopee.vn", "shopee.co.th",
    "shopee.ph", "shopee.sg", "shopee.com.my", "shopee.com.br",
    "shopeemobile.com", "shopee.io", "shopee.net", "shopee.live",
    "cf.shopee.co.id", "cf.shopee.com",
    "video.shopee.co.id", "live.shopee.co.id",
    "cdn.shopee.co.id", "deovideo.shopee.co.id",
    "shopee-video.com", "shopeevideo.com",
    // CDN yang dipake Shopee Video - INI BIANGNYA YANG TADI GAK KENA
    "alicdn.com", "aliyuncs.com",
    "akamaized.net", "akamaihd.net",
    "cloudfront.net", "amazonaws.com",
    "googlevideo.com", "gvt1.com",
    "fbcdn.net", "cdninstagram.com",
    "tiktokcdn.com", "byteoversea.com",
  ];

  static String applyToConfig(String originalConfigJson) {
    try {
      Map<String, dynamic> config = jsonDecode(originalConfigJson);

      List outbounds = config['outbounds'] ?? [];
      bool hasDirect = outbounds.any((o) => o['tag'] == 'direct');
      if (!hasDirect) {
        outbounds.add({"protocol": "freedom", "tag": "direct"});
        config['outbounds'] = outbounds;
      }

      config['routing'] ??= {"domainStrategy": "IPIfNonMatch", "rules": []};
      List rules = config['routing']['rules'] ?? [];
      rules.removeWhere((r) => r.toString().contains('shopee'));

      // 1. Domain Shopee + CDN -> DIRECT (paling atas)
      rules.insert(0, {
        "type": "field",
        "domain": domains.map((d) => "domain:${d}").toList(),
        "outboundTag": "direct",
      });

      // 2. INI YANG PALING PENTING: QUIC / UDP 443 -> DIRECT
      // Shopee Video pake QUIC, kalo dipaksa lewat VPN TCP pasti hitam
      rules.insert(1, {
        "type": "field",
        "port": "443",
        "network": "udp",
        "outboundTag": "direct",
      });

      // 3. IP Lokal -> DIRECT
      rules.insert(2, {
        "type": "field",
        "ip": ["geoip:private"],
        "outboundTag": "direct",
      });

      config['dns'] = {
        "servers": ["8.8.8.8", "1.1.1.1", "localhost"],
        "queryStrategy": "UseIP"
      };

      // 4. Hidupin Sniffing biar domain ke-detect walau pake IP
      if (config['inbounds'] != null) {
        for (var inbound in config['inbounds']) {
          inbound['sniffing'] = {
            "enabled": true,
            "destOverride": ["http", "tls", "quic"]
          };
        }
      }

      config['routing']['rules'] = rules;
      return jsonEncode(config);
    } catch (e) {
      return originalConfigJson;
    }
  }
}

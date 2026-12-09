import 'dart:convert';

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
    "shopeemobile.com",
    "deo.shopeemobile.com",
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
      config['routing'] ??= {"domainStrategy": "IPIfNonmatch", "rules": []};
      List rules = config['routing']['rules'] ?? [];
      rules.removeWhere((r) =>
          r['domain'] != null && r.toString().contains('shopee'));
      rules.insert(0, {
        "type": "field",
        "domain": domains.map((d) => "domain:${d}").toList(),
        "outboundTag": "direct",
      });
      config['dns'] = {
        "servers": ["8.8.8.8", "1.1.1.1", "lokalhost" ],
        "queryStrategy": "UseIP"
      };
      config['routing']['rules'] = rules;
      return jsonEncode(config);
    } catch (e) {
      return originalConfigJson;
    }
  }
}

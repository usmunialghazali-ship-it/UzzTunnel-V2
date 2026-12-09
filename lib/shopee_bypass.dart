import 'dart:convert';
class ShopeeBypass {
  static const List<String> domains = [
    "shopeevideo.com",
    "video.shopee.co.id",
    "video.shopee.com",
    "cdn.shopee.co.id",
    "cdn.shopee.com",
    "byteoversea.com",
    "ttcdn.net",
    "bytecdn.net",
  ];

  static String applyToConfig(String configJson) {
    try {
      Map<String, dynamic> config = jsonDecode(configJson);
      config['outbounds'] ??= [];
      bool hasDirect = false;
      for (var o in config['outbounds']) {
        if (o['tag'] == 'direct') hasDirect = true;
      }
      if (!hasDirect) {
        config['outbounds'].add({"protocol": "freedom", "tag": "direct"});
      }
      config['routing'] ??= {"domainStrategy": "IPIfNonMatch", "rules": []};
      var rules = config['routing']['rules'] as List;
      rules.insert(0, {
        "type": "field",
        "domain": domains,
        "outboundTag": "direct",
      });
      return jsonEncode(config);
    } catch (e) {
      return configJson;
    }
  }
}

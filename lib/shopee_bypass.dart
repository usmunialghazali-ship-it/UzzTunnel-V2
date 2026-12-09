import 'dart:convert';

String applyShopeeBypass(String configJson) {
  try {
    final config = jsonDecode(configJson) as Map<String, dynamic>;
    final routing = (config['routing'] as Map<String, dynamic>?) ?? {};
    final rules = (routing['rules'] as List?)?.toList() ?? [];

    rules.insert(0, {
      "type": "field",
      "domain": [
        "domain:shopee.co.id",
        "domain:shopee.com",
        "domain:shopee.sg",
        "domain:shopee.co.th",
        "domain:shopee.vn",
        "domain:shopee.ph",
        "domain:shopee.com.my",
        "domain:shopee.tw",
        "domain:shopee.co.kr",
        "domain:shopeeid.com",
        "domain:shopee-video.com",
        "domain:cdn.shopee.co.id",
        "domain:cf.shopee.co.id",
      ],
      "outboundTag": "direct",
    });

    routing['rules'] = rules;
    config['routing'] = routing;
    return jsonEncode(config);
  } catch (_) {
    return configJson;
  }
}

import 'dart:convert';

dynamic applyShopeeBypass(dynamic parser) {
  try {
    String jsonStr = parser.getFullConfiguration();
    Map<String, dynamic> config = jsonDecode(jsonStr);

    // Domain Shopee Video yang harus langsung, gak lewat VPN
    List<String> shopeeDomains = [
      'shopee.co.id',
      'shopee.com',
      'shopee-video.com',
      'cdn.shopee.com',
      'video.shopee.com',
    ];

    // Bikin routing baru
    Map<String, dynamic> routing = {};
    if (config['routing'] != null) {
      routing = Map<String, dynamic>.from(config['routing']);
    }

    List<dynamic> rules = [];
    if (routing['rules'] != null) {
      rules = List<dynamic>.from(routing['rules']);
    }

    // Tambahin rule bypass Shopee di paling atas
    rules.insert(0, {
      'type': 'field',
      'domain': shopeeDomains,
      'outboundTag': 'direct',
    });

    routing['rules'] = rules;
    config['routing'] = routing;

    String newJson = jsonEncode(config);

    // Balikin parser baru yang udah di-bypass
    return _BypassedParser(parser, newJson);
  } catch (_) {
    return parser;
  }
}

class _BypassedParser {
  final dynamic _original;
  final String _newConfig;
  _BypassedParser(this._original, this._newConfig);

  get remark => _original.remark;
  String getFullConfiguration() => _newConfig;
}

class ShopeeBypass {
  static String applyToConfig(String configJson) {
    return configJson;
  }
}

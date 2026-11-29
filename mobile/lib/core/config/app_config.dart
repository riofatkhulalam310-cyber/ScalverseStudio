import 'package:flutter/foundation.dart';

class AppConfig {
  static const String appName = 'Scaleverse Studio';
  static const String tagline = 'Collect Your Universe.';

  static const String _envApiBaseUrl = String.fromEnvironment('API_BASE_URL');

  static String get apiBaseUrl {
    if (_envApiBaseUrl.isNotEmpty) {
      return _envApiBaseUrl;
    }
    return kIsWeb
        ? 'http://127.0.0.1:8000/api/v1'
        : 'http://10.0.2.2:8000/api/v1';
  }

  /// Customer Support WhatsApp
  static const String whatsappPhone = '6285198257690';
  static const String whatsappDisplayPhone = '+62 851-9825-7690';
  static const String whatsappDefaultMessage =
      'Halo Scaleverse Studio, saya ingin bertanya mengenai produk atau pesanan saya.';

  static Uri whatsappUri({String? customMessage}) {
    final message = Uri.encodeComponent(customMessage ?? whatsappDefaultMessage);
    return Uri.parse('https://wa.me/$whatsappPhone?text=$message');
  }
}

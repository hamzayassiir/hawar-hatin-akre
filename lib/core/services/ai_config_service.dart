import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

class AiConfigService {
  AiConfigService._();

  // کلیلی یەدەگ (ئەگەر لە ئەدمینەوە هێشتا دانەنرابێت)
  static const String fallbackApiKey = '';

  static String? _cachedKey;
  static String? _cachedModel;

  // ڕیزبەندی مۆدێلە جێگیر و خێراکان (دوور لە مۆدێلی تاقیکاری کە 503 دەدەن)
  static const List<String> _preferredModels = [
    'models/gemini-2.5-flash',
    'models/gemini-2.0-flash',
    'models/gemini-2.0-flash-lite',
    'models/gemini-1.5-flash',
  ];

  static Future<String> getApiKey() async {
    if (_cachedKey != null && _cachedKey!.isNotEmpty) return _cachedKey!;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('app_config')
          .doc('ai')
          .get();
      final remoteKey = '${doc.data()?['geminiApiKey'] ?? ''}'.trim();
      if (remoteKey.isNotEmpty) {
        _cachedKey = remoteKey;
        return remoteKey;
      }
    } catch (_) {}
    return fallbackApiKey.trim();
  }

  static void clearCache() {
    _cachedKey = null;
    _cachedModel = null;
  }

  static Future<String?> findBestModel(String apiKey) async {
    if (_cachedModel != null) return _cachedModel;

    try {
      final res = await http
          .get(
            Uri.parse(
              'https://generativelanguage.googleapis.com/v1beta/models?key=$apiKey',
            ),
          )
          .timeout(const Duration(seconds: 10));

      if (res.statusCode != 200) {
        _cachedModel = _preferredModels.first;
        return _cachedModel;
      }

      final models = (jsonDecode(res.body)['models'] as List?) ?? [];
      final availableNames = <String>[];

      for (final m in models) {
        final name = '${m['name'] ?? ''}';
        final lower = name.toLowerCase();
        final methods =
            List<String>.from(m['supportedGenerationMethods'] ?? []);

        final isNonText = lower.contains('tts') ||
            lower.contains('audio') ||
            lower.contains('image') ||
            lower.contains('imagen') ||
            lower.contains('veo') ||
            lower.contains('embedding') ||
            lower.contains('aqa');

        if (methods.contains('generateContent') && !isNonText) {
          availableNames.add(name);
        }
      }

      // ١. سەرەتا گەڕان بەدوای مۆدێلە جێگیرەکان بەپێی ڕیزبەندی
      for (final preferred in _preferredModels) {
        if (availableNames.contains(preferred)) {
          _cachedModel = preferred;
          return preferred;
        }
      }

      // ٢. هەر مۆدێلێکی flash کە تاقیکاری (exp/preview) نەبێت
      for (final name in availableNames) {
        final lower = name.toLowerCase();
        if (lower.contains('gemini') &&
            lower.contains('flash') &&
            !lower.contains('exp') &&
            !lower.contains('preview')) {
          _cachedModel = name;
          return name;
        }
      }

      // ٣. یەدەگی کۆتایی
      _cachedModel =
          availableNames.isNotEmpty ? availableNames.first : _preferredModels.first;
      return _cachedModel;
    } catch (_) {
      _cachedModel = _preferredModels.first;
      return _cachedModel;
    }
  }
}
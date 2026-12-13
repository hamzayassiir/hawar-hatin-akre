import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

class AiConfigService {
  AiConfigService._();

  // کلیلی یەدەگ (ئەگەر لە ئەدمینەوە هێشتا دانەنرابێت)
  static const String fallbackApiKey = '';

  static String? _cachedKey;
  static String? _cachedModel;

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
    final res = await http.get(
      Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models?key=$apiKey',
      ),
    );
    if (res.statusCode != 200) return null;

    final models = (jsonDecode(res.body)['models'] as List?) ?? [];
    String? fallback;
    for (final m in models) {
      final name = '${m['name'] ?? ''}';
      final lower = name.toLowerCase();
      final methods = List<String>.from(m['supportedGenerationMethods'] ?? []);

      final isNonText = lower.contains('tts') ||
          lower.contains('audio') ||
          lower.contains('image') ||
          lower.contains('imagen') ||
          lower.contains('veo') ||
          lower.contains('embedding') ||
          lower.contains('aqa');

      if (methods.contains('generateContent') && !isNonText) {
        fallback ??= name;
        if (lower.contains('gemini') && lower.contains('flash')) {
          _cachedModel = name;
          return name;
        }
      }
    }
    _cachedModel = fallback;
    return fallback;
  }
}
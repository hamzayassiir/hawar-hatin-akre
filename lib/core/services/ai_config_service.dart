import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

class AiConfigService {
  static String? _cachedKey;
  static List<String>? _cachedModels;

  static const List<String> _fallbackModels = [
    'models/gemini-2.5-flash',
    'models/gemini-2.5-flash-lite',
    'models/gemini-2.0-flash',
  ];

  static void clearCache() {
    _cachedKey = null;
    _cachedModels = null;
  }

  static Future<String> getApiKey() async {
    if (_cachedKey != null && _cachedKey!.isNotEmpty) {
      return _cachedKey!;
    }
    try {
      final doc = await FirebaseFirestore.instance
          .collection('app_config')
          .doc('ai')
          .get()
          .timeout(const Duration(seconds: 10));
      final key = '${doc.data()?['geminiApiKey'] ?? ''}'.trim();
      if (key.isNotEmpty) {
        _cachedKey = key;
        return key;
      }
    } catch (_) {}
    return '';
  }

  static String _normalizeModel(String name) {
    final trimmed = name.trim();
    if (trimmed.startsWith('models/')) return trimmed;
    return 'models/$trimmed';
  }

  /// هەموو مۆدێلە چالاکەکانی Gemini دەهێنێت کە پشتگیری generateContent دەکەن
  static Future<List<String>> getAvailableModels(String apiKey) async {
    if (_cachedModels != null && _cachedModels!.isNotEmpty) {
      return _cachedModels!;
    }

    final liveModels = <String>[];
    try {
      final url = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models?key=$apiKey',
      );
      final res = await http.get(url).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = (data['models'] as List? ?? []);

        for (final item in list) {
          final name = '${item['name'] ?? ''}';
          final methods = (item['supportedGenerationMethods'] as List? ?? [])
              .map((e) => '$e')
              .toList();

          final lower = name.toLowerCase();
          final isGemini = lower.contains('gemini');
          final isExcluded = lower.contains('embedding') ||
              lower.contains('aqa') ||
              lower.contains('tts') ||
              lower.contains('image') ||
              lower.contains('audio') ||
              lower.contains('veo') ||
              lower.contains('robotics');

          if (isGemini && !isExcluded && methods.contains('generateContent')) {
            liveModels.add(_normalizeModel(name));
          }
        }
      }
    } catch (_) {}

    // سەرەتا مۆدێلە خێراکانی flash دادەنێت
    liveModels.sort((a, b) {
      final aFlash = a.toLowerCase().contains('flash') ? 0 : 1;
      final bFlash = b.toLowerCase().contains('flash') ? 0 : 1;
      return aFlash.compareTo(bFlash);
    });

    final merged = [
      ...liveModels,
      ..._fallbackModels,
    ].toSet().toList();

    _cachedModels = merged;
    return merged;
  }

  static Future<String?> findBestModel(String apiKey) async {
    final models = await getAvailableModels(apiKey);
    return models.isNotEmpty ? models.first : _fallbackModels.first;
  }

  static Future<http.Response> generateContentWithFallback({
    required String apiKey,
    required Map<String, dynamic> bodyMap,
  }) async {
    final candidateModels = await getAvailableModels(apiKey);
    final encodedBody = jsonEncode(bodyMap);
    http.Response? lastRes;

    for (int i = 0; i < candidateModels.length && i < 6; i++) {
      final model = _normalizeModel(candidateModels[i]);
      final url = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/$model:generateContent?key=$apiKey',
      );
      final res = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: encodedBody,
          )
          .timeout(const Duration(seconds: 25));

      lastRes = res;
      if (res.statusCode == 200) return res;

      // ئەگەر ٤٠٤ یان ٥٠٣ یان ٤٢٩ بوو، یەکسەر دەچێتە سەر مۆدێلی داهاتوو
      if (res.statusCode == 404 ||
          res.statusCode == 503 ||
          res.statusCode == 429) {
        if (i < candidateModels.length - 1) {
          await Future.delayed(const Duration(milliseconds: 600));
          continue;
        }
      }
      break;
    }
    return lastRes!;
  }
}
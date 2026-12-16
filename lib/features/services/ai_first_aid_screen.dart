import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../core/services/ai_config_service.dart';
import '../../core/theme/app_theme.dart';

class AiFirstAidScreen extends StatefulWidget {
  const AiFirstAidScreen({super.key});

  @override
  State<AiFirstAidScreen> createState() => _AiFirstAidScreenState();
}

class _AiFirstAidScreenState extends State<AiFirstAidScreen> {
  final _inputCtrl = TextEditingController();
 final List _messages = [
    {
      'isUser': false,
      'text':
          'سڵاو! من یاریدەدەری زیرەکی فریاگوزاریی خێرام. حاڵەتە بەپەلەکەت بە کورتی بنووسە تا هەنگاو بە هەنگاو ڕێنمایی خێرات بدەمێ تا ئەمبوڵانس دەگات.',
    },
  ];
  bool _loading = false;

  @override
  void dispose() {
    _inputCtrl.dispose();
    super.dispose();
  }

  Future<http.Response> _postWithFallback(String apiKey, String prompt) async {
    final primaryModel =
        await AiConfigService.findBestModel(apiKey) ?? 'models/gemini-2.5-flash';

    final candidateModels = <String>[
      primaryModel,
      'models/gemini-2.0-flash',
      'models/gemini-2.0-flash-lite',
      'models/gemini-1.5-flash',
    ].toSet().toList();

    final body = jsonEncode({
      'contents': [
        {
          'parts': [
            {
              'text':
                  'تۆ یاریدەدەری فریاگوزاریی سەرەتاییت بۆ ئەپی هاوار هاتن - ئاکرێ. بە کوردییەکی سادە، کورت و خێرا (بە خاڵبەندی) ڕێنمایی فریاگوزاریی سەرەتایی بدە بۆ ئەم حاڵەتە، و لە کۆتاییدا بیربهێنەرەوە کە لە حاڵەتی مەترسیداردا پەیوەندی بە ١٢٢ بکات:\n$prompt',
            },
          ],
        },
      ],
    });

    http.Response? lastRes;
    for (int i = 0; i < candidateModels.length; i++) {
      final model = candidateModels[i];
      final url = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/$model:generateContent?key=$apiKey',
      );
      final res = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: body,
          )
          .timeout(const Duration(seconds: 20));

      lastRes = res;
      if (res.statusCode == 200) return res;

      // ئەگەر سێرڤەر قەرەباڵغ بوو (503) یان کۆتای مۆدێلەکە پڕ بوو (429) یان نەدۆزرایەوە (404)، بچۆ سەر مۆدێلی داهاتوو
      if (res.statusCode == 503 ||
          res.statusCode == 429 ||
          res.statusCode == 404) {
        if (i < candidateModels.length - 1) {
          await Future.delayed(const Duration(milliseconds: 900));
          continue;
        }
      }
      break;
    }

    return lastRes!;
  }

  Future<void> _send() async {
    final prompt = _inputCtrl.text.trim();
    if (prompt.isEmpty || _loading) return;

    setState(() {
      _messages.add({'isUser': true, 'text': prompt});
      _inputCtrl.clear();
      _loading = true;
    });

    final apiKey = await AiConfigService.getApiKey();
    if (apiKey.isEmpty) {
      if (!mounted) return;
      setState(() {
        _messages.add({
          'isUser': false,
          'text':
              'کلیلی Gemini AI دانەنراوە؛ تکایە لە پانێڵی ئەدمینەوە (تابی کلیلی AI) دایبنێ.',
        });
        _loading = false;
      });
      return;
    }

    try {
      final res = await _postWithFallback(apiKey, prompt);
      if (!mounted) return;

      if (res.statusCode == 200) {
        final json = jsonDecode(res.body);
        final reply = json['candidates']?[0]?['content']?['parts']?[0]?['text']
                ?.toString()
                .trim() ??
            'وەڵام نەدۆزرایەوە.';
        setState(() => _messages.add({'isUser': false, 'text': reply}));
      } else if (res.statusCode == 503 || res.statusCode == 429) {
        setState(() => _messages.add({
              'isUser': false,
              'text':
                  'لۆدێکی زۆر لەسەر سێرڤەری AI هەیە، تکایە دوای چەند چرکەیەک دووبارە هەوڵ بدەرەوە. (بۆ حاڵەتی بەپەلە پەیوەندی بە ١٢٢ بکە)',
            }));
      } else {
        setState(() => _messages.add({
              'isUser': false,
              'text': 'کێشەیەک لە پەیوەندی بە AI ڕوویدا (${res.statusCode}).',
            }));
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _messages.add({
            'isUser': false,
            'text': 'ئینتەرنێت نییە یان پەیوەندی پچڕا؛ تکایە پەیوەندی بە ١٢٢ بکە.',
          }));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('یاریدەدەری فریاگوزاری (AI)')),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, i) {
                final m = _messages[i];
                final isUser = m['isUser'] == true;
                return Align(
                  alignment:
                      isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    constraints: const BoxConstraints(maxWidth: 320),
                    decoration: BoxDecoration(
                      color: isUser
                          ? AppTheme.secondaryBlue
                          : (isDark
                              ? const Color(0xFF1E293B)
                              : Colors.grey.shade200),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      '${m['text']}',
                      style: TextStyle(
                        color: isUser
                            ? Colors.white
                            : (isDark ? Colors.white : Colors.black87),
                        height: 1.5,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(8),
              child: LinearProgressIndicator(color: AppTheme.primaryRed),
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _inputCtrl,
                    decoration: const InputDecoration(
                      hintText: 'حاڵەتەکەت بنووسە (بۆ نموونە: منداڵێک سووتاوە...)',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _send(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: AppTheme.primaryRed,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.send_rounded),
                  onPressed: _send,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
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
      final modelName = await AiConfigService.findBestModel(apiKey);
      if (modelName == null) {
        setState(() => _messages.add({
              'isUser': false,
              'text': 'هیچ مۆدێلێکی چالاک لەسەر ئەم کلیلە نەدۆزرایەوە.',
            }));
        return;
      }

      final url = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/$modelName:generateContent?key=$apiKey',
      );
      final res = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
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
        }),
      );

      if (res.statusCode == 200) {
        final json = jsonDecode(res.body);
        final reply = json['candidates']?[0]?['content']?['parts']?[0]?['text']
                ?.toString()
                .trim() ??
            'وەڵام نەدۆزرایەوە.';
        setState(() => _messages.add({'isUser': false, 'text': reply}));
      } else {
        setState(() => _messages.add({
              'isUser': false,
              'text': 'کێشەیەک لە پەیوەندی بە AI ڕوویدا (${res.statusCode}).',
            }));
      }
    } catch (_) {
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
                          : Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      '${m['text']}',
                      style: TextStyle(
                        color: isUser ? Colors.white : Colors.black87,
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
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../core/services/ai_config_service.dart';
import '../../core/theme/app_theme.dart';
import 'doctors_directory_screen.dart';

class AiSymptomCheckerScreen extends StatefulWidget {
  const AiSymptomCheckerScreen({super.key});

  @override
  State<AiSymptomCheckerScreen> createState() => _AiSymptomCheckerScreenState();
}

class _AiSymptomCheckerScreenState extends State<AiSymptomCheckerScreen> {
  final _notesCtrl = TextEditingController();
  final Set<String> _selected = {};
  String? _result;
  bool _loading = false;

  static const _commonSymptoms = [
    'تا و لەرز',
    'سەرئێشەی توند',
    'سەرگێژخواردن',
    'ئازاری گەدە',
    'کۆکە و تەنگەنەفەسی',
    'ئازاری سنگ',
    'ئازاری پشت و جومگە',
    'خورانی پێست و هەستیاری',
    'ئازاری ددان',
    'لاوازی و بێهێزی',
  ];

  Future<void> _analyze() async {
    if (_selected.isEmpty && _notesCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تکایە لانی کەم نیشانەیەک هەڵبژێرە یان بینووسە.'),
        ),
      );
      return;
    }

    setState(() {
      _loading = true;
      _result = null;
    });

    final apiKey = await AiConfigService.getApiKey();
    if (apiKey.isEmpty) {
      setState(() {
        _result =
            'کلیلی Gemini AI دانەنراوە؛ تکایە لە پانێڵی ئەدمینەوە (تابی کلیلی AI) دایبنێ.';
        _loading = false;
      });
      return;
    }

    final symptomsText = [
      if (_selected.isNotEmpty) 'نیشانە هەڵبژێردراوەکان: ${_selected.join('، ')}',
      if (_notesCtrl.text.trim().isNotEmpty)
        'وردەکاری زیاتر: ${_notesCtrl.text.trim()}',
    ].join('\n');

    try {
      final model = await AiConfigService.findBestModel(apiKey);
      if (model == null) {
        setState(() => _result = 'مۆدێلی گونجاو نەدۆزرایەوە.');
        return;
      }

      final res = await http.post(
        Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/$model:generateContent?key=$apiKey',
        ),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {
                  'text':
                      'تۆ یاریدەدەری تەندروستیی ئەپی هاوار هاتن - ئاکرێیت. بە کوردییەکی سادە و بە خاڵبەندی وەڵامی ئەم نیشانانە بدەرەوە:\n'
                          '١. ئەگەری هۆکارە باوەکان چین.\n'
                          '٢. پێویستە سەردانی کام پسپۆڕی پزیشکی بکرێت (بۆ نموونە: هەناو، منداڵان، ددان، ئێسک...).\n'
                          '٣. ئایا حاڵەتەکە بەپەلەیە و پێویستی بە فریاکەوتنی خێرا (١٢٢) هەیە یان نا.\n'
                          '$symptomsText',
                },
              ],
            },
          ],
        }),
      );

      if (res.statusCode == 200) {
        final json = jsonDecode(res.body);
        final text = json['candidates']?[0]?['content']?['parts']?[0]?['text']
                ?.toString()
                .trim() ??
            'وەڵام نەدۆزرایەوە.';
        setState(() => _result = text);
      } else {
        setState(() => _result = 'هەڵە (${res.statusCode}) لە شیکردنەوەدا.');
      }
    } catch (_) {
      setState(() => _result = 'پەیوەندیی ئینتەرنێت نییە یان کێشەیەک ڕوویدا.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('پشکنەری نیشانەکان (AI)')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'نیشانەکانت هەڵبژێرە تا یاریدەدەری زیرەک پێت بڵێت ئەگەری هۆکار چییە و سەردانی کام پسپۆڕ بکەیت:',
            style: TextStyle(color: Colors.grey, height: 1.5),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _commonSymptoms.map((s) {
              final active = _selected.contains(s);
              return FilterChip(
                label: Text(s),
                selected: active,
                selectedColor: AppTheme.secondaryBlue,
                labelStyle: TextStyle(color: active ? Colors.white : null),
                onSelected: (v) {
                  setState(() {
                    if (v) {
                      _selected.add(s);
                    } else {
                      _selected.remove(s);
                    }
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _notesCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'نیشانەی تر یان ماوەی نەخۆشییەکە (ئارەزوومەندانە)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.secondaryBlue,
              padding: const EdgeInsets.symmetric(vertical: 13),
            ),
            onPressed: _loading ? null : _analyze,
            icon: const Icon(Icons.health_and_safety_rounded),
            label: Text(_loading ? 'خەریکی شیکردنەوەیە...' : 'شیکردنەوەی نیشانەکان'),
          ),
          if (_loading) ...[
            const SizedBox(height: 16),
            const Center(child: CircularProgressIndicator()),
          ],
          if (_result != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _result!,
                      style: const TextStyle(height: 1.65, fontSize: 14.5),
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const DoctorsDirectoryScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.local_hospital_rounded),
                      label: const Text('دۆزینەوەی پزیشک لە ڕێبەری ئاکرێ'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
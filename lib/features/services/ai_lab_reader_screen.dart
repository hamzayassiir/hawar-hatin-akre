import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../../core/services/ai_config_service.dart';
import '../../core/theme/app_theme.dart';

class AiLabReaderScreen extends StatefulWidget {
  const AiLabReaderScreen({super.key});

  @override
  State<AiLabReaderScreen> createState() => _AiLabReaderScreenState();
}

class _AiLabReaderScreenState extends State<AiLabReaderScreen> {
  Uint8List? _imageBytes;
  String? _result;
  bool _loading = false;

  Future<void> _pickAndAnalyze(ImageSource source) async {
    final file = await ImagePicker().pickImage(
      source: source,
      imageQuality: 60,
      maxWidth: 1000,
    );
    if (file == null) return;

    final bytes = await file.readAsBytes();
    setState(() {
      _imageBytes = bytes;
      _result = null;
      _loading = true;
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
                      'ئەمە وێنەی وەرەقەی ئەنجامی تەحلیلی پزیشکییە. بە کوردییەکی سادە و ڕوون و بە خاڵبەندی بۆ نەخۆشەکە ڕوونی بکەرەوە:\n'
                          '١. کام پشکنینانە لە ئاستی ئاساییدان.\n'
                          '٢. کام پشکنینانە بەرزن یان نزمن و ماناکەیان چییە بە کورتی.\n'
                          '٣. ئامۆژگاریی گشتی و لە کۆتاییدا بنووسە کە بۆ دەستنیشانکردنی تەواو سەردانی پزیشکی پسپۆڕ بکات.\n'
                          'ئەگەر وێنەکە تەحلیل نەبوو یان ناڕوون بوو، بڵێ وێنەکە ڕوون نییە.',
                },
                {
                  'inline_data': {
                    'mime_type': 'image/jpeg',
                    'data': base64Encode(bytes),
                  },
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
            'نەتوانرا بخوێندرێتەوە.';
        setState(() => _result = text);
      } else {
        setState(() => _result = 'هەڵە (${res.statusCode}) لە شیکردنەوەی تەحلیلەکە.');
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
      appBar: AppBar(title: const Text('خوێندنەوەی ئەنجامی تەحلیل (AI)')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'وێنەی وەرەقەی تەحلیلە ئینگلیزییەکەت بگرە تا یاریدەدەری زیرەک بە کوردی پێت بڵێت کامیان ئاساییە و کامیان بەرز یان نزمە.',
            style: TextStyle(color: Colors.grey, height: 1.5),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.secondaryBlue,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed:
                      _loading ? null : () => _pickAndAnalyze(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_rounded),
                  label: const Text('وێنەگرتن'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: _loading
                      ? null
                      : () => _pickAndAnalyze(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_rounded),
                  label: const Text('لە گەلەری'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_imageBytes != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.memory(
                _imageBytes!,
                height: 210,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          if (_loading) ...[
            const SizedBox(height: 20),
            const Center(child: CircularProgressIndicator()),
            const SizedBox(height: 8),
            const Text(
              'خەریکی خوێندنەوەی ئەنجامی تەحلیلەکەیە...',
              textAlign: TextAlign.center,
            ),
          ],
          if (_result != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  _result!,
                  style: const TextStyle(height: 1.65, fontSize: 14.5),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
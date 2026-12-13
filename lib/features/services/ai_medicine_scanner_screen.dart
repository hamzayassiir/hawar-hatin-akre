import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../../core/services/ai_config_service.dart';
import '../../core/theme/app_theme.dart';

class AiMedicineScannerScreen extends StatefulWidget {
  const AiMedicineScannerScreen({super.key});

  @override
  State<AiMedicineScannerScreen> createState() =>
      _AiMedicineScannerScreenState();
}

class _AiMedicineScannerScreenState extends State<AiMedicineScannerScreen> {
  Uint8List? _imageBytes;
  String? _result;
  bool _loading = false;

  Future<void> _pickAndAnalyze(ImageSource source) async {
    final file = await ImagePicker().pickImage(
      source: source,
      imageQuality: 55,
      maxWidth: 900,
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
                      'سەیری وێنەی ئەم پاکەتە دەرمانە بکە و بە کوردییەکی سادە و ڕوون و بە خاڵبەندی پێم بڵێ:\n'
                          '١. ناوی دەرمانەکە و پێکهاتە سەرەکییەکەی.\n'
                          '٢. بۆ چ نەخۆشی یان ئازارێک بەکاردێت.\n'
                          '٣. گرنگترین ئاگادارکردنەوە و کاریگەرییە لاوەکییەکان.\n'
                          'لە کۆتاییدا بنووسە کە پێش بەکارهێنان ڕاوێژ بە پزیشک یان دەرمانساز بکرێت. ئەگەر وێنەکە دەرمان نەبوو، بڵێ وێنەکە ڕوون نییە یان دەرمان نییە.',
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
        setState(() => _result = 'هەڵە (${res.statusCode}) لە شیکردنەوەی وێنەکە.');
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
      appBar: AppBar(title: const Text('خوێندنەوەی پاکەتی دەرمان (AI)')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'وێنەی پاکەتی دەرمانەکەت بگرە تا یاریدەدەری زیرەک بە کوردی پێت بڵێت بۆ چییە و ئاگادارکردنەوەکانی چین.',
            style: TextStyle(color: Colors.grey, height: 1.5),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryRed,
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
              'خەریکی خوێندنەوەی پاکەتی دەرمانەکەیە...',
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
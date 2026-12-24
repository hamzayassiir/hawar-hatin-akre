import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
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

  static const Color _accentGreen = Color(0xFF10B981);
  static const Color _accentTeal = Color(0xFF14B8A6);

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
      final res = await AiConfigService.generateContentWithFallback(
        apiKey: apiKey,
        bodyMap: {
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
        },
      );

      if (res.statusCode == 200) {
        final json = jsonDecode(res.body);
        final text = json['candidates']?[0]?['content']?['parts']?[0]?['text']
                ?.toString()
                .trim() ??
            'نەتوانرا بخوێندرێتەوە.';
        setState(() => _result = text);
      } else {
        setState(
          () => _result = 'هەڵە (${res.statusCode}) لە شیکردنەوەی وێنەکە.',
        );
      }
    } catch (_) {
      setState(() => _result = 'پەیوەندیی ئینتەرنێت نییە یان کێشەیەک ڕوویدا.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _buildHeaderBanner(BuildContext context, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF102424), Color(0xFF0F1726)]
              : const [Color(0xFFECFDF5), Color(0xFFFFFFFF)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: _accentGreen.withValues(alpha: isDark ? 0.30 : 0.28),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_accentGreen, _accentTeal],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(15),
              boxShadow: [
                BoxShadow(
                  color: _accentGreen.withValues(alpha: 0.32),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              Icons.medication_rounded,
              color: Colors.white,
              size: 25,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Text(
              'وێنەی پاکەت یان ڕەچەتەی دەرمانەکەت بگرە تا یاریدەدەری زیرەک بە کوردی پێت بڵێت بۆ چییە و ئاگادارکردنەوەکانی چین.',
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: AppTheme.textSecondary(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cornerBracket({
    required Alignment alignment,
    required Color color,
  }) {
    final isTop =
        alignment == Alignment.topLeft || alignment == Alignment.topRight;
    final isLeft =
        alignment == Alignment.topLeft || alignment == Alignment.bottomLeft;

    return Align(
      alignment: alignment,
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          border: Border(
            top: isTop ? BorderSide(color: color, width: 3) : BorderSide.none,
            bottom:
                !isTop ? BorderSide(color: color, width: 3) : BorderSide.none,
            left: isLeft ? BorderSide(color: color, width: 3) : BorderSide.none,
            right:
                !isLeft ? BorderSide(color: color, width: 3) : BorderSide.none,
          ),
          borderRadius: BorderRadius.only(
            topLeft: alignment == Alignment.topLeft
                ? const Radius.circular(10)
                : Radius.zero,
            topRight: alignment == Alignment.topRight
                ? const Radius.circular(10)
                : Radius.zero,
            bottomLeft: alignment == Alignment.bottomLeft
                ? const Radius.circular(10)
                : Radius.zero,
            bottomRight: alignment == Alignment.bottomRight
                ? const Radius.circular(10)
                : Radius.zero,
          ),
        ),
      ),
    );
  }

  Widget _buildScannerFrame(BuildContext context, bool isDark) {
    return Container(
      height: 235,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF111827) : AppTheme.surface(context),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : AppTheme.border(context),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.05),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_imageBytes != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(23),
              child: Image.memory(
                _imageBytes!,
                fit: BoxFit.cover,
              ),
            )
          else
            InkWell(
              borderRadius: BorderRadius.circular(23),
              onTap: _loading ? null : () => _pickAndAnalyze(ImageSource.camera),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _accentGreen.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _accentGreen.withValues(alpha: 0.30),
                      ),
                    ),
                    child: const Icon(
                      Icons.qr_code_scanner_rounded,
                      size: 36,
                      color: _accentGreen,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'وێنەی پاکەتی دەرمان لێرە دەردەکەوێت',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'کرتە بکە بۆ وێنەگرتن یان لە گەلەری هەڵیبژێرە',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                ],
              ),
            ),
          if (_loading)
            Container(
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.62),
                borderRadius: BorderRadius.circular(23),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 34,
                    height: 34,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: _accentGreen,
                    ),
                  ),
                  SizedBox(height: 14),
                  Text(
                    'خەریکی ناسینەوە و خوێندنەوەی دەرمانەکەیە...',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                ],
              ),
            ),
          IgnorePointer(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Stack(
                children: [
                  _cornerBracket(
                    alignment: Alignment.topLeft,
                    color: _accentGreen,
                  ),
                  _cornerBracket(
                    alignment: Alignment.topRight,
                    color: _accentGreen,
                  ),
                  _cornerBracket(
                    alignment: Alignment.bottomLeft,
                    color: _accentGreen,
                  ),
                  _cornerBracket(
                    alignment: Alignment.bottomRight,
                    color: _accentGreen,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, bool isDark) {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_accentGreen, _accentTeal],
                begin: Alignment.centerRight,
                end: Alignment.centerLeft,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: _accentGreen.withValues(alpha: 0.30),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap:
                    _loading ? null : () => _pickAndAnalyze(ImageSource.camera),
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.camera_alt_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'سکان بە کامێرا',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 2,
          child: Container(
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF141C2B)
                  : AppTheme.surface(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.12)
                    : AppTheme.border(context),
              ),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: _loading
                    ? null
                    : () => _pickAndAnalyze(ImageSource.gallery),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.photo_library_rounded,
                        color: _accentGreen,
                        size: 20,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        'گەلەری',
                        style: TextStyle(
                          color: AppTheme.textPrimary(context),
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResultCard(BuildContext context, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF122325), Color(0xFF0F1623)]
              : [AppTheme.surface(context), AppTheme.surface(context)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _accentGreen.withValues(alpha: isDark ? 0.34 : 0.25),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.30 : 0.06),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: _accentGreen.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.local_pharmacy_rounded,
                  color: _accentGreen,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'زانیاریی دەرمان (AI)',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15.2,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: _accentGreen.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'ناسێنرایەوە',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _accentGreen,
                  ),
                ),
              ),
            ],
          ),
          Divider(
            height: 24,
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : AppTheme.border(context),
          ),
          SelectableText(
            _result!,
            style: TextStyle(
              height: 1.7,
              fontSize: 14.2,
              color: AppTheme.textPrimary(context),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);

    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        title: const Text(
          'سکانەری دەرمان (AI)',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        centerTitle: true,
        actions: [
          if (_imageBytes != null && !_loading)
            IconButton(
              tooltip: 'سڕینەوە',
              onPressed: () => setState(() {
                _imageBytes = null;
                _result = null;
              }),
              icon: const Icon(
                Icons.refresh_rounded,
                color: _accentGreen,
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          _buildHeaderBanner(context, isDark),
          const SizedBox(height: 16),
          _buildScannerFrame(context, isDark),
          const SizedBox(height: 14),
          _buildActionButtons(context, isDark),
          if (_result != null) ...[
            const SizedBox(height: 18),
            _buildResultCard(context, isDark),
          ],
        ],
      ),
    );
  }
}
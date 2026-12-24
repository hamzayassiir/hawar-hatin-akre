import 'dart:convert';
import 'package:flutter/material.dart';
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

  static const List<(String, IconData, Color)> _commonSymptoms = [
    ('تا و لەرز', Icons.thermostat_rounded, Color(0xFFEF4444)),
    ('سەرئێشەی توند', Icons.psychology_rounded, Color(0xFFF59E0B)),
    ('سەرگێژخواردن', Icons.cyclone_rounded, Color(0xFF8B5CF6)),
    ('ئازاری گەدە', Icons.sick_rounded, Color(0xFF10B981)),
    ('کۆکە و تەنگەنەفەسی', Icons.air_rounded, Color(0xFF38BDF8)),
    ('ئازاری سنگ', Icons.favorite_rounded, Color(0xFFF43F5E)),
    ('ئازاری پشت و جومگە', Icons.accessibility_new_rounded, Color(0xFFFB923C)),
    ('خورانی پێست و هەستیاری', Icons.healing_rounded, Color(0xFFEC4899)),
    ('ئازاری ددان', Icons.mood_bad_rounded, Color(0xFF6366F1)),
    ('لاوازی و بێهێزی', Icons.battery_alert_rounded, Color(0xFF14B8A6)),
  ];

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _analyze() async {
    if (_selected.isEmpty && _notesCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppTheme.primaryRed,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: const Text('تکایە لانی کەم نیشانەیەک هەڵبژێرە یان بینووسە.'),
        ),
      );
      return;
    }

    FocusScope.of(context).unfocus();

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
      final res = await AiConfigService.generateContentWithFallback(
        apiKey: apiKey,
        bodyMap: {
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
        },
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

  Widget _buildHeaderBanner(BuildContext context, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF1A1F35), Color(0xFF111827)]
              : const [Color(0xFFEFF6FF), Color(0xFFFFFFFF)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppTheme.secondaryBlue.withValues(alpha: isDark ? 0.28 : 0.25),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.primaryRed, Color(0xFF3B82F6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(15),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryRed.withValues(alpha: 0.30),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Text(
              'نیشانەکانت هەڵبژێرە تا یاریدەدەری زیرەک پێت بڵێت ئەگەری هۆکار چییە و سەردانی کام پسپۆڕ بکەیت.',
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

  Widget _buildSymptomChip(
    BuildContext context,
    String label,
    IconData icon,
    Color color,
    bool isDark,
  ) {
    final active = _selected.contains(label);

    return GestureDetector(
      onTap: () {
        setState(() {
          if (active) {
            _selected.remove(label);
          } else {
            _selected.add(label);
          }
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
          gradient: active
              ? LinearGradient(
                  colors: [color, color.withValues(alpha: 0.78)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                )
              : null,
          color: active
              ? null
              : (isDark ? const Color(0xFF141C2B) : AppTheme.surface(context)),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: active
                ? color
                : (isDark
                    ? Colors.white.withValues(alpha: 0.09)
                    : AppTheme.border(context)),
            width: active ? 1.4 : 1,
          ),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.32),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: active
                    ? Colors.white.withValues(alpha: 0.22)
                    : color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                size: 16,
                color: active ? Colors.white : color,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                color: active ? Colors.white : AppTheme.textPrimary(context),
              ),
            ),
            if (active) ...[
              const SizedBox(width: 6),
              const Icon(
                Icons.check_circle_rounded,
                size: 15,
                color: Colors.white,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAnalyzeButton(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryRed, Color(0xFF3B82F6)],
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryRed.withValues(alpha: _loading ? 0.15 : 0.34),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: _loading ? null : _analyze,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_loading)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  )
                else
                  const Icon(
                    Icons.auto_awesome_rounded,
                    color: Colors.white,
                    size: 21,
                  ),
                const SizedBox(width: 10),
                Text(
                  _loading
                      ? 'خەریکی شیکردنەوەی نیشانەکانە...'
                      : 'شیکردنەوەی نیشانەکان بە زیرەکیی دەستکرد',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResultCard(BuildContext context, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF151E30), Color(0xFF0F1623)]
              : [AppTheme.surface(context), AppTheme.surface(context)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppTheme.secondaryBlue.withValues(alpha: isDark ? 0.32 : 0.25),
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
                  color: AppTheme.primaryRed.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.medical_services_rounded,
                  color: AppTheme.primaryRed,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'ئەنجامی شیکاریی AI',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.secondaryBlue.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'AI Report',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.secondaryBlue,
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
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: AppTheme.secondaryBlue.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppTheme.secondaryBlue.withValues(alpha: 0.35),
              ),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const DoctorsDirectoryScreen(),
                  ),
                ),
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 13, horizontal: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.local_hospital_rounded,
                        color: AppTheme.secondaryBlue,
                        size: 20,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'دۆزینەوەی پزیشک لە ڕێبەری ئاکرێ',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.8,
                          color: AppTheme.secondaryBlue,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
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
          'پشکنەری نیشانەکان (AI)',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        centerTitle: true,
        actions: [
          if (_selected.isNotEmpty)
            TextButton(
              onPressed: () => setState(() => _selected.clear()),
              child: const Text(
                'سڕینەوە',
                style: TextStyle(
                  color: AppTheme.primaryRed,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          _buildHeaderBanner(context, isDark),
          const SizedBox(height: 18),
          Row(
            children: [
              Text(
                'نیشانە باوەکان هەڵبژێرە',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14.5,
                  color: AppTheme.textPrimary(context),
                ),
              ),
              const Spacer(),
              if (_selected.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryRed.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${_selected.length} هەڵبژێردراو',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryRed,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 9,
            runSpacing: 9,
            children: _commonSymptoms
                .map((s) => _buildSymptomChip(context, s.$1, s.$2, s.$3, isDark))
                .toList(),
          ),
          const SizedBox(height: 18),
          Container(
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF141C2B)
                  : AppTheme.surface(context),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.09)
                    : AppTheme.border(context),
              ),
            ),
            child: TextField(
              controller: _notesCtrl,
              maxLines: 3,
              style: TextStyle(color: AppTheme.textPrimary(context)),
              decoration: InputDecoration(
                hintText: 'نیشانەی تر یان ماوەی نەخۆشییەکە (ئارەزوومەندانە)...',
                hintStyle: TextStyle(
                  color: AppTheme.textSecondary(context),
                  fontSize: 13.5,
                ),
                prefixIcon: Icon(
                  Icons.edit_note_rounded,
                  color: AppTheme.textSecondary(context),
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.all(14),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _buildAnalyzeButton(isDark),
          if (_result != null) ...[
            const SizedBox(height: 18),
            _buildResultCard(context, isDark),
          ],
        ],
      ),
    );
  }
}
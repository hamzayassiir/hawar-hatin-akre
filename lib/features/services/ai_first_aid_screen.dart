import 'dart:convert';
import 'package:flutter/material.dart';
import '../../core/services/ai_config_service.dart';
import '../../core/theme/app_theme.dart';

class AiFirstAidScreen extends StatefulWidget {
  const AiFirstAidScreen({super.key});

  @override
  State<AiFirstAidScreen> createState() => _AiFirstAidScreenState();
}

class _AiFirstAidScreenState extends State<AiFirstAidScreen> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  final _messages = [
    {
      'isUser': false,
      'text':
          'سڵاو! من یاریدەدەری زیرەکی فریاگوزاریی خێرام. حاڵەتە بەپەلەکەت هەڵبژێرە یان بە کورتی بینووسە تا هەنگاو بە هەنگاو ڕێنمایی خێرات بدەمێ تا ئەمبوڵانس دەگات.',
    },
  ];

  bool _loading = false;

  static const List<(String, String, IconData, Color)> _quickCases = [
    (
      'خنکان و گیرانی گەروو',
      'کەسێک شتێک لە گەرووی گیراوە و خەریکە دەخنکێت، چی بکەم؟',
      Icons.air_rounded,
      Color(0xFF38BDF8),
    ),
    (
      'فریاکەوتنی جەڵتەی دڵ',
      'گومانی جەڵتەی دڵ لە کەسێک دەکەم و ئازاری توندی سنگی هەیە، چی بکەم؟',
      Icons.monitor_heart_rounded,
      Color(0xFFEF4444),
    ),
    (
      'سووتان و ژەهراویبوون',
      'کەسێک سووتاوە یان ژەهراوی بووە، فریاگوزاریی سەرەتایی چییە؟',
      Icons.local_fire_department_rounded,
      Color(0xFFF59E0B),
    ),
    (
      'خوێنبەربوونی توند',
      'کەسێک بریندارە و خوێنبەربوونی توندی هەیە، چۆن خوێنەکە بوەستێنم؟',
      Icons.water_drop_rounded,
      Color(0xFFF43F5E),
    ),
  ];

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send([String? quickPrompt]) async {
    final prompt = (quickPrompt ?? _inputCtrl.text).trim();
    if (prompt.isEmpty || _loading) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _messages.add({'isUser': true, 'text': prompt});
      if (quickPrompt == null) _inputCtrl.clear();
      _loading = true;
    });
    _scrollToBottom();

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
      _scrollToBottom();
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
                      'تۆ یاریدەدەری فریاگوزاریی سەرەتاییت بۆ ئەپی هاوار هاتن - ئاکرێ. بە کوردییەکی سادە، کورت و خێرا (بە خاڵبەندی ١، ٢، ٣) ڕێنمایی فریاگوزاریی سەرەتایی بدە بۆ ئەم حاڵەتە، و لە کۆتاییدا بیربهێنەرەوە کە لە حاڵەتی مەترسیداردا پەیوەندی بە ١٢٢ بکات:\n$prompt',
                },
              ],
            },
          ],
        },
      );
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
      if (mounted) {
        setState(() => _loading = false);
        _scrollToBottom();
      }
    }
  }

  Widget _buildQuickCasesGrid(BuildContext context, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.flash_on_rounded,
                size: 16,
                color: AppTheme.primaryRed,
              ),
              const SizedBox(width: 6),
              Text(
                'حاڵەتە بەپەلەکان (بە یەک کرتە)',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                  color: AppTheme.textPrimary(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GridView.count(
            padding: EdgeInsets.zero,
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.75,
            children: _quickCases.map((item) {
              final title = item.$1;
              final prompt = item.$2;
              final icon = item.$3;
              final color = item.$4;

              return Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [color.withValues(alpha: 0.16), const Color(0xFF141C2B)]
                        : [color.withValues(alpha: 0.10), AppTheme.surface(context)],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: color.withValues(alpha: isDark ? 0.30 : 0.25),
                  ),
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: _loading ? null : () => _send(prompt),
                    child: Padding(
                      padding: const EdgeInsets.all(11),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(icon, size: 18, color: color),
                          ),
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                              color: AppTheme.textPrimary(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(
    BuildContext context,
    Map<String, dynamic> m,
    bool isDark,
  ) {
    final isUser = m['isUser'] == true;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            Container(
              width: 34,
              height: 34,
              margin: const EdgeInsets.only(left: 8, top: 2),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.primaryRed, Color(0xFFFB7185)],
                ),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.medical_services_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                gradient: isUser
                    ? const LinearGradient(
                        colors: [AppTheme.primaryRed, Color(0xFFE11D48)],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      )
                    : LinearGradient(
                        colors: isDark
                            ? const [Color(0xFF162033), Color(0xFF101726)]
                            : [AppTheme.surface(context), AppTheme.surface(context)],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(isUser ? 18 : 4),
                  bottomRight: Radius.circular(isUser ? 4 : 18),
                ),
                border: isUser
                    ? null
                    : Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : AppTheme.border(context),
                      ),
              ),
              child: SelectableText(
                '${m['text']}',
                style: TextStyle(
                  color: isUser ? Colors.white : AppTheme.textPrimary(context),
                  fontSize: 13.8,
                  height: 1.6,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputBar(BuildContext context, bool isDark) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0E1525) : AppTheme.surface(context),
        border: Border(
          top: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : AppTheme.border(context),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF162033)
                      : AppTheme.bg(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.09)
                        : AppTheme.border(context),
                  ),
                ),
                child: TextField(
                  controller: _inputCtrl,
                  style: TextStyle(color: AppTheme.textPrimary(context)),
                  decoration: InputDecoration(
                    hintText: 'حاڵەتەکەت بنووسە (بۆ نموونە: منداڵێک سووتاوە...)',
                    hintStyle: TextStyle(
                      color: AppTheme.textSecondary(context),
                      fontSize: 13,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                  ),
                  onSubmitted: (_) => _send(),
                ),
              ),
            ),
            const SizedBox(width: 9),
            Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.primaryRed, Color(0xFFFB7185)],
                ),
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryRed.withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: IconButton(
                onPressed: _loading ? null : () => _send(),
                icon: const Icon(Icons.send_rounded, color: Colors.white),
              ),
            ),
          ],
        ),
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
          'فریاکەوتنی سەرەتایی (AI)',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        centerTitle: true,
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.primaryRed.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppTheme.primaryRed.withValues(alpha: 0.4),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.phone_in_talk_rounded,
                    size: 14, color: AppTheme.primaryRed),
                SizedBox(width: 4),
                Text(
                  '122',
                  style: TextStyle(
                    color: AppTheme.primaryRed,
                    fontWeight: FontWeight.w900,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scrollCtrl,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              children: [
                if (_messages.length <= 1) _buildQuickCasesGrid(context, isDark),
                ..._messages.map((m) => _buildMessageBubble(context, m, isDark)),
                if (_loading)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: AppTheme.primaryRed,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'خەریکی ئامادەکردنی ڕێنمایی خێرایە...',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          _buildInputBar(context, isDark),
        ],
      ),
    );
  }
}


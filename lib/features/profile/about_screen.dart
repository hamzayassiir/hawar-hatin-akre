import 'package:flutter/material.dart';
import '../../core/services/update_service.dart';
import '../../core/theme/app_theme.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('دەربارەی ئەپ و مەرجەکان')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 44,
                  backgroundColor: AppTheme.primaryRed.withValues(alpha: 0.1),
                  child: const Icon(
                    Icons.health_and_safety_rounded,
                    size: 50,
                    color: AppTheme.primaryRed,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'هاوار هاتن - ئاکرێ',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                const Text(
                  'وەشانی ${UpdateService.currentVersion}',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ئامانجی بەرنامەکە',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'هاوار هاتن - ئاکرێ بەرنامەیەکی خۆبەخش و خزمەتگوزارییە بۆ هاووڵاتییانی قەزای ئاکرێ و دەوروبەری، بە مەبەستی خێراکردنی گەیشتن بە فریاکەوتنی خێرا (SOS)، دۆزینەوەی خوێنبەخش، دەرمانخانە ئێشکگرەکان، کرێن، و بڵاوکردنەوەی حاڵەتە بەپەلەکان.',
                    style: TextStyle(height: 1.6),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'مەرجەکانی بەکارهێنان و پاراستنی نهێنی',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  SizedBox(height: 8),
                  Text(
                    '• زانیارییەکانی کارتی پزیشکی (ناو، گرووپی خوێن، ژمارەی ICE) تەنها لەسەر مۆبایلەکەی خۆت پاشەکەوت دەکرێن و تەنها لە کاتی ناردنی SOS هاوبەش دەکرێن.\n'
                    '• ناردنی داواکاریی SOS یان داواکاریی خوێنی ناڕاست و بێ بنەما بەرپرسیارێتی یاسایی و ئەخلاقی هەیە.\n'
                    '• لە حاڵەتە زۆر مەترسیدارەکاندا، هەمیشە پەیوەندیی ڕاستەوخۆ بە ژمارە فەرمییەکانەوە (١٢٢، ١٠٤، ١١٥) بکە.',
                    style: TextStyle(height: 1.6),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
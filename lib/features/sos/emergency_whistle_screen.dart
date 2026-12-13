import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';

class EmergencyWhistleScreen extends StatefulWidget {
  const EmergencyWhistleScreen({super.key});

  @override
  State<EmergencyWhistleScreen> createState() => _EmergencyWhistleScreenState();
}

class _EmergencyWhistleScreenState extends State<EmergencyWhistleScreen> {
  bool _active = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toggleWhistle() {
    if (_active) {
      _timer?.cancel();
      setState(() => _active = false);
    } else {
      setState(() => _active = true);
      _timer = Timer.periodic(const Duration(milliseconds: 350), (_) {
        SystemSound.play(SystemSoundType.alert);
        HapticFeedback.heavyImpact();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('فیکەی فریاکەوتن و بوومەلەرزە')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: _active
                  ? AppTheme.primaryRed.withValues(alpha: 0.15)
                  : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _active ? AppTheme.primaryRed : Colors.grey.shade300,
                width: 2,
              ),
            ),
            child: Column(
              children: [
                Icon(
                  _active
                      ? Icons.campaign_rounded
                      : Icons.notifications_active_rounded,
                  size: 68,
                  color: _active ? AppTheme.primaryRed : AppTheme.secondaryBlue,
                ),
                const SizedBox(height: 12),
                Text(
                  _active
                      ? 'زەنگی فریاکەوتن کاردەکات!'
                      : 'فیکەی ئاگادارکردنەوە (بێ ئینتەرنێت)',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'لە کاتی بوومەلەرزە، ژێرکەوتن، یان ونبوون لە شاخ داگیرسێنە تا تیمەکان دەنگت ببیستن.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          _active ? Colors.black87 : AppTheme.primaryRed,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: _toggleWhistle,
                    icon: Icon(
                      _active ? Icons.stop_rounded : Icons.volume_up_rounded,
                    ),
                    label: Text(
                      _active ? 'ڕاگرتنی زەنگ' : 'داگیرساندنی زەنگی بەرز',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'ڕێنمایی خێرای کاتی بوومەلەرزە (ئۆفلاین)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          _tipCard(
            '١. دابەزە، خۆت بپارێزە، خۆت بگرە',
            'لەسەر ئەژنۆ دابەزە و بچۆ ژێر مێزێکی بەهێز یان تەنیشت دیوارێکی ناوەوە، دوور لە پەنجەرە و شووشە.',
          ),
          _tipCard(
            '٢. بە هیچ شێوەیەک ئەسانسۆر بەکارمەهێنە',
            'لە کاتی لەرزیندا ڕامەکە دەرەوە و قادرمە و ئەسانسۆر بەکارمەهێنە تا لەرزینەکە دەوەستێت.',
          ),
          _tipCard(
            '٣. ئەگەر لە دەرەوە بوویت',
            'دووربکەوەرەوە لە باڵەخانە، ستوونی کارەبا و درەختە بەرزەکان و بچۆ شوێنێکی کراوە.',
          ),
          _tipCard(
            '٤. دوای تەواوبوونی بوومەلەرزە',
            'سەرەکیی غاز و کارەبا ببڕە و دوگمەی «من سەلامەتم» لە بەشی SOS بۆ خێزانەکەت بنێرە.',
          ),
        ],
      ),
    );
  }

  Widget _tipCard(String title, String body) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: const Icon(Icons.shield_rounded, color: AppTheme.secondaryBlue),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(body, style: const TextStyle(height: 1.5)),
        ),
      ),
    );
  }
}
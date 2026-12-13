import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AntiSpamService {
  AntiSpamService._();

  /// پشکنینی کاتی چاوەڕوانی (بە بنەڕەتی ١٢٠ چرکە = ٢ خولەک)
  static Future<int> remainingCooldownSeconds(
    String actionKey, {
    int cooldownSeconds = 120,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final lastMs = prefs.getInt('cooldown_$actionKey') ?? 0;
    if (lastMs == 0) return 0;
    final elapsed =
        DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(lastMs)).inSeconds;
    final remaining = cooldownSeconds - elapsed;
    return remaining > 0 ? remaining : 0;
  }

  static Future<void> markPosted(String actionKey) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      'cooldown_$actionKey',
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  /// کردنەوەی دیالۆگی ڕاپۆرتکردن بۆ ئەدمین
  static Future<void> openReportDialog(
    BuildContext context, {
    required String collection,
    required String docId,
    required String itemTitle,
  }) async {
    final reasonCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ڕاپۆرتکردنی پۆستی هەڵە یان ساختە'),
        content: TextField(
          controller: reasonCtrl,
          maxLines: 2,
          decoration: const InputDecoration(
            hintText: 'هۆکار بنووسە (بۆ نموونە: زانیاری هەڵە یان دووبارە)...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('پاشگەزبوونەوە'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              await FirebaseFirestore.instance.collection('reports').add({
                'collection': collection,
                'docId': docId,
                'itemTitle': itemTitle,
                'reason': reasonCtrl.text.trim().isEmpty
                    ? 'پۆستی گوماناوی'
                    : reasonCtrl.text.trim(),
                'createdAt': FieldValue.serverTimestamp(),
              });
              if (ctx.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('ڕاپۆرتەکەت بۆ ئەدمین نێردرا. سوپاس!'),
                  ),
                );
              }
            },
            child: const Text('ناردنی ڕاپۆرت'),
          ),
        ],
      ),
    );
  }
}
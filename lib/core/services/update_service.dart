import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';

class UpdateService {
  static const String currentVersion = '1.0.0';

  static Future<void> checkForUpdate(
    BuildContext context, {
    bool showUpToDateMessage = false,
  }) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('app_config')
          .doc('latest')
          .get();

      if (!doc.exists) {
        if (showUpToDateMessage && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('ئەپەکەت لەسەر نوێترین وەشانە.')),
          );
        }
        return;
      }

      final data = doc.data()!;
      final latestVersion = '${data['version'] ?? currentVersion}'.trim();
      final downloadUrl = '${data['downloadUrl'] ?? ''}'.trim();
      final notes = '${data['notes'] ?? 'وەشانی نوێ بە چاکسازی و تایبەتمەندیی نوێوە بەردەستە.'}';
      final forceUpdate = data['forceUpdate'] == true;

      if (latestVersion != currentVersion && downloadUrl.isNotEmpty) {
        if (!context.mounted) return;
        showDialog(
          context: context,
          barrierDismissible: !forceUpdate,
          builder: (ctx) => PopScope(
            canPop: !forceUpdate,
            child: AlertDialog(
              title: Row(
                children: [
                  const Icon(Icons.system_update_rounded, color: AppTheme.primaryRed),
                  const SizedBox(width: 8),
                  Text('وەشانی نوێ ($latestVersion)'),
                ],
              ),
              content: Text(notes),
              actions: [
                if (!forceUpdate)
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('دواتر'),
                  ),
                ElevatedButton.icon(
                  onPressed: () async {
                    final uri = Uri.parse(downloadUrl);
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  },
                  icon: const Icon(Icons.download_rounded),
                  label: const Text('دابەزاندنی ئەپدەیت'),
                ),
              ],
            ),
          ),
        );
      } else if (showUpToDateMessage && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ئەپەکەت لەسەر نوێترین وەشانە (1.0.0).')),
        );
      }
    } catch (_) {}
  }
}
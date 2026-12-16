import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';

class CharityCampaignsScreen extends StatelessWidget {
  const CharityCampaignsScreen({super.key});

  // لێرەدا ئیمەیڵی ئەدمینی خۆت بنووسە (بە پیتی بچووک)
  static const Set<String> _adminEmails = {
    'admin@hawarhatin.com',
  };

  Future<bool> _isAdmin(User? user) async {
    if (user == null || user.isAnonymous) return false;

    final email = user.email?.trim().toLowerCase() ?? '';
    if (email.isEmpty) return false;

    // ١. پشکنینی ڕاستەوخۆ بە ئیمەیڵی ئەدمین
    if (_adminEmails.contains(email)) return true;

    // ٢. پشکنینی کۆلێکشنی تایبەتی admins لە Firestore
    try {
      final adminDoc = await FirebaseFirestore.instance
          .collection('admins')
          .doc(user.uid)
          .get();
      if (adminDoc.exists && adminDoc.data()?['isAdmin'] != false) {
        return true;
      }
    } catch (_) {}

    return false;
  }

  Future<void> _confirmDelete(
    BuildContext context,
    DocumentReference ref,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('سڕینەوەی کەمپین'),
        content: const Text('دڵنیایت لە سڕینەوەی ئەم کەمپینە خێرخوازییە؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('نەخێر'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('بەڵێ، بیسڕەوە'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.delete();
    }
  }

  void _openAddCampaignSheet(BuildContext context) {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final fastpayCtrl = TextEditingController();
    bool saving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'زیادکردنی کەمپینی خێرخوازی (تایبەت بە ئەدمین)',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'ناونیشانی کەمپین',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'وردەکاریی حاڵەتە مرۆییەکە',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'ژمارەی پەیوەندی / سەرپەرشتیار',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: fastpayCtrl,
                  decoration: const InputDecoration(
                    labelText: 'ژمارەی FIB یان FastPay (ئارەزوومەندانە)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryRed,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: saving
                      ? null
                      : () async {
                          if (titleCtrl.text.trim().isEmpty ||
                              phoneCtrl.text.trim().isEmpty) {
                            return;
                          }
                          final allowed =
                              await _isAdmin(FirebaseAuth.instance.currentUser);
                          if (!allowed) {
                            if (ctx.mounted) Navigator.pop(ctx);
                            return;
                          }
                          setModalState(() => saving = true);
                          try {
                            await FirebaseFirestore.instance
                                .collection('charity_campaigns')
                                .add({
                              'title': titleCtrl.text.trim(),
                              'description': descCtrl.text.trim(),
                              'phone': phoneCtrl.text.trim(),
                              'paymentInfo': fastpayCtrl.text.trim(),
                              'createdBy':
                                  FirebaseAuth.instance.currentUser?.uid,
                              'createdAt': FieldValue.serverTimestamp(),
                            });
                            if (ctx.mounted) Navigator.pop(ctx);
                          } finally {
                            if (ctx.mounted) {
                              setModalState(() => saving = false);
                            }
                          }
                        },
                  child: Text(
                    saving ? 'بڵاودەکرێتەوە...' : 'بڵاوکردنەوەی کەمپین',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnap) {
        return FutureBuilder<bool>(
          future: _isAdmin(authSnap.data),
          builder: (context, adminSnap) {
            final isAdmin = adminSnap.data == true;
            return Scaffold(
              appBar: AppBar(title: const Text('کەمپینە خێرخوازییەکانی ئاکرێ')),
              floatingActionButton: isAdmin
                  ? FloatingActionButton.extended(
                      backgroundColor: AppTheme.primaryRed,
                      foregroundColor: Colors.white,
                      onPressed: () => _openAddCampaignSheet(context),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('کەمپینی نوێ'),
                    )
                  : null,
              body: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('charity_campaigns')
                    .orderBy('createdAt', descending: true)
                    .snapshots(),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final docs = snap.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return const Center(
                      child: Text(
                        'لە ئێستادا هیچ کەمپینێکی خێرخوازی چالاک نییە.',
                      ),
                    );
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: docs.length,
                    itemBuilder: (context, i) {
                      final doc = docs[i];
                      final d = doc.data() as Map<String, dynamic>;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 14),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.verified_rounded,
                                    color: Colors.green,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      '${d['title'] ?? ''}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                  if (isAdmin)
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        color: Colors.red,
                                      ),
                                      onPressed: () =>
                                          _confirmDelete(context, doc.reference),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${d['description'] ?? ''}',
                                style: const TextStyle(height: 1.5),
                              ),
                              if ('${d['paymentInfo'] ?? ''}'.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? Colors.green.withValues(alpha: 0.16)
                                        : Colors.green.shade50,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: Colors.green.withValues(alpha: 0.4),
                                    ),
                                  ),
                                  child: SelectableText(
                                    'ناردنی هاوکاری (FIB/FastPay): ${d['paymentInfo']}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: isDark
                                          ? Colors.green.shade300
                                          : Colors.green.shade900,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  OutlinedButton.icon(
                                    onPressed: () {
                                      SharePlus.instance.share(
                                        ShareParams(
                                          text:
                                              '🤝 کەمپینی خێرخوازی (هاوار هاتن - ئاکرێ)\n'
                                              '${d['title'] ?? ''}\n'
                                              '${d['description'] ?? ''}\n'
                                              'پەیوەندی: ${d['phone'] ?? ''}',
                                        ),
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.share_rounded,
                                      size: 18,
                                    ),
                                    label: const Text('شێرکردن'),
                                  ),
                                  const SizedBox(width: 8),
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.green.shade700,
                                      foregroundColor: Colors.white,
                                    ),
                                    onPressed: () => launchUrl(
                                      Uri(
                                        scheme: 'tel',
                                        path: '${d['phone'] ?? ''}',
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.call_rounded,
                                      size: 18,
                                    ),
                                    label: const Text('پەیوەندی'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}
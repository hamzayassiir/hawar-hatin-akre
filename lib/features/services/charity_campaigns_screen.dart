import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';

class CharityCampaignsScreen extends StatelessWidget {
  const CharityCampaignsScreen({super.key});

  Future<bool> _isAdmin() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;
    final ph = await FirebaseFirestore.instance
        .collection('pharmacy_accounts')
        .doc(user.uid)
        .get();
    final nu = await FirebaseFirestore.instance
        .collection('nurse_accounts')
        .doc(user.uid)
        .get();
    return !ph.exists && !nu.exists;
  }

  void _openAddCampaignSheet(BuildContext context) {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final fastpayCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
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
                onPressed: () async {
                  if (titleCtrl.text.trim().isEmpty ||
                      phoneCtrl.text.trim().isEmpty) {
                    return;
                  }
                  await FirebaseFirestore.instance
                      .collection('charity_campaigns')
                      .add({
                    'title': titleCtrl.text.trim(),
                    'description': descCtrl.text.trim(),
                    'phone': phoneCtrl.text.trim(),
                    'paymentInfo': fastpayCtrl.text.trim(),
                    'createdAt': FieldValue.serverTimestamp(),
                  });
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('بڵاوکردنەوەی کەمپین'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _isAdmin(),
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
                  child: Text('لە ئێستادا هیچ کەمپینێکی خێرخوازی چالاک نییە.'),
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
                                  onPressed: () => doc.reference.delete(),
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
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: SelectableText(
                                'ناردنی هاوکاری (FIB/FastPay): ${d['paymentInfo']}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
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
                                icon: const Icon(Icons.share_rounded, size: 18),
                                label: const Text('شێرکردن'),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green.shade700,
                                ),
                                onPressed: () => launchUrl(
                                  Uri(scheme: 'tel', path: '${d['phone'] ?? ''}'),
                                ),
                                icon: const Icon(Icons.call_rounded, size: 18),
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
  }
}
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class CharityCampaignsScreen extends StatelessWidget {
  const CharityCampaignsScreen({super.key});

  String _formatIqd(num amount) {
    final s = amount.toInt().toString();
    return s.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
  }

  void _copyNumber(BuildContext context, String label, String number) {
    Clipboard.setData(ClipboardData(text: number));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        content: Text('ژمارەی $label ($number) کۆپی کرا ✓'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('کەمپینە خێرخوازییەکانی ئاکرێ')),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('charity_campaigns')
            .where('isActive', isEqualTo: true)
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
              final d = docs[i].data() as Map<String, dynamic>;
              final target = (d['targetAmount'] as num?)?.toInt() ?? 1;
              final collected = (d['collectedAmount'] as num?)?.toInt() ?? 0;
              final progress = (collected / target).clamp(0.0, 1.0);
              final percent = (progress * 100).toStringAsFixed(0);
              final fib = '${d['fibNumber'] ?? ''}'.trim();
              final fastPay = '${d['fastPayNumber'] ?? ''}'.trim();
              final phone = '${d['phone'] ?? ''}'.trim();

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '${d['title'] ?? ''}',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if ('${d['description'] ?? ''}'.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          '${d['description']}',
                          style: const TextStyle(
                            color: Colors.grey,
                            height: 1.5,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 10,
                          color: Colors.green.shade700,
                          backgroundColor: Colors.grey.shade200,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'کۆکراوە: ${_formatIqd(collected)} دینار',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12.5,
                            ),
                          ),
                          Text(
                            '$percent% لە ${_formatIqd(target)}',
                            style: TextStyle(
                              color: Colors.green.shade700,
                              fontWeight: FontWeight.bold,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 22),
                      if (fib.isNotEmpty)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            backgroundColor: Colors.teal.shade700,
                            child: const Text(
                              'FIB',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          title: const Text('ناردن بە FIB'),
                          subtitle: Text(
                            fib,
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          trailing: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.teal.shade700,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => _copyNumber(context, 'FIB', fib),
                            icon: const Icon(Icons.copy_rounded, size: 16),
                            label: const Text('کۆپی'),
                          ),
                        ),
                      if (fastPay.isNotEmpty)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            backgroundColor: Colors.pink.shade600,
                            child: const Text(
                              'FP',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          title: const Text('ناردن بە FastPay'),
                          subtitle: Text(
                            fastPay,
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          trailing: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.pink.shade600,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () =>
                                _copyNumber(context, 'FastPay', fastPay),
                            icon: const Icon(Icons.copy_rounded, size: 16),
                            label: const Text('کۆپی'),
                          ),
                        ),
                      if (phone.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: () => launchUrl(
                            Uri(scheme: 'tel', path: phone),
                          ),
                          icon: const Icon(Icons.call_rounded),
                          label: Text('پەیوەندی بە سەرپەرشتیار ($phone)'),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
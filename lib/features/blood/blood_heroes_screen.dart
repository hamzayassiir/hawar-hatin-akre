import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class BloodHeroesScreen extends StatelessWidget {
  const BloodHeroesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('پاڵەوانانی خوێنبەخشینی ئاکرێ')),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('donors').snapshots(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = List<QueryDocumentSnapshot>.from(snap.data?.docs ?? []);
          docs.sort((a, b) {
            final aCount =
                ((a.data() as Map)['donationCount'] as num?)?.toInt() ?? 1;
            final bCount =
                ((b.data() as Map)['donationCount'] as num?)?.toInt() ?? 1;
            return bCount.compareTo(aCount);
          });

          if (docs.isEmpty) {
            return const Center(
              child: Text('هێشتا هیچ خوێنبەخشێک تۆمار نەکراوە.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final d = docs[i].data() as Map;
              final count = (d['donationCount'] as num?)?.toInt() ?? 1;

              final (badgeColor, rankLabel) = switch (i) {
                0 => (Colors.amber.shade700, '🥇'),
                1 => (Colors.blueGrey.shade400, '🥈'),
                2 => (Colors.brown.shade500, '🥉'),
                _ => (AppTheme.primaryRed, '#${i + 1}'),
              };

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: badgeColor,
                    child: Text(
                      rankLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    '${d['name'] ?? 'خوێنبەخش'}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    'گرووپ: ${d['blood'] ?? '-'} • ${d['area'] ?? ''}',
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryRed.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$count جار',
                      style: const TextStyle(
                        color: AppTheme.primaryRed,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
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
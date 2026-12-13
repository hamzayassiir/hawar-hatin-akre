import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';

class RareBloodScreen extends StatefulWidget {
  const RareBloodScreen({super.key});

  @override
  State<RareBloodScreen> createState() => _RareBloodScreenState();
}

class _RareBloodScreenState extends State<RareBloodScreen> {
  String _selectedGroup = 'هەمووی';
  static const _rareGroups = ['هەمووی', 'O-', 'AB-', 'B-', 'A-'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('بانکی گرووپە خوێنە دەگمەنەکان')),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.primaryRed.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.primaryRed),
            ),
            child: const Row(
              children: [
                Icon(Icons.emergency_rounded, color: AppTheme.primaryRed),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'ئەم بەشە تایبەتە بە دۆزینەوەی خێرای خاوەن گرووپە دەگمەنەکان (O-, AB-, B-, A-) لە ئاکرێ.',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: _rareGroups
                  .map(
                    (g) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(g, textDirection: TextDirection.ltr),
                        selected: _selectedGroup == g,
                        selectedColor: AppTheme.primaryRed,
                        labelStyle: TextStyle(
                          color: _selectedGroup == g ? Colors.white : null,
                          fontWeight: FontWeight.bold,
                        ),
                        onSelected: (_) => setState(() => _selectedGroup = g),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('donors')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = (snap.data?.docs ?? []).where((doc) {
                  final d = doc.data() as Map;
                  final b = '${d['blood'] ?? ''}';
                  final isRare = ['O-', 'AB-', 'B-', 'A-'].contains(b);
                  if (!isRare) return false;
                  return _selectedGroup == 'هەمووی' || b == _selectedGroup;
                }).toList();

                if (docs.isEmpty) {
                  return const Center(
                    child: Text('لە ئێستادا هیچ خوێنبەخشێکی ئەم گرووپە تۆمار نەکراوە.'),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final d = docs[i].data() as Map;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: AppTheme.primaryRed.withValues(alpha: 0.4),
                        ),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppTheme.primaryRed,
                          child: Text(
                            '${d['blood'] ?? ''}',
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text(
                          '${d['name'] ?? ''}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text('${d['area'] ?? ''} • ${d['phone'] ?? ''}'),
                        trailing: IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.green.shade700,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.call_rounded),
                          onPressed: () => launchUrl(
                            Uri(scheme: 'tel', path: '${d['phone'] ?? ''}'),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
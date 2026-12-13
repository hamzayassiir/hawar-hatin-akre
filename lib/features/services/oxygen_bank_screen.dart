import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/akre_constants.dart';
import '../../core/theme/app_theme.dart';

class OxygenBankScreen extends StatelessWidget {
  const OxygenBankScreen({super.key});

  void _openAddEquipmentSheet(BuildContext context) {
    final ownerCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String itemType = 'بوتڵی ئۆکسجین';
    String area = AkreConstants.akreAreas.first;

    const itemTypes = [
      'بوتڵی ئۆکسجین',
      'ئامێری ئۆکسجینی کارەبایی',
      'کورسیی کەمئەندامان',
      'تەختی نەخۆش',
      'ئامێری هەناسەدان (نیبولایزەر)',
    ];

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
        child: StatefulBuilder(
          builder: (ctx, setModalState) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'بەخشینی ئامێری پزیشکی (بە خواستن و بەخۆڕایی)',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: itemType,
                  decoration: const InputDecoration(
                    labelText: 'جۆری ئامێر',
                    border: OutlineInputBorder(),
                  ),
                  items: itemTypes
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (v) =>
                      setModalState(() => itemType = v ?? itemTypes[0]),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: ownerCtrl,
                  decoration: const InputDecoration(
                    labelText: 'ناوی خێرخواز یان ڕێکخراو',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: area,
                  decoration: const InputDecoration(
                    labelText: 'ناوچە لە ئاکرێ',
                    border: OutlineInputBorder(),
                  ),
                  items: AkreConstants.akreAreas
                      .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                      .toList(),
                  onChanged: (v) => setModalState(
                    () => area = v ?? AkreConstants.akreAreas.first,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'ژمارەی مۆبایل',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'تێبینی (ئارەزوومەندانە)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal.shade700,
                  ),
                  onPressed: () async {
                    if (ownerCtrl.text.trim().isEmpty ||
                        phoneCtrl.text.trim().isEmpty) {
                      return;
                    }
                    await FirebaseFirestore.instance
                        .collection('oxygen_bank')
                        .add({
                      'itemType': itemType,
                      'ownerName': ownerCtrl.text.trim(),
                      'area': area,
                      'phone': phoneCtrl.text.trim(),
                      'notes': notesCtrl.text.trim(),
                      'isAvailable': true,
                      'createdAt': FieldValue.serverTimestamp(),
                    });
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('تۆمارکردن بۆ خزمەتی خەڵک'),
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
    return Scaffold(
      appBar: AppBar(title: const Text('بانکی ئۆکسجین و ئامێری پزیشکی')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.teal.shade700,
        foregroundColor: Colors.white,
        onPressed: () => _openAddEquipmentSheet(context),
        icon: const Icon(Icons.volunteer_activism_rounded),
        label: const Text('زیادکردنی ئامێر'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('oxygen_bank')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snap.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(
              child: Text('هێشتا هیچ ئامێرێکی پزیشکی تۆمار نەکراوە.'),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final doc = docs[i];
              final d = doc.data() as Map<String, dynamic>;
              final available = d['isAvailable'] == true;

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(14),
                  leading: CircleAvatar(
                    backgroundColor:
                        available ? Colors.teal.shade700 : Colors.grey,
                    child: const Icon(
                      Icons.air_rounded,
                      color: Colors.white,
                    ),
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${d['itemType'] ?? ''}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: available
                              ? Colors.green.shade100
                              : Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          available ? 'بەردەستە' : 'لای نەخۆشە',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: available
                                ? Colors.green.shade800
                                : Colors.grey.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  subtitle: Text(
                    '${d['ownerName'] ?? ''} • ${d['area'] ?? ''}\n${d['notes'] ?? ''}',
                  ),
                  trailing: available
                      ? IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: AppTheme.primaryRed,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.call_rounded),
                          onPressed: () => launchUrl(
                            Uri(scheme: 'tel', path: '${d['phone'] ?? ''}'),
                          ),
                        )
                      : null,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
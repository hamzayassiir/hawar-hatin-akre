import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/akre_constants.dart';
import '../../core/theme/app_theme.dart';

class LostFoundScreen extends StatefulWidget {
  const LostFoundScreen({super.key});

  @override
  State<LostFoundScreen> createState() => _LostFoundScreenState();
}

class _LostFoundScreenState extends State<LostFoundScreen> {
  String _filterKind = 'ALL'; // ALL, دۆزراوە, ونبوو

  void _openAddSheet() {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    String kind = 'دۆزراوە';
    String category = 'کارتی نیشتمانی / پاسپۆرت';
    String area = AkreConstants.akreAreas.first;
    String? imgB64;

    const categories = [
      'کارتی نیشتمانی / پاسپۆرت',
      'مۆڵەتی شۆفێری / ساڵنامە',
      'مۆبایل / جزدان',
      'کلیل / شتومەکی تر',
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
                  'تۆمارکردنی بەڵگەنامە یان شتومەک',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: kind,
                  decoration: const InputDecoration(
                    labelText: 'جۆری ڕاگەیاندن',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'دۆزراوە', child: Text('دۆزراوەتەوە (لای منە)')),
                    DropdownMenuItem(value: 'ونبوو', child: Text('لێم ونبووە')),
                  ],
                  onChanged: (v) => setModalState(() => kind = v ?? 'دۆزراوە'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(
                    labelText: 'جۆری بەڵگەنامە / شتومەک',
                    border: OutlineInputBorder(),
                  ),
                  items: categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) =>
                      setModalState(() => category = v ?? categories[0]),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'ناوی سەر بەڵگەنامە یان جۆری شتومەک',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'وردەکاری و شوێنی دۆزینەوە/ونبوون',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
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
                const SizedBox(height: 12),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'ژمارەی مۆبایل',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final file = await ImagePicker().pickImage(
                      source: ImageSource.gallery,
                      imageQuality: 35,
                      maxWidth: 480,
                    );
                    if (file != null) {
                      final bytes = await file.readAsBytes();
                      setModalState(() => imgB64 = base64Encode(bytes));
                    }
                  },
                  icon: const Icon(Icons.photo_rounded),
                  label: Text(
                    imgB64 == null ? 'دانانی وێنە (ئارەزوومەندانە)' : 'وێنە هەڵبژێردرا ✓',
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
                        .collection('lost_found')
                        .add({
                      'kind': kind,
                      'category': category,
                      'title': titleCtrl.text.trim(),
                      'description': descCtrl.text.trim(),
                      'area': area,
                      'phone': phoneCtrl.text.trim(),
                      'imageBase64': imgB64,
                      'createdAt': FieldValue.serverTimestamp(),
                    });
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('بڵاوکردنەوە'),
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
      appBar: AppBar(title: const Text('بەڵگەنامە و شتومەکی ونبوو / دۆزراوە')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primaryRed,
        foregroundColor: Colors.white,
        onPressed: _openAddSheet,
        icon: const Icon(Icons.add_rounded),
        label: const Text('بڵاوکردنەوە'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ChoiceChip(
                  label: const Text('هەمووی'),
                  selected: _filterKind == 'ALL',
                  onSelected: (_) => setState(() => _filterKind = 'ALL'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('دۆزراوە'),
                  selected: _filterKind == 'دۆزراوە',
                  onSelected: (_) => setState(() => _filterKind = 'دۆزراوە'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('ونبوو'),
                  selected: _filterKind == 'ونبوو',
                  onSelected: (_) => setState(() => _filterKind = 'ونبوو'),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('lost_found')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = (snap.data?.docs ?? []).where((doc) {
                  if (_filterKind == 'ALL') return true;
                  final d = doc.data() as Map<String, dynamic>;
                  return d['kind'] == _filterKind;
                }).toList();

                if (docs.isEmpty) {
                  return const Center(child: Text('هیچ بەڵگەنامە یان شتومەکێک نییە.'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final d = docs[i].data() as Map<String, dynamic>;
                    final isFound = d['kind'] == 'دۆزراوە';
                    final imgB64 = d['imageBase64'] as String?;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (imgB64 != null && imgB64.isNotEmpty) ...[
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.memory(
                                  base64Decode(imgB64),
                                  height: 160,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(height: 10),
                            ],
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: isFound ? Colors.green.shade100 : Colors.red.shade100,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${d['kind'] ?? ''}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: isFound ? Colors.green.shade800 : AppTheme.primaryRed,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${d['category'] ?? ''} • ${d['area'] ?? ''}',
                                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${d['title'] ?? ''}',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                            if ('${d['description'] ?? ''}'.isNotEmpty)
                              Text('${d['description']}'),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () {
                                    SharePlus.instance.share(
                                      ShareParams(
                                        text:
                                            '🪪 ${d['kind']} (${d['category']}) - ئاکرێ\n'
                                            '${d['title']}\n${d['description'] ?? ''}\n'
                                            'ناوچە: ${d['area']} | پەیوەندی: ${d['phone']}',
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.share_rounded, size: 18),
                                  label: const Text('شێرکردن'),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green.shade700),
                                  onPressed: () => launchUrl(
                                    Uri(scheme: 'tel', path: '${d['phone'] ?? ''}'),
                                  ),
                                  icon: const Icon(Icons.call_rounded, size: 18),
                                  label: Text('${d['phone'] ?? ''}'),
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
          ),
        ],
      ),
    );
  }
}
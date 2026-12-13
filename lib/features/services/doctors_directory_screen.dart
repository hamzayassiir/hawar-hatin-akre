import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/akre_constants.dart';
import '../../core/theme/app_theme.dart';

class DoctorsDirectoryScreen extends StatefulWidget {
  const DoctorsDirectoryScreen({super.key});

  @override
  State<DoctorsDirectoryScreen> createState() => _DoctorsDirectoryScreenState();
}

class _DoctorsDirectoryScreenState extends State<DoctorsDirectoryScreen> {
  String _selectedSpecialty = 'هەمووی';
  String _search = '';

  static const _specialties = [
    'هەمووی',
    'هەناو',
    'منداڵان',
    'ژنان و منداڵبوون',
    'ددان',
    'چاو',
    'ئێسک و شکاوی',
    'تاقیگە',
    'سۆنەر و تیشک',
  ];

  void _openRateDialog(DocumentSnapshot doc, String name) {
    int stars = 5;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('هەڵسەنگاندنی $name'),
          content: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (idx) {
              final val = idx + 1;
              return IconButton(
                icon: Icon(
                  val <= stars ? Icons.star_rounded : Icons.star_border_rounded,
                  color: Colors.amber.shade700,
                  size: 32,
                ),
                onPressed: () => setDialogState(() => stars = val),
              );
            }),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('پاشگەزبوونەوە'),
            ),
            ElevatedButton(
              onPressed: () async {
                await doc.reference.update({
                  'ratingSum': FieldValue.increment(stars),
                  'ratingCount': FieldValue.increment(1),
                });
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('سوپاس بۆ هەڵسەنگاندنەکەت!')),
                  );
                }
              },
              child: const Text('ناردن'),
            ),
          ],
        ),
      ),
    );
  }

  void _openAddDoctorSheet() {
    final nameCtrl = TextEditingController();
    final hoursCtrl = TextEditingController(text: '٤ی ئێوارە تا ٩ی شەو');
    final phoneCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    String specialty = _specialties[1];
    String area = AkreConstants.akreAreas.first;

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
                  'زیادکردنی پزیشک، تاقیگە یان سۆنەر',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'ناوی پزیشک یان سەنتەر',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: specialty,
                  decoration: const InputDecoration(
                    labelText: 'پسپۆڕی',
                    border: OutlineInputBorder(),
                  ),
                  items: _specialties
                      .where((s) => s != 'هەمووی')
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) =>
                      setModalState(() => specialty = v ?? _specialties[1]),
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
                  controller: addressCtrl,
                  decoration: const InputDecoration(
                    labelText: 'ناونیشانی نۆرینگە',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: hoursCtrl,
                  decoration: const InputDecoration(
                    labelText: 'کاتی دەوام',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'ژمارەی نۆرەگرتن',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () async {
                    if (nameCtrl.text.trim().isEmpty ||
                        phoneCtrl.text.trim().isEmpty) {
                      return;
                    }
                    await FirebaseFirestore.instance.collection('doctors').add({
                      'name': nameCtrl.text.trim(),
                      'specialty': specialty,
                      'area': area,
                      'address': addressCtrl.text.trim(),
                      'hours': hoursCtrl.text.trim(),
                      'phone': phoneCtrl.text.trim(),
                      'ratingSum': 0,
                      'ratingCount': 0,
                      'createdAt': FieldValue.serverTimestamp(),
                    });
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('پاشەکەوتکردن'),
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
      appBar: AppBar(title: const Text('ڕێبەری پزیشک و تاقیگەکانی ئاکرێ')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.secondaryBlue,
        foregroundColor: Colors.white,
        onPressed: _openAddDoctorSheet,
        icon: const Icon(Icons.add_rounded),
        label: const Text('زیادکردن'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: TextField(
              onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
              decoration: const InputDecoration(
                hintText: 'گەڕان بەپێی ناوی پزیشک یان تاقیگە...',
                prefixIcon: Icon(Icons.search_rounded),
                border: OutlineInputBorder(),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: _specialties
                  .map(
                    (s) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(s),
                        selected: _selectedSpecialty == s,
                        selectedColor: AppTheme.secondaryBlue,
                        labelStyle: TextStyle(
                          color: _selectedSpecialty == s ? Colors.white : null,
                        ),
                        onSelected: (_) =>
                            setState(() => _selectedSpecialty = s),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('doctors')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = (snap.data?.docs ?? []).where((doc) {
                  final d = doc.data() as Map;
                  final matchSpec = _selectedSpecialty == 'هەمووی' ||
                      d['specialty'] == _selectedSpecialty;
                  final blob =
                      '${d['name'] ?? ''} ${d['specialty'] ?? ''} ${d['area'] ?? ''}'
                          .toLowerCase();
                  final matchSearch = _search.isEmpty || blob.contains(_search);
                  return matchSpec && matchSearch;
                }).toList();

                if (docs.isEmpty) {
                  return const Center(
                    child: Text('هیچ پزیشک یان تاقیگەیەک نەدۆزرایەوە.'),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 80),
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final doc = docs[i];
                    final d = doc.data() as Map;
                    final sum = (d['ratingSum'] as num?)?.toDouble() ?? 0;
                    final count = (d['ratingCount'] as num?)?.toInt() ?? 0;
                    final avg = count > 0 ? (sum / count).toStringAsFixed(1) : '-';

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(14),
                        leading: const CircleAvatar(
                          backgroundColor: AppTheme.secondaryBlue,
                          child: Icon(
                            Icons.medical_services_rounded,
                            color: Colors.white,
                          ),
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${d['name'] ?? ''}',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                            InkWell(
                              onTap: () => _openRateDialog(doc, '${d['name'] ?? ''}'),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.star_rounded,
                                    color: Colors.amber.shade700,
                                    size: 18,
                                  ),
                                  Text(
                                    ' $avg ($count)',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${d['specialty'] ?? ''} • ${d['area'] ?? ''}',
                              style: const TextStyle(
                                color: AppTheme.primaryRed,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if ('${d['address'] ?? ''}'.isNotEmpty)
                              Text('${d['address']}'),
                            if ('${d['hours'] ?? ''}'.isNotEmpty)
                              Text('کاتی دەوام: ${d['hours']}'),
                          ],
                        ),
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
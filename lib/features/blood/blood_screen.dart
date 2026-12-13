import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/akre_constants.dart';
import '../../core/theme/app_theme.dart';

class BloodScreen extends StatefulWidget {
  const BloodScreen({super.key});

  @override
  State<BloodScreen> createState() => _BloodScreenState();
}

class _BloodScreenState extends State<BloodScreen> {
  String _selectedBloodFilter = 'ALL';
  String _selectedAreaFilter = 'ALL';
  String _searchQuery = '';

  Future<void> _callPhone(String phone) async {
    final cleaned = phone.trim();
    if (cleaned.isEmpty) return;
    await launchUrl(Uri(scheme: 'tel', path: cleaned));
  }

  bool _isDonorResting(Map<String, dynamic> data) {
    final ts = data['lastDonatedAt'];
    if (ts is! Timestamp) return false;
    final daysPassed = DateTime.now().difference(ts.toDate()).inDays;
    return daysPassed < 90;
  }

  int _daysRemaining(Map<String, dynamic> data) {
    final ts = data['lastDonatedAt'];
    if (ts is! Timestamp) return 0;
    final daysPassed = DateTime.now().difference(ts.toDate()).inDays;
    return (90 - daysPassed).clamp(0, 90);
  }

  void _openAddRequestSheet() {
    final hospitalCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    String selectedBlood = 'O+';
    String selectedArea = AkreConstants.akreAreas.first;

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
                  'تۆمارکردنی داواکاریی بەپەلەی خوێن',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedBlood,
                  decoration: const InputDecoration(
                    labelText: 'گرووپی خوێنی پێویست',
                    border: OutlineInputBorder(),
                  ),
                  items: AkreConstants.bloodGroups
                      .map((g) => DropdownMenuItem(
                            value: g,
                            child: Text(g, textDirection: TextDirection.ltr),
                          ))
                      .toList(),
                  onChanged: (v) => setModalState(() => selectedBlood = v ?? 'O+'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedArea,
                  decoration: const InputDecoration(
                    labelText: 'ناوچە لە ئاکرێ',
                    border: OutlineInputBorder(),
                  ),
                  items: AkreConstants.akreAreas
                      .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                      .toList(),
                  onChanged: (v) => setModalState(
                    () => selectedArea = v ?? AkreConstants.akreAreas.first,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: hospitalCtrl,
                  decoration: const InputDecoration(
                    labelText: 'ناوی نەخۆشخانە یان سەنتەر',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'ژمارەی مۆبایل بۆ پەیوەندی',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () async {
                    if (hospitalCtrl.text.trim().isEmpty ||
                        phoneCtrl.text.trim().isEmpty) {
                      return;
                    }
                    await FirebaseFirestore.instance
                        .collection('blood_requests')
                        .add({
                      'blood': selectedBlood,
                      'area': selectedArea,
                      'hospital': hospitalCtrl.text.trim(),
                      'phone': phoneCtrl.text.trim(),
                      'status': 'active',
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

  void _openRegisterDonorSheet() {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    String selectedBlood = 'O+';
    String selectedArea = AkreConstants.akreAreas.first;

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
                  'خۆتۆمارکردن وەک خوێنبەخش',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'ناوی تەواو',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedBlood,
                  decoration: const InputDecoration(
                    labelText: 'گرووپی خوێن',
                    border: OutlineInputBorder(),
                  ),
                  items: AkreConstants.bloodGroups
                      .map((g) => DropdownMenuItem(
                            value: g,
                            child: Text(g, textDirection: TextDirection.ltr),
                          ))
                      .toList(),
                  onChanged: (v) => setModalState(() => selectedBlood = v ?? 'O+'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedArea,
                  decoration: const InputDecoration(
                    labelText: 'ناوچە لە ئاکرێ',
                    border: OutlineInputBorder(),
                  ),
                  items: AkreConstants.akreAreas
                      .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                      .toList(),
                  onChanged: (v) => setModalState(
                    () => selectedArea = v ?? AkreConstants.akreAreas.first,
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
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () async {
                    if (nameCtrl.text.trim().isEmpty ||
                        phoneCtrl.text.trim().isEmpty) {
                      return;
                    }
                    await FirebaseFirestore.instance.collection('donors').add({
                      'name': nameCtrl.text.trim(),
                      'blood': selectedBlood,
                      'area': selectedArea,
                      'phone': phoneCtrl.text.trim(),
                      'donationCount': 0,
                      'createdAt': FieldValue.serverTimestamp(),
                    });
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('تۆمارکردن'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<QueryDocumentSnapshot> _filterDocs(List<QueryDocumentSnapshot> docs) {
    return docs.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final blood = '${data['blood'] ?? ''}';
      final area = '${data['area'] ?? ''}';
      final blob =
          '${data['name'] ?? ''} ${data['hospital'] ?? ''} $area $blood'
              .toLowerCase();

      final matchBlood =
          _selectedBloodFilter == 'ALL' || blood == _selectedBloodFilter;
      final matchArea =
          _selectedAreaFilter == 'ALL' || area == _selectedAreaFilter;
      final matchQuery =
          _searchQuery.isEmpty || blob.contains(_searchQuery.toLowerCase());

      return matchBlood && matchArea && matchQuery;
    }).toList();
  }

  Widget _buildFilterHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: Column(
        children: [
          TextField(
            onChanged: (v) => setState(() => _searchQuery = v.trim()),
            decoration: const InputDecoration(
              hintText: 'گەڕان بەپێی ناو، نەخۆشخانە یان ناوچە...',
              prefixIcon: Icon(Icons.search_rounded),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _selectedAreaFilter,
            decoration: const InputDecoration(
              labelText: 'ناوچەی ئاکرێ',
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              border: OutlineInputBorder(),
            ),
            items: [
              const DropdownMenuItem(value: 'ALL', child: Text('هەموو ناوچەکان')),
              ...AkreConstants.akreAreas.map(
                (a) => DropdownMenuItem(value: a, child: Text(a)),
              ),
            ],
            onChanged: (v) => setState(() => _selectedAreaFilter = v ?? 'ALL'),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('هەموو خوێنەکان'),
                  selected: _selectedBloodFilter == 'ALL',
                  selectedColor: AppTheme.primaryRed,
                  labelStyle: TextStyle(
                    color: _selectedBloodFilter == 'ALL' ? Colors.white : null,
                  ),
                  onSelected: (_) => setState(() => _selectedBloodFilter = 'ALL'),
                ),
                ...AkreConstants.bloodGroups.map(
                  (bg) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: ChoiceChip(
                      label: Text(bg, textDirection: TextDirection.ltr),
                      selected: _selectedBloodFilter == bg,
                      selectedColor: AppTheme.primaryRed,
                      labelStyle: TextStyle(
                        color: _selectedBloodFilter == bg ? Colors.white : null,
                      ),
                      onSelected: (_) => setState(() => _selectedBloodFilter = bg),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const TabBar(
            labelColor: AppTheme.primaryRed,
            indicatorColor: AppTheme.primaryRed,
            tabs: [
              Tab(text: 'داواکارییەکانی خوێن'),
              Tab(text: 'بانکی بەخشەران'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                // ١. داواکارییەکانی خوێن
                Column(
                  children: [
                    _buildFilterHeader(),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _openAddRequestSheet,
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('داواکاریی نوێی خوێن'),
                        ),
                      ),
                    ),
                    Expanded(
                      child: StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('blood_requests')
                            .orderBy('createdAt', descending: true)
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const Center(child: CircularProgressIndicator());
                          }
                          final docs = _filterDocs(snapshot.data?.docs ?? []);
                          if (docs.isEmpty) {
                            return const Center(child: Text('هیچ داواکارییەک نەدۆزرایەوە.'));
                          }
                          return ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: docs.length,
                            itemBuilder: (context, index) {
                              final data = docs[index].data() as Map<String, dynamic>;
                              return Card(
                                margin: const EdgeInsets.only(bottom: 10),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: AppTheme.primaryRed,
                                    child: Text(
                                      '${data['blood'] ?? ''}',
                                      textDirection: TextDirection.ltr,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  title: Text('${data['hospital'] ?? ''}'),
                                  subtitle: Text('${data['area'] ?? ''} • ${data['phone'] ?? ''}'),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(
                                          Icons.share_rounded,
                                          color: AppTheme.secondaryBlue,
                                        ),
                                        onPressed: () {
                                          SharePlus.instance.share(
                                            ShareParams(
                                              text:
                                                  '🩸 داواکاریی بەپەلەی خوێن (هاوار هاتن - ئاکرێ)\n'
                                                  'گرووپی خوێن: ${data['blood'] ?? ''}\n'
                                                  'نەخۆشخانە: ${data['hospital'] ?? ''}\n'
                                                  'ناوچە: ${data['area'] ?? ''}\n'
                                                  'پەیوەندی: ${data['phone'] ?? ''}',
                                            ),
                                          );
                                        },
                                      ),
                                      IconButton.filled(
                                        style: IconButton.styleFrom(
                                          backgroundColor: Colors.green.shade700,
                                          foregroundColor: Colors.white,
                                        ),
                                        icon: const Icon(Icons.call_rounded),
                                        onPressed: () => _callPhone('${data['phone'] ?? ''}'),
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

                // ٢. بانکی بەخشەران + پاڵەوانانی ئاکرێ + پشوودانی ٩٠ ڕۆژ
                Column(
                  children: [
                    _buildFilterHeader(),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.secondaryBlue,
                          ),
                          onPressed: _openRegisterDonorSheet,
                          icon: const Icon(Icons.person_add_rounded),
                          label: const Text('خۆتۆمارکردن وەک بەخشەر'),
                        ),
                      ),
                    ),
                    Expanded(
                      child: StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('donors')
                            .orderBy('createdAt', descending: true)
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const Center(child: CircularProgressIndicator());
                          }
                          final docs = _filterDocs(snapshot.data?.docs ?? []);
                          if (docs.isEmpty) {
                            return const Center(child: Text('هیچ بەخشەرێک نەدۆزرایەوە.'));
                          }
                          return ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: docs.length,
                            itemBuilder: (context, index) {
                              final doc = docs[index];
                              final data = doc.data() as Map<String, dynamic>;
                              final resting = _isDonorResting(data);
                              final count = (data['donationCount'] as num?)?.toInt() ?? 0;

                              return Card(
                                margin: const EdgeInsets.only(bottom: 10),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: resting
                                        ? Colors.grey
                                        : AppTheme.secondaryBlue,
                                    child: Text(
                                      '${data['blood'] ?? ''}',
                                      textDirection: TextDirection.ltr,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${data['name'] ?? ''}',
                                          style: const TextStyle(fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                      if (count > 0)
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: Colors.amber.shade100,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            '🏅 $count جار',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.amber.shade900,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  subtitle: Text(
                                    resting
                                        ? 'لە پشوودایە (${_daysRemaining(data)} ڕۆژ ماوە)'
                                        : '${data['area'] ?? ''} • ${data['phone'] ?? ''}',
                                  ),
                                  trailing: resting
                                      ? const Icon(Icons.bedtime_rounded, color: Colors.grey)
                                      : Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              tooltip: 'تۆمارکردنی بەخشین (پشووی ٩٠ ڕۆژ)',
                                              icon: const Icon(
                                                Icons.workspace_premium_rounded,
                                                color: Colors.amber,
                                              ),
                                              onPressed: () async {
                                                await doc.reference.update({
                                                  'lastDonatedAt': FieldValue.serverTimestamp(),
                                                  'donationCount': FieldValue.increment(1),
                                                });
                                              },
                                            ),
                                            IconButton.filled(
                                              style: IconButton.styleFrom(
                                                backgroundColor: Colors.green.shade700,
                                                foregroundColor: Colors.white,
                                              ),
                                              icon: const Icon(Icons.call_rounded),
                                              onPressed: () =>
                                                  _callPhone('${data['phone'] ?? ''}'),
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}
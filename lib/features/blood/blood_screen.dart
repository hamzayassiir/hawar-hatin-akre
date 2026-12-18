import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/akre_constants.dart';
import '../../core/localization/app_localizations.dart';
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

  void _openAddRequestSheet(AppController app) {
    final hospitalCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    String selectedBlood = 'O+';
    String selectedArea = AkreConstants.akreAreas.first;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceDark,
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
                Text(
                  app.t('add_blood_req_title'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedBlood,
                  decoration: InputDecoration(
                    labelText: app.t('needed_blood_group'),
                  ),
                  items: AkreConstants.bloodGroups
                      .map((g) => DropdownMenuItem(
                            value: g,
                            child: Text(g, textDirection: TextDirection.ltr),
                          ))
                      .toList(),
                  onChanged: (v) =>
                      setModalState(() => selectedBlood = v ?? 'O+'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedArea,
                  decoration: InputDecoration(
                    labelText: app.t('akre_area_label'),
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
                  decoration: InputDecoration(
                    labelText: app.t('hospital_name_label'),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: app.t('phone_label'),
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
                  child: Text(app.t('publish_btn')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openRegisterDonorSheet(AppController app) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    String selectedBlood = 'O+';
    String selectedArea = AkreConstants.akreAreas.first;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceDark,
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
                Text(
                  app.t('register_donor_title'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: app.t('full_name_label'),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedBlood,
                  decoration: InputDecoration(
                    labelText: app.t('blood_group_label'),
                  ),
                  items: AkreConstants.bloodGroups
                      .map((g) => DropdownMenuItem(
                            value: g,
                            child: Text(g, textDirection: TextDirection.ltr),
                          ))
                      .toList(),
                  onChanged: (v) =>
                      setModalState(() => selectedBlood = v ?? 'O+'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedArea,
                  decoration: InputDecoration(
                    labelText: app.t('akre_area_label'),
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
                  decoration: InputDecoration(
                    labelText: app.t('phone_label'),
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
                  child: Text(app.t('register_btn')),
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

  Widget _buildFilterHeader(AppController app) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: Column(
        children: [
          TextField(
            onChanged: (v) => setState(() => _searchQuery = v.trim()),
            decoration: InputDecoration(
              hintText: app.t('search_blood_hint'),
              prefixIcon: const Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _selectedAreaFilter,
            decoration: InputDecoration(
              labelText: app.t('akre_area_label'),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            items: [
              DropdownMenuItem(value: 'ALL', child: Text(app.t('all_areas'))),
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
                  backgroundColor: AppTheme.surfaceDark,
                  side: BorderSide(
                    color: _selectedBloodFilter == 'ALL'
                        ? AppTheme.primaryRed
                        : AppTheme.cardBorder,
                  ),
                  label: Text(app.t('all_blood_types')),
                  selected: _selectedBloodFilter == 'ALL',
                  selectedColor: AppTheme.primaryRed,
                  labelStyle: TextStyle(
                    color: _selectedBloodFilter == 'ALL'
                        ? Colors.white
                        : Colors.white70,
                  ),
                  onSelected: (_) =>
                      setState(() => _selectedBloodFilter = 'ALL'),
                ),
                ...AkreConstants.bloodGroups.map(
                  (bg) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: ChoiceChip(
                      backgroundColor: AppTheme.surfaceDark,
                      side: BorderSide(
                        color: _selectedBloodFilter == bg
                            ? AppTheme.primaryRed
                            : AppTheme.cardBorder,
                      ),
                      label: Text(bg, textDirection: TextDirection.ltr),
                      selected: _selectedBloodFilter == bg,
                      selectedColor: AppTheme.primaryRed,
                      labelStyle: TextStyle(
                        color: _selectedBloodFilter == bg
                            ? Colors.white
                            : Colors.white70,
                      ),
                      onSelected: (_) =>
                          setState(() => _selectedBloodFilter = bg),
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
    final app = context.watch<AppController>();

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          TabBar(
            dividerColor: Colors.transparent,
            labelColor: AppTheme.primaryRed,
            unselectedLabelColor: Colors.white60,
            indicatorColor: AppTheme.primaryRed,
            labelStyle: const TextStyle(fontWeight: FontWeight.bold),
            tabs: [
              Tab(text: app.t('blood_requests_tab')),
              Tab(text: app.t('donors_bank_tab')),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                // ١. داواکارییەکانی خوێن
                Column(
                  children: [
                    _buildFilterHeader(app),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => _openAddRequestSheet(app),
                          icon: const Icon(Icons.add_rounded),
                          label: Text(app.t('new_blood_req_btn')),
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
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }
                          final docs = _filterDocs(snapshot.data?.docs ?? []);
                          if (docs.isEmpty) {
                            return Center(child: Text(app.t('no_blood_reqs')));
                          }
                          return ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: docs.length,
                            itemBuilder: (context, index) {
                              final data =
                                  docs[index].data() as Map<String, dynamic>;
                              return Card(
                                margin: const EdgeInsets.only(bottom: 10),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  leading: Container(
                                    width: 46,
                                    height: 46,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: AppTheme.primaryRed,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Text(
                                      '${data['blood'] ?? ''}',
                                      textDirection: TextDirection.ltr,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                  title: Text(
                                    '${data['hospital'] ?? ''}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${data['area'] ?? ''} • ${data['phone'] ?? ''}',
                                    style: const TextStyle(
                                      color: Colors.white60,
                                    ),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(
                                          Icons.share_rounded,
                                          color: AppTheme.accentBlue,
                                        ),
                                        onPressed: () {
                                          SharePlus.instance.share(
                                            ShareParams(
                                              text:
                                                  '🩸 ${app.t('urgent_blood_banner')} (${app.t('app_title')})\n'
                                                  '${data['blood'] ?? ''} | ${data['hospital'] ?? ''}\n'
                                                  '${data['area'] ?? ''} | ${data['phone'] ?? ''}',
                                            ),
                                          );
                                        },
                                      ),
                                      IconButton.filled(
                                        style: IconButton.styleFrom(
                                          backgroundColor: AppTheme.accentGreen,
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

                // ٢. بانکی بەخشەران
                Column(
                  children: [
                    _buildFilterHeader(app),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.accentBlue,
                          ),
                          onPressed: () => _openRegisterDonorSheet(app),
                          icon: const Icon(Icons.person_add_rounded),
                          label: Text(app.t('register_donor_btn')),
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
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }
                          final docs = _filterDocs(snapshot.data?.docs ?? []);
                          if (docs.isEmpty) {
                            return Center(
                              child: Text(app.t('no_donors_found')),
                            );
                          }
                          return ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: docs.length,
                            itemBuilder: (context, index) {
                              final doc = docs[index];
                              final data = doc.data() as Map<String, dynamic>;
                              final resting = _isDonorResting(data);
                              final count =
                                  (data['donationCount'] as num?)?.toInt() ?? 0;

                              return Card(
                                margin: const EdgeInsets.only(bottom: 10),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  leading: Container(
                                    width: 46,
                                    height: 46,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: resting
                                          ? Colors.blueGrey
                                          : AppTheme.accentBlue,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Text(
                                      '${data['blood'] ?? ''}',
                                      textDirection: TextDirection.ltr,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${data['name'] ?? ''}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      if (count > 0)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.amber
                                                .withValues(alpha: 0.18),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            '🏅 $count ${app.t('times_donated')}',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.amber,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  subtitle: Text(
                                    resting
                                        ? '${app.t('donor_resting')} (${_daysRemaining(data)} ${app.t('days_left')})'
                                        : '${data['area'] ?? ''} • ${data['phone'] ?? ''}',
                                    style: const TextStyle(
                                      color: Colors.white60,
                                    ),
                                  ),
                                  trailing: resting
                                      ? const Icon(
                                          Icons.bedtime_rounded,
                                          color: Colors.grey,
                                        )
                                      : Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              tooltip:
                                                  app.t('mark_donated_tip'),
                                              icon: const Icon(
                                                Icons.workspace_premium_rounded,
                                                color: Colors.amber,
                                              ),
                                              onPressed: () async {
                                                await doc.reference.update({
                                                  'lastDonatedAt': FieldValue
                                                      .serverTimestamp(),
                                                  'donationCount':
                                                      FieldValue.increment(1),
                                                });
                                              },
                                            ),
                                            IconButton.filled(
                                              style: IconButton.styleFrom(
                                                backgroundColor:
                                                    AppTheme.accentGreen,
                                                foregroundColor: Colors.white,
                                              ),
                                              icon:
                                                  const Icon(Icons.call_rounded),
                                              onPressed: () => _callPhone(
                                                '${data['phone'] ?? ''}',
                                              ),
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
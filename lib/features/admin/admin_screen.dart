import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/akre_constants.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/services/ai_config_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/theme/app_theme.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  Future<bool> _isRestrictedRole(String uid) async {
    final phDoc = await FirebaseFirestore.instance
        .collection('pharmacy_accounts')
        .doc(uid)
        .get();
    if (phDoc.exists) return true;

    final nurseDoc = await FirebaseFirestore.instance
        .collection('nurse_accounts')
        .doc(uid)
        .get();
    return nurseDoc.exists;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final user = snapshot.data;
        if (user == null) return const _AdminLoginView();

        return FutureBuilder<bool>(
          future: _isRestrictedRole(user.uid),
          builder: (context, roleSnap) {
            if (roleSnap.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            if (roleSnap.data == true) {
              return Scaffold(
                appBar: AppBar(title: const Text('پانێڵی ئەدمین')),
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.lock_rounded,
                          size: 60,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'ئەم هەژمارە تایبەتە بە سەیدەلیە یان پەرستار و دەسەڵاتی ئەدمینی نییە.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => FirebaseAuth.instance.signOut(),
                          child: const Text('چوونەدەرەوە'),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }
            return const _AdminDashboardView();
          },
        );
      },
    );
  }
}

class _AdminLoginView extends StatefulWidget {
  const _AdminLoginView();

  @override
  State<_AdminLoginView> createState() => _AdminLoginViewState();
}

class _AdminLoginViewState extends State<_AdminLoginView> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  Future<void> _login() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text.trim(),
      );
      await NotificationService.instance.setAdminSubscription(true);
    } on FirebaseAuthException catch (e) {
      setState(() => _error = 'ئیمەیڵ یان پاسۆرد هەڵەیە (${e.code})');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    return Scaffold(
      appBar: AppBar(title: Text(app.t('admin_panel'))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.shield_rounded,
                  size: 64,
                  color: AppTheme.secondaryBlue,
                ),
                const SizedBox(height: 12),
                const Text(
                  'چوونەژوورەوەی ئەدمین',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'ئیمەیڵی ئەدمین',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'وشەی نهێنی',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(_error!, style: const TextStyle(color: Colors.red)),
                ],
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _loading ? null : _login,
                  child: _loading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('چوونەژوورەوە'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminDashboardView extends StatelessWidget {
  const _AdminDashboardView();

  void _openAddPharmacySheet(BuildContext context) {
    final nameCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final latCtrl = TextEditingController();
    final lngCtrl = TextEditingController();
    String selectedArea = AkreConstants.akreAreas.first;
    bool isOnDuty = true;
    bool gettingLoc = false;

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
                  'زیادکردنی دەرمانخانەی نوێ',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'ناوی دەرمانخانە',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedArea,
                  decoration: const InputDecoration(
                    labelText: 'ناوچە',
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
                  controller: addressCtrl,
                  decoration: const InputDecoration(
                    labelText: 'ناونیشانی ورد',
                    border: OutlineInputBorder(),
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
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: latCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Lat (بۆ نەخشە)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: lngCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Lng (بۆ نەخشە)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: gettingLoc
                      ? null
                      : () async {
                          setModalState(() => gettingLoc = true);
                          try {
                            var perm = await Geolocator.checkPermission();
                            if (perm == LocationPermission.denied) {
                              perm = await Geolocator.requestPermission();
                            }
                            final pos = await Geolocator.getCurrentPosition();
                            latCtrl.text = pos.latitude.toStringAsFixed(6);
                            lngCtrl.text = pos.longitude.toStringAsFixed(6);
                          } catch (_) {}
                          setModalState(() => gettingLoc = false);
                        },
                  icon: const Icon(Icons.my_location_rounded),
                  label: Text(
                    gettingLoc
                        ? 'وەرگرتنی شوێن...'
                        : 'وەرگرتنی شوێنی GPSی ئێستا',
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('ئەمشەو ئێشکگرە'),
                  value: isOnDuty,
                  onChanged: (v) => setModalState(() => isOnDuty = v),
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: () async {
                    if (nameCtrl.text.trim().isEmpty ||
                        phoneCtrl.text.trim().isEmpty) {
                      return;
                    }
                    await FirebaseFirestore.instance
                        .collection('pharmacies')
                        .add({
                      'name': nameCtrl.text.trim(),
                      'area': selectedArea,
                      'address': addressCtrl.text.trim(),
                      'phone': phoneCtrl.text.trim(),
                      'lat': double.tryParse(latCtrl.text.trim()),
                      'lng': double.tryParse(lngCtrl.text.trim()),
                      'isOnDuty': isOnDuty,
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

  void _openAddDoctorSheet(BuildContext context) {
    final nameCtrl = TextEditingController();
    final hoursCtrl = TextEditingController(text: '٤ی ئێوارە تا ٩ی شەو');
    final phoneCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    const specialties = [
      'هەناو',
      'منداڵان',
      'ژنان و منداڵبوون',
      'ددان',
      'چاو',
      'ئێسک و شکاوی',
      'تاقیگە',
      'سۆنەر و تیشک',
    ];
    String specialty = specialties.first;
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
                  items: specialties
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) =>
                      setModalState(() => specialty = v ?? specialties.first),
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
    final app = context.watch<AppController>();

    return DefaultTabController(
      length: 15,
      child: Scaffold(
        appBar: AppBar(
          title: Text(app.t('admin_panel')),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout_rounded),
              tooltip: 'چوونەدەرەوە',
              onPressed: () async {
                await NotificationService.instance.setAdminSubscription(false);
                await FirebaseAuth.instance.signOut();
              },
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            labelColor: AppTheme.primaryRed,
            indicatorColor: AppTheme.primaryRed,
            tabs: [
              Tab(text: 'ئامار و شار'),
              Tab(text: 'SOS'),
              Tab(text: 'داواکاری خوێن'),
              Tab(text: 'ونبووان و هاوکاری'),
              Tab(text: 'دەرمانخانەکان'),
              Tab(text: 'بەخشەران'),
              Tab(text: 'پزیشکان'),
              Tab(text: 'بانکی ئۆکسجین'),
              Tab(text: 'بەڵگەنامەکان'),
              Tab(text: 'ڕاپۆرتەکان'),
              Tab(text: 'پێشنیارەکان'),
              Tab(text: 'کلیلی AI'),
              Tab(text: 'ئەپدەیتی ئەپ'),
              Tab(text: 'هەژمارەکان'),
              Tab(text: 'کەمپینی خێرخوازی'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // ١. ئامار و شار
            const _CityAlertAndStatsTab(),

            // ٢. SOS
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('sos_alerts')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(child: Text('هیچ داواکارییەکی SOS نییە.'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map;
                    final status = data['status'] ?? 'pending';
                    final videoUrl = '${data['videoUrl'] ?? ''}'.trim();
                    final source = '${data['source'] ?? 'sos_button'}';

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.warning_rounded,
                                  color: status == 'dispatched'
                                      ? Colors.green
                                      : AppTheme.primaryRed,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${data['userName'] ?? 'هاووڵاتی'} (${data['incidentType'] ?? 'SOS'})',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                Chip(label: Text('$status')),
                              ],
                            ),
                            Text(
                              'خوێن: ${data['bloodType'] ?? '-'} • GPS: ${data['locationText'] ?? ''}',
                            ),
                            if (videoUrl.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red.shade700,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 11,
                                      horizontal: 14,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: () async {
                                    final uri = Uri.tryParse(videoUrl);
                                    if (uri != null) {
                                      await launchUrl(
                                        uri,
                                        mode: LaunchMode.externalApplication,
                                      );
                                    }
                                  },
                                  icon: const Icon(
                                    Icons.play_circle_fill_rounded,
                                    size: 22,
                                  ),
                                  label: Text(
                                    source == 'offline_sms'
                                        ? 'بینینی ڤیدیۆی ڕووداو (نێردراوە بە SMS)'
                                        : 'بینینی ڤیدیۆی ڕاستەوخۆی ڕووداو (SOS)',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                if (status == 'pending')
                                  ElevatedButton(
                                    onPressed: () => doc.reference
                                        .update({'status': 'dispatched'}),
                                    child: const Text('ناردنی تیم'),
                                  ),
                                if (status == 'dispatched')
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.green.shade700,
                                    ),
                                    onPressed: () => doc.reference
                                        .update({'status': 'resolved'}),
                                    child: const Text('تەواوبوو'),
                                  ),
                                const SizedBox(width: 8),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                  ),
                                  onPressed: () => doc.reference.delete(),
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

            // ٣. داواکاری خوێن
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('blood_requests')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data?.docs ?? [];
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map;
                    final active = (data['status'] ?? 'active') == 'active';
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor:
                              active ? AppTheme.primaryRed : Colors.grey,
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
                        subtitle: Text(
                          '${data['phone'] ?? ''} • ${active ? 'چالاک' : 'دابینکرا'}',
                        ),
                        trailing: active
                            ? TextButton(
                                onPressed: () => doc.reference
                                    .update({'status': 'fulfilled'}),
                                child: const Text('دابینکرا'),
                              )
                            : IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                ),
                                onPressed: () => doc.reference.delete(),
                              ),
                      ),
                    );
                  },
                );
              },
            ),

            // ٤. ونبووان و هاوکاری
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('urgent_help')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(child: Text('هیچ حاڵەتێک تۆمار نەکراوە.'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map;
                    final active = (data['status'] ?? 'active') == 'active';
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        title: Text(
                          '${data['title'] ?? ''}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '${data['type'] ?? ''} • ${data['area'] ?? ''} • ${data['phone'] ?? ''}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (active)
                              TextButton(
                                onPressed: () => doc.reference
                                    .update({'status': 'resolved'}),
                                child: const Text('تەواوبوو'),
                              ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                              onPressed: () => doc.reference.delete(),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),

            // ٥. دەرمانخانەکان
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _openAddPharmacySheet(context),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('زیادکردنی دەرمانخانەی نوێ'),
                    ),
                  ),
                ),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('pharmacies')
                        .orderBy('createdAt', descending: true)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final docs = snapshot.data?.docs ?? [];
                      return ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          final doc = docs[index];
                          final data = doc.data() as Map;
                          final isOnDuty = data['isOnDuty'] == true;
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              title: Text(
                                '${data['name'] ?? ''}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                '${data['area'] ?? ''} • ${data['phone'] ?? ''}',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Switch(
                                    value: isOnDuty,
                                    activeThumbColor: Colors.green.shade700,
                                    onChanged: (v) =>
                                        doc.reference.update({'isOnDuty': v}),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: Colors.red,
                                    ),
                                    onPressed: () => doc.reference.delete(),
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

            // ٦. بەخشەران
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('donors')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data?.docs ?? [];
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map;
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
                        title: Text('${data['name'] ?? ''}'),
                        subtitle: Text(
                          '${data['area'] ?? ''} • ${data['phone'] ?? ''}',
                        ),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                          ),
                          onPressed: () => doc.reference.delete(),
                        ),
                      ),
                    );
                  },
                );
              },
            ),

            // ٧. پزیشکان
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _openAddDoctorSheet(context),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('زیادکردنی پزیشک، تاقیگە یان سۆنەر'),
                    ),
                  ),
                ),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('doctors')
                        .orderBy('createdAt', descending: true)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final docs = snapshot.data?.docs ?? [];
                      if (docs.isEmpty) {
                        return const Center(
                          child: Text('هیچ پزیشکێک تۆمار نەکراوە.'),
                        );
                      }
                      return ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          final doc = docs[index];
                          final data = doc.data() as Map;
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              leading: const CircleAvatar(
                                backgroundColor: AppTheme.secondaryBlue,
                                child: Icon(
                                  Icons.local_hospital_rounded,
                                  color: Colors.white,
                                ),
                              ),
                              title: Text(
                                '${data['name'] ?? ''}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                '${data['specialty'] ?? ''} • ${data['area'] ?? ''} • ${data['phone'] ?? ''}',
                              ),
                              trailing: IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                ),
                                onPressed: () => doc.reference.delete(),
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

            // ٨. بانکی ئۆکسجین
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('oxygen_bank')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(child: Text('هیچ ئامێرێک تۆمار نەکراوە.'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map;
                    final isAvailable = data['isAvailable'] == true;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        title: Text(
                          '${data['itemType'] ?? ''}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '${data['ownerName'] ?? ''} • ${data['area'] ?? ''} • ${isAvailable ? 'بەردەستە' : 'لای نەخۆشە'}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Switch(
                              value: isAvailable,
                              activeThumbColor: Colors.teal.shade700,
                              onChanged: (v) =>
                                  doc.reference.update({'isAvailable': v}),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                              onPressed: () => doc.reference.delete(),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),

            // ٩. بەڵگەنامەکان
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('lost_found')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(
                    child: Text('هیچ بەڵگەنامەیەک تۆمار نەکراوە.'),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        title: Text(
                          '${data['title'] ?? ''}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '${data['kind'] ?? ''} • ${data['category'] ?? ''} • ${data['phone'] ?? ''}',
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          onPressed: () => doc.reference.delete(),
                        ),
                      ),
                    );
                  },
                );
              },
            ),

            // ١٠. ڕاپۆرتی پۆستە هەڵەکان
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('reports')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(child: Text('هیچ ڕاپۆرتێک نەنێردراوە.'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map;
                    final col = '${data['collection'] ?? ''}';
                    final targetId = '${data['docId'] ?? ''}';
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: const Icon(Icons.flag_rounded, color: Colors.red),
                        title: Text(
                          '${data['itemTitle'] ?? 'پۆست'}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          'هۆکار: ${data['reason'] ?? ''}\nبەش: $col',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (col.isNotEmpty && targetId.isNotEmpty)
                              TextButton(
                                onPressed: () async {
                                  await FirebaseFirestore.instance
                                      .collection(col)
                                      .doc(targetId)
                                      .delete();
                                  await doc.reference.delete();
                                },
                                child: const Text(
                                  'سڕینەوەی پۆست',
                                  style: TextStyle(color: Colors.red),
                                ),
                              ),
                            IconButton(
                              icon: const Icon(Icons.close, color: Colors.grey),
                              onPressed: () => doc.reference.delete(),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),

            // ١١. پێشنیارەکان
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('suggestions')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(
                    child: Text('هیچ پێشنیارێک نەنێردراوە.'),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: const Icon(
                          Icons.message_rounded,
                          color: AppTheme.secondaryBlue,
                        ),
                        title: Text('${data['note'] ?? ''}'),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                          ),
                          onPressed: () => doc.reference.delete(),
                        ),
                      ),
                    );
                  },
                );
              },
            ),

            // ١٢. کۆنترۆڵکردنی کلیلی Gemini AI
            const _AiKeyAdminTab(),

            // ١٣. بەڕێوەبردنی ئەپدەیتی ئەپ
            const _AppUpdateAdminTab(),

            // ١٤. دروستکردنی هەژماری سەیدەلیە و پەرستار
            const _AccountsAdminTab(),

            // ١٥. کەمپینی خێرخوازی
            const _CharityAdminTab(),
          ],
        ),
      ),
    );
  }
}

class _AiKeyAdminTab extends StatefulWidget {
  const _AiKeyAdminTab();

  @override
  State<_AiKeyAdminTab> createState() => _AiKeyAdminTabState();
}

class _AiKeyAdminTabState extends State<_AiKeyAdminTab> {
  final _keyCtrl = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadCurrentKey();
  }

  Future<void> _loadCurrentKey() async {
    final doc = await FirebaseFirestore.instance
        .collection('app_config')
        .doc('ai')
        .get();
    if (doc.exists && mounted) {
      _keyCtrl.text = '${doc.data()?['geminiApiKey'] ?? ''}';
    }
  }

  Future<void> _saveKey() async {
    if (_keyCtrl.text.trim().isEmpty) return;
    setState(() => _saving = true);
    await FirebaseFirestore.instance.collection('app_config').doc('ai').set({
      'geminiApiKey': _keyCtrl.text.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    AiConfigService.clearCache();
    if (mounted) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('کلیلی Gemini AI بۆ هەموو بەکارهێنەران نوێکرایەوە ✓'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'کۆنترۆڵکردنی کلیلی Gemini API لە یەک شوێنەوە',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 8),
        const Text(
          'لێرەوە کلیلەکە دابنێ یان هەرکات ویستت بیگۆڕە؛ یەکسەر لە هەر ٤ بەشە زیرەکەکەی AI (فریاگوزاری، پشکنەری نیشانە، دەرمان، و تەحلیل) لای هەموو بەکارهێنەران کار دەکات بێ پێویستی بە ئەپدەیتی APK.',
          style: TextStyle(color: Colors.grey, height: 1.5),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _keyCtrl,
          decoration: const InputDecoration(
            labelText: 'Gemini API Key (AIza...)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 14),
        ElevatedButton.icon(
          onPressed: _saving ? null : _saveKey,
          icon: const Icon(Icons.key_rounded),
          label: Text(_saving ? 'پاشەکەوت دەکرێت...' : 'پاشەکەوتکردنی کلیلی AI'),
        ),
      ],
    );
  }
}

class _CityAlertAndStatsTab extends StatefulWidget {
  const _CityAlertAndStatsTab();

  @override
  State<_CityAlertAndStatsTab> createState() => _CityAlertAndStatsTabState();
}

class _CityAlertAndStatsTabState extends State<_CityAlertAndStatsTab> {
  final _titleCtrl = TextEditingController();
  final _msgCtrl = TextEditingController();
  String _level = 'danger';
  bool _saving = false;

  Future<void> _publish(bool active) async {
    setState(() => _saving = true);
    await FirebaseFirestore.instance
        .collection('city_alerts')
        .doc('current')
        .set({
      'title': _titleCtrl.text.trim(),
      'message': _msgCtrl.text.trim(),
      'level': _level,
      'isActive': active,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (mounted) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            active
                ? 'ئاگادارکردنەوەکە بڵاوکرایەوە.'
                : 'شریتی ئاگادارکردنەوەکە لابرا.',
          ),
        ),
      );
    }
  }

  Widget _statCard(String collection, String label, IconData icon, Color color) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection(collection).snapshots(),
      builder: (context, snapshot) {
        final count = snapshot.data?.docs.length ?? 0;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Icon(icon, color: color, size: 28),
                const SizedBox(height: 6),
                Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                Text(label, style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'پوختەی ئامارەکان',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.45,
          children: [
            _statCard(
              'sos_alerts',
              'کۆی SOS',
              Icons.sos_rounded,
              AppTheme.primaryRed,
            ),
            _statCard(
              'blood_requests',
              'داواکاری خوێن',
              Icons.bloodtype_rounded,
              AppTheme.darkRed,
            ),
            _statCard(
              'donors',
              'خوێنبەخشەکان',
              Icons.people_rounded,
              AppTheme.secondaryBlue,
            ),
            _statCard(
              'pharmacies',
              'دەرمانخانەکان',
              Icons.local_pharmacy_rounded,
              Colors.green.shade700,
            ),
          ],
        ),
        const Divider(height: 32),
        const Text(
          'شریتی ئاگادارکردنەوەی بەپەلەی شاری ئاکرێ',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _titleCtrl,
          decoration: const InputDecoration(
            labelText: 'سەردێڕ',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _msgCtrl,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'دەقی هۆشداری',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _level,
          decoration: const InputDecoration(
            labelText: 'ڕەنگی شریت',
            border: OutlineInputBorder(),
          ),
          items: const [
            DropdownMenuItem(value: 'danger', child: Text('بەپەلە (سوور)')),
            DropdownMenuItem(value: 'warning', child: Text('هۆشداری (پرتەقاڵی)')),
            DropdownMenuItem(value: 'info', child: Text('گشتی (شینی تۆخ)')),
          ],
          onChanged: (v) => setState(() => _level = v ?? 'danger'),
        ),
        const SizedBox(height: 14),
        ElevatedButton.icon(
          onPressed: _saving ? null : () => _publish(true),
          icon: const Icon(Icons.campaign_rounded),
          label: const Text('بڵاوکردنەوە لەسەر شاشەی ئەپ'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _saving ? null : () => _publish(false),
          icon: const Icon(Icons.visibility_off_rounded),
          label: const Text('لابردنی شریتی ئاگادارکردنەوە'),
        ),
      ],
    );
  }
}

class _AppUpdateAdminTab extends StatefulWidget {
  const _AppUpdateAdminTab();

  @override
  State<_AppUpdateAdminTab> createState() => _AppUpdateAdminTabState();
}

class _AppUpdateAdminTabState extends State<_AppUpdateAdminTab> {
  final _versionCtrl = TextEditingController(text: '1.0.1');
  final _urlCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  bool _force = false;
  bool _saving = false;

  Future<void> _saveUpdate() async {
    if (_versionCtrl.text.trim().isEmpty || _urlCtrl.text.trim().isEmpty) return;
    setState(() => _saving = true);
    await FirebaseFirestore.instance.collection('app_config').doc('latest').set({
      'version': _versionCtrl.text.trim(),
      'downloadUrl': _urlCtrl.text.trim(),
      'notes': _notesCtrl.text.trim(),
      'forceUpdate': _force,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (mounted) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('زانیاریی ئەپدەیتی نوێ پاشەکەوت کرا.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'بڵاوکردنەوەی ئاگادارکردنەوەی وەشانی نوێ (APK / Play)',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _versionCtrl,
          decoration: const InputDecoration(
            labelText: 'ژمارەی وەشانی نوێ (بۆ نموونە: 1.0.1)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _urlCtrl,
          decoration: const InputDecoration(
            labelText: 'لینکی دابەزاندن (Telegram / Drive / Play)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _notesCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'تایبەتمەندییە نوێیەکان',
            border: OutlineInputBorder(),
          ),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('ئەپدەیتی ناچاری بێت (بەکارهێنەر نەتوانێت دایبخات)'),
          value: _force,
          onChanged: (v) => setState(() => _force = v),
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: _saving ? null : _saveUpdate,
          icon: const Icon(Icons.system_update_rounded),
          label: const Text('پاشەکەوتکردن و ئاگادارکردنەوەی بەکارهێنەران'),
        ),
      ],
    );
  }
}

class _AccountsAdminTab extends StatefulWidget {
  const _AccountsAdminTab();

  @override
  State<_AccountsAdminTab> createState() => _AccountsAdminTabState();
}

class _AccountsAdminTabState extends State<_AccountsAdminTab> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  String _role = 'pharmacy'; // 'pharmacy' یان 'nurse'
  bool _creating = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _createAccount() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text.trim();
    final name = _nameCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();
    final address = _addressCtrl.text.trim();

    if (name.isEmpty || email.isEmpty || pass.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ناو و ئیمەیڵ بنووسە و وشەی نهێنی لانیکەم ٦ پیت بێت.'),
        ),
      );
      return;
    }

    setState(() => _creating = true);
    FirebaseApp? tempApp;
    try {
      tempApp = await Firebase.initializeApp(
        name: 'temp_acc_${DateTime.now().millisecondsSinceEpoch}',
        options: Firebase.app().options,
      );
      final tempAuth = FirebaseAuth.instanceFor(app: tempApp);
      final cred = await tempAuth.createUserWithEmailAndPassword(
        email: email,
        password: pass,
      );
      final newUid = cred.user!.uid;
      final collection =
          _role == 'pharmacy' ? 'pharmacy_accounts' : 'nurse_accounts';

      await FirebaseFirestore.instance.collection(collection).doc(newUid).set({
        'email': email,
        'name': name,
        'phone': phone,
        'address': address,
        'role': _role,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await tempAuth.signOut();

      if (mounted) {
        _nameCtrl.clear();
        _phoneCtrl.clear();
        _addressCtrl.clear();
        _emailCtrl.clear();
        _passCtrl.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.green.shade700,
            content: Text(
              _role == 'pharmacy'
                  ? 'هەژماری سەیدەلییەکە بە سەرکەوتوویی دروست کرا ✓'
                  : 'هەژماری پەرستارەکە بە سەرکەوتوویی دروست کرا ✓',
            ),
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('هەڵە لە دروستکردن: ${e.message ?? e.code}')),
        );
      }
    } finally {
      await tempApp?.delete();
      if (mounted) setState(() => _creating = false);
    }
  }

  Widget _accountsList(String collection, String title, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 8),
          child: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
        ),
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection(collection)
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, snap) {
            final docs = snap.data?.docs ?? [];
            if (docs.isEmpty) {
              return const Text(
                'هیچ هەژمارێک نییە.',
                style: TextStyle(color: Colors.grey),
              );
            }
            return Column(
              children: docs.map((doc) {
                final d = doc.data() as Map;
                final phone = '${d['phone'] ?? ''}'.trim();
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: color,
                      child: Icon(
                        collection == 'pharmacy_accounts'
                            ? Icons.local_pharmacy_rounded
                            : Icons.medical_information_rounded,
                        color: Colors.white,
                      ),
                    ),
                    title: Text(
                      '${d['name'] ?? ''}'.isEmpty
                          ? '${d['email'] ?? ''}'
                          : '${d['name']}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      phone.isEmpty
                          ? '${d['email'] ?? ''}'
                          : '${d['email'] ?? ''} • $phone',
                    ),
                    trailing: IconButton(
                      tooltip: 'ڕاگرتنی دەسەڵات',
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () => doc.reference.delete(),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'دروستکردنی هەژماری نوێ بۆ سەیدەلیە یان پەرستار',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _role,
          decoration: const InputDecoration(
            labelText: 'جۆری هەژمار',
            border: OutlineInputBorder(),
          ),
          items: const [
            DropdownMenuItem(value: 'pharmacy', child: Text('سەیدەلیە')),
            DropdownMenuItem(value: 'nurse', child: Text('پەرستاری ماڵەوە')),
          ],
          onChanged: (v) => setState(() => _role = v ?? 'pharmacy'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _nameCtrl,
          decoration: const InputDecoration(
            labelText: 'ناوی سەیدەلیە یان پەرستار',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _phoneCtrl,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'ژمارەی مۆبایل',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _addressCtrl,
          decoration: const InputDecoration(
            labelText: 'ناونیشان (ئارەزوومەندانە)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'ئیمەیڵ',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _passCtrl,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'وشەی نهێنی (لانیکەم ٦ پیت)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 14),
        ElevatedButton.icon(
          onPressed: _creating ? null : _createAccount,
          icon: const Icon(Icons.person_add_rounded),
          label: Text(_creating ? 'دروست دەکرێت...' : 'دروستکردنی هەژمار'),
        ),
        const Divider(height: 30),
        _accountsList(
          'pharmacy_accounts',
          'هەژمارە تۆمارکراوەکانی سەیدەلییەکان',
          Colors.green.shade700,
        ),
        _accountsList(
          'nurse_accounts',
          'هەژمارە تۆمارکراوەکانی پەرستاران',
          Colors.teal.shade700,
        ),
      ],
    );
  }
}

class _CharityAdminTab extends StatefulWidget {
  const _CharityAdminTab();

  @override
  State<_CharityAdminTab> createState() => _CharityAdminTabState();
}

class _CharityAdminTabState extends State<_CharityAdminTab> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _targetCtrl = TextEditingController();
  final _fibCtrl = TextEditingController();
  final _fastPayCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _targetCtrl.dispose();
    _fibCtrl.dispose();
    _fastPayCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  String _formatIqd(num amount) {
    final s = amount.toInt().toString();
    return s.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
  }

  Future<void> _addCampaign() async {
    final title = _titleCtrl.text.trim();
    final desc = _descCtrl.text.trim();
    final target =
        int.tryParse(_targetCtrl.text.trim().replaceAll(',', '')) ?? 0;
    final fib = _fibCtrl.text.trim();
    final fastPay = _fastPayCtrl.text.trim();

    if (title.isEmpty || target <= 0 || (fib.isEmpty && fastPay.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'سەردێڕ و بڕی پێویست و لانی کەم ژمارەیەکی FIB یان FastPay بنووسە.',
          ),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.collection('charity_campaigns').add({
        'title': title,
        'description': desc,
        'targetAmount': target,
        'collectedAmount': 0,
        'fibNumber': fib,
        'fastPayNumber': fastPay,
        'phone': _phoneCtrl.text.trim(),
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        _titleCtrl.clear();
        _descCtrl.clear();
        _targetCtrl.clear();
        _fibCtrl.clear();
        _fastPayCtrl.clear();
        _phoneCtrl.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.green.shade700,
            content: const Text(
              'کەمپینە خێرخوازییەکە بە سەرکەوتوویی بڵاوکرایەوە ✓',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _updateCollectedDialog(DocumentSnapshot doc, int current) async {
    final ctrl = TextEditingController(text: '$current');
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('نوێکردنەوەی بڕی کۆکراوە (دینار)'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'کۆی گشتیی بڕی کۆکراوە تا ئێستا',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('پاشگەزبوونەوە'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('پاشەکەوتکردن'),
          ),
        ],
      ),
    );

    if (saved == true) {
      final val = int.tryParse(ctrl.text.trim().replaceAll(',', ''));
      if (val != null && val >= 0) {
        await doc.reference.update({'collectedAmount': val});
      }
    }
    ctrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'بڵاوکردنەوەی کەمپینی خێرخوازی نوێ',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _titleCtrl,
          decoration: const InputDecoration(
            labelText: 'سەردێڕی کەمپین (بۆ نموونە: هاوکاری نەشتەرگەری)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _descCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'وردەکاریی حاڵەتەکە',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _targetCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'بڕی پێویست بە دینار (بۆ نموونە: 2000000)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _fibCtrl,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'ژمارەی FIB (ئارەزوومەندانە)',
            prefixIcon: Icon(Icons.account_balance_wallet_rounded),
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _fastPayCtrl,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'ژمارەی FastPay (ئارەزوومەندانە)',
            prefixIcon: Icon(Icons.bolt_rounded),
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _phoneCtrl,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'ژمارەی پەیوەندی سەرپەرشتیار (ئارەزوومەندانە)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 14),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green.shade700,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 13),
          ),
          onPressed: _saving ? null : _addCampaign,
          icon: const Icon(Icons.volunteer_activism_rounded),
          label: Text(_saving ? 'بڵاودەکرێتەوە...' : 'بڵاوکردنەوەی کەمپین'),
        ),
        const Divider(height: 30),
        const Text(
          'کەمپینە تۆمارکراوەکان',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 8),
        StreamBuilder<QuerySnapshot>(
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
              return const Text(
                'هیچ کەمپینێک تۆمار نەکراوە.',
                style: TextStyle(color: Colors.grey),
              );
            }
            return Column(
              children: docs.map((doc) {
                final d = doc.data() as Map<String, dynamic>;
                final target = (d['targetAmount'] as num?)?.toInt() ?? 1;
                final collected = (d['collectedAmount'] as num?)?.toInt() ?? 0;
                final progress = (collected / target).clamp(0.0, 1.0);
                final isActive = d['isActive'] == true;

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${d['title'] ?? ''}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            Switch(
                              value: isActive,
                              activeThumbColor: Colors.green.shade700,
                              onChanged: (v) =>
                                  doc.reference.update({'isActive': v}),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: progress,
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(8),
                          color: Colors.green.shade700,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'کۆکراوە: ${_formatIqd(collected)} / ${_formatIqd(target)} دینار',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                        if ('${d['fibNumber'] ?? ''}'.isNotEmpty)
                          Text('FIB: ${d['fibNumber']}'),
                        if ('${d['fastPayNumber'] ?? ''}'.isNotEmpty)
                          Text('FastPay: ${d['fastPayNumber']}'),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _updateCollectedDialog(doc, collected),
                              icon: const Icon(Icons.edit_rounded, size: 18),
                              label: const Text('نوێکردنەوەی بڕی کۆکراوە'),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                              onPressed: () => doc.reference.delete(),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}
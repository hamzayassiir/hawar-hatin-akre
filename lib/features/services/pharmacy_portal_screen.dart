import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

class PharmacyPortalScreen extends StatelessWidget {
  const PharmacyPortalScreen({super.key});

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
        if (snapshot.data == null) return const _PharmacyLoginView();
        return _PharmacyDashboardView(user: snapshot.data!);
      },
    );
  }
}

class _PharmacyLoginView extends StatefulWidget {
  const _PharmacyLoginView();

  @override
  State<_PharmacyLoginView> createState() => _PharmacyLoginViewState();
}

class _PharmacyLoginViewState extends State<_PharmacyLoginView> {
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
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text.trim(),
      );
      final uid = cred.user?.uid;
      if (uid != null) {
        final docRef = FirebaseFirestore.instance
            .collection('pharmacy_accounts')
            .doc(uid);
        final doc = await docRef.get();
        if (!doc.exists) {
          await docRef.set({
            'email': _emailCtrl.text.trim(),
            'role': 'pharmacy',
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      }
      await FirebaseMessaging.instance.subscribeToTopic('pharmacies_akre');
    } on FirebaseAuthException catch (e) {
      setState(() => _error = 'ئیمەیڵ یان وشەی نهێنی هەڵەیە (${e.code})');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('چوونەژوورەوەی سەیدەلییەکان')),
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
                  Icons.local_pharmacy_rounded,
                  size: 64,
                  color: Colors.green,
                ),
                const SizedBox(height: 12),
                const Text(
                  'چوونەژوورەوەی تایبەت بە سەیدەلییەکانی ئاکرێ',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'ئیمەیڵی سەیدەلیە',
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
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade700,
                  ),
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

class _PharmacyDashboardView extends StatefulWidget {
  final User user;
  const _PharmacyDashboardView({required this.user});

  @override
  State<_PharmacyDashboardView> createState() => _PharmacyDashboardViewState();
}

class _PharmacyDashboardViewState extends State<_PharmacyDashboardView> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  double? _lat;
  double? _lng;
  bool _gettingLoc = false;
  bool _loadingProfile = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    await FirebaseMessaging.instance.subscribeToTopic('pharmacies_akre');
    final doc = await FirebaseFirestore.instance
        .collection('pharmacy_accounts')
        .doc(widget.user.uid)
        .get();
    if (doc.exists && mounted) {
      final data = doc.data()!;
      setState(() {
        _nameCtrl.text = '${data['name'] ?? ''}';
        _phoneCtrl.text = '${data['phone'] ?? ''}';
        _addressCtrl.text = '${data['address'] ?? ''}';
        _lat = (data['lat'] as num?)?.toDouble();
        _lng = (data['lng'] as num?)?.toDouble();
      });
    }
    if (mounted) setState(() => _loadingProfile = false);
  }

  Future<void> _saveProfile() async {
    await FirebaseFirestore.instance
        .collection('pharmacy_accounts')
        .doc(widget.user.uid)
        .set({
      'email': widget.user.email ?? '',
      'role': 'pharmacy',
      'name': _nameCtrl.text.trim(),
      'phone': _phoneCtrl.text.trim(),
      'address': _addressCtrl.text.trim(),
      'lat': _lat,
      'lng': _lng,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('زانیاری و لۆکەیشنی سەیدەلییەکە پاشەکەوت کرا.'),
        ),
      );
    }
  }

  Future<void> _captureGps() async {
    setState(() => _gettingLoc = true);
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      final pos = await Geolocator.getCurrentPosition();
      setState(() {
        _lat = pos.latitude;
        _lng = pos.longitude;
      });
      await _saveProfile();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تکایە GPSی مۆبایلەکەت داگیرسێنە.')),
        );
      }
    } finally {
      if (mounted) setState(() => _gettingLoc = false);
    }
  }

  Future<void> _acceptRequest(DocumentSnapshot doc) async {
    if (_nameCtrl.text.trim().isEmpty || _lat == null || _lng == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'تکایە سەرەتا لە سەرەوە ناو و لۆکەیشنی GPSی سەیدەلییەکەت پاشەکەوت بکە.',
          ),
        ),
      );
      return;
    }

    final priceCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('نرخ و تێبینیی سەیدەلیە'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: priceCtrl,
              decoration: const InputDecoration(
                labelText: 'نرخ (بۆ نموونە: ٥,٠٠٠ دینار)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(
                labelText: 'تێبینی (بۆ نموونە: ئەڵمانییەکەی هەیە)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('پاشگەزبوونەوە'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green.shade700,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('قبوڵکردن و ناردن'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await doc.reference.update({
      'status': 'accepted',
      'acceptedByUid': widget.user.uid,
      'acceptedByPharmacy': _nameCtrl.text.trim(),
      'pharmacyPhone': _phoneCtrl.text.trim(),
      'pharmacyAddress': _addressCtrl.text.trim(),
      'pharmacyPrice': priceCtrl.text.trim(),
      'pharmacyNote': noteCtrl.text.trim(),
      'pharmacyLat': _lat,
      'pharmacyLng': _lng,
      'acceptedAt': FieldValue.serverTimestamp(),
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'داواکارییەکە قبوڵ کرا و نرخ و لۆکەیشنی سەیدەلییەکەت نێردرا.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingProfile) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('داواکاریی دەرمان (سەیدەلیە)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'چوونەدەرەوە',
            onPressed: () async {
              await FirebaseMessaging.instance
                  .unsubscribeFromTopic('pharmacies_akre');
              await FirebaseAuth.instance.signOut();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          ExpansionTile(
            initiallyExpanded: _nameCtrl.text.isEmpty || _lat == null,
            leading: const Icon(Icons.store_rounded, color: Colors.green),
            title: Text(
              _nameCtrl.text.isEmpty
                  ? 'ڕێکخستنی زانیاری و لۆکەیشنی سەیدەلییەکەت'
                  : 'سەیدەلیەی: ${_nameCtrl.text}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              _lat != null
                  ? '${widget.user.email ?? ''} • GPS تۆمارکراوە ✓'
                  : 'تکایە لۆکەیشنی GPS تۆمار بکە',
            ),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'ناوی سەیدەلیە',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'ژمارەی مۆبایلی سەیدەلیە',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _addressCtrl,
                decoration: const InputDecoration(
                  labelText: 'ناونیشانی ورد',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _gettingLoc ? null : _captureGps,
                      icon: const Icon(Icons.my_location_rounded),
                      label:
                          Text(_gettingLoc ? 'چاوەڕوان بە...' : 'وەرگرتنی GPS'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _saveProfile,
                      child: const Text('پاشەکەوتکردن'),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const Divider(height: 1),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('medicine_requests')
                  .where('status', isEqualTo: 'pending')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(
                    child: Text('لە ئێستادا هیچ داواکارییەکی نوێی دەرمان نییە.'),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final imgB64 = data['imageBase64'] as String?;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (imgB64 != null && imgB64.isNotEmpty) ...[
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.memory(
                                  base64Decode(imgB64),
                                  height: 170,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(height: 10),
                            ],
                            Text(
                              'دەرمان: ${data['medicineName'] ?? ''}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            if ('${data['notes'] ?? ''}'.isNotEmpty)
                              Text('تێبینی: ${data['notes']}'),
                            Text(
                              'ناوچە: ${data['area'] ?? ''}',
                              style: const TextStyle(color: Colors.grey),
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green.shade700,
                              ),
                              onPressed: () => _acceptRequest(doc),
                              icon: const Icon(Icons.check_rounded),
                              label: const Text(
                                'لام هەیە و قبوڵی دەکەم (ناردنی نرخ و لۆکەیشن)',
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
    );
  }
}
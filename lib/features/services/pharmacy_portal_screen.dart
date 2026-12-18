import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

class PharmacyPortalScreen extends StatelessWidget {
  const PharmacyPortalScreen({super.key});

  Future<bool> _isAuthorizedPharmacy(String uid) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('pharmacy_accounts')
          .doc(uid)
          .get()
          .timeout(const Duration(seconds: 10));
      return doc.exists;
    } catch (_) {
      return false;
    }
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
        if (user == null) return const _PharmacyLoginView();

        return FutureBuilder<bool>(
          future: _isAuthorizedPharmacy(user.uid),
          builder: (context, roleSnap) {
            if (roleSnap.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            if (roleSnap.data != true) {
              return Scaffold(
                appBar: AppBar(title: const Text('پۆرتاڵی سەیدەلییەکان')),
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.lock_rounded,
                          size: 64,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'ئەم هەژمارە ڕێگەپێدراو نییە بۆ پۆرتاڵی سەیدەلییەکان.\nتەنها ئەو هەژمارانەی لەلایەن ئەدمینەوە دروست کراون دەتوانن بچنە ژوورەوە.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 15, height: 1.5),
                        ),
                        const SizedBox(height: 18),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red.shade700,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => FirebaseAuth.instance.signOut(),
                          icon: const Icon(Icons.logout_rounded),
                          label: const Text(
                            'چوونەدەرەوە و چوونەژوورەوە بە هەژماری سەیدەلیە',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }
            return _PharmacyDashboardView(user: user);
          },
        );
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

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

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
        final doc = await FirebaseFirestore.instance
            .collection('pharmacy_accounts')
            .doc(uid)
            .get()
            .timeout(const Duration(seconds: 10));
        if (!doc.exists) {
          await FirebaseAuth.instance.signOut();
          if (mounted) {
            setState(() {
              _error =
                  'ئەم ئیمەیڵە وەک سەیدەلیە تۆمار نەکراوە؛ تکایە پەیوەندی بە ئەدمینەوە بکە.';
            });
          }
          return;
        }
      }
      FirebaseMessaging.instance
          .subscribeToTopic('pharmacies_akre')
          .catchError((_) {});
    } on FirebaseAuthException catch (e) {
      setState(() => _error = 'ئیمەیڵ یان وشەی نهێنی هەڵەیە (${e.code})');
    } catch (_) {
      setState(() => _error = 'کێشەیەک لە پەیوەندی ڕوویدا؛ دووبارە هەوڵ بدەرەوە.');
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
                const SizedBox(height: 6),
                const Text(
                  'هەژمار تەنها لەلایەن ئەدمینەوە دروست دەکرێت',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: Colors.grey),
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
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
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

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    FirebaseMessaging.instance
        .subscribeToTopic('pharmacies_akre')
        .catchError((_) {});

    try {
      final doc = await FirebaseFirestore.instance
          .collection('pharmacy_accounts')
          .doc(widget.user.uid)
          .get()
          .timeout(const Duration(seconds: 10));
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
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingProfile = false);
    }
  }

  Future<void> _saveProfile({bool showMessage = true}) async {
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

    if (showMessage && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('زانیاری و لۆکەیشنی سەیدەلییەکە پاشەکەوت کرا.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<bool> _captureGps({bool silent = false}) async {
    setState(() => _gettingLoc = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('تکایە خزمەتگوزاریی GPSی مۆبایلەکەت داگیرسێنە.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return false;
      }

      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('تکایە ڕێگەپێدانی شوێن (Location) بۆ ئەپەکە چالاک بکە.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return false;
      }

      final pos = await Geolocator.getCurrentPosition();
      if (mounted) {
        setState(() {
          _lat = pos.latitude;
          _lng = pos.longitude;
        });
      }
      await _saveProfile(showMessage: !silent);
      return true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('نەتوانرا شوێنی GPS وەربگیرێت؛ دڵنیابە GPS کراوەیە.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _gettingLoc = false);
    }
  }

  Future<void> _acceptRequest(DocumentSnapshot doc) async {
    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تکایە سەرەتا لە سەرەوە ناوی سەیدەلییەکەت بنووسە.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (_lat == null || _lng == null) {
      final gotLocation = await _captureGps(silent: true);
      if (!gotLocation || _lat == null || _lng == null) return;
    }

    if (!mounted) return;

    final priceCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('قبوڵکردن و ناردنی لۆکەیشن'),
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
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.location_on_rounded,
                    size: 16, color: Colors.green.shade600),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'لۆکەیشنی سەیدەلییەکەت ڕاستەوخۆ بۆ داواکار دەنێردرێت.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ),
              ],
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
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('قبوڵکردن و ناردن'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final mapsUrl =
        'https://www.google.com/maps/dir/?api=1&destination=$_lat,$_lng';

    final accepted =
        await FirebaseFirestore.instance.runTransaction<bool>((tx) async {
      final fresh = await tx.get(doc.reference);
      final currentStatus = (fresh.data() as Map<String, dynamic>?)?['status'];
      if (currentStatus != 'pending') return false;

      tx.update(doc.reference, {
        'status': 'accepted',
        'acceptedByUid': widget.user.uid,
        'acceptedByPharmacy': _nameCtrl.text.trim(),
        'pharmacyPhone': _phoneCtrl.text.trim(),
        'pharmacyAddress': _addressCtrl.text.trim(),
        'pharmacyPrice': priceCtrl.text.trim(),
        'pharmacyNote': noteCtrl.text.trim(),
        'pharmacyLat': _lat,
        'pharmacyLng': _lng,
        'pharmacyMapsUrl': mapsUrl,
        'acceptedAt': FieldValue.serverTimestamp(),
      });
      return true;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            accepted
                ? 'داواکارییەکە قبوڵ کرا و لۆکەیشنی سەیدەلییەکەت ڕاستەوخۆ نێردرا.'
                : 'ئەم داواکارییە پێشتر لەلایەن سەیدەلییەکی ترەوە قبوڵ کراوە.',
          ),
          backgroundColor: accepted ? Colors.green.shade700 : Colors.orange,
          behavior: SnackBarBehavior.floating,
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
              FirebaseMessaging.instance
                  .unsubscribeFromTopic('pharmacies_akre')
                  .catchError((_) {});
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
                      onPressed: _gettingLoc ? null : () => _captureGps(),
                      icon: const Icon(Icons.my_location_rounded),
                      label:
                          Text(_gettingLoc ? 'چاوەڕوان بە...' : 'وەرگرتنی GPS'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _saveProfile(),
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
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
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
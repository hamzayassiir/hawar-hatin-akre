import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../core/services/request_status_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/request_status_badge.dart';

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
                          color: AppTheme.primaryRed,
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
                            backgroundColor: AppTheme.primaryRed,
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
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: AppTheme.surfaceDark,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppTheme.cardBorder),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.local_pharmacy_rounded,
                    size: 58,
                    color: AppTheme.accentGreen,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'چوونەژوورەوەی تایبەت بە سەیدەلییەکانی ئاکرێ',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'هەژمار تەنها لەلایەن ئەدمینەوە دروست دەکرێت',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Colors.white60),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'ئیمەیڵی سەیدەلیە',
                      prefixIcon: Icon(Icons.email_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _passCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'وشەی نهێنی',
                      prefixIcon: Icon(Icons.lock_rounded),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _error!,
                      style: const TextStyle(
                        color: AppTheme.primaryRed,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accentGreen,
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
          content: Text('زانیاری و لۆکەیشنی سەیدەلییەکە پاشەکەوت کرا ✓'),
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
              content: Text('تکایە ڕێگەپێدانی شوێن (Location) چالاک بکە.'),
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
        backgroundColor: AppTheme.surfaceDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('قبوڵکردن و ناردنی لۆکەیشن'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: priceCtrl,
              decoration: const InputDecoration(
                labelText: 'نرخ (بۆ نموونە: ٥,٠٠٠ دینار)',
                prefixIcon: Icon(Icons.payments_rounded),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(
                labelText: 'تێبینی (بۆ نموونە: ئەڵمانییەکەی هەیە)',
                prefixIcon: Icon(Icons.notes_rounded),
              ),
            ),
            const SizedBox(height: 10),
            const Row(
              children: [
                Icon(
                  Icons.location_on_rounded,
                  size: 16,
                  color: AppTheme.accentGreen,
                ),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'لۆکەیشنی سەیدەلییەکەت ڕاستەوخۆ بۆ داواکار دەنێردرێت و داواکارییەکە قفڵ دەبێت.',
                    style: TextStyle(fontSize: 11.5, color: Colors.white60),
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
              backgroundColor: AppTheme.accentGreen,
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
        'acceptedByName': _nameCtrl.text.trim(),
        'acceptedByPhone': _phoneCtrl.text.trim(),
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
                ? 'داواکارییەکە قبوڵ کرا و قفڵ کرا ✓'
                : 'ئەم داواکارییە پێشتر لەلایەن سەیدەلییەکی ترەوە قبوڵ کراوە!',
          ),
          backgroundColor: accepted ? AppTheme.accentGreen : Colors.orange,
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
            leading:
                const Icon(Icons.store_rounded, color: AppTheme.accentGreen),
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
              style: const TextStyle(color: Colors.white60, fontSize: 12),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'ناوی سەیدەلیە'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration:
                    const InputDecoration(labelText: 'ژمارەی مۆبایلی سەیدەلیە'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _addressCtrl,
                decoration: const InputDecoration(labelText: 'ناونیشانی ورد'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _gettingLoc ? null : () => _captureGps(),
                      icon: const Icon(Icons.my_location_rounded, size: 18),
                      label:
                          Text(_gettingLoc ? 'چاوەڕوان بە...' : 'وەرگرتنی GPS'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accentGreen,
                      ),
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
                  .orderBy('createdAt', descending: true)
                  .limit(40)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(
                    child: Text('لە ئێستادا هیچ داواکارییەکی دەرمان نییە.'),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final imgB64 = data['imageBase64'] as String?;
                    final status = '${data['status'] ?? 'pending'}';
                    final acceptedByUid = data['acceptedByUid'] as String?;
                    final acceptedByPharmacy =
                        '${data['acceptedByPharmacy'] ?? data['acceptedByName'] ?? ''}';
                    final isMine = acceptedByUid == widget.user.uid;
                    final isLocked =
                        status == 'accepted' || status == 'completed';

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceDark,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: status == 'completed'
                              ? AppTheme.accentGreen.withValues(alpha: 0.45)
                              : status == 'accepted'
                                  ? AppTheme.accentBlue.withValues(alpha: 0.45)
                                  : AppTheme.cardBorder,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: RequestStatusBadge(
                                  status: status,
                                  acceptedByName: acceptedByPharmacy.isNotEmpty
                                      ? acceptedByPharmacy
                                      : null,
                                ),
                              ),
                              if (status == 'accepted' && isMine)
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppTheme.accentGreen,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  onPressed: () =>
                                      RequestStatusService.markCompleted(
                                    collection: 'medicine_requests',
                                    docId: doc.id,
                                  ),
                                  icon: const Icon(
                                    Icons.check_circle_rounded,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'تەواوبوو',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          RequestProgressSteps(status: status),
                          const SizedBox(height: 12),
                          if (imgB64 != null && imgB64.isNotEmpty) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(14),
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
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                'تێبینی: ${data['notes']}',
                                style: const TextStyle(color: Colors.white70),
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              'ناوچە: ${data['area'] ?? ''}',
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isLocked
                                  ? Colors.blueGrey.shade800
                                  : AppTheme.accentGreen,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            onPressed:
                                isLocked ? null : () => _acceptRequest(doc),
                            icon: Icon(
                              isLocked
                                  ? Icons.lock_rounded
                                  : Icons.check_rounded,
                              size: 18,
                            ),
                            label: Text(
                              status == 'completed'
                                  ? 'تەواوبوو ✓'
                                  : isLocked
                                      ? 'وەرگیراوە لەلایەن $acceptedByPharmacy'
                                      : 'لام هەیە و قبوڵی دەکەم (ناردنی نرخ و لۆکەیشن)',
                            ),
                          ),
                        ],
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
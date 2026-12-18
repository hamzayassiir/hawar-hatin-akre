import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class NursePortalScreen extends StatelessWidget {
  const NursePortalScreen({super.key});

  Future<bool> _isAuthorizedNurse(String uid) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('nurse_accounts')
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
        if (user == null) return const _NurseLoginView();

        return FutureBuilder<bool>(
          future: _isAuthorizedNurse(user.uid),
          builder: (context, roleSnap) {
            if (roleSnap.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            if (roleSnap.data != true) {
              return Scaffold(
                appBar: AppBar(title: const Text('پۆرتاڵی پەرستاران')),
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
                          'ئەم هەژمارە ڕێگەپێدراو نییە بۆ پۆرتاڵی پەرستاران.\nتەنها ئەو هەژمارانەی لەلایەن ئەدمینەوە دروست کراون دەتوانن بچنە ژوورەوە.',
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
                            'چوونەدەرەوە و چوونەژوورەوە بە هەژماری پەرستار',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }
            return _NurseDashboardView(user: user);
          },
        );
      },
    );
  }
}

class _NurseLoginView extends StatefulWidget {
  const _NurseLoginView();

  @override
  State<_NurseLoginView> createState() => _NurseLoginViewState();
}

class _NurseLoginViewState extends State<_NurseLoginView> {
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
            .collection('nurse_accounts')
            .doc(uid)
            .get()
            .timeout(const Duration(seconds: 10));
        if (!doc.exists) {
          await FirebaseAuth.instance.signOut();
          if (mounted) {
            setState(() {
              _error =
                  'ئەم ئیمەیڵە وەک پەرستار تۆمار نەکراوە؛ تکایە پەیوەندی بە ئەدمینەوە بکە.';
            });
          }
          return;
        }
      }
      // لە پاشبنەما جێبەجێ دەبێت تا شاشەکە نەچەقێنێت
      FirebaseMessaging.instance
          .subscribeToTopic('nurses_akre')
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
      appBar: AppBar(title: const Text('چوونەژوورەوەی پەرستاران')),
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
                  Icons.medical_information_rounded,
                  size: 64,
                  color: Colors.teal,
                ),
                const SizedBox(height: 12),
                const Text(
                  'بەشی تایبەت بە پەرستارانی ئاکرێ',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                const Text(
                  'هەژمار تەنها لەلایەن ئەدمینەوە دروست دەکرێت',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: Colors.grey),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'ئیمەیڵی پەرستار',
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
                  const SizedBox(height: 8),
                  Text(_error!, style: const TextStyle(color: Colors.red)),
                ],
                const SizedBox(height: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal.shade700,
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

class _NurseDashboardView extends StatefulWidget {
  final User user;
  const _NurseDashboardView({required this.user});

  @override
  State<_NurseDashboardView> createState() => _NurseDashboardViewState();
}

class _NurseDashboardViewState extends State<_NurseDashboardView> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    // بێ await تا هەرگیز لەسەر لۆدینگ نەمێنێتەوە
    FirebaseMessaging.instance
        .subscribeToTopic('nurses_akre')
        .catchError((_) {});
    try {
      final doc = await FirebaseFirestore.instance
          .collection('nurse_accounts')
          .doc(widget.user.uid)
          .get()
          .timeout(const Duration(seconds: 10));
      if (doc.exists && mounted) {
        final d = doc.data()!;
        _nameCtrl.text = '${d['name'] ?? ''}';
        _phoneCtrl.text = '${d['phone'] ?? ''}';
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    await FirebaseFirestore.instance
        .collection('nurse_accounts')
        .doc(widget.user.uid)
        .set({
      'name': _nameCtrl.text.trim(),
      'phone': _phoneCtrl.text.trim(),
      'email': widget.user.email ?? '',
      'role': 'nurse',
    }, SetOptions(merge: true));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('زانیارییەکانت پاشەکەوت کران.')),
      );
    }
  }

  Future<void> _accept(DocumentSnapshot doc, String userPhone) async {
    if (_nameCtrl.text.trim().isEmpty || _phoneCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تکایە سەرەتا ناو و ژمارە مۆبایلەکەت لە سەرەوە پاشەکەوت بکە.'),
        ),
      );
      return;
    }
    await doc.reference.update({
      'status': 'accepted',
      'nurseUid': widget.user.uid,
      'nurseName': _nameCtrl.text.trim(),
      'nursePhone': _phoneCtrl.text.trim(),
      'acceptedAt': FieldValue.serverTimestamp(),
    });
    if (userPhone.trim().isNotEmpty) {
      await launchUrl(Uri(scheme: 'tel', path: userPhone.trim()));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('داواکارییەکانی پەرستاری'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              FirebaseMessaging.instance
                  .unsubscribeFromTopic('nurses_akre')
                  .catchError((_) {});
              await FirebaseAuth.instance.signOut();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          ExpansionTile(
            initiallyExpanded: _nameCtrl.text.isEmpty || _phoneCtrl.text.isEmpty,
            leading: const Icon(Icons.person_rounded, color: Colors.teal),
            title: Text(
              _nameCtrl.text.isEmpty
                  ? 'ڕێکخستنی ناو و مۆبایلی پەرستار'
                  : _nameCtrl.text,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'ناوی تەواوی پەرستار',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'ژمارەی مۆبایل',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _save,
                  child: const Text('پاشەکەوتکردن'),
                ),
              ),
            ],
          ),
          const Divider(height: 1),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('nurse_requests')
                  .where('status', isEqualTo: 'pending')
                  .snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snap.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(
                    child: Text('هیچ داواکارییەکی نوێی پەرستاری نییە.'),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final doc = docs[i];
                    final d = doc.data() as Map<String, dynamic>;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              '${d['serviceType'] ?? ''}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Text('ڕەگەزی داواکراو: ${d['preferredGender'] ?? ''}'),
                            Text('ناوچە: ${d['area'] ?? ''} • ${d['address'] ?? ''}'),
                            if ('${d['notes'] ?? ''}'.isNotEmpty)
                              Text('تێبینی: ${d['notes']}'),
                            const SizedBox(height: 10),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.teal.shade700,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () =>
                                  _accept(doc, '${d['userPhone'] ?? ''}'),
                              icon: const Icon(Icons.check_rounded),
                              label: const Text('قبوڵکردن و پەیوەندیکردن'),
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
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/services/request_status_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/request_status_badge.dart';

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
                          color: AppTheme.primaryRed,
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
                            backgroundColor: AppTheme.primaryRed,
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
                    Icons.medical_information_rounded,
                    size: 58,
                    color: Colors.tealAccent,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'بەشی تایبەت بە پەرستارانی ئاکرێ',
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
                      labelText: 'ئیمەیڵی پەرستار',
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
                      backgroundColor: Colors.teal.shade600,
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
        const SnackBar(
          content: Text('زانیارییەکانت پاشەکەوت کران ✓'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _accept(DocumentSnapshot doc, String userPhone) async {
    if (_nameCtrl.text.trim().isEmpty || _phoneCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'تکایە سەرەتا ناو و ژمارە مۆبایلەکەت لە سەرەوە پاشەکەوت بکە.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final accepted =
        await FirebaseFirestore.instance.runTransaction<bool>((tx) async {
      final fresh = await tx.get(doc.reference);
      final currentStatus = (fresh.data() as Map<String, dynamic>?)?['status'];
      if (currentStatus != 'pending') return false;

      tx.update(doc.reference, {
        'status': 'accepted',
        'nurseUid': widget.user.uid,
        'nurseName': _nameCtrl.text.trim(),
        'nursePhone': _phoneCtrl.text.trim(),
        'acceptedByName': _nameCtrl.text.trim(),
        'acceptedByPhone': _phoneCtrl.text.trim(),
        'acceptedAt': FieldValue.serverTimestamp(),
      });
      return true;
    });

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          accepted
              ? 'داواکارییەکە قبوڵ کرا و قفڵ کرا ✓'
              : 'ئەم داواکارییە پێشتر لەلایەن پەرستارێکی ترەوە قبوڵ کراوە!',
        ),
        backgroundColor: accepted ? AppTheme.accentGreen : Colors.orange,
        behavior: SnackBarBehavior.floating,
      ),
    );

    if (accepted && userPhone.trim().isNotEmpty) {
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
            tooltip: 'چوونەدەرەوە',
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
            leading: const Icon(Icons.person_rounded, color: Colors.tealAccent),
            title: Text(
              _nameCtrl.text.isEmpty
                  ? 'ڕێکخستنی ناو و مۆبایلی پەرستار'
                  : _nameCtrl.text,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              widget.user.email ?? '',
              style: const TextStyle(color: Colors.white60, fontSize: 12),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'ناوی تەواوی پەرستار',
                  prefixIcon: Icon(Icons.person_rounded),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'ژمارەی مۆبایل',
                  prefixIcon: Icon(Icons.phone_rounded),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal.shade600,
                  ),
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
                  .orderBy('createdAt', descending: true)
                  .limit(40)
                  .snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snap.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(
                    child: Text('هیچ داواکارییەکی پەرستاری نییە.'),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final doc = docs[i];
                    final d = doc.data() as Map<String, dynamic>;
                    final status = '${d['status'] ?? 'pending'}';
                    final nurseUid = d['nurseUid'] as String?;
                    final nurseName =
                        '${d['nurseName'] ?? d['acceptedByName'] ?? ''}';
                    final isMine = nurseUid == widget.user.uid;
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
                                  acceptedByName:
                                      nurseName.isNotEmpty ? nurseName : null,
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
                                    collection: 'nurse_requests',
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
                          Text(
                            '${d['serviceType'] ?? ''}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'ڕەگەزی داواکراو: ${d['preferredGender'] ?? ''}',
                            style: const TextStyle(color: Colors.white70),
                          ),
                          Text(
                            'ناوچە: ${d['area'] ?? ''} • ${d['address'] ?? ''}',
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 12.5,
                            ),
                          ),
                          if ('${d['notes'] ?? ''}'.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                'تێبینی: ${d['notes']}',
                                style: const TextStyle(color: Colors.white70),
                              ),
                            ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isLocked
                                  ? Colors.blueGrey.shade800
                                  : Colors.teal.shade600,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            onPressed: isLocked
                                ? null
                                : () => _accept(doc, '${d['userPhone'] ?? ''}'),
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
                                      ? 'وەرگیراوە لەلایەن $nurseName'
                                      : 'قبوڵکردن و پەیوەندیکردن',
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
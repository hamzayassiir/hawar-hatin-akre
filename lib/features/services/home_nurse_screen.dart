import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/akre_constants.dart';
import '../../core/theme/app_theme.dart';

class HomeNurseScreen extends StatefulWidget {
  const HomeNurseScreen({super.key});

  @override
  State<HomeNurseScreen> createState() => _HomeNurseScreenState();
}

class _HomeNurseScreenState extends State<HomeNurseScreen> {
  final _addressCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String _serviceType = 'دەرزی لێدان / مغەزی';
  String _preferredGender = 'گرنگ نییە';
  String _selectedArea = AkreConstants.akreAreas.first;
  String? _activeReqId;
  bool _sending = false;

  static const _services = [
    'دەرزی لێدان / مغەزی',
    'پێوانی زەخت و شەکرە',
    'گۆڕینی تەقەڵ و برینپێچی',
    'چاودێریی نەخۆشی بەتەمەن',
  ];

  static const _genders = ['گرنگ نییە', 'پەرستاری پیاو', 'پەرستاری ئافرەت'];

  @override
  void initState() {
    super.initState();
    _loadActive();
  }

  Future<void> _loadActive() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString('active_nurse_req_id');
    if (id != null && mounted) setState(() => _activeReqId = id);
  }

  Future<void> _submit() async {
    if (_phoneCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تکایە ژمارەی مۆبایلەکەت بنووسە.')),
      );
      return;
    }
    setState(() => _sending = true);
    try {
      final ref = await FirebaseFirestore.instance
          .collection('nurse_requests')
          .add({
        'serviceType': _serviceType,
        'preferredGender': _preferredGender,
        'area': _selectedArea,
        'address': _addressCtrl.text.trim(),
        'userPhone': _phoneCtrl.text.trim(),
        'notes': _notesCtrl.text.trim(),
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('active_nurse_req_id', ref.id);
      if (mounted) {
        setState(() {
          _activeReqId = ref.id;
          _notesCtrl.clear();
        });
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _clearActive() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('active_nurse_req_id');
    setState(() => _activeReqId = null);
  }

  Widget _buildTracker() {
    if (_activeReqId == null) return const SizedBox.shrink();
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('nurse_requests')
          .doc(_activeReqId)
          .snapshots(),
      builder: (context, snap) {
        if (!snap.hasData || !snap.data!.exists) return const SizedBox.shrink();
        final data = snap.data!.data() as Map<String, dynamic>;
        final status = '${data['status'] ?? 'pending'}';

        if (status == 'accepted') {
          final nName = '${data['nurseName'] ?? 'پەرستار'}';
          final nPhone = '${data['nursePhone'] ?? ''}';
          return Card(
            color: Colors.teal.shade50,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Colors.teal.shade600, width: 1.5),
            ),
            margin: const EdgeInsets.only(bottom: 18),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.check_circle_rounded, color: Colors.teal.shade700),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'پەرستار داواکارییەکەی قبوڵ کرد!',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                      ),
                      IconButton(icon: const Icon(Icons.close), onPressed: _clearActive),
                    ],
                  ),
                  const Divider(),
                  Text('پەرستار: $nName', style: const TextStyle(fontWeight: FontWeight.bold)),
                  if (nPhone.isNotEmpty) Text('مۆبایل: $nPhone'),
                  const SizedBox(height: 10),
                  if (nPhone.isNotEmpty)
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.teal.shade700),
                      onPressed: () => launchUrl(Uri(scheme: 'tel', path: nPhone)),
                      icon: const Icon(Icons.call_rounded),
                      label: const Text('پەیوەندی بە پەرستارەکە'),
                    ),
                ],
              ),
            ),
          );
        }

        return Card(
          color: Colors.orange.shade50,
          margin: const EdgeInsets.only(bottom: 18),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'داواکاریی (${data['serviceType'] ?? ''}) بۆ پەرستارانی ئاکرێ نێردرا، چاوەڕێی وەڵامین...',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                IconButton(icon: const Icon(Icons.close, size: 18), onPressed: _clearActive),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('داواکردنی پەرستاری ماڵەوە')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildTracker(),
          DropdownButtonFormField<String>(
            initialValue: _serviceType,
            decoration: const InputDecoration(
              labelText: 'جۆری خزمەتگوزاریی پەرستاری',
              border: OutlineInputBorder(),
            ),
            items: _services.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
            onChanged: (v) => setState(() => _serviceType = v ?? _services[0]),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _preferredGender,
            decoration: const InputDecoration(
              labelText: 'ڕەگەزی پەرستار',
              border: OutlineInputBorder(),
            ),
            items: _genders.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
            onChanged: (v) => setState(() => _preferredGender = v ?? _genders[0]),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _selectedArea,
            decoration: const InputDecoration(
              labelText: 'ناوچە لە ئاکرێ',
              border: OutlineInputBorder(),
            ),
            items: AkreConstants.akreAreas
                .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                .toList(),
            onChanged: (v) =>
                setState(() => _selectedArea = v ?? AkreConstants.akreAreas.first),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _addressCtrl,
            decoration: const InputDecoration(
              labelText: 'ناونیشانی ماڵ (گەڕەک / نزیک ...)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'ژمارەی مۆبایل بۆ پەیوەندی',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notesCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'تێبینی (ئارەزوومەندانە)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.secondaryBlue),
            onPressed: _sending ? null : _submit,
            icon: const Icon(Icons.medical_services_rounded),
            label: Text(_sending ? 'دەنێردرێت...' : 'ناردنی داواکاری بۆ پەرستاران'),
          ),
        ],
      ),
    );
  }
}
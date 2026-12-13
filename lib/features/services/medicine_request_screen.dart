import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/akre_constants.dart';
import '../../core/theme/app_theme.dart';

class MedicineRequestScreen extends StatefulWidget {
  const MedicineRequestScreen({super.key});

  @override
  State<MedicineRequestScreen> createState() => _MedicineRequestScreenState();
}

class _MedicineRequestScreenState extends State<MedicineRequestScreen> {
  final _medNameCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String _selectedArea = AkreConstants.akreAreas.first;
  String? _imageBase64;
  String? _activeRequestId;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _loadActiveRequest();
  }

  Future<void> _loadActiveRequest() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString('active_med_req_id');
    if (id != null && mounted) {
      setState(() => _activeRequestId = id);
    }
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final file = await ImagePicker().pickImage(
      source: source,
      imageQuality: 35,
      maxWidth: 480,
    );
    if (file != null) {
      final bytes = await file.readAsBytes();
      setState(() => _imageBase64 = base64Encode(bytes));
    }
  }

  Future<void> _submitRequest() async {
    if (_medNameCtrl.text.trim().isEmpty && _imageBase64 == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تکایە ناوی دەرمان بنووسە یان وێنەی ڕەچەتەکە دابنێ.'),
        ),
      );
      return;
    }

    setState(() => _sending = true);
    try {
      final docRef = await FirebaseFirestore.instance
          .collection('medicine_requests')
          .add({
        'medicineName': _medNameCtrl.text.trim().isEmpty
            ? 'وێنەی ڕەچەتە / دەرمان'
            : _medNameCtrl.text.trim(),
        'notes': _notesCtrl.text.trim(),
        'area': _selectedArea,
        'imageBase64': _imageBase64,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('active_med_req_id', docRef.id);

      if (mounted) {
        setState(() {
          _activeRequestId = docRef.id;
          _medNameCtrl.clear();
          _notesCtrl.clear();
          _imageBase64 = null;
        });
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _clearActiveRequest() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('active_med_req_id');
    setState(() => _activeRequestId = null);
  }

  Widget _buildActiveTracker() {
    if (_activeRequestId == null) return const SizedBox.shrink();

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('medicine_requests')
          .doc(_activeRequestId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const SizedBox.shrink();
        }
        final data = snapshot.data!.data() as Map<String, dynamic>;
        final status = '${data['status'] ?? 'pending'}';

        if (status == 'accepted') {
          final phName = '${data['acceptedByPharmacy'] ?? 'سەیدەلیە'}';
          final phPhone = '${data['pharmacyPhone'] ?? ''}';
          final phAddress = '${data['pharmacyAddress'] ?? ''}';
          final phPrice = '${data['pharmacyPrice'] ?? ''}';
          final phNote = '${data['pharmacyNote'] ?? ''}';
          final lat = (data['pharmacyLat'] as num?)?.toDouble();
          final lng = (data['pharmacyLng'] as num?)?.toDouble();

          return Card(
            color: Colors.green.shade50,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Colors.green.shade600, width: 1.5),
            ),
            margin: const EdgeInsets.only(bottom: 18),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.check_circle_rounded, color: Colors.green.shade700),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'دەرمانەکەت دۆزرایەوە!',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: _clearActiveRequest,
                      ),
                    ],
                  ),
                  const Divider(),
                  Text(
                    'سەیدەلیە: $phName',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  if (phAddress.isNotEmpty) Text('ناونیشان: $phAddress'),
                  if (phPrice.isNotEmpty)
                    Text(
                      'نرخ: $phPrice',
                      style: TextStyle(
                        color: Colors.green.shade800,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  if (phNote.isNotEmpty) Text('تێبینیی سەیدەلیە: $phNote'),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (lat != null && lng != null)
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.secondaryBlue,
                            ),
                            onPressed: () {
                              final uri = Uri.parse(
                                'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng',
                              );
                              launchUrl(uri, mode: LaunchMode.externalApplication);
                            },
                            icon: const Icon(Icons.directions_rounded),
                            label: const Text('ڕێنمایی نەخشە'),
                          ),
                        ),
                      if (phPhone.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green.shade700,
                            ),
                            onPressed: () =>
                                launchUrl(Uri(scheme: 'tel', path: phPhone)),
                            icon: const Icon(Icons.call_rounded),
                            label: const Text('پەیوەندی'),
                          ),
                        ),
                      ],
                    ],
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
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'داواکاریی (${data['medicineName'] ?? ''}) بۆ سەیدەلییەکان نێردرا، چاوەڕێی وەڵامین...',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: _clearActiveRequest,
                ),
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
      appBar: AppBar(title: const Text('داواکردنی دەرمان لە سەیدەلییەکان')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildActiveTracker(),
          TextField(
            controller: _medNameCtrl,
            decoration: const InputDecoration(
              labelText: 'ناوی دەرمان',
              border: OutlineInputBorder(),
            ),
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
            controller: _notesCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'تێبینی (ئارەزوومەندانە)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickPhoto(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_rounded),
                  label: const Text('وێنەی ڕەچەتە'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickPhoto(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_rounded),
                  label: const Text('لە گەلەری'),
                ),
              ),
            ],
          ),
          if (_imageBase64 != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                base64Decode(_imageBase64!),
                height: 150,
                fit: BoxFit.cover,
              ),
            ),
          ],
          const SizedBox(height: 16),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green.shade700),
            onPressed: _sending ? null : _submitRequest,
            icon: const Icon(Icons.send_rounded),
            label: Text(_sending ? 'دەنێردرێت...' : 'ناردن بۆ هەموو سەیدەلییەکان'),
          ),
        ],
      ),
    );
  }
}
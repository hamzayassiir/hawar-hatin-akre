import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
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
  String? _notifiedAcceptedId;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _loadActiveRequest();
  }

  @override
  void dispose() {
    _medNameCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadActiveRequest() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString('active_med_req_id');
    if (id != null && mounted) {
      setState(() => _activeRequestId = id);
    }
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        imageQuality: 35,
        maxWidth: 480,
      );
      if (file != null && mounted) {
        final bytes = await file.readAsBytes();
        setState(() => _imageBase64 = base64Encode(bytes));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تکایە ڕێگەپێدانی کامێرا/گەلەری چالاک بکە.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _submitRequest() async {
    if (_medNameCtrl.text.trim().isEmpty && _imageBase64 == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تکایە ناوی دەرمان بنووسە یان وێنەی ڕەچەتەکە دابنێ.'),
          behavior: SnackBarBehavior.floating,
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
          _notifiedAcceptedId = null;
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
    setState(() {
      _activeRequestId = null;
      _notifiedAcceptedId = null;
    });
  }

  Future<void> _openPharmacyLocation(double lat, double lng) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Widget _buildActiveTracker() {
    if (_activeRequestId == null) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;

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

          if (_notifiedAcceptedId != _activeRequestId) {
            _notifiedAcceptedId = _activeRequestId;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'سەیدەلیەی ($phName) داواکارییەکەی قبوڵ کرد و لۆکەیشنەکەی نارد!',
                  ),
                  backgroundColor: Colors.green.shade700,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            });
          }

          return Card(
            color: isDark ? const Color(0xFF0F291E) : Colors.green.shade50,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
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
                      Icon(
                        Icons.check_circle_rounded,
                        color: Colors.green.shade500,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'دەرمانەکەت دۆزرایەوە و لۆکەیشن نێردرا!',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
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
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14.5,
                    ),
                  ),
                  if (phAddress.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('ناونیشان: $phAddress'),
                    ),
                  if (phPrice.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'نرخ: $phPrice',
                        style: TextStyle(
                          color: Colors.green.shade400,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  if (phNote.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('تێبینیی سەیدەلیە: $phNote'),
                    ),
                  if (lat != null && lng != null) ...[
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        height: 165,
                        child: Stack(
                          children: [
                            FlutterMap(
                              options: MapOptions(
                                initialCenter: LatLng(lat, lng),
                                initialZoom: 15.5,
                                interactionOptions: const InteractionOptions(
                                  flags: InteractiveFlag.none,
                                ),
                              ),
                              children: [
                                TileLayer(
                                  urlTemplate:
                                      'https://mt1.google.com/vt/lyrs=m&x={x}&y={y}&z={z}&hl=ar',
                                  userAgentPackageName:
                                      'com.akre.hawarhatin_akre',
                                ),
                                MarkerLayer(
                                  markers: [
                                    Marker(
                                      point: LatLng(lat, lng),
                                      width: 44,
                                      height: 44,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: Colors.green.shade700,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: Colors.white,
                                            width: 2.5,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.local_pharmacy_rounded,
                                          color: Colors.white,
                                          size: 22,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Positioned.fill(
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () => _openPharmacyLocation(lat, lng),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 8,
                              left: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.72),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.location_on_rounded,
                                      color: Colors.greenAccent,
                                      size: 14,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      'کرتە بکە بۆ ڕێنمایی ڕێگا',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (lat != null && lng != null)
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.secondaryBlue,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => _openPharmacyLocation(lat, lng),
                            icon: const Icon(Icons.directions_rounded),
                            label: const Text('ڕێنمایی نەخشە'),
                          ),
                        ),
                      if (phPhone.isNotEmpty) ...[
                        if (lat != null && lng != null)
                          const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green.shade700,
                              foregroundColor: Colors.white,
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
          color: isDark ? const Color(0xFF2B1D0E) : Colors.orange.shade50,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Colors.orange.shade700),
          ),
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
            onChanged: (v) => setState(
              () => _selectedArea = v ?? AkreConstants.akreAreas.first,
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
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green.shade700,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: _sending ? null : _submitRequest,
            icon: const Icon(Icons.send_rounded),
            label: Text(
              _sending ? 'دەنێردرێت...' : 'ناردن بۆ هەموو سەیدەلییەکان',
            ),
          ),
        ],
      ),
    );
  }
}
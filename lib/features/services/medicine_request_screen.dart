import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/akre_constants.dart';
import '../../core/services/request_status_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/request_status_badge.dart';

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
      await RequestStatusService.saveMyRequest('medicine_requests', docRef.id);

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
        final phName =
            '${data['acceptedByPharmacy'] ?? data['acceptedByName'] ?? 'سەیدەلیە'}';
        final phPhone =
            '${data['pharmacyPhone'] ?? data['acceptedByPhone'] ?? ''}';
        final phAddress = '${data['pharmacyAddress'] ?? ''}';
        final phPrice = '${data['pharmacyPrice'] ?? ''}';
        final phNote = '${data['pharmacyNote'] ?? ''}';
        final lat = (data['pharmacyLat'] as num?)?.toDouble();
        final lng = (data['pharmacyLng'] as num?)?.toDouble();

        if (status == 'accepted' && _notifiedAcceptedId != _activeRequestId) {
          _notifiedAcceptedId = _activeRequestId;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'سەیدەلیەی ($phName) داواکارییەکەی قبوڵ کرد و قفڵی کرد!',
                ),
                backgroundColor: AppTheme.accentGreen,
                behavior: SnackBarBehavior.floating,
              ),
            );
          });
        }

        final accentColor = switch (status) {
          'completed' => AppTheme.accentGreen,
          'accepted' => AppTheme.accentBlue,
          _ => Colors.orangeAccent,
        };

        return Container(
          margin: const EdgeInsets.only(bottom: 18),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                accentColor.withValues(alpha: 0.14),
                AppTheme.surfaceDark,
              ],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: accentColor.withValues(alpha: 0.5),
              width: 1.2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: RequestStatusBadge(
                      status: status,
                      acceptedByName:
                          (status == 'accepted' || status == 'completed')
                              ? phName
                              : null,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: _clearActiveRequest,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              RequestProgressSteps(status: status),
              const SizedBox(height: 12),
              Text(
                'داواکاری: ${data['medicineName'] ?? ''}',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: Colors.white,
                ),
              ),
              if (status == 'pending') ...[
                const SizedBox(height: 8),
                const Row(
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'بۆ سەیدەلییەکان نێردرا، چاوەڕێی وەرگرتنین...',
                        style: TextStyle(color: Colors.white70, fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                const Divider(height: 20),
                Text(
                  'سەیدەلیە: $phName',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                if (phAddress.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'ناونیشان: $phAddress',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ),
                if (phPrice.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'نرخ: $phPrice',
                      style: const TextStyle(
                        color: AppTheme.accentGreen,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                if (phNote.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'تێبینیی سەیدەلیە: $phNote',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ),
                if (lat != null && lng != null) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(
                      height: 160,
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
                                        color: AppTheme.accentGreen,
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
                            backgroundColor: AppTheme.accentBlue,
                            padding: const EdgeInsets.symmetric(vertical: 11),
                          ),
                          onPressed: () => _openPharmacyLocation(lat, lng),
                          icon: const Icon(Icons.directions_rounded, size: 18),
                          label: const Text('ڕێنمایی نەخشە'),
                        ),
                      ),
                    if (phPhone.isNotEmpty) ...[
                      if (lat != null && lng != null) const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.accentGreen,
                            padding: const EdgeInsets.symmetric(vertical: 11),
                          ),
                          onPressed: () =>
                              launchUrl(Uri(scheme: 'tel', path: phPhone)),
                          icon: const Icon(Icons.call_rounded, size: 18),
                          label: const Text('پەیوەندی'),
                        ),
                      ),
                    ],
                  ],
                ),
                if (status == 'accepted') ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.accentGreen,
                      side: const BorderSide(color: AppTheme.accentGreen),
                    ),
                    onPressed: () => RequestStatusService.markCompleted(
                      collection: 'medicine_requests',
                      docId: _activeRequestId!,
                    ),
                    icon: const Icon(Icons.check_circle_rounded, size: 18),
                    label: const Text('دەرمانەکەم وەرگرت (تەواوبوو)'),
                  ),
                ],
              ],
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('داواکردنی حەب و دەرمان')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildActiveTracker(),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surfaceDark,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppTheme.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _medNameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'ناوی حەب یان دەرمان',
                    prefixIcon: Icon(Icons.medication_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _selectedArea,
                  decoration: const InputDecoration(
                    labelText: 'ناوچە لە ئاکرێ',
                    prefixIcon: Icon(Icons.location_on_rounded),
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
                    prefixIcon: Icon(Icons.notes_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickPhoto(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_rounded, size: 18),
                        label: const Text('وێنەی ڕەچەتە'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickPhoto(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_rounded, size: 18),
                        label: const Text('لە گەلەری'),
                      ),
                    ),
                  ],
                ),
                if (_imageBase64 != null) ...[
                  const SizedBox(height: 12),
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.memory(
                          base64Decode(_imageBase64!),
                          height: 150,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        top: 6,
                        left: 6,
                        child: CircleAvatar(
                          radius: 16,
                          backgroundColor: Colors.black54,
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            icon: const Icon(
                              Icons.close,
                              size: 16,
                              color: Colors.white,
                            ),
                            onPressed: () =>
                                setState(() => _imageBase64 = null),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accentGreen,
                  ),
                  onPressed: _sending ? null : _submitRequest,
                  icon: const Icon(Icons.send_rounded, size: 18),
                  label: Text(
                    _sending ? 'دەنێردرێت...' : 'ناردن بۆ هەموو سەیدەلییەکان',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
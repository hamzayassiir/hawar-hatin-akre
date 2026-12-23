import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/akre_constants.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/push_sender_service.dart';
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
  int _activeTab = 0; // 0 = New request, 1 = My requests & responses
  List<String> _myRequestIds = [];
  final Set<String> _notifiedAcceptedIds = {};
  bool _sending = false;

  String _tr(AppController app, String key) {
    const texts = <AppLanguage, Map<String, String>>{
      AppLanguage.sorani: {
        'title': 'داواکردنی حەب و دەرمان',
        'tab_new': 'داواکاریی نوێ',
        'tab_my': 'داواکارییەکانم',
        'cam_err': 'تکایە ڕێگەپێدانی کامێرا/گەلەری چالاک بکە.',
        'fill_err': 'تکایە ناوی دەرمان بنووسە یان وێنەی ڕەچەتەکە دابنێ.',
        'rx_fallback': 'وێنەی ڕەچەتە / دەرمان',
        'pharmacy_fallback': 'سەیدەلیە',
        'accepted_snack': 'داواکارییەکەت قبووڵ کرد!',
        'req_label': 'داواکاری',
        'waiting_pharm': 'بۆ هەموو سەیدەلییەکان نێردرا، چاوەڕێی قبووڵکردنین...',
        'accepted_header': 'ئەم سەیدەلییە داواکارییەکەتی قبووڵ کرد',
        'pharmacy_name': 'سەیدەلیە',
        'pharmacy_phone': 'ژمارەی مۆبایل',
        'pharmacy_addr': 'ناونیشان',
        'pharmacy_price': 'نرخ',
        'pharmacy_note': 'تێبینیی سەیدەلیە',
        'tap_nav': 'بە یەک کلیک ڕێنمایی بەرەو سەیدەلییەکە',
        'nav_btn': 'ڕێنمایی بۆ سەیدەلییەکە',
        'call_btn': 'پەیوەندیی ڕاستەوخۆ',
        'received_btn': 'دەرمانەکەم وەرگرت (تەواوبوو)',
        'med_name_label': 'ناوی حەب یان دەرمان',
        'notes_label': 'تێبینی (ئارەزوومەندانە)',
        'photo_cam': 'وێنەی ڕەچەتە',
        'photo_gal': 'لە گەلەری',
        'send_all': 'ناردن بۆ هەموو سەیدەلییەکان',
        'no_my_reqs': 'هێشتا هیچ داواکارییەکی دەرمانت نەناردووە.',
        'no_my_reqs_sub':
            'کاتێک داوای دەرمان دەنێریت، وەڵام و ناو و ژمارە و لۆکەیشنی سەیدەلییەکە ڕاستەوخۆ لێرە دەردەکەوێت.',
        'start_req_btn': 'ناردنی یەکەم داواکاری',
        'hide_tip': 'سڕینەوە لە لیستەکەم',
      },
      AppLanguage.badini: {
        'title': 'داخوازکرنا حەب و دەرمانان',
        'tab_new': 'داخوازیا نوی',
        'tab_my': 'داخوازیێن من',
        'cam_err': 'هیڤیە ڕێپێدانا کامێرا/گەلەری چالاک بکە.',
        'fill_err': 'هیڤیە ناڤێ دەرمانی بنڤیسە یان وێنێ ڕەچەتێ بدانە.',
        'rx_fallback': 'وێنێ ڕەچەتێ / دەرمان',
        'pharmacy_fallback': 'دەرمانخانە',
        'accepted_snack': 'داخوازیا تە قەبیل کر!',
        'req_label': 'داخوازی',
        'waiting_pharm': 'بۆ هەموو دەرمانخانان هاتە هنارتن، چاڤەڕێی قەبیلکرنێنە...',
        'accepted_header': 'ئەڤ دەرمانخانەیە داخوازیا تە قەبیل کر',
        'pharmacy_name': 'دەرمانخانە',
        'pharmacy_phone': 'ژمارا مۆبایلێ',
        'pharmacy_addr': 'ناڤنیشان',
        'pharmacy_price': 'بها',
        'pharmacy_note': 'تێبینیا دەرمانخانێ',
        'tap_nav': 'ب ئێک کلیک ڕێنمایی بەرەڤ دەرمانخانێ',
        'nav_btn': 'ڕێنمایی بۆ دەرمانخانێ',
        'call_btn': 'پەیوەندیا ڕاستەوخۆ',
        'received_btn': 'من دەرمان وەرگرت (ب دوماهی هات)',
        'med_name_label': 'ناڤێ حەب یان دەرمانی',
        'notes_label': 'تێبینی (ئارەزوومەندانە)',
        'photo_cam': 'وێنێ ڕەچەتێ',
        'photo_gal': 'ژ گەلەریێ',
        'send_all': 'هنارتن بۆ هەموو دەرمانخانان',
        'no_my_reqs': 'هێشتا تە چ داخوازیێن دەرمانی نەهنارتینە.',
        'no_my_reqs_sub':
            'دەمێ تو داخوازیا دەرمانی دهنێری، ناڤ و ژمارە و لۆکەیشنا دەرمانخانێ ڕاستەوخۆ ل ڤێرە دیار دبیت.',
        'start_req_btn': 'هنارتنا ئێکەم داخوازی',
        'hide_tip': 'ژێبرن ژ لیستا من',
      },
      AppLanguage.arabic: {
        'title': 'طلب الحبوب والأدوية',
        'tab_new': 'طلب جديد',
        'tab_my': 'طلباتي',
        'cam_err': 'يرجى تفعيل صلاحية الكاميرا والمعرض.',
        'fill_err': 'يرجى كتابة اسم الدواء أو إرفاق صورة الوصفة.',
        'rx_fallback': 'صورة وصفة / دواء',
        'pharmacy_fallback': 'صيدلية',
        'accepted_snack': 'قبلت طلبك!',
        'req_label': 'الطلب',
        'waiting_pharm': 'تم الإرسال لجميع الصيدليات، بانتظار القبول...',
        'accepted_header': 'هذه الصيدلية قبلت طلبك',
        'pharmacy_name': 'الصيدلية',
        'pharmacy_phone': 'رقم الهاتف',
        'pharmacy_addr': 'العنوان',
        'pharmacy_price': 'السعر',
        'pharmacy_note': 'ملاحظة الصيدلية',
        'tap_nav': 'توجيه مباشر للصيدلية بنقرة واحدة',
        'nav_btn': 'التوجيه للصيدلية',
        'call_btn': 'اتصال مباشر',
        'received_btn': 'تم استلام الدواء (مكتمل)',
        'med_name_label': 'اسم الدواء أو الحبوب',
        'notes_label': 'ملاحظات (اختياري)',
        'photo_cam': 'صورة الوصفة',
        'photo_gal': 'من المعرض',
        'send_all': 'إرسال لجميع الصيدليات',
        'no_my_reqs': 'لم ترسل أي طلب دواء بعد.',
        'no_my_reqs_sub':
            'عند إرسال طلب دواء، سيظهر اسم الصيدلية ورقمها وموقعها هنا مباشرة فور القبول.',
        'start_req_btn': 'إرسال أول طلب',
        'hide_tip': 'إزالة من قائمتي',
      },
      AppLanguage.english: {
        'title': 'Order Medicine',
        'tab_new': 'New Request',
        'tab_my': 'My Requests',
        'cam_err': 'Please enable camera and gallery permissions.',
        'fill_err': 'Please enter a medicine name or attach a prescription photo.',
        'rx_fallback': 'Prescription / Medicine Photo',
        'pharmacy_fallback': 'Pharmacy',
        'accepted_snack': 'accepted your request!',
        'req_label': 'Request',
        'waiting_pharm': 'Sent to all pharmacies, waiting for acceptance...',
        'accepted_header': 'Accepted by this pharmacy',
        'pharmacy_name': 'Pharmacy',
        'pharmacy_phone': 'Phone Number',
        'pharmacy_addr': 'Address',
        'pharmacy_price': 'Price',
        'pharmacy_note': 'Pharmacy Note',
        'tap_nav': 'One-tap directions to pharmacy',
        'nav_btn': 'Navigate to Pharmacy',
        'call_btn': 'Call Now',
        'received_btn': 'Medicine Received (Completed)',
        'med_name_label': 'Medicine Name',
        'notes_label': 'Notes (Optional)',
        'photo_cam': 'Prescription Photo',
        'photo_gal': 'From Gallery',
        'send_all': 'Send to All Pharmacies',
        'no_my_reqs': 'No medicine requests yet.',
        'no_my_reqs_sub':
            'Once a pharmacy accepts your request, its name, phone number, and one-tap navigation will appear right here.',
        'start_req_btn': 'Send First Request',
        'hide_tip': 'Remove from my list',
      },
    };
    return texts[app.language]?[key] ?? texts[AppLanguage.sorani]![key]!;
  }

  @override
  void initState() {
    super.initState();
    _loadMyRequests();
  }

  @override
  void dispose() {
    _medNameCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMyRequests() async {
    final prefs = await SharedPreferences.getInstance();
    final savedList =
        await RequestStatusService.getMyRequests('medicine_requests');
    final legacyActiveId = prefs.getString('active_med_req_id');

    final merged = <String>[...savedList];
    if (legacyActiveId != null &&
        legacyActiveId.isNotEmpty &&
        !merged.contains(legacyActiveId)) {
      merged.add(legacyActiveId);
      await RequestStatusService.saveMyRequest(
        'medicine_requests',
        legacyActiveId,
      );
    }

    if (mounted) {
      setState(() {
        _myRequestIds = merged.reversed.toList();
      });
    }
  }

  Future<void> _removeRequestFromMyList(String docId) async {
    final prefs = await SharedPreferences.getInstance();
    const key = 'my_reqs_medicine_requests';
    final existing = prefs.getStringList(key) ?? <String>[];
    existing.remove(docId);
    await prefs.setStringList(key, existing);
    if (prefs.getString('active_med_req_id') == docId) {
      await prefs.remove('active_med_req_id');
    }
    if (mounted) {
      setState(() {
        _myRequestIds.remove(docId);
        _notifiedAcceptedIds.remove(docId);
      });
    }
  }

  Future<void> _pickPhoto(ImageSource source, AppController app) async {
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
          SnackBar(
            content: Text(_tr(app, 'cam_err')),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _submitRequest(AppController app) async {
    if (_medNameCtrl.text.trim().isEmpty && _imageBase64 == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_tr(app, 'fill_err')),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _sending = true);
    try {
      final medicineName = _medNameCtrl.text.trim().isEmpty
          ? _tr(app, 'rx_fallback')
          : _medNameCtrl.text.trim();
      final area = _selectedArea;
      final fcmToken = await NotificationService.instance.getFcmToken();
      final deviceId = await NotificationService.instance.getDeviceId();

      final docRef =
          FirebaseFirestore.instance.collection('medicine_requests').doc();

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('active_med_req_id', docRef.id);
      await RequestStatusService.saveMyRequest('medicine_requests', docRef.id);

      await docRef.set({
        'medicineName': medicineName,
        'notes': _notesCtrl.text.trim(),
        'area': area,
        'imageBase64': _imageBase64,
        'status': 'pending',
        'requesterFcmToken': fcmToken ?? '',
        'senderDeviceId': deviceId,
        'createdAt': FieldValue.serverTimestamp(),
      });

      unawaited(
        PushSenderService.sendMedicineRequestToPharmacies(
          medicineName: medicineName,
          area: area,
        ),
      );

      if (mounted) {
        setState(() {
          _myRequestIds = [docRef.id, ..._myRequestIds];
          _medNameCtrl.clear();
          _notesCtrl.clear();
          _imageBase64 = null;
          _activeTab = 1; // ڕاستەوخۆ دەچێتە بەشی «داواکارییەکانم»
        });
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _openPharmacyNavigation({
    double? lat,
    double? lng,
    String? mapUrl,
    String? pharmacyName,
    String? pharmacyAddress,
  }) async {
    Uri uri;
    if (lat != null && lng != null) {
      uri = Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving',
      );
    } else if (mapUrl != null && mapUrl.trim().isNotEmpty) {
      uri = Uri.parse(mapUrl.trim());
    } else {
      final destination = Uri.encodeComponent(
        '${pharmacyName ?? ''} ${pharmacyAddress ?? ''} Akre'.trim(),
      );
      uri = Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=$destination&travelmode=driving',
      );
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _callPhone(String phone) async {
    final cleaned = phone.trim();
    if (cleaned.isEmpty) return;
    await launchUrl(Uri(scheme: 'tel', path: cleaned));
  }

  Widget _segmentedTabs(AppController app) {
    Widget tabBtn(int idx, String label, IconData icon, {int? count}) {
      final selected = _activeTab == idx;
      final activeColor = idx == 0 ? AppTheme.accentGreen : AppTheme.accentBlue;
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _activeTab = idx),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
            decoration: BoxDecoration(
              color: selected ? activeColor : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 17,
                  color: selected
                      ? Colors.white
                      : AppTheme.textSecondary(context),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected
                          ? Colors.white
                          : AppTheme.textSecondary(context),
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                if (count != null && count > 0) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? Colors.white.withValues(alpha: 0.25)
                          : AppTheme.primaryRed,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$count',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Row(
        children: [
          tabBtn(0, _tr(app, 'tab_new'), Icons.add_box_rounded),
          tabBtn(
            1,
            _tr(app, 'tab_my'),
            Icons.receipt_long_rounded,
            count: _myRequestIds.length,
          ),
        ],
      ),
    );
  }

  Widget _infoRow({
    required IconData icon,
    required String label,
    required String value,
    required Color iconColor,
    bool ltrValue = false,
    bool highlightValue = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 15, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppTheme.textSecondary(context),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  textDirection: ltrValue ? TextDirection.ltr : null,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight:
                        highlightValue ? FontWeight.w800 : FontWeight.w700,
                    color: highlightValue
                        ? iconColor
                        : AppTheme.textPrimary(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRequestCard(String docId, AppController app) {
    final isDark = AppTheme.isDark(context);

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('medicine_requests')
          .doc(docId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.surface(context),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppTheme.border(context)),
            ),
            child: const Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }

        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const SizedBox.shrink();
        }

        final data = snapshot.data!.data() as Map<String, dynamic>;
        final status = '${data['status'] ?? 'pending'}';
        final medName = '${data['medicineName'] ?? ''}';
        final area = '${data['area'] ?? ''}';
        final phName =
            '${data['acceptedByPharmacy'] ?? data['acceptedByName'] ?? _tr(app, 'pharmacy_fallback')}'
                .trim();
        final phPhone =
            '${data['pharmacyPhone'] ?? data['acceptedByPhone'] ?? ''}'.trim();
        final phAddress = '${data['pharmacyAddress'] ?? ''}'.trim();
        final phPrice =
            '${data['pharmacyPrice'] ?? data['priceNote'] ?? ''}'.trim();
        final phNote = '${data['pharmacyNote'] ?? ''}'.trim();
        final phMapUrl = '${data['pharmacyMapUrl'] ?? ''}'.trim();
        final lat = (data['pharmacyLat'] as num?)?.toDouble();
        final lng = (data['pharmacyLng'] as num?)?.toDouble();

        if (status == 'accepted' && !_notifiedAcceptedIds.contains(docId)) {
          _notifiedAcceptedIds.add(docId);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('$phName • ${_tr(app, 'accepted_snack')}'),
                backgroundColor: AppTheme.accentGreen,
                behavior: SnackBarBehavior.floating,
              ),
            );
          });
        }

        final accentColor = switch (status) {
          'completed' => AppTheme.accentGreen,
          'accepted' => AppTheme.accentBlue,
          _ => Colors.orange,
        };

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                accentColor.withValues(alpha: isDark ? 0.14 : 0.08),
                AppTheme.surface(context),
              ],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: accentColor.withValues(alpha: isDark ? 0.45 : 0.35),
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
                    tooltip: _tr(app, 'hide_tip'),
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: AppTheme.textSecondary(context),
                    ),
                    onPressed: () => _removeRequestFromMyList(docId),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              RequestProgressSteps(status: status),
              const SizedBox(height: 12),
              Text(
                '${_tr(app, 'req_label')}: $medName',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15.5,
                  color: AppTheme.textPrimary(context),
                ),
              ),
              if (area.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: AppTheme.textSecondary(context),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      area,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              ],
              if (status == 'pending') ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: isDark ? 0.12 : 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.orange.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.orange,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _tr(app, 'waiting_pharm'),
                          style: TextStyle(
                            color: AppTheme.textSecondary(context),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.accentGreen.withValues(
                      alpha: isDark ? 0.12 : 0.07,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppTheme.accentGreen.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.verified_rounded,
                            color: AppTheme.accentGreen,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _tr(app, 'accepted_header'),
                              style: const TextStyle(
                                color: AppTheme.accentGreen,
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 18),
                      _infoRow(
                        icon: Icons.local_pharmacy_rounded,
                        label: _tr(app, 'pharmacy_name'),
                        value: phName,
                        iconColor: AppTheme.accentGreen,
                      ),
                      if (phPhone.isNotEmpty)
                        _infoRow(
                          icon: Icons.phone_rounded,
                          label: _tr(app, 'pharmacy_phone'),
                          value: phPhone,
                          iconColor: AppTheme.accentBlue,
                          ltrValue: true,
                          highlightValue: true,
                        ),
                      if (phAddress.isNotEmpty)
                        _infoRow(
                          icon: Icons.place_rounded,
                          label: _tr(app, 'pharmacy_addr'),
                          value: phAddress,
                          iconColor: Colors.orange,
                        ),
                      if (phPrice.isNotEmpty)
                        _infoRow(
                          icon: Icons.payments_rounded,
                          label: _tr(app, 'pharmacy_price'),
                          value: phPrice,
                          iconColor: AppTheme.accentGreen,
                          highlightValue: true,
                        ),
                      if (phNote.isNotEmpty)
                        _infoRow(
                          icon: Icons.info_outline_rounded,
                          label: _tr(app, 'pharmacy_note'),
                          value: phNote,
                          iconColor: AppTheme.accentBlue,
                        ),
                    ],
                  ),
                ),
                if (lat != null && lng != null) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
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
                                onTap: () => _openPharmacyNavigation(
                                  lat: lat,
                                  lng: lng,
                                  mapUrl: phMapUrl,
                                  pharmacyName: phName,
                                  pharmacyAddress: phAddress,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 8,
                            left: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.75),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.navigation_rounded,
                                    color: Colors.greenAccent,
                                    size: 14,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    _tr(app, 'tap_nav'),
                                    style: const TextStyle(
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
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.accentBlue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () => _openPharmacyNavigation(
                          lat: lat,
                          lng: lng,
                          mapUrl: phMapUrl,
                          pharmacyName: phName,
                          pharmacyAddress: phAddress,
                        ),
                        icon: const Icon(Icons.directions_rounded, size: 18),
                        label: Text(
                          _tr(app, 'nav_btn'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    if (phPhone.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.accentGreen,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: () => _callPhone(phPhone),
                          icon: const Icon(Icons.call_rounded, size: 18),
                          label: Text(
                            _tr(app, 'call_btn'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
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
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                    onPressed: () => RequestStatusService.markCompleted(
                      collection: 'medicine_requests',
                      docId: docId,
                    ),
                    icon: const Icon(Icons.check_circle_rounded, size: 18),
                    label: Text(_tr(app, 'received_btn')),
                  ),
                ],
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildNewRequestTab(AppController app) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      children: [
        if (_myRequestIds.isNotEmpty) _buildRequestCard(_myRequestIds.first, app),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surface(context),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppTheme.border(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _medNameCtrl,
                decoration: InputDecoration(
                  labelText: _tr(app, 'med_name_label'),
                  prefixIcon: const Icon(Icons.medication_rounded),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedArea,
                decoration: InputDecoration(
                  labelText: app.t('akre_area_label'),
                  prefixIcon: const Icon(Icons.location_on_rounded),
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
                decoration: InputDecoration(
                  labelText: _tr(app, 'notes_label'),
                  prefixIcon: const Icon(Icons.notes_rounded),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickPhoto(ImageSource.camera, app),
                      icon: const Icon(Icons.camera_alt_rounded, size: 18),
                      label: Text(_tr(app, 'photo_cam')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickPhoto(ImageSource.gallery, app),
                      icon: const Icon(Icons.photo_library_rounded, size: 18),
                      label: Text(_tr(app, 'photo_gal')),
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
                          onPressed: () => setState(() => _imageBase64 = null),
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
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                onPressed: _sending ? null : () => _submitRequest(app),
                icon: const Icon(Icons.send_rounded, size: 18),
                label: Text(
                  _sending ? app.t('sending') : _tr(app, 'send_all'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMyRequestsTab(AppController app) {
    if (_myRequestIds.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppTheme.accentBlue.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.local_pharmacy_rounded,
                  size: 42,
                  color: AppTheme.accentBlue,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _tr(app, 'no_my_reqs'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary(context),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _tr(app, 'no_my_reqs_sub'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary(context),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accentGreen,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => setState(() => _activeTab = 0),
                icon: const Icon(Icons.add_rounded),
                label: Text(_tr(app, 'start_req_btn')),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      itemCount: _myRequestIds.length,
      itemBuilder: (_, i) => _buildRequestCard(_myRequestIds[i], app),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();

    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(title: Text(_tr(app, 'title'))),
      body: Column(
        children: [
          _segmentedTabs(app),
          Expanded(
            child: _activeTab == 0
                ? _buildNewRequestTab(app)
                : _buildMyRequestsTab(app),
          ),
        ],
      ),
    );
  }
}
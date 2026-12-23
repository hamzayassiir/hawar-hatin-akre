import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/akre_constants.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/push_sender_service.dart';
import '../../core/services/request_status_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/request_status_badge.dart';

class BloodScreen extends StatefulWidget {
  final bool showAppBar;

  const BloodScreen({super.key, this.showAppBar = false});

  @override
  State<BloodScreen> createState() => _BloodScreenState();
}

class _BloodScreenState extends State<BloodScreen> {
  int _activeTab = 0; // 0 = Requests, 1 = Donors
  String _selectedBloodFilter = 'ALL';
  final String _selectedAreaFilter = 'ALL';
  String _searchQuery = '';
  Set<String> _myRequestIds = {};

  @override
  void initState() {
    super.initState();
    _loadMyRequests();
  }

  Future<void> _loadMyRequests() async {
    final ids = await RequestStatusService.getMyRequests('blood_requests');
    if (mounted) {
      setState(() => _myRequestIds = ids.toSet());
    }
  }

  Future<void> _callPhone(String phone) async {
    final cleaned = phone.trim();
    if (cleaned.isEmpty) return;
    await launchUrl(Uri(scheme: 'tel', path: cleaned));
  }

  bool _isDonorResting(Map<String, dynamic> data) {
    final ts = data['lastDonatedAt'];
    if (ts is! Timestamp) return false;
    return DateTime.now().difference(ts.toDate()).inDays < 90;
  }

  int _daysRemaining(Map<String, dynamic> data) {
    final ts = data['lastDonatedAt'];
    if (ts is! Timestamp) return 0;
    return (90 - DateTime.now().difference(ts.toDate()).inDays).clamp(0, 90);
  }

  Widget _bloodGroupPickerGrid({
    required BuildContext context,
    required String selected,
    required ValueChanged<String> onSelect,
  }) {
    return GridView.count(
      crossAxisCount: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 8,
      mainAxisSpacing: 8,
      childAspectRatio: 1.55,
      children: AkreConstants.bloodGroups.map((bg) {
        final isSelected = selected == bg;
        return GestureDetector(
          onTap: () => onSelect(bg),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: isSelected
                  ? const LinearGradient(
                      colors: [AppTheme.primaryRed, AppTheme.darkRed],
                    )
                  : null,
              color: isSelected ? null : AppTheme.bg(context),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected
                    ? AppTheme.primaryRed
                    : AppTheme.border(context),
                width: isSelected ? 1.5 : 1,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: AppTheme.primaryRed.withValues(alpha: 0.35),
                        blurRadius: 10,
                      ),
                    ]
                  : null,
            ),
            child: Text(
              bg,
              textDirection: TextDirection.ltr,
              style: TextStyle(
                color: isSelected ? Colors.white : AppTheme.textPrimary(context),
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Future<void> _openAcceptBloodDialog(
    String docId,
    String requesterFcmToken,
    AppController app,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final nameCtrl = TextEditingController(
      text: prefs.getString('med_name') ?? '',
    );
    final savedOwner = prefs.getString('med_owner_phone') ?? '';
    final phoneCtrl = TextEditingController(
      text: savedOwner.isNotEmpty
          ? savedOwner
          : (prefs.getString('med_ice_phone') ?? ''),
    );

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          app.t('accept_blood_title'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(
                labelText: app.t('donor_name_label'),
                prefixIcon: const Icon(Icons.person_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: app.t('donor_phone_send_label'),
                prefixIcon: const Icon(Icons.phone_rounded),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(app.t('cancel_btn')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentGreen,
            ),
            onPressed: () async {
              final name = nameCtrl.text.trim();
              final phone = phoneCtrl.text.trim();
              if (name.isEmpty || phone.isEmpty) return;

              final ok = await RequestStatusService.acceptRequest(
                collection: 'blood_requests',
                docId: docId,
                acceptedByName: name,
                acceptedByPhone: phone,
              );

              if (ok) {
                unawaited(
                  PushSenderService.sendAcceptedAlertToRequester(
                    requesterFcmToken: requesterFcmToken,
                    title: '✅ داواکاریی خوێنەکەت وەرگیرا!',
                    message: '$name داواکارییەکەی قبووڵ کرد • مۆبایل: $phone',
                  ),
                );
              }

              if (!ctx.mounted) return;
              Navigator.pop(ctx);

              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  backgroundColor:
                      ok ? AppTheme.accentGreen : AppTheme.primaryRed,
                  content: Text(
                    ok
                        ? app.t('blood_accepted_ok')
                        : app.t('request_already_taken'),
                  ),
                ),
              );
            },
            child: Text(app.t('accept_btn')),
          ),
        ],
      ),
    );
  }

  void _openAddRequestSheet(AppController app) {
    final hospitalCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    String selectedBlood = 'O+';
    String selectedArea = AkreConstants.akreAreas.first;
    bool submitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 14,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: StatefulBuilder(
          builder: (ctx, setModalState) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: AppTheme.border(ctx),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryRed.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.water_drop_rounded,
                        color: AppTheme.primaryRed,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        app.t('add_blood_req_title'),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary(ctx),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  app.t('needed_blood_group'),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.textSecondary(ctx),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                _bloodGroupPickerGrid(
                  context: ctx,
                  selected: selectedBlood,
                  onSelect: (bg) => setModalState(() => selectedBlood = bg),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: selectedArea,
                  decoration: InputDecoration(
                    labelText: app.t('akre_area_label'),
                    prefixIcon: const Icon(Icons.location_on_rounded),
                  ),
                  items: AkreConstants.akreAreas
                      .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                      .toList(),
                  onChanged: (v) => setModalState(
                    () => selectedArea = v ?? AkreConstants.akreAreas.first,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: hospitalCtrl,
                  decoration: InputDecoration(
                    labelText: app.t('hospital_name_label'),
                    prefixIcon: const Icon(Icons.local_hospital_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: app.t('phone_label'),
                    prefixIcon: const Icon(Icons.phone_rounded),
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: submitting
                      ? null
                      : () async {
                          final hospital = hospitalCtrl.text.trim();
                          final phone = phoneCtrl.text.trim();
                          if (hospital.isEmpty || phone.isEmpty) {
                            return;
                          }

                          setModalState(() => submitting = true);
                          try {
                            final fcmToken =
                                await NotificationService.instance.getFcmToken();
                            final deviceId =
                                await NotificationService.instance.getDeviceId();
                            final docRef = FirebaseFirestore.instance
                                .collection('blood_requests')
                                .doc();

                            await RequestStatusService.saveMyRequest(
                              'blood_requests',
                              docRef.id,
                            );

                            await docRef.set({
                              'blood': selectedBlood,
                              'area': selectedArea,
                              'hospital': hospital,
                              'phone': phone,
                              'status': 'active',
                              'requesterFcmToken': fcmToken ?? '',
                              'senderDeviceId': deviceId,
                              'createdAt': FieldValue.serverTimestamp(),
                            });

                            unawaited(
                              PushSenderService.sendBloodRequestAlert(
                                bloodGroup: selectedBlood,
                                hospital: hospital,
                                area: selectedArea,
                              ),
                            );

                            if (mounted) {
                              setState(() => _myRequestIds.add(docRef.id));
                            }
                            if (ctx.mounted) Navigator.pop(ctx);
                          } finally {
                            if (ctx.mounted) {
                              setModalState(() => submitting = false);
                            }
                          }
                        },
                  icon: const Icon(Icons.send_rounded, size: 18),
                  label: Text(
                    submitting ? app.t('sending') : app.t('publish_btn'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openRegisterDonorSheet(AppController app) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    String selectedBlood = 'O+';
    String selectedArea = AkreConstants.akreAreas.first;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 14,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: StatefulBuilder(
          builder: (ctx, setModalState) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: AppTheme.border(ctx),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.accentBlue.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.volunteer_activism_rounded,
                        color: AppTheme.accentBlue,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        app.t('register_donor_title'),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary(ctx),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: app.t('full_name_label'),
                    prefixIcon: const Icon(Icons.person_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  app.t('blood_group_label'),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.textSecondary(ctx),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                _bloodGroupPickerGrid(
                  context: ctx,
                  selected: selectedBlood,
                  onSelect: (bg) => setModalState(() => selectedBlood = bg),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: selectedArea,
                  decoration: InputDecoration(
                    labelText: app.t('akre_area_label'),
                    prefixIcon: const Icon(Icons.location_on_rounded),
                  ),
                  items: AkreConstants.akreAreas
                      .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                      .toList(),
                  onChanged: (v) => setModalState(
                    () => selectedArea = v ?? AkreConstants.akreAreas.first,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: app.t('phone_label'),
                    prefixIcon: const Icon(Icons.phone_rounded),
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accentBlue,
                  ),
                  onPressed: () async {
                    if (nameCtrl.text.trim().isEmpty ||
                        phoneCtrl.text.trim().isEmpty) {
                      return;
                    }
                    await FirebaseFirestore.instance.collection('donors').add({
                      'name': nameCtrl.text.trim(),
                      'blood': selectedBlood,
                      'area': selectedArea,
                      'phone': phoneCtrl.text.trim(),
                      'donationCount': 0,
                      'createdAt': FieldValue.serverTimestamp(),
                    });
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: Text(app.t('register_btn')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<QueryDocumentSnapshot> _filterDocs(List<QueryDocumentSnapshot> docs) {
    return docs.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final blood = '${data['blood'] ?? ''}';
      final area = '${data['area'] ?? ''}';
      final blob =
          '${data['name'] ?? ''} ${data['hospital'] ?? ''} $area $blood'
              .toLowerCase();

      final matchBlood =
          _selectedBloodFilter == 'ALL' || blood == _selectedBloodFilter;
      final matchArea =
          _selectedAreaFilter == 'ALL' || area == _selectedAreaFilter;
      final matchQuery =
          _searchQuery.isEmpty || blob.contains(_searchQuery.toLowerCase());

      return matchBlood && matchArea && matchQuery;
    }).toList();
  }

  Widget _segmentedTabs(AppController app) {
    Widget tabBtn(int idx, String label, IconData icon) {
      final selected = _activeTab == idx;
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _activeTab = idx),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(
              color: selected
                  ? (idx == 0 ? AppTheme.primaryRed : AppTheme.accentBlue)
                  : Colors.transparent,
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
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Row(
        children: [
          tabBtn(0, app.t('blood_requests_tab'), Icons.bloodtype_rounded),
          tabBtn(1, app.t('donors_bank_tab'), Icons.volunteer_activism_rounded),
        ],
      ),
    );
  }

  Widget _buildFilterHeader(AppController app) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(
        children: [
          TextField(
            onChanged: (v) => setState(() => _searchQuery = v.trim()),
            decoration: InputDecoration(
              hintText: app.t('search_blood_hint'),
              prefixIcon: const Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _filterPill(app.t('all_blood_types'), 'ALL'),
                ...AkreConstants.bloodGroups.map(
                  (bg) => _filterPill(bg, bg, ltr: true),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterPill(String label, String value, {bool ltr = false}) {
    final selected = _selectedBloodFilter == value;
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: GestureDetector(
        onTap: () => setState(() => _selectedBloodFilter = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppTheme.primaryRed : AppTheme.surface(context),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? AppTheme.primaryRed : AppTheme.border(context),
            ),
          ),
          child: Text(
            label,
            textDirection: ltr ? TextDirection.ltr : null,
            style: TextStyle(
              color: selected ? Colors.white : AppTheme.textPrimary(context),
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
          ),
        ),
      ),
    );
  }

  Widget _modernRequestCard(QueryDocumentSnapshot doc, AppController app) {
    final data = doc.data() as Map<String, dynamic>;
    final blood = '${data['blood'] ?? ''}';
    final hospital = '${data['hospital'] ?? ''}';
    final area = '${data['area'] ?? ''}';
    final phone = '${data['phone'] ?? ''}';
    final status = '${data['status'] ?? 'active'}';
    final acceptedByName = '${data['acceptedByName'] ?? ''}'.trim();
    final acceptedByPhone = '${data['acceptedByPhone'] ?? ''}'.trim();
    final requesterFcmToken = '${data['requesterFcmToken'] ?? ''}'.trim();
    final isLocked = status == 'accepted' || status == 'completed';
    final isMyRequest = _myRequestIds.contains(doc.id);
    final isDark = AppTheme.isDark(context);

    final statusColor = status == 'completed'
        ? AppTheme.accentGreen
        : status == 'accepted'
            ? AppTheme.accentBlue
            : AppTheme.primaryRed;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            statusColor.withValues(alpha: isDark ? 0.12 : 0.08),
            AppTheme.surface(context),
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: statusColor.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: RequestStatusBadge(
                  status: status,
                  acceptedByName:
                      acceptedByName.isNotEmpty ? acceptedByName : null,
                ),
              ),
              if (status == 'accepted' && isMyRequest)
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.accentGreen,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => RequestStatusService.markCompleted(
                    collection: 'blood_requests',
                    docId: doc.id,
                  ),
                  icon: const Icon(Icons.check_circle_rounded, size: 16),
                  label: Text(
                    app.t('status_completed'),
                    style: const TextStyle(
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
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.primaryRed, AppTheme.darkRed],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryRed.withValues(alpha: 0.35),
                      blurRadius: 12,
                    ),
                  ],
                ),
                child: Text(
                  blood,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hospital,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_rounded,
                          size: 13,
                          color: AppTheme.textSecondary(context),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '$area • $phone',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (isMyRequest && isLocked && acceptedByPhone.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.accentGreen.withValues(
                  alpha: isDark ? 0.14 : 0.10,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppTheme.accentGreen.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.volunteer_activism_rounded,
                    color: AppTheme.accentGreen,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${app.t('blood_donor_label')}: ${acceptedByName.isNotEmpty ? acceptedByName : app.t('status_accepted_step')}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            color: AppTheme.textPrimary(context),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          acceptedByPhone,
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                            color: AppTheme.accentGreen,
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accentGreen,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    onPressed: () => _callPhone(acceptedByPhone),
                    icon: const Icon(Icons.call_rounded, size: 16),
                    label: Text(
                      app.t('call_btn'),
                      style: const TextStyle(fontSize: 12.5),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isLocked
                        ? Colors.blueGrey.shade700
                        : AppTheme.accentGreen,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  onPressed: isLocked
                      ? null
                      : () => _openAcceptBloodDialog(
                            doc.id,
                            requesterFcmToken,
                            app,
                          ),
                  icon: Icon(
                    isLocked
                        ? Icons.lock_rounded
                        : Icons.check_circle_outline_rounded,
                    size: 17,
                  ),
                  label: Text(
                    status == 'completed'
                        ? app.t('status_completed_check')
                        : isLocked
                            ? app.t('status_accepted_badge')
                            : app.t('accept_request_btn'),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: AppTheme.accentBlue.withValues(alpha: 0.2),
                  foregroundColor: AppTheme.accentBlue,
                ),
                icon: const Icon(Icons.call_rounded, size: 19),
                onPressed: () => _callPhone(phone),
              ),
              const SizedBox(width: 4),
              IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: AppTheme.border(context),
                  foregroundColor: AppTheme.textPrimary(context),
                ),
                icon: const Icon(Icons.share_rounded, size: 18),
                onPressed: () {
                  SharePlus.instance.share(
                    ShareParams(
                      text:
                          '🩸 ${app.t('urgent_blood_banner')} (${app.t('app_title')})\n'
                          '$blood | $hospital\n$area | $phone',
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();

    final content = Material(
      color: AppTheme.bg(context),
      child: Column(
        children: [
          _segmentedTabs(app),
          _buildFilterHeader(app),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _activeTab == 0
                      ? AppTheme.primaryRed
                      : AppTheme.accentBlue,
                ),
                onPressed: () => _activeTab == 0
                    ? _openAddRequestSheet(app)
                    : _openRegisterDonorSheet(app),
                icon: Icon(
                  _activeTab == 0
                      ? Icons.add_circle_rounded
                      : Icons.person_add_rounded,
                  size: 19,
                ),
                label: Text(
                  _activeTab == 0
                      ? app.t('new_blood_req_btn')
                      : app.t('register_donor_btn'),
                ),
              ),
            ),
          ),
          Expanded(
            child: _activeTab == 0
                ? StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('blood_requests')
                        .orderBy('createdAt', descending: true)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final docs = _filterDocs(snapshot.data?.docs ?? []);
                      if (docs.isEmpty) {
                        return Center(child: Text(app.t('no_blood_reqs')));
                      }
                      return ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
                        itemCount: docs.length,
                        itemBuilder: (_, i) => _modernRequestCard(docs[i], app),
                      );
                    },
                  )
                : StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('donors')
                        .orderBy('createdAt', descending: true)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final docs = _filterDocs(snapshot.data?.docs ?? []);
                      if (docs.isEmpty) {
                        return Center(child: Text(app.t('no_donors_found')));
                      }
                      return ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
                        itemCount: docs.length,
                        itemBuilder: (_, i) {
                          final doc = docs[i];
                          final data = doc.data() as Map<String, dynamic>;
                          final resting = _isDonorResting(data);
                          final count =
                              (data['donationCount'] as num?)?.toInt() ?? 0;

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppTheme.surface(context),
                              borderRadius: BorderRadius.circular(20),
                              border:
                                  Border.all(color: AppTheme.border(context)),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: resting
                                        ? Colors.blueGrey
                                        : AppTheme.accentBlue,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    '${data['blood'] ?? ''}',
                                    textDirection: TextDirection.ltr,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '${data['name'] ?? ''}',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14.5,
                                                color: AppTheme.textPrimary(
                                                  context,
                                                ),
                                              ),
                                            ),
                                          ),
                                          if (count > 0)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: Colors.amber
                                                    .withValues(alpha: 0.16),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                '🏅 $count',
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.amber,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        resting
                                            ? '${app.t('donor_resting')} (${_daysRemaining(data)} ${app.t('days_left')})'
                                            : '${data['area'] ?? ''} • ${data['phone'] ?? ''}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color:
                                              AppTheme.textSecondary(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (resting)
                                  const Icon(
                                    Icons.bedtime_rounded,
                                    color: Colors.grey,
                                  )
                                else
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: app.t('mark_donated_tip'),
                                        icon: const Icon(
                                          Icons.workspace_premium_rounded,
                                          color: Colors.amber,
                                        ),
                                        onPressed: () async {
                                          await doc.reference.update({
                                            'lastDonatedAt':
                                                FieldValue.serverTimestamp(),
                                            'donationCount':
                                                FieldValue.increment(1),
                                          });
                                        },
                                      ),
                                      IconButton.filled(
                                        style: IconButton.styleFrom(
                                          backgroundColor: AppTheme.accentGreen,
                                          foregroundColor: Colors.white,
                                        ),
                                        icon: const Icon(Icons.call_rounded),
                                        onPressed: () =>
                                            _callPhone('${data['phone'] ?? ''}'),
                                      ),
                                    ],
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

    if (widget.showAppBar) {
      return Scaffold(
        backgroundColor: AppTheme.bg(context),
        appBar: AppBar(
          title: Text(app.t('blood_donation')),
        ),
        body: SafeArea(
          top: false,
          child: content,
        ),
      );
    }

    return content;
  }
}
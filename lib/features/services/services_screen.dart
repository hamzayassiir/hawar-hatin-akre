import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/akre_constants.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/services/anti_spam_service.dart';
import '../../core/theme/app_theme.dart';
import '../blood/blood_heroes_screen.dart';
import '../blood/rare_blood_screen.dart';
import '../sos/emergency_whistle_screen.dart';
import '../sos/fake_call_screen.dart';
import 'ai_first_aid_screen.dart';
import 'ai_lab_reader_screen.dart';
import 'ai_medicine_scanner_screen.dart';
import 'ai_symptom_checker_screen.dart';
import 'charity_campaigns_screen.dart';
import 'doctors_directory_screen.dart';
import 'home_nurse_screen.dart';
import 'lost_found_screen.dart';
import 'medicine_reminder_screen.dart';
import 'medicine_request_screen.dart';
import 'oxygen_bank_screen.dart';

class ServicesScreen extends StatelessWidget {
  const ServicesScreen({super.key});

  Future<void> _callPhone(String phone) async {
    final cleaned = phone.trim();
    if (cleaned.isEmpty) return;
    await launchUrl(Uri(scheme: 'tel', path: cleaned));
  }

  Widget _sectionHeader(
    BuildContext context,
    String title,
    IconData icon, {
    Color color = AppTheme.primaryRed,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 9),
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15.5,
              color: AppTheme.textPrimary(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _orderMedicineBanner(BuildContext context, AppController app) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF059669), Color(0xFF0F766E)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF059669).withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MedicineRequestScreen()),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.25),
                    ),
                  ),
                  child: const Icon(
                    Icons.medication_rounded,
                    color: Colors.white,
                    size: 27,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        app.t('order_med_title'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        app.t('order_med_sub'),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 11.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: Colors.white,
                    size: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _aiHubCard(BuildContext context, AppController app) {
    final isDark = AppTheme.isDark(context);

    Widget aiChip({
      required String title,
      required IconData icon,
      required Color glow,
      required Widget page,
    }) {
      return Material(
        color: isDark
            ? AppTheme.bgDark.withValues(alpha: 0.72)
            : Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => page),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: glow.withValues(alpha: isDark ? 0.28 : 0.35),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: glow.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, color: glow, size: 18),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppTheme.textPrimary(context),
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      height: 1.2,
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF121E34), Color(0xFF1D1B3E)]
              : const [Color(0xFFEEF5FF), Color(0xFFF3EEFF)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppTheme.accentBlue.withValues(alpha: isDark ? 0.25 : 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF38BDF8), Color(0xFF6366F1)],
                  ),
                  borderRadius: BorderRadius.circular(13),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF38BDF8).withValues(alpha: 0.3),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: Colors.white,
                  size: 19,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.t('ai_hub_title'),
                      style: TextStyle(
                        color: AppTheme.textPrimary(context),
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      app.t('ai_hub_sub'),
                      style: TextStyle(
                        color: AppTheme.textSecondary(context),
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          GridView.count(
            padding: EdgeInsets.zero,
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 9,
            mainAxisSpacing: 9,
            childAspectRatio: 2.35,
            children: [
              aiChip(
                title: app.t('ai_first_aid'),
                icon: Icons.smart_toy_rounded,
                glow: const Color(0xFFA855F7),
                page: const AiFirstAidScreen(),
              ),
              aiChip(
                title: app.t('ai_symptom'),
                icon: Icons.sick_rounded,
                glow: const Color(0xFFF43F5E),
                page: const AiSymptomCheckerScreen(),
              ),
              aiChip(
                title: app.t('ai_med_scan'),
                icon: Icons.document_scanner_rounded,
                glow: const Color(0xFF0EA5E9),
                page: const AiMedicineScannerScreen(),
              ),
              aiChip(
                title: app.t('ai_lab_read'),
                icon: Icons.biotech_rounded,
                glow: const Color(0xFF10B981),
                page: const AiLabReaderScreen(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _modernBentoCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required Widget page,
  }) {
    final isDark = AppTheme.isDark(context);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: isDark ? 0.14 : 0.10),
            AppTheme.surface(context),
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.28 : 0.25),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => page),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(icon, color: color, size: 22),
                    ),
                    Icon(
                      Icons.north_east_rounded,
                      size: 15,
                      color: AppTheme.textSecondary(context)
                          .withValues(alpha: 0.6),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openAddUrgentHelpSheet(
    BuildContext context,
    AppController app,
  ) async {
    final waitSec = await AntiSpamService.remainingCooldownSeconds('urgent_help');
    if (waitSec > 0 && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${app.t('wait_seconds')} ($waitSec s)')),
      );
      return;
    }

    if (!context.mounted) return;
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    String selectedType = 'ونبوو';
    String selectedArea = AkreConstants.akreAreas.first;
    String? base64Image;

    const types = ['ونبوو', 'دەرمان / ئۆکسجین', 'هاوکاریی بەپەلە'];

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
                Text(
                  app.t('add_urgent_help'),
                  style: TextStyle(
                    fontSize: 17.5,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary(ctx),
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: selectedType,
                  decoration: InputDecoration(
                    labelText: app.t('urgent_type_label'),
                    prefixIcon: const Icon(Icons.category_rounded),
                  ),
                  items: types
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (v) =>
                      setModalState(() => selectedType = v ?? types[0]),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                    labelText: app.t('urgent_title_label'),
                    prefixIcon: const Icon(Icons.title_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: app.t('urgent_desc_label'),
                    prefixIcon: const Icon(Icons.notes_rounded),
                  ),
                ),
                const SizedBox(height: 12),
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
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picker = ImagePicker();
                    final file = await picker.pickImage(
                      source: ImageSource.gallery,
                      imageQuality: 35,
                      maxWidth: 480,
                    );
                    if (file != null) {
                      final bytes = await file.readAsBytes();
                      setModalState(() => base64Image = base64Encode(bytes));
                    }
                  },
                  icon: const Icon(Icons.photo_library_rounded),
                  label: Text(
                    base64Image == null
                        ? app.t('choose_image')
                        : app.t('image_selected'),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () async {
                    if (titleCtrl.text.trim().isEmpty ||
                        phoneCtrl.text.trim().isEmpty) {
                      return;
                    }
                    await FirebaseFirestore.instance
                        .collection('urgent_help')
                        .add({
                      'type': selectedType,
                      'title': titleCtrl.text.trim(),
                      'description': descCtrl.text.trim(),
                      'area': selectedArea,
                      'phone': phoneCtrl.text.trim(),
                      'imageBase64': base64Image,
                      'status': 'active',
                      'createdAt': FieldValue.serverTimestamp(),
                    });
                    await AntiSpamService.markPosted('urgent_help');
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  icon: const Icon(Icons.send_rounded, size: 18),
                  label: Text(app.t('publish_btn')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _emergencyTile(
    BuildContext context,
    String title,
    String number,
    IconData icon,
    Color color,
  ) {
    final isDark = AppTheme.isDark(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: isDark ? 0.13 : 0.08),
            AppTheme.surface(context),
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.30 : 0.25),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => _callPhone(number),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: color, size: 25),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                          color: AppTheme.textPrimary(context),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          number,
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w900,
                            fontSize: 14.5,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(alpha: 0.35),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.call_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();

    return Material(
      color: AppTheme.bg(context),
      child: DefaultTabController(
        length: 4,
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppTheme.surface(context),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppTheme.border(context)),
              ),
              child: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                dividerColor: Colors.transparent,
                indicatorSize: TabBarIndicatorSize.tab,
                indicator: BoxDecoration(
                  color: AppTheme.primaryRed,
                  borderRadius: BorderRadius.circular(14),
                ),
                labelColor: Colors.white,
                unselectedLabelColor: AppTheme.textSecondary(context),
                labelStyle: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
                labelPadding: const EdgeInsets.symmetric(horizontal: 14),
                tabs: [
                  Tab(height: 38, text: app.t('pharmacies')),
                  Tab(height: 38, text: app.t('emergency_nums')),
                  Tab(height: 38, text: app.t('missing_help')),
                  Tab(height: 38, text: app.t('first_aid')),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  // ١. پەڕەی سەرەکیی خزمەتگوزارییەکان
                  ListView(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                    children: [
                      _orderMedicineBanner(context, app),
                      const SizedBox(height: 14),
                      _aiHubCard(context, app),
                      _sectionHeader(
                        context,
                        app.t('health_services_sec'),
                        Icons.local_hospital_rounded,
                        color: AppTheme.accentGreen,
                      ),
                      GridView.count(
                        padding: EdgeInsets.zero,
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 11,
                        mainAxisSpacing: 11,
                        childAspectRatio: 1.32,
                        children: [
                          _modernBentoCard(
                            context: context,
                            title: app.t('home_nurse'),
                            subtitle: app.t('home_nurse_sub'),
                            icon: Icons.medical_information_rounded,
                            color: AppTheme.accentGreen,
                            page: const HomeNurseScreen(),
                          ),
                          _modernBentoCard(
                            context: context,
                            title: app.t('doctors_labs'),
                            subtitle: app.t('doctors_labs_sub'),
                            icon: Icons.local_hospital_rounded,
                            color: AppTheme.accentBlue,
                            page: const DoctorsDirectoryScreen(),
                          ),
                          _modernBentoCard(
                            context: context,
                            title: app.t('oxygen_bank'),
                            subtitle: app.t('oxygen_bank_sub'),
                            icon: Icons.air_rounded,
                            color: Colors.indigoAccent,
                            page: const OxygenBankScreen(),
                          ),
                          _modernBentoCard(
                            context: context,
                            title: app.t('med_reminder'),
                            subtitle: app.t('med_reminder_sub'),
                            icon: Icons.alarm_rounded,
                            color: Colors.orangeAccent,
                            page: const MedicineReminderScreen(),
                          ),
                        ],
                      ),
                      _sectionHeader(
                        context,
                        app.t('emergency_comm_sec'),
                        Icons.volunteer_activism_rounded,
                        color: AppTheme.primaryRed,
                      ),
                      GridView.count(
                        padding: EdgeInsets.zero,
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 11,
                        mainAxisSpacing: 11,
                        childAspectRatio: 1.32,
                        children: [
                          _modernBentoCard(
                            context: context,
                            title: app.t('rare_blood'),
                            subtitle: 'O-, AB-, B-, A-',
                            icon: Icons.bloodtype_rounded,
                            color: AppTheme.primaryRed,
                            page: const RareBloodScreen(),
                          ),
                          _modernBentoCard(
                            context: context,
                            title: app.t('blood_heroes'),
                            subtitle: app.t('blood_heroes_sub'),
                            icon: Icons.emoji_events_rounded,
                            color: Colors.amber,
                            page: const BloodHeroesScreen(),
                          ),
                          _modernBentoCard(
                            context: context,
                            title: app.t('whistle_quake'),
                            subtitle: app.t('whistle_quake_sub'),
                            icon: Icons.campaign_rounded,
                            color: Colors.redAccent,
                            page: const EmergencyWhistleScreen(),
                          ),
                          _modernBentoCard(
                            context: context,
                            title: app.t('fake_call'),
                            subtitle: app.t('fake_call_sub'),
                            icon: Icons.phone_in_talk_rounded,
                            color: AppTheme.accentGreen,
                            page: const FakeCallScreen(),
                          ),
                          _modernBentoCard(
                            context: context,
                            title: app.t('lost_docs'),
                            subtitle: app.t('lost_docs_sub'),
                            icon: Icons.badge_rounded,
                            color: Colors.deepOrangeAccent,
                            page: const LostFoundScreen(),
                          ),
                          _modernBentoCard(
                            context: context,
                            title: app.t('charity'),
                            subtitle: app.t('charity_sub'),
                            icon: Icons.volunteer_activism_rounded,
                            color: Colors.pinkAccent,
                            page: const CharityCampaignsScreen(),
                          ),
                        ],
                      ),
                      _sectionHeader(
                        context,
                        app.t('on_duty_pharms_sec'),
                        Icons.local_pharmacy_rounded,
                        color: AppTheme.accentGreen,
                      ),
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('pharmacies')
                            .orderBy('createdAt', descending: true)
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                              child: Padding(
                                padding: EdgeInsets.all(20),
                                child: CircularProgressIndicator(),
                              ),
                            );
                          }
                          final docs = List<QueryDocumentSnapshot>.from(
                            snapshot.data?.docs ?? [],
                          );
                          docs.sort((a, b) {
                            final aDuty =
                                ((a.data() as Map)['isOnDuty'] == true) ? 0 : 1;
                            final bDuty =
                                ((b.data() as Map)['isOnDuty'] == true) ? 0 : 1;
                            return aDuty.compareTo(bDuty);
                          });

                          if (docs.isEmpty) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Text(
                                  app.t('no_pharms_yet'),
                                  style: TextStyle(
                                    color: AppTheme.textSecondary(context),
                                  ),
                                ),
                              ),
                            );
                          }
                          return Column(
                            children: docs.map((doc) {
                              final data = doc.data() as Map;
                              final isOnDuty = data['isOnDuty'] == true;
                              return Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: AppTheme.surface(context),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isOnDuty
                                        ? AppTheme.accentGreen
                                            .withValues(alpha: 0.4)
                                        : AppTheme.border(context),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 46,
                                      height: 46,
                                      decoration: BoxDecoration(
                                        color: (isOnDuty
                                                ? AppTheme.accentGreen
                                                : Colors.blueGrey)
                                            .withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Icon(
                                        Icons.local_pharmacy_rounded,
                                        color: isOnDuty
                                            ? AppTheme.accentGreen
                                            : Colors.blueGrey,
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
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.w800,
                                                    fontSize: 14.5,
                                                    color: AppTheme.textPrimary(
                                                      context,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 3,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: isOnDuty
                                                      ? AppTheme.accentGreen
                                                          .withValues(
                                                              alpha: 0.16)
                                                      : AppTheme.border(context)
                                                          .withValues(
                                                              alpha: 0.5),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  isOnDuty
                                                      ? app.t('on_duty_tag')
                                                      : app.t('normal_tag'),
                                                  style: TextStyle(
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.bold,
                                                    color: isOnDuty
                                                        ? AppTheme.accentGreen
                                                        : AppTheme
                                                            .textSecondary(
                                                            context,
                                                          ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${data['area'] ?? ''} • ${data['address'] ?? ''}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: AppTheme.textSecondary(
                                                context,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    IconButton.filled(
                                      style: IconButton.styleFrom(
                                        backgroundColor: AppTheme.accentGreen,
                                        foregroundColor: Colors.white,
                                      ),
                                      icon: const Icon(
                                        Icons.call_rounded,
                                        size: 20,
                                      ),
                                      onPressed: () =>
                                          _callPhone('${data['phone'] ?? ''}'),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          );
                        },
                      ),
                    ],
                  ),

                  // ٢. ژمارە بەپەلەکان
                  ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    children: [
                      _emergencyTile(
                        context,
                        app.t('emg_ambulance'),
                        '122',
                        Icons.medical_services_rounded,
                        AppTheme.primaryRed,
                      ),
                      _emergencyTile(
                        context,
                        app.t('emg_police'),
                        '104',
                        Icons.local_police_rounded,
                        AppTheme.accentBlue,
                      ),
                      _emergencyTile(
                        context,
                        app.t('emg_fire'),
                        '115',
                        Icons.local_fire_department_rounded,
                        Colors.orange.shade700,
                      ),
                      _emergencyTile(
                        context,
                        app.t('emg_traffic'),
                        '188',
                        Icons.traffic_rounded,
                        Colors.indigoAccent,
                      ),
                      _emergencyTile(
                        context,
                        app.t('emg_golan'),
                        '122',
                        Icons.local_hospital_rounded,
                        AppTheme.accentGreen,
                      ),
                    ],
                  ),

                  // ٣. ونبووان و هاوکاری
                  Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.secondaryBlue,
                            ),
                            onPressed: () =>
                                _openAddUrgentHelpSheet(context, app),
                            icon: const Icon(Icons.add_alert_rounded, size: 19),
                            label: Text(app.t('add_urgent_help')),
                          ),
                        ),
                      ),
                      Expanded(
                        child: StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('urgent_help')
                              .where('status', isEqualTo: 'active')
                              .orderBy('createdAt', descending: true)
                              .snapshots(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }
                            final docs = snapshot.data?.docs ?? [];
                            if (docs.isEmpty) {
                              return Center(
                                child: Text(
                                  app.t('no_urgent_help'),
                                  style: TextStyle(
                                    color: AppTheme.textSecondary(context),
                                  ),
                                ),
                              );
                            }
                            return ListView.builder(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                10,
                                16,
                                24,
                              ),
                              itemCount: docs.length,
                              itemBuilder: (context, index) {
                                final doc = docs[index];
                                final data = doc.data() as Map;
                                final type = '${data['type'] ?? ''}';
                                final isMissing = type == 'ونبوو';
                                final badgeColor = isMissing
                                    ? AppTheme.primaryRed
                                    : AppTheme.secondaryBlue;
                                final imgB64 = data['imageBase64'] as String?;

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: AppTheme.surface(context),
                                    borderRadius: BorderRadius.circular(22),
                                    border: Border.all(
                                      color: AppTheme.border(context),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (imgB64 != null &&
                                          imgB64.isNotEmpty) ...[
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          child: Image.memory(
                                            base64Decode(imgB64),
                                            height: 175,
                                            width: double.infinity,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                      ],
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: badgeColor.withValues(
                                                alpha: 0.14,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              type,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w800,
                                                color: badgeColor,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Icon(
                                            Icons.location_on_rounded,
                                            size: 13,
                                            color:
                                                AppTheme.textSecondary(context),
                                          ),
                                          const SizedBox(width: 3),
                                          Expanded(
                                            child: Text(
                                              '${data['area'] ?? ''}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: AppTheme.textSecondary(
                                                  context,
                                                ),
                                              ),
                                            ),
                                          ),
                                          IconButton(
                                            tooltip: app.t('report_post'),
                                            icon: Icon(
                                              Icons.flag_outlined,
                                              size: 18,
                                              color: AppTheme.textSecondary(
                                                context,
                                              ),
                                            ),
                                            onPressed: () => AntiSpamService
                                                .openReportDialog(
                                              context,
                                              collection: 'urgent_help',
                                              docId: doc.id,
                                              itemTitle:
                                                  '${data['title'] ?? ''}',
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '${data['title'] ?? ''}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15.5,
                                          color: AppTheme.textPrimary(context),
                                        ),
                                      ),
                                      if ('${data['description'] ?? ''}'
                                          .isNotEmpty) ...[
                                        const SizedBox(height: 5),
                                        Text(
                                          '${data['description']}',
                                          style: TextStyle(
                                            color:
                                                AppTheme.textSecondary(context),
                                            height: 1.4,
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: ElevatedButton.icon(
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor:
                                                    AppTheme.accentGreen,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  vertical: 10,
                                                ),
                                              ),
                                              onPressed: () => _callPhone(
                                                '${data['phone'] ?? ''}',
                                              ),
                                              icon: const Icon(
                                                Icons.call_rounded,
                                                size: 18,
                                              ),
                                              label: Text(
                                                '${data['phone'] ?? ''}',
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          OutlinedButton.icon(
                                            style: OutlinedButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 14,
                                                vertical: 10,
                                              ),
                                            ),
                                            onPressed: () {
                                              SharePlus.instance.share(
                                                ShareParams(
                                                  text:
                                                      '📢 ${data['type'] ?? ''} (${app.t('app_title')})\n'
                                                      '${data['title'] ?? ''}\n'
                                                      '${data['description'] ?? ''}\n'
                                                      '${data['area'] ?? ''} | ${data['phone'] ?? ''}',
                                                ),
                                              );
                                            },
                                            icon: const Icon(
                                              Icons.share_rounded,
                                              size: 18,
                                            ),
                                            label: Text(app.t('share_btn')),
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

                  // ٤. فریاگوزاریی سەرەتایی
                  ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    children: [
                      _FirstAidCard(
                        title: app.t('fa_bleeding'),
                        icon: Icons.bloodtype_rounded,
                        accentColor: AppTheme.primaryRed,
                        steps: [
                          app.t('fa_bleeding_1'),
                          app.t('fa_bleeding_2'),
                        ],
                      ),
                      _FirstAidCard(
                        title: app.t('fa_burn'),
                        icon: Icons.local_fire_department_rounded,
                        accentColor: Colors.deepOrangeAccent,
                        steps: [
                          app.t('fa_burn_1'),
                          app.t('fa_burn_2'),
                        ],
                      ),
                      _FirstAidCard(
                        title: app.t('fa_faint'),
                        icon: Icons.monitor_heart_rounded,
                        accentColor: Colors.pinkAccent,
                        steps: [
                          app.t('fa_faint_1'),
                          app.t('fa_faint_2'),
                        ],
                      ),
                      _FirstAidCard(
                        title: app.t('fa_choke'),
                        icon: Icons.air_rounded,
                        accentColor: AppTheme.accentBlue,
                        steps: [app.t('fa_choke_1')],
                      ),
                      _FirstAidCard(
                        title: app.t('fa_bite'),
                        icon: Icons.warning_amber_rounded,
                        accentColor: Colors.amber,
                        steps: [app.t('fa_bite_1')],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FirstAidCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color accentColor;
  final List<String> steps;

  const _FirstAidCard({
    required this.title,
    required this.icon,
    required this.accentColor,
    required this.steps,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: accentColor.withValues(alpha: isDark ? 0.28 : 0.25),
        ),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          iconColor: accentColor,
          collapsedIconColor: AppTheme.textSecondary(context),
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: accentColor, size: 22),
          ),
          title: Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14.5,
              color: AppTheme.textPrimary(context),
            ),
          ),
          subtitle: Text(
            '${steps.length} هەنگاوی سەرەکی',
            style: TextStyle(
              fontSize: 11.5,
              color: AppTheme.textSecondary(context),
            ),
          ),
          children: List.generate(steps.length, (i) {
            return Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: isDark ? 0.08 : 0.06),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: accentColor,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      steps[i],
                      style: TextStyle(
                        color: AppTheme.textPrimary(context),
                        fontSize: 13.5,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}
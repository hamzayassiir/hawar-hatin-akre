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

  Widget _sectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppTheme.primaryRed),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15.5,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _aiHubCard(BuildContext context, AppController app) {
    Widget aiChip({
      required String title,
      required IconData icon,
      required Color glow,
      required Widget page,
    }) {
      return Material(
        color: AppTheme.bgDark.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => page),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.cardBorder),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: glow.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: glow, size: 18),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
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
        gradient: const LinearGradient(
          colors: [Color(0xFF141F31), Color(0xFF1A1B3A)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF38BDF8).withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: Color(0xFF38BDF8),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.t('ai_hub_title'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      app.t('ai_hub_sub'),
                      style: const TextStyle(
                        color: Colors.white60,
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
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 2.35,
            children: [
              aiChip(
                title: app.t('ai_first_aid'),
                icon: Icons.smart_toy_rounded,
                glow: const Color(0xFFC084FC),
                page: const AiFirstAidScreen(),
              ),
              aiChip(
                title: app.t('ai_symptom'),
                icon: Icons.sick_rounded,
                glow: const Color(0xFFFB7185),
                page: const AiSymptomCheckerScreen(),
              ),
              aiChip(
                title: app.t('ai_med_scan'),
                icon: Icons.document_scanner_rounded,
                glow: const Color(0xFF38BDF8),
                page: const AiMedicineScannerScreen(),
              ),
              aiChip(
                title: app.t('ai_lab_read'),
                icon: Icons.biotech_rounded,
                glow: const Color(0xFF34D399),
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
    return Material(
      color: AppTheme.surfaceDark,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => page),
        ),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: Colors.white60),
                  ),
                ],
              ),
            ],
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
      backgroundColor: AppTheme.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: StatefulBuilder(
          builder: (ctx, setModalState) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  app.t('add_urgent_help'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedType,
                  decoration: InputDecoration(
                    labelText: app.t('urgent_type_label'),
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
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: app.t('urgent_desc_label'),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedArea,
                  decoration: InputDecoration(
                    labelText: app.t('akre_area_label'),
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
                const SizedBox(height: 14),
                ElevatedButton(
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
                  child: Text(app.t('publish_btn')),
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
      color: AppTheme.bgDark,
      child: DefaultTabController(
        length: 4,
        child: Column(
          children: [
            TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              dividerColor: Colors.transparent,
              labelColor: AppTheme.primaryRed,
              unselectedLabelColor: Colors.white60,
              indicatorColor: AppTheme.primaryRed,
              labelStyle: const TextStyle(fontWeight: FontWeight.bold),
              tabs: [
                Tab(text: app.t('pharmacies')),
                Tab(text: app.t('emergency_nums')),
                Tab(text: app.t('missing_help')),
                Tab(text: app.t('first_aid')),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  // ١. پەڕەی سەرەکیی خزمەتگوزارییەکان
                  ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    children: [
                      Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(22),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(22),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const MedicineRequestScreen(),
                            ),
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF059669), Color(0xFF0D9488)],
                              ),
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Row(
                              children: [
                                const CircleAvatar(
                                  radius: 24,
                                  backgroundColor: Colors.white24,
                                  child: Icon(
                                    Icons.medication_rounded,
                                    color: Colors.white,
                                    size: 26,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        app.t('order_med_title'),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        app.t('order_med_sub'),
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _aiHubCard(context, app),
                      _sectionHeader(
                        app.t('health_services_sec'),
                        Icons.local_hospital_rounded,
                      ),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.38,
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
                        app.t('emergency_comm_sec'),
                        Icons.volunteer_activism_rounded,
                      ),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.38,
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
                        app.t('on_duty_pharms_sec'),
                        Icons.local_pharmacy_rounded,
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
                                child: Text(app.t('no_pharms_yet')),
                              ),
                            );
                          }
                          return Column(
                            children: docs.map((doc) {
                              final data = doc.data() as Map;
                              final isOnDuty = data['isOnDuty'] == true;
                              return Card(
                                margin: const EdgeInsets.only(bottom: 10),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.all(14),
                                  leading: CircleAvatar(
                                    backgroundColor: isOnDuty
                                        ? AppTheme.accentGreen
                                        : Colors.blueGrey,
                                    child: const Icon(
                                      Icons.local_pharmacy_rounded,
                                      color: Colors.white,
                                    ),
                                  ),
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${data['name'] ?? ''}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isOnDuty
                                              ? AppTheme.accentGreen
                                                  .withValues(alpha: 0.16)
                                              : Colors.grey
                                                  .withValues(alpha: 0.16),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          isOnDuty
                                              ? app.t('on_duty_tag')
                                              : app.t('normal_tag'),
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: isOnDuty
                                                ? AppTheme.accentGreen
                                                : Colors.white60,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  subtitle: Text(
                                    '${data['area'] ?? ''} • ${data['address'] ?? ''}',
                                  ),
                                  trailing: IconButton.filled(
                                    style: IconButton.styleFrom(
                                      backgroundColor: AppTheme.accentGreen,
                                      foregroundColor: Colors.white,
                                    ),
                                    icon: const Icon(Icons.call_rounded),
                                    onPressed: () =>
                                        _callPhone('${data['phone'] ?? ''}'),
                                  ),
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
                    padding: const EdgeInsets.all(16),
                    children: [
                      _emergencyTile(
                        app.t('emg_ambulance'),
                        '122',
                        Icons.medical_services_rounded,
                        AppTheme.primaryRed,
                      ),
                      _emergencyTile(
                        app.t('emg_police'),
                        '104',
                        Icons.local_police_rounded,
                        AppTheme.accentBlue,
                      ),
                      _emergencyTile(
                        app.t('emg_fire'),
                        '115',
                        Icons.local_fire_department_rounded,
                        Colors.orange.shade700,
                      ),
                      _emergencyTile(
                        app.t('emg_traffic'),
                        '188',
                        Icons.traffic_rounded,
                        Colors.indigoAccent,
                      ),
                      _emergencyTile(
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
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.accentBlue,
                            ),
                            onPressed: () =>
                                _openAddUrgentHelpSheet(context, app),
                            icon: const Icon(Icons.add_alert_rounded),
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
                                child: Text(app.t('no_urgent_help')),
                              );
                            }
                            return ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: docs.length,
                              itemBuilder: (context, index) {
                                final doc = docs[index];
                                final data = doc.data() as Map;
                                final type = '${data['type'] ?? ''}';
                                final isMissing = type == 'ونبوو';
                                final imgB64 = data['imageBase64'] as String?;

                                return Card(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (imgB64 != null &&
                                            imgB64.isNotEmpty) ...[
                                          ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            child: Image.memory(
                                              base64Decode(imgB64),
                                              height: 170,
                                              width: double.infinity,
                                              fit: BoxFit.cover,
                                            ),
                                          ),
                                          const SizedBox(height: 10),
                                        ],
                                        Row(
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                color: isMissing
                                                    ? AppTheme.primaryRed
                                                        .withValues(alpha: 0.14)
                                                    : AppTheme.accentBlue
                                                        .withValues(alpha: 0.14),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                type,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                  color: isMissing
                                                      ? AppTheme.primaryRed
                                                      : AppTheme.accentBlue,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                '${data['area'] ?? ''}',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.white60,
                                                ),
                                              ),
                                            ),
                                            IconButton(
                                              tooltip: app.t('report_post'),
                                              icon: const Icon(
                                                Icons.flag_outlined,
                                                size: 18,
                                                color: Colors.white60,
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
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                          ),
                                        ),
                                        if ('${data['description'] ?? ''}'
                                            .isNotEmpty) ...[
                                          const SizedBox(height: 4),
                                          Text('${data['description']}'),
                                        ],
                                        const SizedBox(height: 10),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.end,
                                          children: [
                                            OutlinedButton.icon(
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
                                            const SizedBox(width: 8),
                                            ElevatedButton.icon(
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor:
                                                    AppTheme.accentGreen,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 14,
                                                  vertical: 8,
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
                                          ],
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

                  // ٤. فریاگوزاریی سەرەتایی
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _FirstAidCard(
                        title: app.t('fa_bleeding'),
                        icon: Icons.bloodtype_rounded,
                        steps: [
                          app.t('fa_bleeding_1'),
                          app.t('fa_bleeding_2'),
                        ],
                      ),
                      _FirstAidCard(
                        title: app.t('fa_burn'),
                        icon: Icons.local_fire_department_rounded,
                        steps: [
                          app.t('fa_burn_1'),
                          app.t('fa_burn_2'),
                        ],
                      ),
                      _FirstAidCard(
                        title: app.t('fa_faint'),
                        icon: Icons.monitor_heart_rounded,
                        steps: [
                          app.t('fa_faint_1'),
                          app.t('fa_faint_2'),
                        ],
                      ),
                      _FirstAidCard(
                        title: app.t('fa_choke'),
                        icon: Icons.air_rounded,
                        steps: [app.t('fa_choke_1')],
                      ),
                      _FirstAidCard(
                        title: app.t('fa_bite'),
                        icon: Icons.warning_amber_rounded,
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

  Widget _emergencyTile(
    String title,
    String number,
    IconData icon,
    Color color,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: color,
          child: Icon(icon, color: Colors.white),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(
          number,
          textDirection: TextDirection.ltr,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        trailing: IconButton.filled(
          style: IconButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.white,
          ),
          icon: const Icon(Icons.call_rounded),
          onPressed: () => _callPhone(number),
        ),
      ),
    );
  }
}

class _FirstAidCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<String> steps;

  const _FirstAidCard({
    required this.title,
    required this.icon,
    required this.steps,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: Icon(icon, color: AppTheme.primaryRed),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: steps
            .map(
              (s) => Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '• ',
                      style: TextStyle(
                        color: AppTheme.primaryRed,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Expanded(child: Text(s)),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}
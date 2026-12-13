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
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
          ),
        ],
      ),
    );
  }

  Widget _aiHubCard(BuildContext context) {
    Widget aiChip({
      required String title,
      required IconData icon,
      required Color glow,
      required Widget page,
    }) {
      return InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => page),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: glow.withValues(alpha: 0.22),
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
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E1B4B)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E1B4B).withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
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
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ناوەندی زیرەکیی دەستکرد (AI)',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      'شیکردنەوەی خێرای دەرمان، تەحلیل و فریاگوزاری',
                      style: TextStyle(color: Colors.white60, fontSize: 11.5),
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
                title: 'یاریدەدەری فریاگوزاری',
                icon: Icons.smart_toy_rounded,
                glow: const Color(0xFFC084FC),
                page: const AiFirstAidScreen(),
              ),
              aiChip(
                title: 'پشکنەری نیشانەکان',
                icon: Icons.sick_rounded,
                glow: const Color(0xFFFB7185),
                page: const AiSymptomCheckerScreen(),
              ),
              aiChip(
                title: 'خوێندنەوەی دەرمان',
                icon: Icons.document_scanner_rounded,
                glow: const Color(0xFF38BDF8),
                page: const AiMedicineScannerScreen(),
              ),
              aiChip(
                title: 'خوێندنەوەی تەحلیل',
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => page),
      ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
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
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openAddUrgentHelpSheet(BuildContext context) async {
    final waitSec = await AntiSpamService.remainingCooldownSeconds('urgent_help');
    if (waitSec > 0 && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تکایە $waitSec چرکەی تر چاوەڕێ بکە پێش پۆستێکی نوێ.'),
        ),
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
                const Text(
                  'تۆمارکردنی ونبوو یان پێویستیی بەپەلە',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedType,
                  decoration: const InputDecoration(labelText: 'جۆری حاڵەت'),
                  items: types
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (v) =>
                      setModalState(() => selectedType = v ?? types[0]),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'سەردێڕ (بۆ نموونە: کەسێکی بەتەمەن ونبووە)',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'وردەکاری و زانیاری زیاتر',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedArea,
                  decoration: const InputDecoration(labelText: 'ناوچە لە ئاکرێ'),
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
                  decoration: const InputDecoration(
                    labelText: 'ژمارەی مۆبایل بۆ پەیوەندی',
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
                        ? 'هەڵبژاردنی وێنە (ئارەزوومەندانە)'
                        : 'وێنەکە هەڵبژێردرا ✓',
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
                  child: const Text('بڵاوکردنەوە'),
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

    return DefaultTabController(
      length: 5,
      child: Column(
        children: [
          TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            dividerColor: Colors.transparent,
            labelColor: AppTheme.primaryRed,
            indicatorColor: AppTheme.primaryRed,
            labelStyle: const TextStyle(fontWeight: FontWeight.bold),
            tabs: [
              Tab(text: app.t('pharmacies')),
              Tab(text: app.t('emergency_nums')),
              Tab(text: app.t('missing_help')),
              Tab(text: app.t('roadside')),
              Tab(text: app.t('first_aid')),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                // ١. پەڕەی سەرەکیی خزمەتگوزارییەکان بە دیزاینی مۆدێرن
                ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: [
                    // کارتی داواکردنی دەرمان
                    InkWell(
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
                          gradient: LinearGradient(
                            colors: [
                              Colors.green.shade700,
                              Colors.teal.shade600,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: const Row(
                          children: [
                            CircleAvatar(
                              radius: 24,
                              backgroundColor: Colors.white24,
                              child: Icon(
                                Icons.medication_rounded,
                                color: Colors.white,
                                size: 26,
                              ),
                            ),
                            SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'داواکردنی دەرمان لە سەیدەلییەکان',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'ناوی دەرمان یان ڕەچەتە بنێرە و نرخ و لۆکەیشن وەربگرە',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // ناوەندی زیرەکیی دەستکرد (AI Hub)
                    _aiHubCard(context),

                    // بەشی تەندروستی
                    _sectionHeader(
                      'خزمەتگوزاریی تەندروستی',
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
                          title: 'پەرستاری ماڵەوە',
                          subtitle: 'دەرزی و چارەسەر لە ماڵ',
                          icon: Icons.medical_information_rounded,
                          color: Colors.teal.shade600,
                          page: const HomeNurseScreen(),
                        ),
                        _modernBentoCard(
                          context: context,
                          title: 'پزیشک و تاقیگە',
                          subtitle: 'ڕێبەری پزیشکانی ئاکرێ',
                          icon: Icons.local_hospital_rounded,
                          color: AppTheme.accentBlue,
                          page: const DoctorsDirectoryScreen(),
                        ),
                        _modernBentoCard(
                          context: context,
                          title: 'بانکی ئۆکسجین',
                          subtitle: 'ئامێر و بوتڵی بەردەست',
                          icon: Icons.air_rounded,
                          color: Colors.indigo.shade500,
                          page: const OxygenBankScreen(),
                        ),
                        _modernBentoCard(
                          context: context,
                          title: 'بیرخەرەوەی دەرمان',
                          subtitle: 'زەنگی کاتی خواردن',
                          icon: Icons.alarm_rounded,
                          color: Colors.orange.shade700,
                          page: const MedicineReminderScreen(),
                        ),
                      ],
                    ),

                    // بەشی فریاکەوتن و کۆمەڵگە
                    _sectionHeader(
                      'فریاکەوتن و کۆمەڵگە',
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
                          title: 'گرووپە دەگمەنەکان',
                          subtitle: 'O-, AB-, B-, A-',
                          icon: Icons.bloodtype_rounded,
                          color: AppTheme.primaryRed,
                          page: const RareBloodScreen(),
                        ),
                        _modernBentoCard(
                          context: context,
                          title: 'پاڵەوانانی خوێن',
                          subtitle: 'لیستی ڕێزلێنانی ئاکرێ',
                          icon: Icons.emoji_events_rounded,
                          color: Colors.amber.shade700,
                          page: const BloodHeroesScreen(),
                        ),
                        _modernBentoCard(
                          context: context,
                          title: 'فیکە و بوومەلەرزە',
                          subtitle: 'بێ ئینتەرنێت کاردەکات',
                          icon: Icons.campaign_rounded,
                          color: Colors.red.shade700,
                          page: const EmergencyWhistleScreen(),
                        ),
                        _modernBentoCard(
                          context: context,
                          title: 'پەیوەندیی خەیاڵی',
                          subtitle: 'بۆ سەلامەتیی شەوانە',
                          icon: Icons.phone_in_talk_rounded,
                          color: Colors.green.shade700,
                          page: const FakeCallScreen(),
                        ),
                        _modernBentoCard(
                          context: context,
                          title: 'بەڵگەنامەی ونبوو',
                          subtitle: 'کارتی نیشتمانی و مۆڵەت',
                          icon: Icons.badge_rounded,
                          color: Colors.deepOrange.shade600,
                          page: const LostFoundScreen(),
                        ),
                        _modernBentoCard(
                          context: context,
                          title: 'کەمپینی خێرخوازی',
                          subtitle: 'هاوکاریی نەخۆش و هەژاران',
                          icon: Icons.volunteer_activism_rounded,
                          color: Colors.pink.shade600,
                          page: const CharityCampaignsScreen(),
                        ),
                      ],
                    ),

                    _sectionHeader(
                      'دەرمانخانە ئێشکگر و تۆمارکراوەکان',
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
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(20),
                              child: Text('هێشتا هیچ دەرمانخانەیەک زیاد نەکراوە.'),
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
                                      ? Colors.green.shade700
                                      : Colors.grey.shade400,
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
                                            ? Colors.green.withValues(alpha: 0.15)
                                            : Colors.grey.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        isOnDuty ? 'ئێشکگرە' : 'ئاسایی',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: isOnDuty
                                              ? Colors.green.shade700
                                              : Colors.grey,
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
                                    backgroundColor: Colors.green.shade700,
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
                      'فریاکەوتنی خێرا (ئەمبوڵانس)',
                      '122',
                      Icons.medical_services_rounded,
                      AppTheme.primaryRed,
                    ),
                    _emergencyTile(
                      'پۆلیسی فریاکەوتن',
                      '104',
                      Icons.local_police_rounded,
                      AppTheme.accentBlue,
                    ),
                    _emergencyTile(
                      'بەرگریی شارستانی و ئاگرکوژێنەوە',
                      '115',
                      Icons.local_fire_department_rounded,
                      Colors.orange.shade800,
                    ),
                    _emergencyTile(
                      'پۆلیسی هاتووچۆ',
                      '188',
                      Icons.traffic_rounded,
                      Colors.indigo,
                    ),
                    _emergencyTile(
                      'نەخۆشخانەی فریاکەوتنی گوڵان - ئاکرێ',
                      '122',
                      Icons.local_hospital_rounded,
                      Colors.teal.shade700,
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
                          onPressed: () => _openAddUrgentHelpSheet(context),
                          icon: const Icon(Icons.add_alert_rounded),
                          label: const Text('تۆمارکردنی ونبوو یان پێویستیی بەپەلە'),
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
                            return const Center(
                              child: Text(
                                'هیچ حاڵەتێکی ونبوون یان هاوکاری چالاک نییە.',
                              ),
                            );
                          }
                          return ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: docs.length,
                            itemBuilder: (context, index) {
                              final doc = docs[index];
                              final data = doc.data() as Map;
                              final type = '${data['type'] ?? 'هاوکاری'}';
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
                                            padding: const EdgeInsets.symmetric(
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
                                                color: Colors.grey,
                                              ),
                                            ),
                                          ),
                                          IconButton(
                                            tooltip: 'ڕاپۆرتکردن',
                                            icon: const Icon(
                                              Icons.flag_outlined,
                                              size: 18,
                                              color: Colors.grey,
                                            ),
                                            onPressed: () =>
                                                AntiSpamService.openReportDialog(
                                              context,
                                              collection: 'urgent_help',
                                              docId: doc.id,
                                              itemTitle: '${data['title'] ?? ''}',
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
                                                      '📢 ${data['type'] ?? 'هاوکاریی بەپەلە'} (هاوار هاتن - ئاکرێ)\n'
                                                      '${data['title'] ?? ''}\n'
                                                      '${data['description'] ?? ''}\n'
                                                      'ناوچە: ${data['area'] ?? ''} | پەیوەندی: ${data['phone'] ?? ''}',
                                                ),
                                              );
                                            },
                                            icon: const Icon(
                                              Icons.share_rounded,
                                              size: 18,
                                            ),
                                            label: const Text('شێرکردن'),
                                          ),
                                          const SizedBox(width: 8),
                                          ElevatedButton.icon(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  Colors.green.shade700,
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
                                            label:
                                                Text('${data['phone'] ?? ''}'),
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

                // ٤. کرێن و ڕێگاوبان
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('roadside_services')
                      .orderBy('createdAt', descending: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final docs = snapshot.data?.docs ?? [];
                    if (docs.isEmpty) {
                      return const Center(
                        child: Text('هێشتا هیچ کرێنێک زیاد نەکراوە.'),
                      );
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final data = docs[index].data() as Map;
                        final isAvailable = data['isAvailable'] == true;
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(14),
                            leading: CircleAvatar(
                              backgroundColor: isAvailable
                                  ? Colors.orange.shade800
                                  : Colors.grey.shade400,
                              child: const Icon(
                                Icons.car_repair_rounded,
                                color: Colors.white,
                              ),
                            ),
                            title: Text(
                              '${data['name'] ?? ''}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              '${data['serviceType'] ?? ''} • ${data['area'] ?? ''}',
                            ),
                            trailing: IconButton.filled(
                              style: IconButton.styleFrom(
                                backgroundColor: isAvailable
                                    ? AppTheme.primaryRed
                                    : Colors.grey,
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.call_rounded),
                              onPressed: () =>
                                  _callPhone('${data['phone'] ?? ''}'),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),

                // ٥. فریاگوزاریی سەرەتایی
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: const [
                    _FirstAidCard(
                      title: 'خوێنبەربوونی زۆر',
                      icon: Icons.bloodtype_rounded,
                      steps: [
                        'بە پەڕۆیەکی پاک پەستانی ڕاستەوخۆ بخەرە سەر برینەکە بۆ ١٠-١٥ خولەک.',
                        'ئەگەر لە دەست یان قاچ بوو لە ئاستی دڵ بەرزی بکەرەوە و پەیوەندی بە ١٢٢ بکە.',
                      ],
                    ),
                    _FirstAidCard(
                      title: 'سووتان',
                      icon: Icons.local_fire_department_rounded,
                      steps: [
                        'بۆ ١٥-٢٠ خولەک بیخەرە ژێر ئاوی ساردی ئاسایی (بەفر و هەویری ددان بەکارمەهێنە).',
                        'بە گازێکی پاک دایپۆشە و بڵقەکان مەتەقێنە.',
                      ],
                    ),
                    _FirstAidCard(
                      title: 'بێهۆشبوون و بورانەوە',
                      icon: Icons.monitor_heart_rounded,
                      steps: [
                        'کەسەکە لەسەر پشت ڕاکشێنە و قاچەکانی کەمێک بەرز بکەرەوە.',
                        'هیچ ئاو و خواردنێک مەکەرە دەمی تا بە تەواوی هۆشی دێتەوە.',
                      ],
                    ),
                    _FirstAidCard(
                      title: 'خنکان بە خواردن',
                      icon: Icons.air_rounded,
                      steps: [
                        '٥ لێدانی توند لە نێوان هەردوو شانی پشتی بدە، پاشان لە پشتەوە ٥ جار پەستان لەسەر ناوکی بکە.',
                      ],
                    ),
                    _FirstAidCard(
                      title: 'پێوەدانی دووپشک یان مار',
                      icon: Icons.warning_amber_rounded,
                      steps: [
                        'مەهێڵە کەسەکە بجووڵێت، شوێنەکە مەبڕە و مەیمژە؛ خێرا بیگەیەنە نەخۆشخانەی گوڵان.',
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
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
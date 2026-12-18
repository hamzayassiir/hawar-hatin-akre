import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../admin/admin_screen.dart';
import '../services/nurse_portal_screen.dart';
import '../services/pharmacy_portal_screen.dart';
import 'about_screen.dart';
import 'medical_id_vip_card.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _allergiesCtrl = TextEditingController();
  final _icePhoneCtrl = TextEditingController();
  String _bloodType = 'O+';
  bool _shakeSos = false;

  static const _bloodTypes = ['O+', 'O-', 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-'];

  static const _languageOptions = [
    (AppLanguage.sorani, 'کوردی (سۆرانی)'),
    (AppLanguage.badini, 'کوردی (بادینی)'),
    (AppLanguage.arabic, 'العربية'),
    (AppLanguage.english, 'English'),
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _allergiesCtrl.dispose();
    _icePhoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _nameCtrl.text = prefs.getString('med_name') ?? '';
      _bloodType = prefs.getString('med_blood') ?? 'O+';
      _allergiesCtrl.text = prefs.getString('med_allergies') ?? '';
      _icePhoneCtrl.text = prefs.getString('med_ice_phone') ?? '';
      _shakeSos = prefs.getBool('shake_sos_enabled') ?? false;
    });
  }

  Future<void> _saveMedicalId(AppController app) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('med_name', _nameCtrl.text.trim());
    await prefs.setString('med_blood', _bloodType);
    await prefs.setString('med_allergies', _allergiesCtrl.text.trim());
    await prefs.setString('med_ice_phone', _icePhoneCtrl.text.trim());
    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(app.t('med_card_saved'))),
      );
    }
  }

  String _languageLabel(AppLanguage lang) {
    return switch (lang) {
      AppLanguage.sorani => 'کوردی (سۆرانی)',
      AppLanguage.badini => 'کوردی (بادینی)',
      AppLanguage.arabic => 'العربية',
      AppLanguage.english => 'English',
    };
  }

  void _openLanguageSheet(AppController app) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            Text(
              app.t('language'),
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ..._languageOptions.map((item) {
              final selected = app.language == item.$1;
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: selected ? AppTheme.primaryRed : AppTheme.cardBorder,
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: ListTile(
                  leading: Icon(
                    Icons.language_rounded,
                    color: selected ? AppTheme.primaryRed : Colors.white60,
                  ),
                  title: Text(
                    item.$2,
                    style: TextStyle(
                      fontWeight:
                          selected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  trailing: selected
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: AppTheme.primaryRed,
                        )
                      : null,
                  onTap: () async {
                    await app.setLanguage(item.$1);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  void _openEditMedicalSheet(AppController app) {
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
                  app.t('edit_med_card_title'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _nameCtrl,
                  decoration: InputDecoration(
                    labelText: app.t('full_name_label'),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue:
                      _bloodTypes.contains(_bloodType) ? _bloodType : 'O+',
                  decoration: InputDecoration(
                    labelText: app.t('blood_group_label'),
                  ),
                  items: _bloodTypes
                      .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                      .toList(),
                  onChanged: (v) =>
                      setModalState(() => _bloodType = v ?? 'O+'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _allergiesCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: app.t('allergies_label'),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _icePhoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: app.t('ice_contact_label'),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () async {
                    await _saveMedicalId(app);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  icon: const Icon(Icons.save_rounded),
                  label: Text(app.t('save_btn')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openSuggestionDialog(AppController app) {
    final noteCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        title: Text(app.t('suggestion_dialog_title')),
        content: TextField(
          controller: noteCtrl,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: app.t('suggestion_hint'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(app.t('cancel_btn')),
          ),
          ElevatedButton(
            onPressed: () async {
              if (noteCtrl.text.trim().isEmpty) return;
              await FirebaseFirestore.instance.collection('suggestions').add({
                'note': noteCtrl.text.trim(),
                'createdAt': FieldValue.serverTimestamp(),
              });
              if (ctx.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(app.t('suggestion_sent'))),
                );
              }
            },
            child: Text(app.t('send_btn')),
          ),
        ],
      ),
    );
  }

  Widget _portalTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 12, color: Colors.white60),
        ),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 15),
        onTap: onTap,
      ),
    );
  }

  Widget _buildDeveloperCard(AppController app) {
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF141F31), Color(0xFF1A2840)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppTheme.accentBlue.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: AppTheme.accentBlue.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.code_rounded,
              color: AppTheme.accentBlue,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  app.t('developed_by'),
                  style: const TextStyle(fontSize: 12, color: Colors.white60),
                ),
                const SizedBox(height: 2),
                Text(
                  app.t('developer_name'),
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.verified_rounded,
            color: AppTheme.accentBlue,
            size: 22,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        MedicalIdVipCard(
          name: _nameCtrl.text,
          bloodType: _bloodType,
          allergies: _allergiesCtrl.text,
          icePhone: _icePhoneCtrl.text,
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          onPressed: () => _openEditMedicalSheet(app),
          icon: const Icon(Icons.edit_rounded, size: 18),
          label: Text(app.t('edit_med_card_btn')),
        ),
        const SizedBox(height: 20),
        Text(
          app.t('settings_sec'),
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(
                  Icons.language_rounded,
                  color: AppTheme.primaryRed,
                ),
                title: Text(
                  app.t('language'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                subtitle: Text(
                  _languageLabel(app.language),
                  style: const TextStyle(fontSize: 12, color: Colors.white60),
                ),
                trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 15),
                onTap: () => _openLanguageSheet(app),
              ),
              const Divider(height: 1),
              SwitchListTile(
                secondary: const Icon(
                  Icons.vibration_rounded,
                  color: AppTheme.primaryRed,
                ),
                title: Text(
                  app.t('shake_sos_title'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                subtitle: Text(
                  app.t('shake_sos_sub'),
                  style: const TextStyle(fontSize: 11.5, color: Colors.white60),
                ),
                value: _shakeSos,
                onChanged: (v) async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool('shake_sos_enabled', v);
                  setState(() => _shakeSos = v);
                },
              ),
              const Divider(height: 1),
              SwitchListTile(
                secondary: const Icon(
                  Icons.dark_mode_rounded,
                  color: AppTheme.accentBlue,
                ),
                title: Text(
                  app.t('dark_mode'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                value: app.isDark,
                onChanged: (v) => app.setDark(v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          app.t('special_portals_sec'),
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
        const SizedBox(height: 8),
        _portalTile(
          title: app.t('pharmacy_portal'),
          subtitle: app.t('pharmacy_portal_sub'),
          icon: Icons.local_pharmacy_rounded,
          color: AppTheme.accentGreen,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const PharmacyPortalScreen()),
          ),
        ),
        _portalTile(
          title: app.t('nurse_portal'),
          subtitle: app.t('nurse_portal_sub'),
          icon: Icons.medical_information_rounded,
          color: Colors.tealAccent,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const NursePortalScreen()),
          ),
        ),
        _portalTile(
          title: app.t('admin_panel'),
          subtitle: app.t('admin_panel_sub'),
          icon: Icons.shield_rounded,
          color: AppTheme.accentBlue,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AdminScreen()),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          app.t('contact_info_sec'),
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
        const SizedBox(height: 8),
        _portalTile(
          title: app.t('send_suggestion_title'),
          subtitle: app.t('send_suggestion_sub'),
          icon: Icons.feedback_rounded,
          color: Colors.orangeAccent,
          onTap: () => _openSuggestionDialog(app),
        ),
        _portalTile(
          title: app.t('about_app'),
          subtitle: '${app.t('developed_by')}: ${app.t('developer_name')}',
          icon: Icons.info_rounded,
          color: AppTheme.accentBlue,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AboutScreen()),
          ),
        ),
        _buildDeveloperCard(app),
      ],
    );
  }
}
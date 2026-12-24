import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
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
  final _ownerPhoneCtrl = TextEditingController();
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
    _ownerPhoneCtrl.dispose();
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
      _ownerPhoneCtrl.text = prefs.getString('med_owner_phone') ?? '';
      _icePhoneCtrl.text = prefs.getString('med_ice_phone') ?? '';
      _shakeSos = prefs.getBool('shake_sos_enabled') ?? false;
    });
  }

  Future<void> _saveMedicalId(AppController app) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('med_name', _nameCtrl.text.trim());
    await prefs.setString('med_blood', _bloodType);
    await prefs.setString('med_allergies', _allergiesCtrl.text.trim());
    await prefs.setString('med_owner_phone', _ownerPhoneCtrl.text.trim());
    await prefs.setString('med_ice_phone', _icePhoneCtrl.text.trim());
    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.accentGreen,
          content: Text(app.t('med_card_saved')),
        ),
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

  String _ownerPhoneLabel(AppLanguage lang) {
    return switch (lang) {
      AppLanguage.sorani => 'ژمارەی مۆبایلی خۆت (خاوەن مۆبایل)',
      AppLanguage.badini => 'ژمارا مۆبایلا تە (خودانێ مۆبایلێ)',
      AppLanguage.arabic => 'رقم هاتفك الشخصي (صاحب الهاتف)',
      AppLanguage.english => 'Your Phone Number (Owner)',
    };
  }

  Widget _sectionHeader(
    BuildContext context,
    String title,
    IconData icon, {
    Color color = AppTheme.primaryRed,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: color.withValues(alpha: 0.25)),
            ),
            child: Icon(icon, size: 15, color: color),
          ),
          const SizedBox(width: 10),
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15.5,
              letterSpacing: 0.2,
              color: AppTheme.textPrimary(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _modernSettingRow({
    required BuildContext context,
    required IconData icon,
    required List<Color> iconGradient,
    required String title,
    String? subtitle,
    required Widget trailing,
    VoidCallback? onTap,
  }) {
    final isDark = AppTheme.isDark(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      iconGradient.first.withValues(alpha: isDark ? 0.28 : 0.16),
                      iconGradient.last.withValues(alpha: isDark ? 0.12 : 0.08),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: iconGradient.first.withValues(alpha: 0.30),
                  ),
                ),
                child: Icon(icon, color: iconGradient.first, size: 20),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.2,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                    if (subtitle != null && subtitle.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.8,
                          height: 1.25,
                          color: AppTheme.textSecondary(context),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              trailing,
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModernSettingsCard(BuildContext context, AppController app) {
    final isDark = AppTheme.isDark(context);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF141C2B), Color(0xFF0F1623)]
              : [AppTheme.surface(context), AppTheme.surface(context)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : AppTheme.border(context),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.05),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          _modernSettingRow(
            context: context,
            icon: Icons.language_rounded,
            iconGradient: const [AppTheme.primaryRed, Color(0xFFFB7185)],
            title: app.t('language'),
            subtitle: _languageLabel(app.language),
            onTap: () => _openLanguageSheet(app),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.primaryRed.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppTheme.primaryRed.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    app.language.name.toUpperCase().substring(0, 2),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryRed,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 11,
                    color: AppTheme.primaryRed,
                  ),
                ],
              ),
            ),
          ),
          Divider(
            height: 1,
            indent: 68,
            endIndent: 16,
            color: isDark
                ? Colors.white.withValues(alpha: 0.06)
                : AppTheme.border(context),
          ),
          _modernSettingRow(
            context: context,
            icon: Icons.vibration_rounded,
            iconGradient: const [Color(0xFFF43F5E), Color(0xFFFB923C)],
            title: app.t('shake_sos_title'),
            subtitle: app.t('shake_sos_sub'),
            onTap: () async {
              final next = !_shakeSos;
              final prefs = await SharedPreferences.getInstance();
              await prefs.setBool('shake_sos_enabled', next);
              setState(() => _shakeSos = next);
            },
            trailing: Transform.scale(
              scale: 0.88,
              child: CupertinoSwitch(
                value: _shakeSos,
                activeTrackColor: AppTheme.primaryRed,
                inactiveTrackColor: isDark
                    ? Colors.white.withValues(alpha: 0.14)
                    : Colors.black.withValues(alpha: 0.14),
                onChanged: (v) async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool('shake_sos_enabled', v);
                  setState(() => _shakeSos = v);
                },
              ),
            ),
          ),
          Divider(
            height: 1,
            indent: 68,
            endIndent: 16,
            color: isDark
                ? Colors.white.withValues(alpha: 0.06)
                : AppTheme.border(context),
          ),
          _modernSettingRow(
            context: context,
            icon: app.isDark
                ? Icons.dark_mode_rounded
                : Icons.light_mode_rounded,
            iconGradient: const [AppTheme.secondaryBlue, Color(0xFF38BDF8)],
            title: app.t('dark_mode'),
            onTap: () => app.setDark(!app.isDark),
            trailing: Transform.scale(
              scale: 0.88,
              child: CupertinoSwitch(
                value: app.isDark,
                activeTrackColor: AppTheme.secondaryBlue,
                inactiveTrackColor: isDark
                    ? Colors.white.withValues(alpha: 0.14)
                    : Colors.black.withValues(alpha: 0.14),
                onChanged: (v) => app.setDark(v),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openLanguageSheet(AppController app) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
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
              app.t('language'),
              style: TextStyle(
                fontSize: 17.5,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary(ctx),
              ),
            ),
            const SizedBox(height: 14),
            ..._languageOptions.map((item) {
              final selected = app.language == item.$1;
              return Container(
                margin: const EdgeInsets.only(bottom: 9),
                decoration: BoxDecoration(
                  color: selected
                      ? AppTheme.primaryRed.withValues(alpha: 0.10)
                      : AppTheme.bg(ctx),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: selected ? AppTheme.primaryRed : AppTheme.border(ctx),
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  leading: Icon(
                    Icons.language_rounded,
                    color: selected
                        ? AppTheme.primaryRed
                        : AppTheme.textSecondary(ctx),
                  ),
                  title: Text(
                    item.$2,
                    style: TextStyle(
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      color: AppTheme.textPrimary(ctx),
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
                        Icons.medical_information_rounded,
                        color: AppTheme.primaryRed,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        app.t('edit_med_card_title'),
                        style: TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary(ctx),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _nameCtrl,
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
                GridView.count(
                  padding: EdgeInsets.zero,
                  crossAxisCount: 4,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 1.6,
                  children: _bloodTypes.map((bg) {
                    final selected = _bloodType == bg;
                    return GestureDetector(
                      onTap: () => setModalState(() => _bloodType = bg),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: selected
                              ? const LinearGradient(
                                  colors: [
                                    AppTheme.primaryRed,
                                    AppTheme.darkRed,
                                  ],
                                )
                              : null,
                          color: selected ? null : AppTheme.bg(ctx),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: selected
                                ? AppTheme.primaryRed
                                : AppTheme.border(ctx),
                            width: selected ? 1.5 : 1,
                          ),
                        ),
                        child: Text(
                          bg,
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            color: selected
                                ? Colors.white
                                : AppTheme.textPrimary(ctx),
                            fontWeight: FontWeight.w800,
                            fontSize: 14.5,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _ownerPhoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: _ownerPhoneLabel(app.language),
                    prefixIcon: const Icon(Icons.phone_android_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _icePhoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: app.t('ice_contact_label'),
                    prefixIcon: const Icon(Icons.contact_phone_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _allergiesCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: app.t('allergies_label'),
                    prefixIcon: const Icon(Icons.notes_rounded),
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: () async {
                    await _saveMedicalId(app);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  icon: const Icon(Icons.save_rounded, size: 19),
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
        backgroundColor: AppTheme.surface(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          app.t('suggestion_dialog_title'),
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary(ctx),
          ),
        ),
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
                  SnackBar(
                    backgroundColor: AppTheme.accentGreen,
                    content: Text(app.t('suggestion_sent')),
                  ),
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
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final isDark = AppTheme.isDark(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: isDark ? 0.11 : 0.06),
            AppTheme.surface(context),
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.25 : 0.22),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: color, size: 22),
                ),
                const SizedBox(width: 13),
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
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: AppTheme.textSecondary(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDeveloperCard(BuildContext context, AppController app) {
    final isDark = AppTheme.isDark(context);

    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF121E34), Color(0xFF1A2942)]
              : const [Color(0xFFEFF6FF), Color(0xFFFFFFFF)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppTheme.accentBlue.withValues(alpha: isDark ? 0.35 : 0.4),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.accentBlue, AppTheme.secondaryBlue],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.code_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  app.t('developed_by'),
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  app.t('developer_name'),
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                    letterSpacing: 0.3,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.verified_rounded,
            color: AppTheme.secondaryBlue,
            size: 23,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final isDark = AppTheme.isDark(context);

    return Material(
      color: AppTheme.bg(context),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          MedicalIdVipCard(
            name: _nameCtrl.text,
            bloodType: _bloodType,
            allergies: _allergiesCtrl.text,
            ownerPhone: _ownerPhoneCtrl.text,
            icePhone: _icePhoneCtrl.text,
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark
                    ? const [Color(0xFF172033), Color(0xFF111827)]
                    : [AppTheme.surface(context), AppTheme.surface(context)],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppTheme.primaryRed.withValues(alpha: 0.28),
              ),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => _openEditMedicalSheet(app),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 13.5),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryRed.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.edit_rounded,
                          size: 16,
                          color: AppTheme.primaryRed,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Text(
                        app.t('edit_med_card_btn'),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: AppTheme.textPrimary(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          _sectionHeader(
            context,
            app.t('settings_sec'),
            Icons.tune_rounded,
            color: AppTheme.secondaryBlue,
          ),
          _buildModernSettingsCard(context, app),
          _sectionHeader(
            context,
            app.t('special_portals_sec'),
            Icons.dashboard_customize_rounded,
            color: AppTheme.accentGreen,
          ),
          _portalTile(
            context: context,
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
            context: context,
            title: app.t('nurse_portal'),
            subtitle: app.t('nurse_portal_sub'),
            icon: Icons.medical_information_rounded,
            color: const Color(0xFF14B8A6),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NursePortalScreen()),
            ),
          ),
          _portalTile(
            context: context,
            title: app.t('admin_panel'),
            subtitle: app.t('admin_panel_sub'),
            icon: Icons.shield_rounded,
            color: AppTheme.secondaryBlue,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminScreen()),
            ),
          ),
          _sectionHeader(
            context,
            app.t('contact_info_sec'),
            Icons.info_outline_rounded,
            color: const Color(0xFFF59E0B),
          ),
          _portalTile(
            context: context,
            title: app.t('send_suggestion_title'),
            subtitle: app.t('send_suggestion_sub'),
            icon: Icons.feedback_rounded,
            color: const Color(0xFFF59E0B),
            onTap: () => _openSuggestionDialog(app),
          ),
          _portalTile(
            context: context,
            title: app.t('about_app'),
            subtitle: '${app.t('developed_by')}: ${app.t('developer_name')}',
            icon: Icons.info_rounded,
            color: AppTheme.secondaryBlue,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AboutScreen()),
            ),
          ),
          _buildDeveloperCard(context, app),
        ],
      ),
    );
  }
}
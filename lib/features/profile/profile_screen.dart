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

  Future<void> _saveMedicalId() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('med_name', _nameCtrl.text.trim());
    await prefs.setString('med_blood', _bloodType);
    await prefs.setString('med_allergies', _allergiesCtrl.text.trim());
    await prefs.setString('med_ice_phone', _icePhoneCtrl.text.trim());
    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('زانیاریی کارتی پزیشکی پاشەکەوت کرا ✓')),
      );
    }
  }

  void _openEditMedicalSheet() {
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
                  'دەستکاریکردنی کارتی پزیشکیی بەپەلە',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(labelText: 'ناوی تەواو'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue:
                      _bloodTypes.contains(_bloodType) ? _bloodType : 'O+',
                  decoration: const InputDecoration(labelText: 'گرووپی خوێن'),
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
                  decoration: const InputDecoration(
                    labelText: 'نەخۆشیی درێژخایەن یان هەستیاری بە دەرمان',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _icePhoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'ژمارەی کەسێکی نزیک بۆ کاتی بەپەلە (ICE)',
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () async {
                    await _saveMedicalId();
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  icon: const Icon(Icons.save_rounded),
                  label: const Text('پاشەکەوتکردن'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openSuggestionDialog() {
    final noteCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ناردنی پێشنیار یان سکاڵا'),
        content: TextField(
          controller: noteCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'پێشنیارەکەت بۆ باشترکردنی ئەپی هاوار هاتن بنووسە...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('پاشگەزبوونەوە'),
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
                  const SnackBar(content: Text('سوپاس! پێشنیارەکەت نێردرا.')),
                );
              }
            },
            child: const Text('ناردن'),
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
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 15),
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        // کارتی پزیشکیی VIP بە شێوەی Apple Wallet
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
          onPressed: _openEditMedicalSheet,
          icon: const Icon(Icons.edit_rounded, size: 18),
          label: const Text('دەستکاریکردنی زانیاریی کارتی پزیشکی'),
        ),

        const SizedBox(height: 20),
        const Text(
          'ڕێکخستنەکان',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
        const SizedBox(height: 8),

        Card(
          child: Column(
            children: [
              SwitchListTile(
                secondary: const Icon(
                  Icons.vibration_rounded,
                  color: AppTheme.primaryRed,
                ),
                title: const Text(
                  'ناردنی SOS بە ڕاوەشاندنی مۆبایل',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                subtitle: const Text(
                  '٣ جار ڕاوەشاندنی بەهێز لە کاتی مەترسیدا',
                  style: TextStyle(fontSize: 11.5),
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
                title: const Text(
                  'دۆخی تاریک (Dark Mode)',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                value: app.isDark,
                onChanged: (v) => app.setDark(v),   
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),
        const Text(
          'پۆرتاڵە تایبەتەکان',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
        const SizedBox(height: 8),

        _portalTile(
          title: 'پۆرتاڵی سەیدەلییەکان',
          subtitle: 'چوونەژوورەوە و وەڵامدانەوەی داواکاریی دەرمان',
          icon: Icons.local_pharmacy_rounded,
          color: Colors.green.shade700,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const PharmacyPortalScreen()),
          ),
        ),
        _portalTile(
          title: 'پۆرتاڵی پەرستارانی ماڵەوە',
          subtitle: 'بەڕێوەبردنی داواکاریی پەرستاری لە ئاکرێ',
          icon: Icons.medical_information_rounded,
          color: Colors.teal.shade700,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const NursePortalScreen()),
          ),
        ),
        _portalTile(
          title: app.t('admin_panel'),
          subtitle: 'بەڕێوەبردنی گشتیی ئەپ، کلیلی AI و ڕاپۆرتەکان',
          icon: Icons.shield_rounded,
          color: AppTheme.secondaryBlue,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AdminScreen()),
          ),
        ),

        const SizedBox(height: 14),
        const Text(
          'پەیوەندی و زانیاری',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
        const SizedBox(height: 8),

        _portalTile(
          title: 'ناردنی پێشنیار و سکاڵا',
          subtitle: 'هاوکارمان بە لە باشترکردنی خزمەتگوزارییەکان',
          icon: Icons.feedback_rounded,
          color: Colors.orange.shade700,
          onTap: _openSuggestionDialog,
        ),
        _portalTile(
          title: 'دەربارەی هاوار هاتن - ئاکرێ',
          subtitle: 'وەشان و زانیاریی گەشەپێدەر',
          icon: Icons.info_rounded,
          color: AppTheme.accentBlue,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AboutScreen()),
          ),
        ),
      ],
    );
  }
}
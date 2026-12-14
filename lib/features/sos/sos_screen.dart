import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import 'safe_trip_screen.dart';

class SosScreen extends StatefulWidget {
  const SosScreen({super.key});

  @override
  State<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends State<SosScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  double _holdProgress = 0.0;
  Timer? _holdTimer;
  Timer? _sirenTimer;
  StreamSubscription? _accelSub;
  int _shakeCount = 0;
  DateTime _lastShake = DateTime.now();
  bool _sending = false;
  String? _activeSosId;
  bool _nightBeaconActive = false;
  bool _beaconFlashRed = false;
  String _incidentType = 'تەندروستی';
  String? _sosImageBase64;
  Uint8List? _sosImageBytes;

  bool get _isSosUnlocked => _sosImageBase64 != null;

  static const _incidentTypes = [
    ('تەندروستی', Icons.medical_services_rounded),
    ('هاتووچۆ', Icons.car_crash_rounded),
    ('ئاگرکەوتنەوە', Icons.local_fire_department_rounded),
    ('پۆلیس / ئاسایش', Icons.local_police_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
    _loadLastSosId();
    _initShakeDetector();
  }

  void _initShakeDetector() {
    _accelSub = accelerometerEventStream().listen((event) async {
      final prefs = await SharedPreferences.getInstance();
      final enabled = prefs.getBool('shake_sos_enabled') ?? false;
      if (!enabled || _sending) return;

      final gForce = sqrt(
        event.x * event.x + event.y * event.y + event.z * event.z,
      );
      if (gForce > 25) {
        final now = DateTime.now();
        if (now.difference(_lastShake).inMilliseconds > 400) {
          _lastShake = now;
          _shakeCount++;
          if (_shakeCount >= 3) {
            _shakeCount = 0;
            SystemSound.play(SystemSoundType.alert);
            HapticFeedback.heavyImpact();
            if (!mounted) return;
            if (!_isSosUnlocked) {
              _requireLivePhotoFirst();
            } else {
              _triggerSos();
            }
          }
        }
      }
    });
  }

  Future<void> _loadLastSosId() async {
    final prefs = await SharedPreferences.getInstance();
    final savedId = prefs.getString('active_sos_id');
    if (savedId != null && mounted) {
      setState(() => _activeSosId = savedId);
    }
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _holdTimer?.cancel();
    _sirenTimer?.cancel();
    _accelSub?.cancel();
    super.dispose();
  }

  Future<void> _captureSosPhoto() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.camera, // تەنها کامێرای ڕاستەوخۆ (گەلەری قەدەغەیە)
        imageQuality: 35,
        maxWidth: 640,
      );
      if (file != null) {
        final bytes = await file.readAsBytes();
        if (mounted) {
          setState(() {
            _sosImageBytes = bytes;
            _sosImageBase64 = base64Encode(bytes);
          });
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تکایە ڕێگەپێدانی کامێرا بۆ ئەپەکە چالاک بکە.'),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _requireLivePhotoFirst() {
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('تکایە سەرەتا وێنەی ڕاستەوخۆی شوێنی ڕووداوەکە بگرە!'),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
        ),
      );
    _captureSosPhoto();
  }

  Future<void> _shareImSafe() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString('med_name') ?? 'من';
    final pos = await _getCurrentPositionSafe();
    final loc = pos != null
        ? 'شوێنم: https://maps.google.com/?q=${pos.latitude.toStringAsFixed(6)},${pos.longitude.toStringAsFixed(6)}'
        : 'ئاکرێ';

    await SharePlus.instance.share(
      ShareParams(
        text:
            '✅ دڵنیابن، $name سەلامەتم و باشم.\n$loc\n(لە ڕێگەی ئەپی هاوار هاتن - ئاکرێ)',
      ),
    );
  }

  void _toggleNightBeacon() {
    if (_nightBeaconActive) {
      _sirenTimer?.cancel();
      setState(() {
        _nightBeaconActive = false;
        _beaconFlashRed = false;
      });
    } else {
      setState(() => _nightBeaconActive = true);
      _sirenTimer = Timer.periodic(const Duration(milliseconds: 550), (_) {
        if (!mounted) return;
        SystemSound.play(SystemSoundType.alert);
        HapticFeedback.heavyImpact();
        setState(() => _beaconFlashRed = !_beaconFlashRed);
      });
    }
  }

  void _startHold() {
    if (_sending) return;

    // ڕێگریکردن لە داگرتنی SOS تا وێنەی ڕاستەوخۆ نەگیرێت
    if (!_isSosUnlocked) {
      _requireLivePhotoFirst();
      return;
    }

    _holdTimer?.cancel();
    const tickMs = 40;
    const totalMs = 1500;
    final step = tickMs / totalMs;

    _holdTimer = Timer.periodic(const Duration(milliseconds: tickMs), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _holdProgress = (_holdProgress + step).clamp(0.0, 1.0));
      if (_holdProgress >= 1.0) {
        timer.cancel();
        _triggerSos();
      }
    });
  }

  void _cancelHold() {
    if (_sending) return;
    _holdTimer?.cancel();
    if (_holdProgress > 0 && mounted) {
      setState(() => _holdProgress = 0.0);
    }
  }

  Future<Position?> _getCurrentPositionSafe() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
      return await Geolocator.getCurrentPosition();
    } catch (_) {
      return null;
    }
  }

  Future<void> _triggerSos() async {
    if (!_isSosUnlocked) {
      _requireLivePhotoFirst();
      return;
    }

    setState(() => _sending = true);

    final prefs = await SharedPreferences.getInstance();
    final userName = prefs.getString('med_name') ?? 'هاووڵاتی ئاکرێ';
    final bloodType = prefs.getString('med_blood') ?? '-';
    final icePhone = prefs.getString('med_ice_phone') ?? '';

    final pos = await _getCurrentPositionSafe();
    final locText = pos != null
        ? '${pos.latitude.toStringAsFixed(6)}, ${pos.longitude.toStringAsFixed(6)}'
        : 'شوێن دیاری نەکراوە';

    try {
      final docRef =
          await FirebaseFirestore.instance.collection('sos_alerts').add({
        'userName': userName,
        'bloodType': bloodType,
        'icePhone': icePhone,
        'incidentType': _incidentType,
        'imageBase64': _sosImageBase64,
        'locationText': locText,
        'lat': pos?.latitude,
        'lng': pos?.longitude,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      await prefs.setString('active_sos_id', docRef.id);
      if (mounted) {
        setState(() {
          _activeSosId = docRef.id;
          _sosImageBase64 = null;
          _sosImageBytes = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('داواکاریی SOS ($_incidentType) بە سەرکەوتوویی نێردرا.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'ئینتەرنێت لاوازە؛ دەتوانیت بە SMSی GPS بێ ئینتەرنێت بینێریت.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
          _holdProgress = 0.0;
        });
      }
    }
  }

  Future<void> _sendOfflineSmsAlert() async {
    final prefs = await SharedPreferences.getInstance();
    final rawIce = prefs.getString('med_ice_phone')?.trim() ?? '';
    final targetPhone = rawIce.isEmpty ? '122' : rawIce;
    final userName = prefs.getString('med_name') ?? 'هاووڵاتی ئاکرێ';
    final bloodType = prefs.getString('med_blood') ?? '-';

    final pos = await _getCurrentPositionSafe();
    final locationPart = pos != null
        ? 'GPS: ${pos.latitude.toStringAsFixed(6)}, ${pos.longitude.toStringAsFixed(6)}\n'
            'https://maps.google.com/?q=${pos.latitude.toStringAsFixed(6)},${pos.longitude.toStringAsFixed(6)}'
        : 'شوێنی GPS نەدۆزرایەوە';

    final bodyText =
        'فریاکەوتنی بەپەلە ($_incidentType - هاوار هاتن ئاکرێ)\n'
        'ناو: $userName | گرووپی خوێن: $bloodType\n'
        '$locationPart';

    final smsUri = Uri(
      scheme: 'sms',
      path: targetPhone,
      queryParameters: {'body': bodyText},
    );

    if (await canLaunchUrl(smsUri)) {
      await launchUrl(smsUri);
    }
  }

  Widget _bentoTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    bool highlighted = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: highlighted
              ? color
              : (isDark ? const Color(0xFF1E293B) : Colors.white),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: highlighted
                ? color
                : (isDark
                    ? const Color(0xFF334155)
                    : const Color(0xFFE2E8F0)),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: highlighted
                    ? Colors.white24
                    : color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: highlighted ? Colors.white : color,
                size: 20,
              ),
            ),
            const SizedBox(height: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                    color: highlighted ? Colors.white : null,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: highlighted ? Colors.white70 : Colors.grey,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveSosStatus() {
    if (_activeSosId == null) return const SizedBox.shrink();

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('sos_alerts')
          .doc(_activeSosId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const SizedBox.shrink();
        }
        final data = snapshot.data!.data() as Map;
        final status = '${data['status'] ?? 'pending'}';

        final (color, icon, label) = switch (status) {
          'dispatched' => (
              Colors.green.shade700,
              Icons.local_shipping_rounded,
              'تیمی فریاکەوتن لە ڕێگادایە بەرەو لات!'
            ),
          'resolved' => (
              AppTheme.accentBlue,
              Icons.check_circle_rounded,
              'حاڵەتەکە چارەسەرکرا و داخرا.'
            ),
          _ => (
              Colors.orange.shade800,
              Icons.hourglass_top_rounded,
              'داواکارییەکەت گەیشت؛ چاوەڕێی وەڵامی تیمەکانین...'
            ),
        };

        return Container(
          margin: const EdgeInsets.only(top: 14),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color),
          ),
          child: Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(color: color, fontWeight: FontWeight.bold),
                ),
              ),
              if (status == 'resolved')
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.remove('active_sos_id');
                    setState(() => _activeSosId = null);
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final isUnlocked = _isSosUnlocked;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      color: _nightBeaconActive
          ? (_beaconFlashRed ? Colors.red.shade600 : Colors.white)
          : Colors.transparent,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
        child: Column(
          children: [
            // هەڵبژاردنی جۆری ڕووداو بە شێوەی شیک
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _incidentTypes.map((item) {
                  final selected = _incidentType == item.$1;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      avatar: Icon(
                        item.$2,
                        size: 16,
                        color: selected ? Colors.white : AppTheme.primaryRed,
                      ),
                      label: Text(item.$1),
                      selected: selected,
                      selectedColor: AppTheme.primaryRed,
                      labelStyle: TextStyle(
                        color: selected ? Colors.white : null,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                      onSelected: (_) =>
                          setState(() => _incidentType = item.$1),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 18),

            // دوگمەی SOS (قفڵکراوە تا وێنەی ڕاستەوخۆ نەگیرێت)
            GestureDetector(
              onTapDown: (_) => _startHold(),
              onTapUp: (_) => _cancelHold(),
              onTapCancel: _cancelHold,
              child: SizedBox(
                width: 220,
                height: 220,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (isUnlocked)
                      AnimatedBuilder(
                        animation: _pulseCtrl,
                        builder: (_, __) {
                          final size = 165 + (_pulseCtrl.value * 55);
                          final opacity = (1 - _pulseCtrl.value) * 0.35;
                          return Container(
                            width: size,
                            height: size,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppTheme.primaryRed
                                  .withValues(alpha: opacity),
                            ),
                          );
                        },
                      ),
                    SizedBox(
                      width: 184,
                      height: 184,
                      child: CircularProgressIndicator(
                        value: _sending ? null : _holdProgress,
                        strokeWidth: 7,
                        backgroundColor: (isUnlocked
                                ? AppTheme.primaryRed
                                : Colors.grey.shade600)
                            .withValues(alpha: 0.16),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isUnlocked
                              ? AppTheme.primaryRed
                              : Colors.grey.shade500,
                        ),
                      ),
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      width: 160,
                      height: 160,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: isUnlocked
                              ? const [AppTheme.primaryRed, AppTheme.darkRed]
                              : [Colors.grey.shade700, Colors.grey.shade800],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: (isUnlocked
                                    ? AppTheme.primaryRed
                                    : Colors.black)
                                .withValues(alpha: isUnlocked ? 0.45 : 0.25),
                            blurRadius: 28,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            isUnlocked
                                ? Icons.sos_rounded
                                : Icons.lock_rounded,
                            size: isUnlocked ? 48 : 40,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 4),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              _sending
                                  ? '...'
                                  : (isUnlocked
                                      ? app.t('sos_hold')
                                      : 'قفڵکراوە\nسەرەتا وێنە بگرە'),
                              textAlign: TextAlign.center,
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
                  ],
                ),
              ),
            ),

            const SizedBox(height: 6),

            // کارتی ناچاریی گرتنی وێنەی ڕاستەوخۆ + پیشاندانی وێنە گیراوەکە
            InkWell(
              onTap: _captureSosPhoto,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isUnlocked
                      ? Colors.green.withValues(alpha: 0.15)
                      : Colors.orange.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isUnlocked ? Colors.green : Colors.orange,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_sosImageBytes != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Image.memory(
                          _sosImageBytes!,
                          width: 28,
                          height: 28,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ] else ...[
                      const Icon(
                        Icons.camera_alt_rounded,
                        color: Colors.orange,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      isUnlocked
                          ? 'وێنەی ڕووداو گیراوە (گۆڕین)'
                          : 'گرتنی وێنەی ڕاستەوخۆی ڕووداو (ناچاری)',
                      style: TextStyle(
                        color: isUnlocked ? Colors.green : Colors.orange,
                        fontWeight: FontWeight.bold,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            _buildLiveSosStatus(),
            const SizedBox(height: 14),

            // Bento Grid بۆ ٤ خزمەتگوزارییە خێراکان
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.38,
              children: [
                _bentoTile(
                  title: 'من سەلامەتم',
                  subtitle: 'ناردنی شوێن بۆ خێزان',
                  icon: Icons.verified_user_rounded,
                  color: Colors.green.shade600,
                  onTap: _shareImSafe,
                ),
                _bentoTile(
                  title: 'سەفەری سەلامەت',
                  subtitle: 'کاتژمێری چاودێری',
                  icon: Icons.timer_rounded,
                  color: AppTheme.accentBlue,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SafeTripScreen()),
                  ),
                ),
                _bentoTile(
                  title: 'SMS بێ ئینتەرنێت',
                  subtitle: 'ناردنی GPS بە نامە',
                  icon: Icons.sms_rounded,
                  color: Colors.indigo.shade600,
                  onTap: _sendOfflineSmsAlert,
                ),
                _bentoTile(
                  title: _nightBeaconActive ? 'ڕاگرتنی زەنگ' : 'زەنگی شەوانە',
                  subtitle: 'فلاش و دەنگی بەرز',
                  icon: _nightBeaconActive
                      ? Icons.volume_up_rounded
                      : Icons.flashlight_on_rounded,
                  color: AppTheme.primaryRed,
                  highlighted: _nightBeaconActive,
                  onTap: _toggleNightBeacon,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
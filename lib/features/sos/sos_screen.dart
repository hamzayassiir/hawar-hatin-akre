import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../blood/blood_screen.dart';
import '../services/ai_symptom_checker_screen.dart';
import '../services/home_nurse_screen.dart';
import '../services/medicine_request_screen.dart';

class SosScreen extends StatefulWidget {
  const SosScreen({super.key});

  @override
  State<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends State<SosScreen>
    with SingleTickerProviderStateMixin {
  static const String _cloudinaryCloudName = 'ciu1yqjj';
  static const String _cloudinaryUploadPreset = 'akre_sos';

  late final AnimationController _pulseCtrl;
  double _holdProgress = 0.0;
  Timer? _holdTimer;
  StreamSubscription? _accelSub;
  int _shakeCount = 0;
  DateTime _lastShake = DateTime.now();
  bool _sending = false;
  String? _activeSosId;
  String _incidentKey = 'incident_medical';
  XFile? _sosVideoFile;

  bool get _isSosUnlocked => _sosVideoFile != null;

  static const _incidentTypes = [
    ('incident_medical', Icons.medical_services_rounded, Color(0xFFFF3B4E)),
    ('incident_traffic', Icons.car_crash_rounded, Color(0xFFF59E0B)),
    ('incident_fire', Icons.local_fire_department_rounded, Color(0xFFFB7185)),
    ('incident_police', Icons.local_police_rounded, Color(0xFF38BDF8)),
  ];

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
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
              _requireLiveVideoFirst();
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
    _accelSub?.cancel();
    super.dispose();
  }

  Future<XFile?> _captureSosVideo() async {
    final app = context.read<AppController>();
    try {
      final file = await ImagePicker().pickVideo(
        source: ImageSource.camera,
        maxDuration: const Duration(seconds: 8),
      );
      if (file != null && mounted) {
        setState(() => _sosVideoFile = file);
      }
      return file;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(app.t('camera_perm_error')),
            backgroundColor: AppTheme.primaryRed,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return null;
    }
  }

  void _requireLiveVideoFirst() {
    final app = context.read<AppController>();
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(app.t('record_video_first')),
          backgroundColor: Colors.orange.shade800,
          behavior: SnackBarBehavior.floating,
        ),
      );
    _captureSosVideo();
  }

  Future<String?> _uploadVideoToCloudinary(XFile videoFile) async {
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$_cloudinaryCloudName/auto/upload',
    );
    final isMov = videoFile.name.toLowerCase().endsWith('.mov');
    final fileName =
        'sos_${DateTime.now().millisecondsSinceEpoch}.${isMov ? 'mov' : 'mp4'}';

    final multipartFile = kIsWeb
        ? http.MultipartFile.fromBytes(
            'file',
            await videoFile.readAsBytes(),
            filename: fileName,
          )
        : await http.MultipartFile.fromPath(
            'file',
            videoFile.path,
            filename: fileName,
          );

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = _cloudinaryUploadPreset
      ..fields['folder'] = 'hawar_hatin_sos'
      ..files.add(multipartFile);

    final streamed = await request.send().timeout(const Duration(seconds: 120));
    final response = await http.Response.fromStream(streamed);

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body) as Map;
      return data['secure_url'] as String?;
    }
    throw Exception('Cloudinary ${response.statusCode}: ${response.body}');
  }

  void _startHold() {
    if (_sending) return;
    if (!_isSosUnlocked) {
      _requireLiveVideoFirst();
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
      try {
        return await Geolocator.getCurrentPosition()
            .timeout(const Duration(seconds: 7));
      } catch (_) {
        return await Geolocator.getLastKnownPosition();
      }
    } catch (_) {
      return null;
    }
  }

  Future<void> _triggerSos() async {
    final app = context.read<AppController>();
    if (!_isSosUnlocked || _sosVideoFile == null) {
      _requireLiveVideoFirst();
      return;
    }

    setState(() => _sending = true);

    final prefs = await SharedPreferences.getInstance();
    final userName = prefs.getString('med_name') ?? 'هاووڵاتی ئاکرێ';
    final bloodType = prefs.getString('med_blood') ?? '-';
    final icePhone = prefs.getString('med_ice_phone') ?? '';
    final incidentLabel = app.t(_incidentKey);

    final pos = await _getCurrentPositionSafe();
    final locText = pos != null
        ? '${pos.latitude.toStringAsFixed(6)}, ${pos.longitude.toStringAsFixed(6)}'
        : 'N/A';

    String? videoUrl;
    String? videoError;
    try {
      videoUrl = await _uploadVideoToCloudinary(_sosVideoFile!);
    } catch (e) {
      videoError = '$e';
      debugPrint('SOS video upload error: $e');
    }

    try {
      final docRef =
          await FirebaseFirestore.instance.collection('sos_alerts').add({
        'userName': userName,
        'bloodType': bloodType,
        'icePhone': icePhone,
        'incidentType': incidentLabel,
        'videoUrl': videoUrl,
        'hasVideo': videoUrl != null && videoUrl.isNotEmpty,
        if (videoError != null) 'videoError': videoError,
        'source': 'sos_button',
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
          _sosVideoFile = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              videoError == null
                  ? '${app.t('sos_sent_ok')} ($incidentLabel)'
                  : '${app.t('sos_sent_ok')} (بێ ڤیدیۆ: $videoError)',
            ),
            duration: const Duration(seconds: 5),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      debugPrint('SOS Firestore error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${app.t('weak_net_sms')}\n($e)'),
            duration: const Duration(seconds: 6),
            backgroundColor: AppTheme.primaryRed,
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

  Widget _urgentBloodBanner(AppController app) {
    final isDark = AppTheme.isDark(context);

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('blood_requests')
          .where('status', isEqualTo: 'active')
          .limit(1)
          .snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) return const SizedBox.shrink();
        final data = docs.first.data() as Map;
        final blood = '${data['blood'] ?? ''}';
        final hospital = '${data['hospital'] ?? ''}';

        return GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const BloodScreen(showAppBar: true),
            ),
          ),
          child: Container(
            margin: const EdgeInsets.only(top: 14),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.primaryRed.withValues(alpha: isDark ? 0.22 : 0.12),
                  AppTheme.surface(context),
                ],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppTheme.primaryRed.withValues(
                  alpha: isDark ? 0.5 : 0.35,
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryRed,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    blood,
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${app.t('urgent_blood_banner')}${hospital.isNotEmpty ? ' • $hospital' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppTheme.textPrimary(context),
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: AppTheme.textSecondary(context),
                  size: 13,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _bentoCard({
    required String title,
    required String badgeText,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final isDark = AppTheme.isDark(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                color.withValues(alpha: isDark ? 0.14 : 0.11),
                AppTheme.surface(context),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: color.withValues(alpha: isDark ? 0.28 : 0.24),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: isDark ? 0.2 : 0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: color, size: 24),
                  ),
                  Icon(
                    Icons.north_east_rounded,
                    size: 16,
                    color: AppTheme.textSecondary(context)
                        .withValues(alpha: 0.55),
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
                      fontSize: 14,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    badgeText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: color.withValues(alpha: isDark ? 0.9 : 1.0),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLiveSosStatus(AppController app) {
    if (_activeSosId == null) return const SizedBox.shrink();
    final isDark = AppTheme.isDark(context);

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
              AppTheme.accentGreen,
              Icons.local_shipping_rounded,
              app.t('sos_dispatched')
            ),
          'resolved' => (
              AppTheme.accentBlue,
              Icons.check_circle_rounded,
              app.t('sos_resolved')
            ),
          _ => (
              isDark ? Colors.orange : Colors.orange.shade800,
              Icons.hourglass_top_rounded,
              app.t('sos_pending')
            ),
        };

        return Container(
          margin: const EdgeInsets.only(top: 14),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: color.withValues(alpha: isDark ? 0.14 : 0.10),
            borderRadius: BorderRadius.circular(18),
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
                  icon: Icon(Icons.close, size: 18, color: color),
                  onPressed: () async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.remove('active_sos_id');
                    if (mounted) {
                      setState(() => _activeSosId = null);
                    }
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
    final isDark = AppTheme.isDark(context);
    final isUnlocked = _isSosUnlocked;
    final videoBtnColor = isUnlocked
        ? (isDark ? AppTheme.accentGreen : Colors.green.shade700)
        : (isDark ? Colors.orange : Colors.orange.shade800);

    return Material(
      color: AppTheme.bg(context),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
        child: Column(
          children: [
            SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _incidentTypes.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final item = _incidentTypes[index];
                  final selected = _incidentKey == item.$1;
                  return GestureDetector(
                    onTap: () => setState(() => _incidentKey = item.$1),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: selected
                            ? item.$3.withValues(alpha: isDark ? 0.2 : 0.12)
                            : AppTheme.surface(context),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: selected
                              ? item.$3
                              : AppTheme.border(context),
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            item.$2,
                            size: 16,
                            color: selected
                                ? item.$3
                                : AppTheme.textSecondary(context),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            app.t(item.$1),
                            style: TextStyle(
                              color: selected
                                  ? AppTheme.textPrimary(context)
                                  : AppTheme.textSecondary(context),
                              fontWeight:
                                  selected ? FontWeight.w800 : FontWeight.w500,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 18),

            GestureDetector(
              onTapDown: (_) => _startHold(),
              onTapUp: (_) => _cancelHold(),
              onTapCancel: _cancelHold,
              child: SizedBox(
                width: 230,
                height: 230,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedBuilder(
                      animation: _pulseCtrl,
                      builder: (_, _) {
                        final size = 164 + (_pulseCtrl.value * 66);
                        final opacity =
                            (1 - _pulseCtrl.value) * (isDark ? 0.35 : 0.24);
                        return Container(
                          width: size,
                          height: size,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color:
                                AppTheme.primaryRed.withValues(alpha: opacity),
                          ),
                        );
                      },
                    ),
                    SizedBox(
                      width: 192,
                      height: 192,
                      child: CircularProgressIndicator(
                        value: _sending ? null : _holdProgress,
                        strokeWidth: 6,
                        backgroundColor:
                            AppTheme.primaryRed.withValues(alpha: 0.16),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isDark ? Colors.white : AppTheme.primaryRed,
                        ),
                      ),
                    ),
                    Container(
                      width: 168,
                      height: 168,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFF4D5E), Color(0xFFB91C2C)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.25),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primaryRed.withValues(
                              alpha: isDark ? 0.55 : 0.35,
                            ),
                            blurRadius: 36,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'SOS',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 38,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2,
                              height: 1.0,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: Text(
                              _sending
                                  ? app.t('sending')
                                  : (isUnlocked
                                      ? app.t('sos_hold')
                                      : app.t('sos_subtitle')),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.9),
                                fontWeight: FontWeight.w600,
                                fontSize: 10.5,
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

            const SizedBox(height: 10),

            InkWell(
              onTap: _captureSosVideo,
              borderRadius: BorderRadius.circular(30),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: isUnlocked
                      ? AppTheme.accentGreen.withValues(
                          alpha: isDark ? 0.16 : 0.10,
                        )
                      : AppTheme.surface(context),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: isUnlocked
                        ? videoBtnColor
                        : videoBtnColor.withValues(alpha: 0.7),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isUnlocked
                          ? Icons.verified_rounded
                          : Icons.videocam_rounded,
                      color: videoBtnColor,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isUnlocked
                          ? app.t('video_recorded')
                          : app.t('record_live_video'),
                      style: TextStyle(
                        color: videoBtnColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            _buildLiveSosStatus(app),
            _urgentBloodBanner(app),
            const SizedBox(height: 16),

            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.15,
              children: [
                _bentoCard(
                  title: app.t('blood_donation'),
                  badgeText: app.t('new_request_badge'),
                  icon: Icons.water_drop_rounded,
                  color: AppTheme.primaryRed,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const BloodScreen(showAppBar: true),
                    ),
                  ),
                ),
                _bentoCard(
                  title: app.t('on_duty_pharmacy'),
                  badgeText: app.t('open_now_badge'),
                  icon: Icons.local_pharmacy_rounded,
                  color: AppTheme.accentGreen,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const MedicineRequestScreen(),
                    ),
                  ),
                ),
                _bentoCard(
                  title: app.t('home_nurse'),
                  badgeText: app.t('request_service_badge'),
                  icon: Icons.medical_services_rounded,
                  color: isDark ? Colors.cyanAccent : const Color(0xFF0891B2),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const HomeNurseScreen(),
                    ),
                  ),
                ),
                _bentoCard(
                  title: app.t('ai_assistant'),
                  badgeText: app.t('ai_quick_badge'),
                  icon: Icons.psychology_rounded,
                  color: AppTheme.accentBlue,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AiSymptomCheckerScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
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
import '../services/services_screen.dart';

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
    ('incident_medical', Icons.medical_services_rounded),
    ('incident_traffic', Icons.car_crash_rounded),
    ('incident_fire', Icons.local_fire_department_rounded),
    ('incident_police', Icons.local_police_rounded),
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
            backgroundColor: Colors.redAccent,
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
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
        ),
      );
    _captureSosVideo();
  }

  Future<String?> _uploadVideoToCloudinary(XFile videoFile) async {
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$_cloudinaryCloudName/video/upload',
    );
    final bytes = await videoFile.readAsBytes();
    final isMov = videoFile.name.toLowerCase().endsWith('.mov');
    final fileName =
        'sos_${DateTime.now().millisecondsSinceEpoch}.${isMov ? 'mov' : 'mp4'}';

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = _cloudinaryUploadPreset
      ..fields['folder'] = 'hawar_hatin_sos'
      ..files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: fileName),
      );

    final streamed = await request.send().timeout(const Duration(seconds: 35));
    final response = await http.Response.fromStream(streamed);

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return data['secure_url'] as String?;
    }
    throw Exception('Cloudinary upload failed: ${response.statusCode}');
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
      return await Geolocator.getCurrentPosition();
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

    try {
      final videoUrl = await _uploadVideoToCloudinary(_sosVideoFile!);

      final docRef =
          await FirebaseFirestore.instance.collection('sos_alerts').add({
        'userName': userName,
        'bloodType': bloodType,
        'icePhone': icePhone,
        'incidentType': incidentLabel,
        'videoUrl': videoUrl,
        'hasVideo': videoUrl != null,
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
            content: Text('${app.t('sos_sent_ok')} ($incidentLabel)'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(app.t('weak_net_sms')),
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
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('blood_requests')
          .where('status', isEqualTo: 'active')
          .limit(1)
          .snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) return const SizedBox.shrink();
        final data = docs.first.data() as Map<String, dynamic>;
        final blood = '${data['blood'] ?? ''}';
        final hospital = '${data['hospital'] ?? ''}';

        return GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const BloodScreen()),
          ),
          child: Container(
            margin: const EdgeInsets.only(top: 14),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: AppTheme.primaryRed.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppTheme.primaryRed.withValues(alpha: 0.55),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.error_rounded,
                  color: AppTheme.primaryRed,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${app.t('urgent_blood_banner')}: $blood${hospital.isNotEmpty ? ' • $hospital' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: Colors.white70,
                  size: 14,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _quickCard({
    required String title,
    required String badgeText,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    bool pillBadge = false,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.surfaceDark,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.cardBorder, width: 1),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: pillBadge
                    ? color.withValues(alpha: 0.18)
                    : const Color(0xFF0F1929),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: pillBadge
                      ? color.withValues(alpha: 0.45)
                      : AppTheme.cardBorder,
                ),
              ),
              child: Text(
                badgeText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: pillBadge ? color : Colors.white70,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveSosStatus(AppController app) {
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
              Colors.orange,
              Icons.hourglass_top_rounded,
              app.t('sos_pending')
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

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
      child: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _incidentTypes.map((item) {
                final selected = _incidentKey == item.$1;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    backgroundColor: AppTheme.surfaceDark,
                    side: BorderSide(
                      color:
                          selected ? AppTheme.primaryRed : AppTheme.cardBorder,
                    ),
                    avatar: Icon(
                      item.$2,
                      size: 16,
                      color: selected ? Colors.white : AppTheme.primaryRed,
                    ),
                    label: Text(app.t(item.$1)),
                    selected: selected,
                    selectedColor: AppTheme.primaryRed,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : Colors.white70,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                    onSelected: (_) => setState(() => _incidentKey = item.$1),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 18),
          GestureDetector(
            onTapDown: (_) => _startHold(),
            onTapUp: (_) => _cancelHold(),
            onTapCancel: _cancelHold,
            child: SizedBox(
              width: 224,
              height: 224,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (isUnlocked)
                    AnimatedBuilder(
                      animation: _pulseCtrl,
                      builder: (_, __) {
                        final size = 165 + (_pulseCtrl.value * 58);
                        final opacity = (1 - _pulseCtrl.value) * 0.38;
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
                    width: 188,
                    height: 188,
                    child: CircularProgressIndicator(
                      value: _sending ? null : _holdProgress,
                      strokeWidth: 7,
                      backgroundColor: (isUnlocked
                              ? AppTheme.primaryRed
                              : Colors.grey.shade600)
                          .withValues(alpha: 0.16),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isUnlocked ? AppTheme.primaryRed : Colors.grey.shade500,
                      ),
                    ),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: 164,
                    height: 164,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: isUnlocked
                            ? const [AppTheme.primaryRed, AppTheme.darkRed]
                            : const [Color(0xFF334155), Color(0xFF1E293B)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      border: Border.all(
                        color: isUnlocked
                            ? Colors.redAccent.withValues(alpha: 0.6)
                            : AppTheme.cardBorder,
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color:
                              (isUnlocked ? AppTheme.primaryRed : Colors.black)
                                  .withValues(alpha: isUnlocked ? 0.5 : 0.35),
                          blurRadius: 32,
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
                              : Icons.videocam_off_rounded,
                          size: isUnlocked ? 48 : 38,
                          color: Colors.white,
                        ),
                        const SizedBox(height: 6),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            _sending
                                ? app.t('sending')
                                : (isUnlocked
                                    ? app.t('sos_hold')
                                    : app.t('sos_locked')),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 11.5,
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
          const SizedBox(height: 8),
          InkWell(
            onTap: _captureSosVideo,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              decoration: BoxDecoration(
                color: isUnlocked
                    ? AppTheme.accentGreen.withValues(alpha: 0.14)
                    : Colors.orange.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isUnlocked ? AppTheme.accentGreen : Colors.orange,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isUnlocked
                        ? Icons.check_circle_rounded
                        : Icons.videocam_rounded,
                    color: isUnlocked ? AppTheme.accentGreen : Colors.orange,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isUnlocked
                        ? app.t('video_recorded')
                        : app.t('record_live_video'),
                    style: TextStyle(
                      color: isUnlocked ? AppTheme.accentGreen : Colors.orange,
                      fontWeight: FontWeight.bold,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
          _buildLiveSosStatus(app),
          _urgentBloodBanner(app),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.08,
            children: [
              _quickCard(
                title: app.t('blood_donation'),
                badgeText: app.t('new_request_badge'),
                icon: Icons.water_drop_rounded,
                color: AppTheme.primaryRed,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const BloodScreen()),
                ),
              ),
              _quickCard(
                title: app.t('on_duty_pharmacy'),
                badgeText: app.t('open_now_badge'),
                icon: Icons.local_pharmacy_rounded,
                color: AppTheme.accentGreen,
                pillBadge: true,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ServicesScreen()),
                ),
              ),
              _quickCard(
                title: app.t('home_nurse'),
                badgeText: app.t('request_service_badge'),
                icon: Icons.medical_services_rounded,
                color: Colors.cyanAccent,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ServicesScreen()),
                ),
              ),
              _quickCard(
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
    );
  }
}
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/app_theme.dart';

class SafeTripScreen extends StatefulWidget {
  const SafeTripScreen({super.key});

  @override
  State<SafeTripScreen> createState() => _SafeTripScreenState();
}

class _SafeTripScreenState extends State<SafeTripScreen> {
  final _destCtrl = TextEditingController();
  int _selectedMinutes = 30;
  int _remainingSeconds = 0;
  Timer? _timer;
  bool _tripActive = false;

  static const _durations = [15, 30, 45, 60, 90];

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTrip() {
    setState(() {
      _tripActive = true;
      _remainingSeconds = _selectedMinutes * 60;
    });

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        _triggerAutoSos();
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  void _markSafe() {
    _timer?.cancel();
    setState(() {
      _tripActive = false;
      _remainingSeconds = 0;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('الحمدللە بە سەلامەتی گەیشتیت! کاتژمێری سەفەر ڕاگیرا.'),
      ),
    );
  }

  Future<void> _triggerAutoSos() async {
    setState(() => _tripActive = false);

    final prefs = await SharedPreferences.getInstance();
    final userName = prefs.getString('med_name') ?? 'هاووڵاتی ئاکرێ';
    final bloodType = prefs.getString('med_blood') ?? '-';
    final icePhone = prefs.getString('med_ice_phone') ?? '';

    double? lat;
    double? lng;
    String locText = 'شوێن دیاری نەکراوە';

    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      final pos = await Geolocator.getCurrentPosition();
      lat = pos.latitude;
      lng = pos.longitude;
      locText = '${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}';
    } catch (_) {}

    await FirebaseFirestore.instance.collection('sos_alerts').add({
      'userName': userName,
      'bloodType': bloodType,
      'icePhone': icePhone,
      'incidentType':
          'سەفەری سەلامەت (کات تەواوبوو - ${_destCtrl.text.trim().isEmpty ? 'ڕێگا' : _destCtrl.text.trim()})',
      'locationText': locText,
      'lat': lat,
      'lng': lng,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });

    if (mounted) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('SOS بە خۆکاری نێردرا!'),
          content: const Text(
            'کاتی سەفەرەکەت تەواوبوو و دوگمەی گەیشتنت دانەگرت؛ داواکاریی فریاکەوتن و شوێنی GPSەکەت بۆ تیمەکان نێردرا.',
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('باشە'),
            ),
          ],
        ),
      );
    }
  }

  String _formatTime(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('سەفەری سەلامەت (Safe Trip)')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: _tripActive
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.shield_rounded,
                    size: 72,
                    color: AppTheme.secondaryBlue,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _formatTime(_remainingSeconds),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 52,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryRed,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'ئەگەر پێش تەواوبوونی کاتەکە دوگمەی خوارەوە دانەگریت، خۆکارانە SOS و GPS دەنێردرێت.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 28),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade700,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    onPressed: _markSafe,
                    icon: const Icon(Icons.check_circle_rounded),
                    label: const Text(
                      'بە سەلامەتی گەیشتم',
                      style: TextStyle(fontSize: 17),
                    ),
                  ),
                ],
              )
            : ListView(
                children: [
                  const Text(
                    'کاتێک شەوانە یان بە تەنها سەفەر دەکەیت (بۆ نموونە ڕێگای ئاکرێ–دهۆک یان هەولێر)، کاتەکە دیاری بکە. ئەگەر لە کاتی خۆیدا نەگەیشتیت، ئەپەکە خۆکارانە فریاکەوتن ئاگادار دەکاتەوە.',
                    style: TextStyle(height: 1.6, color: Colors.grey),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _destCtrl,
                    decoration: const InputDecoration(
                      labelText: 'بەرەو کوێ دەچیت؟ (بۆ نموونە: دهۆک / هەولێر)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'ماوەی سەفەر (بە خولەک):',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: _durations
                        .map(
                          (m) => ChoiceChip(
                            label: Text('$m خولەک'),
                            selected: _selectedMinutes == m,
                            selectedColor: AppTheme.secondaryBlue,
                            labelStyle: TextStyle(
                              color: _selectedMinutes == m ? Colors.white : null,
                            ),
                            onSelected: (_) =>
                                setState(() => _selectedMinutes = m),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.secondaryBlue,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: _startTrip,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('دەستپێکردنی سەفەری سەلامەت'),
                  ),
                ],
              ),
      ),
    );
  }
}
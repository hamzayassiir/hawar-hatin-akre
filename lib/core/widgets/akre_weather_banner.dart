import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AkreWeatherBanner extends StatefulWidget {
  const AkreWeatherBanner({super.key});

  @override
  State<AkreWeatherBanner> createState() => _AkreWeatherBannerState();
}

class _AkreWeatherBannerState extends State<AkreWeatherBanner> {
  double? _temp;
  int? _code;

  @override
  void initState() {
    super.initState();
    _fetchWeather();
  }

  Future<void> _fetchWeather() async {
    try {
      final url = Uri.parse(
        'https://api.open-meteo.com/v1/forecast?latitude=36.7414&longitude=43.8933&current=temperature_2m,weather_code',
      );
      final res = await http.get(url);
      if (res.statusCode == 200 && mounted) {
        final current = jsonDecode(res.body)['current'];
        setState(() {
          _temp = (current['temperature_2m'] as num?)?.toDouble();
          _code = (current['weather_code'] as num?)?.toInt();
        });
      }
    } catch (_) {}
  }

  (IconData icon, Color color) _weatherVisual(int code) {
    if (code >= 71 && code <= 77 || code == 85 || code == 86) {
      return (Icons.ac_unit_rounded, Colors.lightBlue);
    }
    if (code >= 95) {
      return (Icons.thunderstorm_rounded, Colors.deepPurpleAccent);
    }
    if (code >= 51 && code <= 67 || code >= 80 && code <= 82) {
      return (Icons.umbrella_rounded, Colors.blueAccent);
    }
    if (code == 45 || code == 48) {
      return (Icons.foggy, Colors.blueGrey);
    }
    if (code >= 1 && code <= 3) {
      return (Icons.cloud_rounded, Colors.teal);
    }
    return (Icons.wb_sunny_rounded, Colors.amber.shade700);
  }

  @override
  Widget build(BuildContext context) {
    if (_temp == null || _code == null) return const SizedBox.shrink();
    final visual = _weatherVisual(_code!);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.08)
            : visual.$2.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: visual.$2.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(visual.$1, color: visual.$2, size: 16),
          const SizedBox(width: 5),
          Text(
            '${_temp!.round()}°C',
            textDirection: TextDirection.ltr,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12.5,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
        ],
      ),
    );
  }
}
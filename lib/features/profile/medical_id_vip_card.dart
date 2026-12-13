import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/theme/app_theme.dart';

class MedicalIdVipCard extends StatelessWidget {
  final String name;
  final String bloodType;
  final String allergies;
  final String icePhone;

  const MedicalIdVipCard({
    super.key,
    required this.name,
    required this.bloodType,
    required this.allergies,
    required this.icePhone,
  });

  @override
  Widget build(BuildContext context) {
    final qrData =
        'هاوار هاتن - ئاکرێ\nناو: $name\nخوێن: $bloodType\nنەخۆشی/هەستیاری: $allergies\nپەیوەندی بەپەلە: $icePhone';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E293B), Color(0xFF881337)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryRed.withValues(alpha: 0.28),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryRed,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        bloodType.isEmpty ? '-' : bloodType,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'کارتی پزیشکیی بەپەلە',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  name.isEmpty ? 'ناو تۆمار نەکراوە' : name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                if (allergies.isNotEmpty)
                  Text(
                    'تێبینی: $allergies',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.phone_in_talk_rounded,
                      color: Color(0xFF38BDF8),
                      size: 15,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      icePhone.isEmpty ? 'ژمارەی بەپەلە دانەنراوە' : icePhone,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        color: Color(0xFF38BDF8),
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: QrImageView(
              data: qrData,
              size: 82,
              padding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
  }
}
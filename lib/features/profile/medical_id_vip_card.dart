import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_theme.dart';

class MedicalIdVipCard extends StatelessWidget {
  final String name;
  final String bloodType;
  final String allergies;
  final String ownerPhone;
  final String icePhone;

  const MedicalIdVipCard({
    super.key,
    required this.name,
    required this.bloodType,
    required this.allergies,
    this.ownerPhone = '',
    required this.icePhone,
  });

  String _buildQrData(AppController app) {
    final cleanName = name.trim().isEmpty ? '-' : name.trim();
    final cleanBlood = bloodType.trim().isEmpty ? '-' : bloodType.trim();
    final cleanOwner = ownerPhone.trim().isEmpty ? '-' : ownerPhone.trim();
    final cleanIce = icePhone.trim().isEmpty ? '-' : icePhone.trim();
    final cleanAllergies = allergies.trim().isEmpty ? '-' : allergies.trim();

    return '${app.t('app_title')}\n'
        '${app.t('full_name_label')}: $cleanName\n'
        '${app.t('blood_group_label')}: $cleanBlood\n'
        '${app.t('owner_phone_short')}: $cleanOwner\n'
        'ICE: $cleanIce\n'
        '${app.t('note_label')}: $cleanAllergies';
  }

  void _showLargeQr(BuildContext context, AppController app, String qrData) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppTheme.surface(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.qr_code_2_rounded,
                    color: AppTheme.primaryRed,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      app.t('med_qr_title'),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: AppTheme.textPrimary(ctx),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.border(ctx)),
                ),
                child: QrImageView(
                  data: qrData,
                  size: 215,
                  padding: EdgeInsets.zero,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                name.trim().isEmpty ? app.t('name_not_set') : name.trim(),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: AppTheme.textPrimary(ctx),
                ),
              ),
              if (bloodType.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryRed.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    bloodType.trim(),
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      color: AppTheme.primaryRed,
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(app.t('close_btn')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _contactChip({
    required IconData icon,
    required String label,
    required String value,
    required String emptyText,
    required Color color,
  }) {
    final hasValue = value.trim().isNotEmpty;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: color.withValues(alpha: 0.28),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 5),
          Text(
            '$label: ',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          Flexible(
            child: Text(
              hasValue ? value.trim() : emptyText,
              textDirection: hasValue ? TextDirection.ltr : null,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: hasValue ? color : Colors.white54,
                fontWeight: hasValue ? FontWeight.w800 : FontWeight.w500,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final qrData = _buildQrData(app);
    final isDark = AppTheme.isDark(context);
    final hasName = name.trim().isNotEmpty;
    final hasAllergies = allergies.trim().isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryRed.withValues(alpha: isDark ? 0.30 : 0.20),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF0B1220),
                      Color(0xFF172136),
                      Color(0xFF7F1D3A),
                    ],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.14),
                    width: 1,
                  ),
                  borderRadius: BorderRadius.circular(26),
                ),
              ),
            ),
            PositionedDirectional(
              top: -45,
              start: -35,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.primaryRed.withValues(alpha: 0.18),
                ),
              ),
            ),
            PositionedDirectional(
              bottom: -55,
              end: -30,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.accentBlue.withValues(alpha: 0.12),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    AppTheme.primaryRed,
                                    AppTheme.darkRed,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppTheme.primaryRed
                                        .withValues(alpha: 0.4),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                              child: Text(
                                bloodType.trim().isEmpty
                                    ? '-'
                                    : bloodType.trim(),
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                app.t('urgent_med_card_title'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 13),
                        Text(
                          hasName ? name.trim() : app.t('name_not_set'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            height: 1.25,
                          ),
                        ),
                        if (hasAllergies) ...[
                          const SizedBox(height: 6),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 2),
                                child: Icon(
                                  Icons.warning_amber_rounded,
                                  size: 13.5,
                                  color: Colors.amberAccent,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  '${app.t('note_label')}: ${allergies.trim()}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11.5,
                                    height: 1.3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 11),
                        _contactChip(
                          icon: Icons.phone_android_rounded,
                          label: app.t('owner_phone_short'),
                          value: ownerPhone,
                          emptyText: app.t('not_set'),
                          color: AppTheme.accentGreen,
                        ),
                        const SizedBox(height: 6),
                        _contactChip(
                          icon: Icons.phone_in_talk_rounded,
                          label: 'ICE',
                          value: icePhone,
                          emptyText: app.t('not_set'),
                          color: AppTheme.accentBlue,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        onTap: () => _showLargeQr(context, app, qrData),
                        child: Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.25),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: QrImageView(
                            data: qrData,
                            size: 84,
                            padding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.zoom_in_rounded,
                            size: 12,
                            color: Colors.white60,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            app.t('zoom_in'),
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.white60,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
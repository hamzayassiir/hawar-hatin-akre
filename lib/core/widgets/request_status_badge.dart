import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../localization/app_localizations.dart';
import '../theme/app_theme.dart';

class RequestStatusBadge extends StatelessWidget {
  final String status;
  final String? acceptedByName;

  const RequestStatusBadge({
    super.key,
    required this.status,
    this.acceptedByName,
  });

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final isDark = AppTheme.isDark(context);

    final Color color;
    final IconData icon;
    final String label;

    if (status == 'completed') {
      color = AppTheme.accentGreen;
      icon = Icons.check_circle_rounded;
      label = app.t('status_completed');
    } else if (status == 'accepted') {
      color = AppTheme.accentBlue;
      icon = Icons.lock_rounded;
      final name = acceptedByName?.trim() ?? '';
      label = name.isNotEmpty
          ? '${app.t('status_accepted_badge')} \u2022 $name'
          : app.t('status_accepted_badge');
    } else {
      color = Colors.orangeAccent;
      icon = Icons.hourglass_top_rounded;
      label = app.t('status_pending');
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.14 : 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class RequestProgressSteps extends StatelessWidget {
  final String status;

  const RequestProgressSteps({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();

    final step2Active = status == 'accepted' || status == 'completed';
    final step3Active = status == 'completed';

    Widget step(String label, bool active, Color activeColor) {
      return Expanded(
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              height: 4,
              decoration: BoxDecoration(
                color: active ? activeColor : AppTheme.border(context),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? activeColor : AppTheme.textSecondary(context),
              ),
            ),
          ],
        ),
      );
    }

    return Row(
      children: [
        step(app.t('status_sent_step'), true, Colors.orangeAccent),
        const SizedBox(width: 6),
        step(app.t('status_accepted_step'), step2Active, AppTheme.accentBlue),
        const SizedBox(width: 6),
        step(app.t('status_completed'), step3Active, AppTheme.accentGreen),
      ],
    );
  }
}

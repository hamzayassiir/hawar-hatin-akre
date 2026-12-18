import 'package:flutter/material.dart';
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
    final (Color color, IconData icon, String label) = switch (status) {
      'accepted' => (
          AppTheme.accentBlue,
          Icons.lock_rounded,
          acceptedByName != null && acceptedByName!.isNotEmpty
              ? 'وەرگیراوە • $acceptedByName'
              : 'وەرگیراوە (قفڵکراوە)',
        ),
      'completed' => (
          AppTheme.accentGreen,
          Icons.check_circle_rounded,
          'تەواوبوو ✓',
        ),
      _ => (
          Colors.orangeAccent,
          Icons.schedule_rounded,
          'چاوەڕێی وەرگرتن...',
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 11.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// شریتی ٣ قۆناغیی مۆدێرن بۆ ناو کارتی داواکاری
class RequestProgressSteps extends StatelessWidget {
  final String status;

  const RequestProgressSteps({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final step = switch (status) {
      'completed' => 3,
      'accepted' => 2,
      _ => 1,
    };

    Widget dot(int idx, String title, Color activeColor) {
      final done = step >= idx;
      return Expanded(
        child: Column(
          children: [
            Container(
              height: 4,
              decoration: BoxDecoration(
                color: done ? activeColor : AppTheme.cardBorder,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              title,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: done ? FontWeight.w700 : FontWeight.w500,
                color: done ? activeColor : Colors.white38,
              ),
            ),
          ],
        ),
      );
    }

    return Row(
      children: [
        dot(1, 'نێردرا', Colors.orangeAccent),
        const SizedBox(width: 6),
        dot(2, 'وەرگیرا', AppTheme.accentBlue),
        const SizedBox(width: 6),
        dot(3, 'تەواوبوو', AppTheme.accentGreen),
      ],
    );
  }
}
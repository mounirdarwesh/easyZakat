import 'package:flutter/material.dart';
import '../data/models/enums.dart';
import '../l10n/app_localizations.dart';
import '../l10n/l10n_extensions.dart';

/// Status badge widget showing entry status with appropriate color
class StatusBadge extends StatelessWidget {
  final EntryStatus status;

  const StatusBadge({super.key, required this.status});

  Color _getColor() {
    switch (status) {
      case EntryStatus.due:
        return const Color(0xFFEF4444); // Red
      case EntryStatus.soon:
        return const Color(0xFFF59E0B); // Orange
      case EntryStatus.notDue:
        return const Color(0xFF64748B); // Gray
      case EntryStatus.partiallyPaid:
        return const Color(0xFFD97706); // Amber
      case EntryStatus.paid:
        return const Color(0xFF22C55E); // Green
    }
  }

  IconData _getIcon() {
    switch (status) {
      case EntryStatus.due:
        return Icons.warning_rounded;
      case EntryStatus.soon:
        return Icons.schedule_rounded;
      case EntryStatus.notDue:
        return Icons.calendar_today_rounded;
      case EntryStatus.partiallyPaid:
        return Icons.hourglass_bottom_rounded;
      case EntryStatus.paid:
        return Icons.check_circle_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _getColor();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_getIcon(), size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            AppLocalizations.of(context)!.statusLabel(status),
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

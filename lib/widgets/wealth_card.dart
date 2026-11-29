import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/models/wealth_entry.dart';
import '../data/models/enums.dart';
import 'status_badge.dart';
import '../services/zakat_calculator.dart';
import '../l10n/app_localizations.dart';
import '../l10n/l10n_extensions.dart';

/// Card widget for displaying a wealth entry
class WealthCard extends StatelessWidget {
  final WealthEntry entry;
  final VoidCallback? onTap;
  final VoidCallback? onMarkPaid;

  /// "Due soon" window in days, from settings
  final int reminderDays;
  final VoidCallback? onUpdateBalance;

  const WealthCard({
    super.key,
    required this.entry,
    this.onTap,
    this.onMarkPaid,
    this.reminderDays = ZakatCalculator.defaultReminderDays,
    this.onUpdateBalance,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateFormat = DateFormat('dd MMM yyyy');
    final l10n = AppLocalizations.of(context)!;
    final status = entry.getStatus(DateTime.now(), reminderDays: reminderDays);

    return Card(
      elevation: 1,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Name and Type
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      entry.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      l10n.wealthTypeLabel(entry.type),
                      style: TextStyle(
                        color: theme.colorScheme.onPrimaryContainer,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Current Balance
              Text(
                '${entry.currency.symbol}${entry.currentBalance.toStringAsFixed(2)}',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace',
                ),
              ),
              const SizedBox(height: 4),

              // Last Updated
              Text(
                '${l10n.lastUpdated}: ${dateFormat.format(entry.lastUpdated)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 8),

              // Hawl Date and Zakat
              Row(
                children: [
                  Icon(Icons.event, size: 16, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
                  const SizedBox(width: 4),
                  Text(
                    '${l10n.hawl}: ${dateFormat.format(entry.hawlDate)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${l10n.zakat}: ${entry.currency.symbol}${entry.zakatAmount.toStringAsFixed(2)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: const Color(0xFFF59E0B),
                      fontWeight: FontWeight.w600,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Status and Actions
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  StatusBadge(status: status),
                  Row(
                    children: [
                      if (onUpdateBalance != null)
                        TextButton.icon(
                          onPressed: onUpdateBalance,
                          icon: const Icon(Icons.sync, size: 16),
                          label: Text(l10n.update),
                          style: TextButton.styleFrom(
                            foregroundColor: theme.colorScheme.primary,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          ),
                        ),
                      if (status != EntryStatus.paid && onMarkPaid != null)
                        TextButton.icon(
                          onPressed: onMarkPaid,
                          icon: const Icon(Icons.check, size: 16),
                          label: Text(l10n.markPaid),
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFF22C55E),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          ),
                        ),
                      if (status == EntryStatus.paid && entry.paidAt != null)
                        Text(
                          l10n.paidOn(dateFormat.format(entry.paidAt!)),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: const Color(0xFF22C55E),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                    ],
                  ),
                ],
              ),

              // Notes if available
              if (entry.notes != null && entry.notes!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.note, size: 14, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          entry.notes!,
                          style: theme.textTheme.bodySmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

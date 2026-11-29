import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/models/wealth_entry.dart';
import '../services/zakat_calculator.dart';
import '../l10n/app_localizations.dart';
import '../l10n/l10n_extensions.dart';
import 'status_badge.dart';
import 'zakat_status_section.dart';

/// Card widget for displaying a wealth entry
class WealthCard extends StatelessWidget {
  final WealthEntry entry;
  final VoidCallback? onTap;

  /// Opens the payment sheet
  final VoidCallback? onPay;

  /// Opens the payment history
  final VoidCallback? onPaymentHistory;

  /// "Due soon" window in days, from settings
  final int reminderDays;
  final VoidCallback? onUpdateBalance;

  const WealthCard({
    super.key,
    required this.entry,
    this.onTap,
    this.onPay,
    this.onPaymentHistory,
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

              // Hawl, zakat, payment progress and actions
              ZakatStatusSection(
                entry: entry,
                status: status,
                currencySymbol: entry.currency.symbol,
                onPay: onPay,
                onPaymentHistory: onPaymentHistory,
                leading: StatusBadge(status: status),
                leadingActions: [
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

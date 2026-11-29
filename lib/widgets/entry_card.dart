import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/models/income_entry.dart';
import '../services/zakat_calculator.dart';
import '../l10n/app_localizations.dart';
import '../l10n/l10n_extensions.dart';
import 'status_badge.dart';
import 'zakat_status_section.dart';

/// Card widget for displaying a monthly income category
class EntryCard extends StatelessWidget {
  final IncomeEntry entry;
  final VoidCallback? onTap;

  /// Opens the payment sheet
  final VoidCallback? onPay;

  /// Opens the payment history
  final VoidCallback? onPaymentHistory;

  /// "Due soon" window in days, from settings
  final int reminderDays;

  const EntryCard({
    super.key,
    required this.entry,
    this.onTap,
    this.onPay,
    this.onPaymentHistory,
    this.reminderDays = ZakatCalculator.defaultReminderDays,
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
              // Header: Month Name
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_month,
                        size: 20,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        l10n.monthName(entry.monthNumber),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  StatusBadge(status: status),
                ],
              ),
              const SizedBox(height: 12),

              // Balance
              Text(
                '${entry.currency.symbol}${entry.currentBalance.toStringAsFixed(2)}',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace',
                ),
              ),
              const SizedBox(height: 4),

              // Last Updated
              Row(
                children: [
                  Icon(Icons.update, size: 14, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
                  const SizedBox(width: 4),
                  Text(
                    '${l10n.lastUpdated}: ${dateFormat.format(entry.lastUpdated)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Hawl, zakat, payment progress and actions
              ZakatStatusSection(
                entry: entry,
                status: status,
                currencySymbol: entry.currency.symbol,
                onPay: onPay,
                onPaymentHistory: onPaymentHistory,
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

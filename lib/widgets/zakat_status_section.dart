import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/models/enums.dart';
import '../data/models/zakat_summary.dart';
import '../l10n/app_localizations.dart';

/// The zakat part of an income or wealth card: next hawl date, what is owed
/// or estimated, payment progress, and the pay and history actions.
class ZakatStatusSection extends StatelessWidget {
  final ZakatTrackable entry;
  final EntryStatus status;
  final String currencySymbol;

  /// Opens the payment sheet
  final VoidCallback? onPay;

  /// Opens the payment history
  final VoidCallback? onPaymentHistory;

  /// Extra actions shown before the pay button
  final List<Widget> leadingActions;

  /// Shown at the start of the action row
  final Widget? leading;

  const ZakatStatusSection({
    super.key,
    required this.entry,
    required this.status,
    required this.currencySymbol,
    this.onPay,
    this.onPaymentHistory,
    this.leadingActions = const [],
    this.leading,
  });

  String _money(double amount) => '$currencySymbol${amount.toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final dateFormat = DateFormat('dd MMM yyyy');

    final openCycles = entry.openCycles;
    final owes = openCycles.isNotEmpty;
    final paidTowardsOpen = entry.openZakatPaid;
    final lastPaidAt = entry.lastPaidAt;

    // Paying is offered while something is owed, and ahead of the hawl while
    // money is held. A settled entry waits for its next hawl to come close.
    final canPay = owes || (entry.currentBalance > 0 && status != EntryStatus.paid);

    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.7);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.event, size: 16, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
            const SizedBox(width: 4),
            Text(
              '${l10n.hawl}: ${dateFormat.format(entry.hawlDate)}',
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
            const Spacer(),
            Text(
              owes
                  ? '${l10n.zakatDue}: ${_money(entry.outstandingZakat)}'
                  : '${l10n.zakatEstimate}: ${_money(entry.zakatAmount)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: owes ? const Color(0xFFEF4444) : const Color(0xFFF59E0B),
                fontWeight: FontWeight.w600,
                fontFamily: 'monospace',
              ),
            ),
          ],
        ),

        if (owes && paidTowardsOpen > 0) ...[
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (paidTowardsOpen / entry.openZakatDue).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFF59E0B)),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.paidOfTotal(_money(paidTowardsOpen), _money(entry.openZakatDue)),
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
          ),
        ],

        if (openCycles.length > 1) ...[
          const SizedBox(height: 4),
          Text(
            l10n.hawlsOutstanding(openCycles.length.toString()),
            style: theme.textTheme.bodySmall?.copyWith(
              color: const Color(0xFFEF4444),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 12),

        Row(
          children: [
            if (leading != null) leading!,
            const Spacer(),
            if (status == EntryStatus.paid && lastPaidAt != null)
              Text(
                l10n.paidOn(dateFormat.format(lastPaidAt)),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF22C55E),
                  fontWeight: FontWeight.w500,
                ),
              ),
            if (entry.hasPayments && onPaymentHistory != null)
              IconButton(
                onPressed: onPaymentHistory,
                icon: const Icon(Icons.receipt_long_outlined, size: 20),
                tooltip: l10n.paymentHistory,
                visualDensity: VisualDensity.compact,
              ),
            ...leadingActions,
            if (canPay && onPay != null)
              TextButton.icon(
                onPressed: onPay,
                icon: Icon(paidTowardsOpen > 0 ? Icons.add : Icons.payments_outlined, size: 16),
                label: Text(paidTowardsOpen > 0 ? l10n.payMore : l10n.payZakat),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF22C55E),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

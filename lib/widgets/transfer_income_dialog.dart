import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/models/income_entry.dart';
import '../data/models/wealth_entry.dart';
import '../l10n/app_localizations.dart';
import '../l10n/l10n_extensions.dart';

/// Dialog for transferring income to a bank account when marking zakat as paid
class TransferIncomeDialog extends StatefulWidget {
  final IncomeEntry incomeEntry;
  final List<WealthEntry> bankAccounts;
  final Function(String bankAccountId) onTransfer;
  final VoidCallback onSkip;

  const TransferIncomeDialog({
    super.key,
    required this.incomeEntry,
    required this.bankAccounts,
    required this.onTransfer,
    required this.onSkip,
  });

  @override
  State<TransferIncomeDialog> createState() => _TransferIncomeDialogState();
}

class _TransferIncomeDialogState extends State<TransferIncomeDialog> {
  String? _selectedBankId;

  @override
  void initState() {
    super.initState();
    // Pre-select first bank account if available
    if (widget.bankAccounts.isNotEmpty) {
      _selectedBankId = widget.bankAccounts.first.id;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final currencyFormat = NumberFormat.currency(symbol: widget.incomeEntry.currency.symbol);

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 24,
        right: 24,
        top: 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Icon(
                Icons.account_balance,
                color: theme.colorScheme.primary,
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.transferIncomeToBank,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      l10n.addIncomeToBank,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Income Amount Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: theme.colorScheme.primary.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.incomeAmount,
                      style: theme.textTheme.labelSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.monthName(widget.incomeEntry.monthNumber),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
                Text(
                  currencyFormat.format(widget.incomeEntry.currentBalance),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Bank Account Selection
          if (widget.bankAccounts.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.errorContainer.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: theme.colorScheme.error,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.noBankAccounts,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            Text(
              l10n.selectBankAccount,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                border: Border.all(
                  color: theme.colorScheme.outline.withValues(alpha: 0.5),
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedBankId,
                  isExpanded: true,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  borderRadius: BorderRadius.circular(12),
                  items: widget.bankAccounts.map((bank) {
                    final bankCurrency = NumberFormat.currency(symbol: bank.currency.symbol);
                    final isCurrencyMatch = bank.currency == widget.incomeEntry.currency;

                    return DropdownMenuItem<String>(
                      value: bank.id,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  bank.name,
                                  style: theme.textTheme.bodyLarge,
                                ),
                              ),
                              if (!isCurrencyMatch)
                                Chip(
                                  label: Text(
                                    l10n.differentCurrency,
                                    style: theme.textTheme.labelSmall,
                                  ),
                                  backgroundColor: theme.colorScheme.warningContainer,
                                  side: BorderSide.none,
                                  padding: EdgeInsets.zero,
                                  visualDensity: VisualDensity.compact,
                                ),
                            ],
                          ),
                          Text(
                            '${l10n.balance}: ${bankCurrency.format(bank.currentBalance)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedBankId = value;
                    });
                  },
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),

          // Action Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: widget.onSkip,
                child: Text(l10n.skipTransfer),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: widget.bankAccounts.isEmpty || _selectedBankId == null
                    ? null
                    : () {
                        widget.onTransfer(_selectedBankId!);
                      },
                icon: const Icon(Icons.check),
                label: Text(l10n.transferAndMarkPaid),
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

extension on ColorScheme {
  Color get warningContainer => const Color(0xFFFEF3C7);
}

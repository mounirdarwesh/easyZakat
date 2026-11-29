import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../data/models/enums.dart';
import '../providers/providers.dart';
import '../l10n/app_localizations.dart';
import '../l10n/l10n_extensions.dart';

/// Dialog for adding income to a monthly category
class AddMonthlyIncomeDialog extends ConsumerStatefulWidget {
  const AddMonthlyIncomeDialog({super.key});

  @override
  ConsumerState<AddMonthlyIncomeDialog> createState() => _AddMonthlyIncomeDialogState();
}

class _AddMonthlyIncomeDialogState extends ConsumerState<AddMonthlyIncomeDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();

  int _selectedMonth = DateTime.now().month; // Default to current month
  EntryType _selectedType = EntryType.salary; // Default to salary
  Currency _selectedCurrency = Currency.eur;
  DateTime _selectedDate = DateTime.now(); // Default to today

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  List<String> _getMonthNames(AppLocalizations l10n) {
    return [
      l10n.january,
      l10n.february,
      l10n.march,
      l10n.april,
      l10n.may,
      l10n.june,
      l10n.july,
      l10n.august,
      l10n.september,
      l10n.october,
      l10n.november,
      l10n.december,
    ];
  }

  IconData _getTypeIcon(EntryType type) {
    switch (type) {
      case EntryType.salary:
        return Icons.work;
      case EntryType.gift:
        return Icons.card_giftcard;
      case EntryType.profit:
        return Icons.trending_up;
      case EntryType.rent:
        return Icons.home;
      case EntryType.investment:
        return Icons.savings;
      case EntryType.other:
        return Icons.more_horiz;
    }
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amountController.text);
    if (amount == null) return;

    // Capture context-dependent values before async operations
    final navigator = Navigator.of(context);
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context)!;

    final settings = await ref.read(settingsProvider.future);

    try {
      await ref.read(entriesNotifierProvider.notifier).addIncomeToMonth(
        monthNumber: _selectedMonth,
        type: _selectedType,
        amount: amount,
        currency: _selectedCurrency,
        hawlDays: settings.hawlDays,
        receivedDate: _selectedDate,
        notes: _notesController.text.isEmpty ? null : _notesController.text,
      );

      if (mounted) {
        navigator.pop();
        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: Text(l10n.depositAdded),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final monthNames = _getMonthNames(l10n);

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        left: 24,
        right: 24,
        top: 24,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Text(
              l10n.addMonthlyIncome,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.monthlyIncomeExplainer,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 24),

            // Month Selector
            Text(
              l10n.selectMonth,
              style: theme.textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                border: Border.all(
                  color: theme.colorScheme.outline.withValues(alpha: 0.5),
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  value: _selectedMonth,
                  isExpanded: true,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  borderRadius: BorderRadius.circular(12),
                  items: List.generate(12, (index) {
                    final monthNumber = index + 1;
                    final monthName = monthNames[index];
                    final isCurrent = monthNumber == DateTime.now().month;

                    return DropdownMenuItem<int>(
                      value: monthNumber,
                      child: Row(
                        children: [
                          Text(
                            monthName,
                            style: theme.textTheme.bodyLarge,
                          ),
                          if (isCurrent) ...[
                            const SizedBox(width: 8),
                            Chip(
                              label: Text(
                                l10n.dueNow,
                                style: theme.textTheme.labelSmall,
                              ),
                              backgroundColor: theme.colorScheme.primaryContainer,
                              side: BorderSide.none,
                              padding: EdgeInsets.zero,
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ],
                      ),
                    );
                  }),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedMonth = value;
                      });
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Type Selector
            Text(
              'Income Type',
              style: theme.textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                border: Border.all(
                  color: theme.colorScheme.outline.withValues(alpha: 0.5),
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<EntryType>(
                  value: _selectedType,
                  isExpanded: true,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  borderRadius: BorderRadius.circular(12),
                  items: EntryType.values.map((type) {
                    return DropdownMenuItem<EntryType>(
                      value: type,
                      child: Row(
                        children: [
                          Icon(
                            _getTypeIcon(type),
                            size: 18,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            l10n.entryTypeLabel(type),
                            style: theme.textTheme.bodyLarge,
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedType = value;
                      });
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Date Selector
            Row(
              children: [
                Text(
                  'Date',
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: _selectDate,
                  icon: const Icon(Icons.calendar_today, size: 18),
                  tooltip: 'Select date',
                  visualDensity: VisualDensity.compact,
                ),
                const Spacer(),
                Text(
                  DateFormat.yMMMd().format(_selectedDate),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Amount Field
            Text(
              l10n.incomeAmount,
              style: theme.textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Currency Selector
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: theme.colorScheme.outline.withValues(alpha: 0.5),
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<Currency>(
                      value: _selectedCurrency,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      borderRadius: BorderRadius.circular(12),
                      items: Currency.values.map((currency) {
                        return DropdownMenuItem<Currency>(
                          value: currency,
                          child: Text(
                            currency.symbol,
                            style: theme.textTheme.bodyLarge,
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _selectedCurrency = value;
                          });
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Amount Input
                Expanded(
                  child: TextFormField(
                    controller: _amountController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                    ],
                    decoration: InputDecoration(
                      hintText: '0.00',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter an amount';
                      }
                      final amount = double.tryParse(value);
                      if (amount == null || amount <= 0) {
                        return 'Please enter a valid amount';
                      }
                      return null;
                    },
                    autofocus: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Notes Field
            Text(
              l10n.notesOptional,
              style: theme.textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _notesController,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'e.g., January 2025 salary savings',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Action Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.cancel),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: _handleSubmit,
                  icon: const Icon(Icons.add),
                  label: Text(l10n.addIncome),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

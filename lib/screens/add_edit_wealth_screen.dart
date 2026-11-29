import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../providers/providers.dart';
import '../data/models/enums.dart';
import '../services/zakat_calculator.dart';
import '../l10n/app_localizations.dart';
import '../l10n/l10n_extensions.dart';

class AddEditWealthScreen extends ConsumerStatefulWidget {
  const AddEditWealthScreen({super.key});

  @override
  ConsumerState<AddEditWealthScreen> createState() => _AddEditWealthScreenState();
}

class _AddEditWealthScreenState extends ConsumerState<AddEditWealthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _balanceController = TextEditingController();
  final _notesController = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  WealthType _selectedType = WealthType.bankAccount;
  Currency _selectedCurrency = Currency.eur;

  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
    });

    try {
      final balance = double.parse(_balanceController.text);
      final settingsRepository = ref.read(settingsRepositoryProvider);
      final settings = await settingsRepository.getSettings();

      await ref.read(wealthNotifierProvider.notifier).addEntry(
            name: _nameController.text,
            type: _selectedType,
            currentBalance: balance,
            currency: _selectedCurrency,
            dateAcquired: _selectedDate,
            hawlDays: settings.hawlDays,
            notes: _notesController.text.isEmpty ? null : _notesController.text,
          );

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Wealth asset added successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final dateFormat = DateFormat('dd MMM yyyy');
    final settingsAsync = ref.watch(settingsProvider);

    // Calculate preview values
    final balance = double.tryParse(_balanceController.text) ?? 0;
    final zakatAmount = ZakatCalculator.calculateZakat(balance);
    final hawlDate = settingsAsync.when(
      data: (settings) => ZakatCalculator.calculateHawlDate(_selectedDate, settings.hawlDays),
      loading: () => ZakatCalculator.calculateHawlDate(_selectedDate, 354),
      error: (error, stackTrace) => ZakatCalculator.calculateHawlDate(_selectedDate, 354),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Wealth Asset'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Asset Name
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Asset Name',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.label),
                    hintText: 'e.g., Bank of America Checking',
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter an asset name';
                    }
                    return null;
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Date Acquired
            Card(
              child: ListTile(
                leading: const Icon(Icons.calendar_today),
                title: const Text('Date Acquired'),
                subtitle: Text(dateFormat.format(_selectedDate)),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () => _selectDate(context),
              ),
            ),
            const SizedBox(height: 16),

            // Type Selector
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Asset Type',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: WealthType.values.map((type) {
                        final isSelected = _selectedType == type;
                        return ChoiceChip(
                          label: Text(l10n.wealthTypeLabel(type)),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              _selectedType = type;
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Balance Input
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Current Balance',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        // Currency Selector
                        DropdownButton<Currency>(
                          value: _selectedCurrency,
                          items: Currency.values.map((currency) {
                            return DropdownMenuItem(
                              value: currency,
                              child: Text('${currency.symbol} ${currency.code}'),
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
                        const SizedBox(width: 16),
                        // Balance Input
                        Expanded(
                          child: TextFormField(
                            controller: _balanceController,
                            decoration: const InputDecoration(
                              labelText: 'Balance',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.account_balance_wallet),
                            ),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
                            ],
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter a balance';
                              }
                              final balance = double.tryParse(value);
                              if (balance == null || balance < 0) {
                                return 'Please enter a valid balance';
                              }
                              return null;
                            },
                            onChanged: (value) {
                              setState(() {}); // Rebuild to update preview
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Notes
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: TextFormField(
                  controller: _notesController,
                  decoration: const InputDecoration(
                    labelText: 'Notes (Optional)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.note),
                  ),
                  maxLines: 3,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Preview Card
            if (balance > 0)
              Card(
                color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.info_outline, color: theme.colorScheme.primary, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'Calculation Preview',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      _buildPreviewRow('Hawl Date (354 days)', dateFormat.format(hawlDate)),
                      const SizedBox(height: 8),
                      _buildPreviewRow(
                        'Zakat Amount (2.5%)',
                        '${_selectedCurrency.symbol}${zakatAmount.toStringAsFixed(2)}',
                        valueColor: const Color(0xFFF59E0B),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 24),

            // Submit Button
            FilledButton.icon(
              onPressed: _isSubmitting ? null : _submitForm,
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              label: Text(_isSubmitting ? 'Adding...' : 'Add Asset'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.all(16),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewRow(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: valueColor,
                fontFamily: 'monospace',
              ),
        ),
      ],
    );
  }
}

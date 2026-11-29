import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../data/models/zakat_cycle.dart';
import '../l10n/app_localizations.dart';

/// Bottom sheet for recording a full or partial zakat payment
class PaymentDialog extends StatefulWidget {
  final String title;
  final String currencySymbol;

  /// Zakat owed for the hawls being paid, before any payment
  final double totalZakat;

  /// Already paid towards them
  final double alreadyPaid;

  /// Set when no hawl has passed yet and the payment is made ahead of time
  final DateTime? earlyForHawl;

  /// Records the payment. Throwing shows the error and keeps the sheet open.
  final Future<void> Function(double amount, String? notes) onPayment;

  const PaymentDialog({
    super.key,
    required this.title,
    required this.currencySymbol,
    required this.totalZakat,
    required this.alreadyPaid,
    required this.onPayment,
    this.earlyForHawl,
  });

  @override
  State<PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<PaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  bool _isSubmitting = false;

  double get _remaining {
    final left = widget.totalZakat - widget.alreadyPaid;
    return left > 0 ? left : 0;
  }

  @override
  void initState() {
    super.initState();
    _amountController.text = _remaining.toStringAsFixed(2);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _setQuickAmount(double fraction) {
    _amountController.text = (_remaining * fraction).toStringAsFixed(2);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final amount = double.tryParse(_amountController.text);
    if (amount == null) return;

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _isSubmitting = true);
    try {
      await widget.onPayment(
        amount,
        _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      );
      if (mounted) navigator.pop(true);
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('$e'), backgroundColor: Colors.red),
      );
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final earlyForHawl = widget.earlyForHawl;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        left: 24,
        right: 24,
        top: 24,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.payZakat,
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(widget.title, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 16),

              // What is owed
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    _summaryRow(theme, l10n.totalZakat, widget.totalZakat),
                    const SizedBox(height: 8),
                    _summaryRow(theme, l10n.alreadyPaid, widget.alreadyPaid),
                    const Divider(height: 16),
                    _summaryRow(
                      theme,
                      l10n.remaining,
                      _remaining,
                      bold: true,
                      color: theme.colorScheme.primary,
                    ),
                  ],
                ),
              ),

              if (earlyForHawl != null) ...[
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, size: 16, color: theme.colorScheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.payingEarly(DateFormat('dd MMM yyyy').format(earlyForHawl)),
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 20),

              Text(l10n.quickSelect, style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final (label, fraction) in const [('25%', 0.25), ('50%', 0.5), ('75%', 0.75)]) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _setQuickAmount(fraction),
                        style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                        child: Text(label),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: FilledButton(
                      onPressed: () => _setQuickAmount(1),
                      style: FilledButton.styleFrom(padding: EdgeInsets.zero),
                      child: Text(l10n.fullAmount),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                decoration: InputDecoration(
                  labelText: l10n.paymentAmount,
                  prefixText: widget.currencySymbol,
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) return l10n.enterAmount;
                  final amount = double.tryParse(value);
                  if (amount == null || amount <= 0) return l10n.amountMustBePositive;
                  if (amount > _remaining + ZakatCycle.tolerance) {
                    return l10n.amountExceedsRemaining;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _notesController,
                maxLines: 2,
                decoration: InputDecoration(labelText: l10n.notesOptional),
              ),
              const SizedBox(height: 24),

              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(false),
                    child: Text(l10n.cancel),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: _isSubmitting ? null : _submit,
                    icon: const Icon(Icons.payments_outlined),
                    label: Text(l10n.recordPayment),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryRow(
    ThemeData theme,
    String label,
    double amount, {
    bool bold = false,
    Color? color,
  }) {
    final style = theme.textTheme.bodyMedium?.copyWith(
      fontWeight: bold ? FontWeight.bold : null,
      color: color,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: style),
        Text('${widget.currencySymbol}${amount.toStringAsFixed(2)}', style: style),
      ],
    );
  }
}

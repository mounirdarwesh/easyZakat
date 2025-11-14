import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/providers.dart';
import '../data/models/enums.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(settingsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: settingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (settings) => ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            // Zakat Calculation Section
            _buildSectionHeader(context, 'Zakat Calculation'),
            _buildSettingTile(
              context: context,
              icon: Icons.calendar_today_outlined,
              title: 'Hawl Period (Days)',
              subtitle: '${settings.hawlDays} days',
              trailing: Icon(Icons.chevron_right, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
              onTap: () => _showHawlDaysDialog(context, ref, settings.hawlDays),
            ),
            _buildSettingTile(
              context: context,
              icon: Icons.attach_money_outlined,
              title: 'Default Currency',
              subtitle: '${settings.defaultCurrency.name} (${settings.defaultCurrency.symbol})',
              trailing: Icon(Icons.chevron_right, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
              onTap: () => _showCurrencyDialog(context, ref, settings.defaultCurrency),
            ),
            _buildDivider(),

            // Reminders Section
            _buildSectionHeader(context, 'Reminders'),
            _buildSettingTile(
              context: context,
              icon: Icons.notifications_outlined,
              title: 'Reminder Days Before',
              subtitle: '${settings.reminderDaysBefore} days before hawl date',
              trailing: Icon(Icons.chevron_right, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
              onTap: () => _showReminderDaysDialog(context, ref, settings.reminderDaysBefore),
            ),
            _buildDivider(),

            // Calendar Section
            _buildSectionHeader(context, 'Calendar'),
            _buildSwitchTile(
              context: context,
              icon: Icons.calendar_month_outlined,
              title: 'Use Hijri Calendar',
              subtitle: 'Display dates in Islamic calendar',
              value: settings.useHijriCalendar,
              onChanged: (value) async {
                final updatedSettings = settings.copyWith(useHijriCalendar: value);
                await ref.read(settingsRepositoryProvider).updateSettings(updatedSettings);
                ref.invalidate(settingsProvider);
              },
            ),
            _buildDivider(),

            // Income Transfer Section
            _buildSectionHeader(context, 'Income Management'),
            _buildSwitchTile(
              context: context,
              icon: Icons.account_balance_outlined,
              title: 'Auto-transfer to Bank',
              subtitle: 'Prompt to add income to bank account when marking zakat as paid',
              value: settings.autoTransferIncomeToBank,
              onChanged: (value) async {
                final updatedSettings = settings.copyWith(autoTransferIncomeToBank: value);
                await ref.read(settingsRepositoryProvider).updateSettings(updatedSettings);
                ref.invalidate(settingsProvider);
              },
            ),
            _buildDivider(),

            // About Section
            _buildSectionHeader(context, 'About'),
            _buildSettingTile(
              context: context,
              icon: Icons.info_outline,
              title: 'App Version',
              subtitle: '2.0.0',
              onTap: null,
            ),
            _buildSettingTile(
              context: context,
              icon: Icons.description_outlined,
              title: 'About Zakat',
              subtitle: 'Learn about zakat calculation',
              trailing: Icon(Icons.chevron_right, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
              onTap: () => _showAboutZakatDialog(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return const Divider(height: 1, indent: 16, endIndent: 16);
  }

  Widget _buildSettingTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: theme.colorScheme.primary, size: 24),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle),
      trailing: trailing,
      onTap: onTap,
      enabled: onTap != null,
    );
  }

  Widget _buildSwitchTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final theme = Theme.of(context);
    return SwitchListTile(
      secondary: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: theme.colorScheme.primary, size: 24),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle),
      value: value,
      onChanged: onChanged,
    );
  }

  void _showHawlDaysDialog(BuildContext context, WidgetRef ref, int currentValue) {
    final controller = TextEditingController(text: currentValue.toString());
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hawl Period'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Enter the number of days in a hawl period (lunar year is 354 days):'),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Days',
                border: OutlineInputBorder(),
                suffixText: 'days',
              ),
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final days = int.tryParse(controller.text);
              if (days != null && days > 0) {
                await ref.read(settingsRepositoryProvider).updateHawlDays(days);
                ref.invalidate(settingsProvider);
                if (context.mounted) Navigator.pop(context);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showCurrencyDialog(BuildContext context, WidgetRef ref, Currency currentCurrency) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Default Currency'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: Currency.values.map((currency) {
            final isSelected = currentCurrency == currency;
            return InkWell(
              onTap: () async {
                await ref.read(settingsRepositoryProvider).updateDefaultCurrency(currency);
                ref.invalidate(settingsProvider);
                if (context.mounted) Navigator.pop(context);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                child: Row(
                  children: [
                    Icon(
                      isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                      color: isSelected ? Theme.of(context).colorScheme.primary : null,
                    ),
                    const SizedBox(width: 16),
                    Text(
                      '${currency.name} (${currency.symbol})',
                      style: TextStyle(
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showReminderDaysDialog(BuildContext context, WidgetRef ref, int currentValue) {
    final controller = TextEditingController(text: currentValue.toString());
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reminder Days Before'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Show "Due Soon" status this many days before hawl date:'),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Days',
                border: OutlineInputBorder(),
                suffixText: 'days',
              ),
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final days = int.tryParse(controller.text);
              if (days != null && days > 0) {
                await ref.read(settingsRepositoryProvider).updateReminderDays(days);
                ref.invalidate(settingsProvider);
                if (context.mounted) Navigator.pop(context);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showAboutZakatDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('About Zakat'),
        content: const SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'What is Zakat?',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              SizedBox(height: 8),
              Text(
                'Zakat is one of the Five Pillars of Islam. It is a mandatory charitable contribution, calculated as 2.5% of a Muslim\'s total savings and wealth above a minimum amount known as nisab.',
              ),
              SizedBox(height: 16),
              Text(
                'Hawl Period',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              SizedBox(height: 8),
              Text(
                'Zakat becomes obligatory after wealth has been in one\'s possession for a lunar year (hawl), which is 354 days.',
              ),
              SizedBox(height: 16),
              Text(
                'Calculation',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              SizedBox(height: 8),
              Text(
                'Zakat = 2.5% × (Total Wealth Above Nisab)\n\nThis app helps you track both income and wealth assets, calculating zakat for each item individually based on its own hawl cycle.',
              ),
              SizedBox(height: 16),
              Text(
                'Nisab Threshold',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              SizedBox(height: 8),
              Text(
                '• Gold: 85 grams\n• Silver: 595 grams',
              ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

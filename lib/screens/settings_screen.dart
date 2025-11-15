import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/providers.dart';
import '../data/models/enums.dart';
import '../l10n/app_localizations.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(settingsProvider);
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: Text(
          l10n.settings,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: settingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (settings) => ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            // Zakat Calculation Section
            _buildSectionHeader(context, l10n.zakatCalculation),
            _buildSettingTile(
              context: context,
              icon: Icons.calendar_today_outlined,
              title: l10n.hawlPeriodDays,
              subtitle: '${settings.hawlDays} ${l10n.days}',
              trailing: Icon(Icons.chevron_right, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
              onTap: () => _showHawlDaysDialog(context, ref, settings.hawlDays),
            ),
            _buildSettingTile(
              context: context,
              icon: Icons.attach_money_outlined,
              title: l10n.defaultCurrency,
              subtitle: '${settings.defaultCurrency.name} (${settings.defaultCurrency.symbol})',
              trailing: Icon(Icons.chevron_right, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
              onTap: () => _showCurrencyDialog(context, ref, settings.defaultCurrency, l10n),
            ),
            _buildDivider(),

            // Reminders Section
            _buildSectionHeader(context, l10n.reminders),
            _buildSettingTile(
              context: context,
              icon: Icons.notifications_outlined,
              title: l10n.reminderDaysBefore,
              subtitle: '${settings.reminderDaysBefore} ${l10n.days}',
              trailing: Icon(Icons.chevron_right, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
              onTap: () => _showReminderDaysDialog(context, ref, settings.reminderDaysBefore, l10n),
            ),
            _buildDivider(),

            // Calendar Section
            _buildSectionHeader(context, l10n.calendar),
            _buildSwitchTile(
              context: context,
              icon: Icons.calendar_month_outlined,
              title: l10n.useHijriCalendar,
              subtitle: l10n.displayDatesIslamic,
              value: settings.useHijriCalendar,
              onChanged: (value) async {
                final updatedSettings = settings.copyWith(useHijriCalendar: value);
                await ref.read(settingsRepositoryProvider).updateSettings(updatedSettings);
                ref.invalidate(settingsProvider);
              },
            ),
            _buildDivider(),

            // Income Transfer Section
            _buildSectionHeader(context, l10n.incomeManagement),
            _buildSwitchTile(
              context: context,
              icon: Icons.account_balance_outlined,
              title: l10n.autoTransferToBank,
              subtitle: l10n.promptTransferIncome,
              value: settings.autoTransferIncomeToBank,
              onChanged: (value) async {
                final updatedSettings = settings.copyWith(autoTransferIncomeToBank: value);
                await ref.read(settingsRepositoryProvider).updateSettings(updatedSettings);
                ref.invalidate(settingsProvider);
              },
            ),
            _buildDivider(),

            // Language Section
            _buildSectionHeader(context, l10n.language),
            _buildSettingTile(
              context: context,
              icon: Icons.language_outlined,
              title: l10n.language,
              subtitle: settings.languageCode == 'ar' ? l10n.arabic : l10n.english,
              trailing: Icon(Icons.chevron_right, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
              onTap: () => _showLanguageDialog(context, ref, settings.languageCode, l10n),
            ),
            _buildDivider(),

            // About Section
            _buildSectionHeader(context, l10n.about),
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
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.hawlPeriod),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.enterHawlDays),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l10n.days,
                border: const OutlineInputBorder(),
                suffixText: l10n.days,
              ),
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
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
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }

  void _showCurrencyDialog(BuildContext context, WidgetRef ref, Currency currentCurrency, AppLocalizations l10n) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.defaultCurrency),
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
            child: Text(l10n.cancel),
          ),
        ],
      ),
    );
  }

  void _showReminderDaysDialog(BuildContext context, WidgetRef ref, int currentValue, AppLocalizations l10n) {
    final controller = TextEditingController(text: currentValue.toString());
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.reminderDaysBefore),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.enterReminderDays),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l10n.days,
                border: const OutlineInputBorder(),
                suffixText: l10n.days,
              ),
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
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
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }

  void _showAboutZakatDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.aboutZakat),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.whatIsZakat,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              Text(l10n.zakatDescription),
              const SizedBox(height: 16),
              Text(
                l10n.hawlPeriodTitle,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              Text(l10n.hawlPeriodDescription),
              const SizedBox(height: 16),
              Text(
                l10n.calculationTitle,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              Text(l10n.calculationDescription),
              const SizedBox(height: 16),
              Text(
                l10n.nisabThreshold,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              Text(l10n.nisabValues),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.close),
          ),
        ],
      ),
    );
  }

  void _showLanguageDialog(BuildContext context, WidgetRef ref, String currentLanguage, AppLocalizations l10n) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.selectLanguage),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: () async {
                await ref.read(settingsRepositoryProvider).updateLanguageCode('en');
                ref.invalidate(settingsProvider);
                if (context.mounted) Navigator.pop(context);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                child: Row(
                  children: [
                    Icon(
                      currentLanguage == 'en' ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                      color: currentLanguage == 'en' ? Theme.of(context).colorScheme.primary : null,
                    ),
                    const SizedBox(width: 16),
                    Text(
                      'English',
                      style: TextStyle(
                        fontWeight: currentLanguage == 'en' ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            InkWell(
              onTap: () async {
                await ref.read(settingsRepositoryProvider).updateLanguageCode('ar');
                ref.invalidate(settingsProvider);
                if (context.mounted) Navigator.pop(context);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                child: Row(
                  children: [
                    Icon(
                      currentLanguage == 'ar' ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                      color: currentLanguage == 'ar' ? Theme.of(context).colorScheme.primary : null,
                    ),
                    const SizedBox(width: 16),
                    Text(
                      'العربية',
                      style: TextStyle(
                        fontWeight: currentLanguage == 'ar' ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
        ],
      ),
    );
  }
}

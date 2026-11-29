import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/providers.dart';
import '../services/export_service.dart';
import '../l10n/app_localizations.dart';
import '../widgets/add_monthly_income_dialog.dart';
import 'income_screen.dart';
import 'wealth_screen.dart';
import 'statistics_screen.dart';
import 'add_edit_wealth_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _selectedIndex = 0;
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _selectedIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onNavigationChanged(int index) {
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _onPageChanged(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final entriesAsync = ref.watch(entriesNotifierProvider);
    final wealthAsync = ref.watch(wealthNotifierProvider);

    final titles = [l10n.incomeEntries, l10n.wealthAssets, l10n.statistics];
    final subtitles = [l10n.trackIncomeHawl, l10n.trackWealthAssets, l10n.combinedOverview];

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titles[_selectedIndex],
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              subtitles[_selectedIndex],
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
        actions: [
          // Export button - hide on statistics tab
          if (_selectedIndex != 2)
            IconButton(
              icon: const Icon(Icons.file_download_outlined),
              tooltip: l10n.exportCSV,
              onPressed: () async {
                if (_selectedIndex == 0) {
                  // Export income entries
                  final entries = entriesAsync.value;
                  if (entries != null && entries.isNotEmpty) {
                    await ExportService.exportToCSV(
                      entries,
                      reminderDays: ref.read(reminderDaysProvider),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.incomeEntriesExported)),
                      );
                    }
                  }
                } else {
                  // Export wealth entries
                  final wealthEntries = wealthAsync.value;
                  if (wealthEntries != null && wealthEntries.isNotEmpty) {
                    await ExportService.exportWealthToCSV(
                      wealthEntries,
                      reminderDays: ref.read(reminderDaysProvider),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.wealthAssetsExported)),
                      );
                    }
                  }
                }
              },
            ),
          // Settings button
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: l10n.settings,
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const SettingsScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: PageView(
        controller: _pageController,
        onPageChanged: _onPageChanged,
        children: const [
          IncomeScreen(),
          WealthScreen(),
          StatisticsScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onNavigationChanged,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.payments_outlined),
            selectedIcon: const Icon(Icons.payments),
            label: l10n.income,
          ),
          NavigationDestination(
            icon: const Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: const Icon(Icons.account_balance_wallet),
            label: l10n.wealth,
          ),
          NavigationDestination(
            icon: const Icon(Icons.bar_chart_outlined),
            selectedIcon: const Icon(Icons.bar_chart),
            label: l10n.statistics,
          ),
        ],
      ),
      floatingActionButton: _selectedIndex == 2
          ? null // No FAB on statistics tab
          : FloatingActionButton.extended(
              onPressed: () {
                if (_selectedIndex == 0) {
                  // Add income to monthly category
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    builder: (context) => const AddMonthlyIncomeDialog(),
                  );
                } else {
                  // Add wealth asset
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const AddEditWealthScreen(),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.add),
              label: Text(_selectedIndex == 0 ? l10n.addIncome : l10n.addAsset),
            ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/providers.dart';
import '../services/export_service.dart';
import 'income_screen.dart';
import 'wealth_screen.dart';
import 'statistics_screen.dart';
import 'add_edit_entry_screen.dart';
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

  final List<String> _titles = const [
    'Income Entries',
    'Wealth Assets',
    'Statistics',
  ];

  final List<String> _subtitles = const [
    'Track each income\'s hawl cycle',
    'Track your wealth and assets',
    'Combined overview of all zakat',
  ];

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
    final entriesAsync = ref.watch(entriesNotifierProvider);
    final wealthAsync = ref.watch(wealthNotifierProvider);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _titles[_selectedIndex],
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              _subtitles[_selectedIndex],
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
              tooltip: 'Export CSV',
              onPressed: () async {
                if (_selectedIndex == 0) {
                  // Export income entries
                  final entries = entriesAsync.value;
                  if (entries != null && entries.isNotEmpty) {
                    await ExportService.exportToCSV(entries);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Income entries exported successfully!')),
                      );
                    }
                  }
                } else {
                  // Export wealth entries
                  final wealthEntries = wealthAsync.value;
                  if (wealthEntries != null && wealthEntries.isNotEmpty) {
                    await ExportService.exportWealthToCSV(wealthEntries);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Wealth assets exported successfully!')),
                      );
                    }
                  }
                }
              },
            ),
          // Settings button
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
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
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.payments_outlined),
            selectedIcon: Icon(Icons.payments),
            label: 'Income',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: 'Wealth',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Statistics',
          ),
        ],
      ),
      floatingActionButton: _selectedIndex == 2
          ? null // No FAB on statistics tab
          : FloatingActionButton.extended(
              onPressed: () {
                if (_selectedIndex == 0) {
                  // Add income entry
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const AddEditEntryScreen(),
                    ),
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
              label: Text(_selectedIndex == 0 ? 'Add Income' : 'Add Asset'),
            ),
    );
  }
}

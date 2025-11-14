import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/providers.dart';
import '../services/export_service.dart';
import 'income_screen.dart';
import 'wealth_screen.dart';
import 'statistics_screen.dart';
import 'add_edit_entry_screen.dart';
import 'add_edit_wealth_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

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
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _onNavigationChanged(int index) {
    if (_selectedIndex != index) {
      _animationController.reverse().then((_) {
        setState(() {
          _selectedIndex = index;
        });
        _animationController.forward();
      });
    }
  }

  Widget _buildCurrentScreen() {
    switch (_selectedIndex) {
      case 0:
        return const IncomeScreen();
      case 1:
        return const WealthScreen();
      case 2:
        return const StatisticsScreen();
      default:
        return const IncomeScreen();
    }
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
        ],
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: _buildCurrentScreen(),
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

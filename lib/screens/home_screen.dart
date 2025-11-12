import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/providers.dart';
import '../data/models/enums.dart';
import '../widgets/summary_card.dart';
import '../widgets/entry_card.dart';
import '../services/export_service.dart';
import 'add_edit_entry_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  EntryStatus? _getStatusForTab(int index) {
    switch (index) {
      case 0:
        return null; // All
      case 1:
        return EntryStatus.due;
      case 2:
        return EntryStatus.soon;
      case 3:
        return EntryStatus.notDue;
      case 4:
        return EntryStatus.paid;
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summaryAsync = ref.watch(summaryProvider);
    final entriesAsync = ref.watch(entriesNotifierProvider);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Zakat Tracker',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              'Track each income\'s hawl cycle',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
          ],
        ),
        actions: [
          // Export button
          IconButton(
            icon: const Icon(Icons.file_download_outlined),
            tooltip: 'Export CSV',
            onPressed: () async {
              final entries = entriesAsync.value;
              if (entries != null && entries.isNotEmpty) {
                await ExportService.exportToCSV(entries);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Exported successfully!')),
                  );
                }
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Summary Cards
          summaryAsync.when(
            data: (summary) => Padding(
              padding: const EdgeInsets.all(16),
              child: GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 1.5,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                children: [
                  SummaryCard(
                    label: 'Due Now',
                    value: summary['dueCount'].toString(),
                    color: const Color(0xFFEF4444),
                    icon: Icons.warning_rounded,
                  ),
                  SummaryCard(
                    label: 'Due in 30 Days',
                    value: summary['soonCount'].toString(),
                    color: const Color(0xFFF59E0B),
                    icon: Icons.schedule_rounded,
                  ),
                  SummaryCard(
                    label: 'Total Paid',
                    value: '€${summary['paidTotal'].toStringAsFixed(0)}',
                    color: const Color(0xFF22C55E),
                    icon: Icons.check_circle_rounded,
                  ),
                  SummaryCard(
                    label: 'Pending Zakat',
                    value: '€${summary['pendingTotal'].toStringAsFixed(0)}',
                    color: theme.colorScheme.primary,
                    icon: Icons.account_balance_wallet_rounded,
                  ),
                ],
              ),
            ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(child: Text('Error: $err')),
          ),

          // Tabs
          Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.3),
              border: Border(
                bottom: BorderSide(
                  color: theme.colorScheme.outlineVariant,
                  width: 1,
                ),
              ),
            ),
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelColor: theme.colorScheme.primary,
              unselectedLabelColor: theme.colorScheme.onSurface.withOpacity(0.6),
              indicatorColor: theme.colorScheme.primary,
              tabs: const [
                Tab(text: 'All'),
                Tab(text: 'Due'),
                Tab(text: 'Due Soon'),
                Tab(text: 'Not Due'),
                Tab(text: 'Paid'),
              ],
            ),
          ),

          // Entries List
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: List.generate(5, (index) {
                final status = _getStatusForTab(index);
                return _buildEntriesList(status);
              }),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const AddEditEntryScreen(),
            ),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Income'),
      ),
    );
  }

  Widget _buildEntriesList(EntryStatus? status) {
    final entriesAsync = ref.watch(entriesNotifierProvider);

    return entriesAsync.when(
      data: (allEntries) {
        // Filter entries based on status
        final entries = status == null
            ? allEntries
            : allEntries.where((e) => e.getStatus(DateTime.now()) == status).toList();

        if (entries.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.inbox_outlined,
                  size: 64,
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
                ),
                const SizedBox(height: 16),
                Text(
                  'No entries found',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Add your first income entry to start tracking',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                      ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.only(top: 8, bottom: 80),
          itemCount: entries.length,
          itemBuilder: (context, index) {
            final entry = entries[index];
            return EntryCard(
              entry: entry,
              onTap: () {
                _showEntryDetails(entry);
              },
              onMarkPaid: () async {
                await ref.read(entriesNotifierProvider.notifier).markAsPaid(entry.id);
              },
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(child: Text('Error: $err')),
    );
  }

  void _showEntryDetails(entry) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Entry Details',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 24),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Delete Entry'),
              textColor: Colors.red,
              iconColor: Colors.red,
              onTap: () async {
                Navigator.pop(context);
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Delete Entry'),
                    content: const Text('Are you sure you want to delete this entry?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        style: TextButton.styleFrom(foregroundColor: Colors.red),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                );

                if (confirmed == true) {
                  await ref.read(entriesNotifierProvider.notifier).deleteEntry(entry.id);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Entry deleted')),
                    );
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

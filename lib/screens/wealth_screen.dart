import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../providers/providers.dart';
import '../data/models/enums.dart';
import '../data/models/wealth_entry.dart';
import '../widgets/wealth_card.dart';

class WealthScreen extends ConsumerStatefulWidget {
  const WealthScreen({super.key});

  @override
  ConsumerState<WealthScreen> createState() => _WealthScreenState();
}

class _WealthScreenState extends ConsumerState<WealthScreen> {
  EntryStatus? _selectedFilter;

  /// Get priority value for status (lower = higher priority)
  int _getStatusPriority(EntryStatus status) {
    switch (status) {
      case EntryStatus.due:
        return 0; // Highest priority
      case EntryStatus.soon:
        return 1;
      case EntryStatus.notDue:
        return 2;
      case EntryStatus.paid:
        return 3; // Lowest priority
    }
  }

  /// Sort entries by: Status → Hawl Date → Name (alphabetically)
  List<T> _sortEntries<T>(List<T> entries, DateTime now) {
    return entries..sort((a, b) {
      // Get status for both entries
      final statusA = (a as dynamic).getStatus(now) as EntryStatus;
      final statusB = (b as dynamic).getStatus(now) as EntryStatus;

      // Level 1: Sort by status priority
      final statusCompare = _getStatusPriority(statusA).compareTo(_getStatusPriority(statusB));
      if (statusCompare != 0) return statusCompare;

      // Level 2: Sort by hawl date (earliest first within same status)
      final hawlDateA = (a as dynamic).hawlDate as DateTime;
      final hawlDateB = (b as dynamic).hawlDate as DateTime;
      final dateCompare = hawlDateA.compareTo(hawlDateB);
      if (dateCompare != 0) return dateCompare;

      // Level 3: Sort alphabetically by asset name
      final nameA = (a as dynamic).name as String;
      final nameB = (b as dynamic).name as String;
      return nameA.toLowerCase().compareTo(nameB.toLowerCase());
    });
  }

  Widget _buildInteractiveSummaryCard({
    required String label,
    required String value,
    required Color color,
    required IconData icon,
    EntryStatus? filterStatus,
    required Map<String, dynamic> summary,
  }) {
    final isActive = _selectedFilter == filterStatus;
    final isMonetary = label.contains('Total') || label.contains('Balance');

    return GestureDetector(
      onTap: filterStatus != null ? () {
        setState(() {
          // Toggle filter: if already selected, deselect (show all)
          _selectedFilter = isActive ? null : filterStatus;
        });
      } : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: 10),
        decoration: BoxDecoration(
          color: isActive
              ? color.withValues(alpha: 0.15)
              : Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isActive ? color : color.withValues(alpha: 0.2),
            width: isActive ? 1.5 : 1,
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: color,
                size: 14,
              ),
            ),
            const SizedBox(width: 8),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isMonetary ? value : value,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: isActive ? color : Theme.of(context).colorScheme.onSurface,
                    fontSize: isMonetary && value.length > 5 ? 12 : 13,
                  ),
                ),
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                    fontSize: 10,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summaryAsync = ref.watch(wealthSummaryProvider);
    final entriesAsync = ref.watch(wealthNotifierProvider);

    return Column(
      children: [
        Expanded(
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Summary Cards - Sticky Filter Pills
              SliverPersistentHeader(
                pinned: true,
                delegate: _FilterPillsDelegate(
                  summaryAsync: summaryAsync,
                  selectedFilter: _selectedFilter,
                  onFilterChanged: (status) {
                    setState(() {
                      _selectedFilter = status;
                    });
                  },
                  buildPill: _buildInteractiveSummaryCard,
                  theme: theme,
                ),
              ),

              // Entries List
              entriesAsync.when(
                data: (allEntries) {
                  final now = DateTime.now();

                  // Filter entries based on selected filter
                  var entries = _selectedFilter == null
                      ? allEntries.toList()
                      : allEntries.where((e) => e.getStatus(now) == _selectedFilter).toList();

                  // Sort entries
                  entries = _sortEntries(entries, now);

                  if (entries.isEmpty) {
                    return SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.account_balance_wallet_outlined,
                              size: 64,
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _selectedFilter == null
                                  ? 'No wealth assets found'
                                  : 'No ${_selectedFilter?.name ?? ''} assets',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Add your first wealth asset to start tracking',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return SliverPadding(
                    padding: const EdgeInsets.only(top: 8, bottom: 80, left: 0, right: 0),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final entry = entries[index];
                          return WealthCard(
                            entry: entry,
                            onTap: () {
                              _showEntryDetails(entry);
                            },
                            onMarkPaid: () async {
                              await ref.read(wealthNotifierProvider.notifier).markAsPaid(entry.id);
                            },
                            onUpdateBalance: () {
                              _showUpdateBalanceDialog(entry);
                            },
                          );
                        },
                        childCount: entries.length,
                      ),
                    ),
                  );
                },
                loading: () => const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (err, stack) => SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: Text('Error: $err')),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showUpdateBalanceDialog(WealthEntry entry) {
    final balanceController = TextEditingController(text: entry.currentBalance.toStringAsFixed(2));
    final notesController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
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
            Text(
              'Update Balance',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              entry.name,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
            TextField(
              controller: balanceController,
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'New Balance',
                prefixText: '€',
                border: OutlineInputBorder(),
              ),
              autofocus: true,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: notesController,
              decoration: InputDecoration(
                labelText: 'Notes (optional)',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () async {
                    final newBalance = double.tryParse(balanceController.text);
                    if (newBalance != null) {
                      final navigator = Navigator.of(context);
                      final scaffoldMessenger = ScaffoldMessenger.of(context);
                      await ref.read(wealthNotifierProvider.notifier).updateBalance(
                            id: entry.id,
                            newBalance: newBalance,
                            notes: notesController.text.isEmpty ? null : notesController.text,
                          );
                      if (mounted) {
                        navigator.pop();
                        scaffoldMessenger.showSnackBar(
                          const SnackBar(content: Text('Balance updated')),
                        );
                      }
                    }
                  },
                  child: const Text('Update'),
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  void _showEntryDetails(WealthEntry entry) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              entry.name,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 24),
            ListTile(
              leading: const Icon(Icons.history),
              title: const Text('View Balance History'),
              onTap: () {
                Navigator.pop(context);
                _showBalanceHistory(entry);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Delete Asset'),
              textColor: Colors.red,
              iconColor: Colors.red,
              onTap: () async {
                final scaffoldMessenger = ScaffoldMessenger.of(context);
                Navigator.pop(context);
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Delete Asset'),
                    content: const Text('Are you sure you want to delete this asset? This will also delete all balance history.'),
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
                  await ref.read(wealthNotifierProvider.notifier).deleteEntry(entry.id);
                  if (mounted) {
                    scaffoldMessenger.showSnackBar(
                      const SnackBar(content: Text('Asset deleted')),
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

  void _showBalanceHistory(WealthEntry entry) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Consumer(
        builder: (context, ref, child) {
          final historyAsync = ref.watch(wealthHistoryProvider(entry.id));

          return historyAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(child: Text('Error: $err')),
            data: (history) {
          final dateFormat = DateFormat('MMM d, yyyy');
          final timeFormat = DateFormat('h:mm a');

          return Container(
            height: MediaQuery.of(context).size.height * 0.75,
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Balance History',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                Text(
                  entry.name,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                ),
                const SizedBox(height: 24),
                if (history.isEmpty)
                  Expanded(
                    child: Center(
                      child: Text(
                        'No balance changes recorded',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                            ),
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: ListView.builder(
                      itemCount: history.length,
                      itemBuilder: (context, index) {
                        final item = history[index];
                        final changeAmount = item.newBalance - item.previousBalance;
                        final changePercent = item.previousBalance != 0
                            ? ((changeAmount / item.previousBalance) * 100)
                            : 0.0;
                        final isIncrease = changeAmount > 0;

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      dateFormat.format(item.changedAt),
                                      style: Theme.of(context).textTheme.titleSmall,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      timeFormat.format(item.changedAt),
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface
                                                .withValues(alpha: 0.6),
                                          ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Flexible(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Previous',
                                            style: Theme.of(context).textTheme.labelSmall,
                                          ),
                                          Text(
                                            '€${item.previousBalance.toStringAsFixed(2)}',
                                            style: Theme.of(context).textTheme.bodyMedium,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Icon(
                                      Icons.arrow_forward,
                                      size: 18,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withValues(alpha: 0.5),
                                    ),
                                    const SizedBox(width: 12),
                                    Flexible(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'New',
                                            style: Theme.of(context).textTheme.labelSmall,
                                          ),
                                          Text(
                                            '€${item.newBalance.toStringAsFixed(2)}',
                                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Chip(
                                      label: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            isIncrease
                                                ? Icons.trending_up
                                                : Icons.trending_down,
                                            size: 16,
                                            color: isIncrease
                                                ? Colors.green
                                                : Colors.red,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            '${isIncrease ? '+' : ''}${changePercent.toStringAsFixed(1)}%',
                                            style: TextStyle(
                                              color: isIncrease
                                                  ? Colors.green
                                                  : Colors.red,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                      backgroundColor: (isIncrease
                                              ? Colors.green
                                              : Colors.red)
                                          .withValues(alpha: 0.1),
                                    ),
                                  ],
                                ),
                                if (item.notes != null && item.notes!.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    item.notes!,
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          fontStyle: FontStyle.italic,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface
                                              .withValues(alpha: 0.6),
                                        ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
            },
          );
        },
      ),
    );
  }
}

class _FilterPillsDelegate extends SliverPersistentHeaderDelegate {
  final AsyncValue<Map<String, dynamic>> summaryAsync;
  final EntryStatus? selectedFilter;
  final ValueChanged<EntryStatus?> onFilterChanged;
  final Widget Function({
    required String label,
    required String value,
    required Color color,
    required IconData icon,
    EntryStatus? filterStatus,
    required Map<String, dynamic> summary,
  }) buildPill;
  final ThemeData theme;

  _FilterPillsDelegate({
    required this.summaryAsync,
    required this.selectedFilter,
    required this.onFilterChanged,
    required this.buildPill,
    required this.theme,
  });

  @override
  double get minExtent => 66.0;

  @override
  double get maxExtent => 66.0;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: theme.colorScheme.surface,
      child: summaryAsync.when(
        data: (summary) => Container(
          height: 50,
          margin: const EdgeInsets.symmetric(vertical: 8),
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              buildPill(
                label: 'All',
                value: summary['totalEntries'].toString(),
                color: theme.colorScheme.primary,
                icon: Icons.list_rounded,
                filterStatus: null,
                summary: summary,
              ),
              buildPill(
                label: 'Due Now',
                value: summary['dueCount'].toString(),
                color: const Color(0xFFEF4444),
                icon: Icons.warning_rounded,
                filterStatus: EntryStatus.due,
                summary: summary,
              ),
              buildPill(
                label: 'Due Soon',
                value: summary['soonCount'].toString(),
                color: const Color(0xFFF59E0B),
                icon: Icons.schedule_rounded,
                filterStatus: EntryStatus.soon,
                summary: summary,
              ),
              buildPill(
                label: 'Not Due',
                value: summary['notDueCount'].toString(),
                color: const Color(0xFF6B7280),
                icon: Icons.access_time_rounded,
                filterStatus: EntryStatus.notDue,
                summary: summary,
              ),
              buildPill(
                label: 'Paid',
                value: summary['paidTotal'].toStringAsFixed(0),
                color: const Color(0xFF22C55E),
                icon: Icons.check_circle_rounded,
                filterStatus: EntryStatus.paid,
                summary: summary,
              ),
            ],
          ),
        ),
        loading: () => const SizedBox(height: 66),
        error: (err, stack) => const SizedBox(height: 66),
      ),
    );
  }

  @override
  bool shouldRebuild(_FilterPillsDelegate oldDelegate) {
    return oldDelegate.selectedFilter != selectedFilter ||
           oldDelegate.summaryAsync != summaryAsync;
  }
}
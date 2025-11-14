import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/providers.dart';
import '../data/models/enums.dart';
import '../data/models/income_entry.dart';
import '../widgets/summary_card.dart';
import '../widgets/entry_card.dart';

class IncomeScreen extends ConsumerStatefulWidget {
  const IncomeScreen({super.key});

  @override
  ConsumerState<IncomeScreen> createState() => _IncomeScreenState();
}

class _IncomeScreenState extends ConsumerState<IncomeScreen> with SingleTickerProviderStateMixin {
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

  /// Sort entries by: Status → Hawl Date → Type (alphabetically)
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

      // Level 3: Sort alphabetically by type label
      final labelA = (a as dynamic).type.label as String;
      final labelB = (b as dynamic).type.label as String;
      return labelA.compareTo(labelB);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summaryAsync = ref.watch(summaryProvider);

    return NestedScrollView(
      headerSliverBuilder: (context, innerBoxIsScrolled) {
        return [
          // Summary Cards - Scrollable
          SliverToBoxAdapter(
            child: summaryAsync.when(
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
              loading: () => const Padding(
                padding: EdgeInsets.all(50),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, stack) => Padding(
                padding: const EdgeInsets.all(16),
                child: Center(child: Text('Error: $err')),
              ),
            ),
          ),

          // Sticky Tab Bar
          SliverPersistentHeader(
            pinned: true,
            delegate: _StickyTabBarDelegate(
              TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelColor: theme.colorScheme.primary,
                unselectedLabelColor: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                indicatorColor: theme.colorScheme.primary,
                tabs: const [
                  Tab(text: 'All'),
                  Tab(text: 'Due'),
                  Tab(text: 'Due Soon'),
                  Tab(text: 'Not Due'),
                  Tab(text: 'Paid'),
                ],
              ),
              theme.colorScheme.surface,
              theme.colorScheme.outlineVariant,
            ),
          ),
        ];
      },
      body: TabBarView(
        controller: _tabController,
        children: List.generate(5, (index) {
          final status = _getStatusForTab(index);
          return _buildEntriesList(status);
        }),
      ),
    );
  }

  Widget _buildEntriesList(EntryStatus? status) {
    final entriesAsync = ref.watch(entriesNotifierProvider);

    return entriesAsync.when(
      data: (allEntries) {
        final now = DateTime.now();

        // Filter entries based on status
        var entries = status == null
            ? allEntries.toList()
            : allEntries.where((e) => e.getStatus(now) == status).toList();

        // Sort entries: Status → Hawl Date → Type
        entries = _sortEntries(entries, now);

        if (entries.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.inbox_outlined,
                  size: 64,
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3),
                ),
                const SizedBox(height: 16),
                Text(
                  'No entries found',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Add your first income entry to start tracking',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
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

  void _showEntryDetails(IncomeEntry entry) {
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
                final scaffoldMessenger = ScaffoldMessenger.of(context);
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
                    scaffoldMessenger.showSnackBar(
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

class _StickyTabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  final Color backgroundColor;
  final Color borderColor;

  _StickyTabBarDelegate(this.tabBar, this.backgroundColor, this.borderColor);

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border(
          bottom: BorderSide(
            color: borderColor,
            width: 1,
          ),
        ),
      ),
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(_StickyTabBarDelegate oldDelegate) {
    return false;
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/providers.dart';
import '../data/models/enums.dart';
import '../data/models/income_entry.dart';
import '../widgets/entry_card.dart';
import '../widgets/transfer_income_dialog.dart';
import '../widgets/income_history_dialog.dart';
import '../l10n/app_localizations.dart';

class IncomeScreen extends ConsumerStatefulWidget {
  const IncomeScreen({super.key});

  @override
  ConsumerState<IncomeScreen> createState() => _IncomeScreenState();
}

class _IncomeScreenState extends ConsumerState<IncomeScreen> {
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

  /// Sort entries by: Current Month → Status → Month Order
  List<T> _sortEntries<T>(List<T> entries, DateTime now) {
    final currentMonth = now.month;

    return entries..sort((a, b) {
      final monthA = (a as dynamic).monthNumber as int;
      final monthB = (b as dynamic).monthNumber as int;

      // Level 1: Current month always first
      final isCurrentA = monthA == currentMonth;
      final isCurrentB = monthB == currentMonth;
      if (isCurrentA && !isCurrentB) return -1;
      if (!isCurrentA && isCurrentB) return 1;

      // Get status for both entries
      final statusA = (a as dynamic).getStatus(now) as EntryStatus;
      final statusB = (b as dynamic).getStatus(now) as EntryStatus;

      // Level 2: Sort by status priority
      final statusCompare = _getStatusPriority(statusA).compareTo(_getStatusPriority(statusB));
      if (statusCompare != 0) return statusCompare;

      // Level 3: Sort by month number (chronological order)
      return monthA.compareTo(monthB);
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
    final isMonetary = label.contains('Total') || label.contains('Zakat');

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedFilter = filterStatus;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: 10),
        decoration: BoxDecoration(
          color: isActive
              ? color.withValues(alpha: 0.15)
              : Theme.of(context).colorScheme.surfaceContainerHigh,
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
    final l10n = AppLocalizations.of(context)!;
    final summaryAsync = ref.watch(summaryProvider);
    final entriesAsync = ref.watch(entriesNotifierProvider);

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
                              Icons.inbox_outlined,
                              size: 64,
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _selectedFilter == null
                                  ? l10n.noIncomeFound
                                  : l10n.noEntriesFilter(_selectedFilter?.name ?? ''),
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              l10n.addFirstIncome,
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
                          return EntryCard(
                            entry: entry,
                            onTap: () {
                              _showEntryDetails(entry);
                            },
                            onMarkPaid: () => _handleMarkAsPaid(entry),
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

  Future<void> _handleMarkAsPaid(IncomeEntry entry) async {
    // Check if auto-transfer setting is enabled
    final settings = await ref.read(settingsProvider.future);

    if (settings.autoTransferIncomeToBank) {
      // Get bank accounts
      final wealthEntries = ref.read(wealthNotifierProvider).value ?? [];
      final bankAccounts = wealthEntries.where((e) => e.type == WealthType.bankAccount).toList();

      if (!mounted) return;

      // Show transfer dialog
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (context) => TransferIncomeDialog(
          incomeEntry: entry,
          bankAccounts: bankAccounts,
          onTransfer: (bankAccountId) async {
            final navigator = Navigator.of(context);
            final scaffoldMessenger = ScaffoldMessenger.of(context);
            final l10n = AppLocalizations.of(context)!;

            // Transfer and mark as paid
            await ref.read(entriesNotifierProvider.notifier).markAsPaidWithTransfer(
              entryId: entry.id,
              bankAccountId: bankAccountId,
              hawlDays: settings.hawlDays,
            );

            if (mounted) {
              navigator.pop();
              scaffoldMessenger.showSnackBar(
                SnackBar(content: Text(l10n.incomeTransferred)),
              );
            }
          },
          onSkip: () async {
            final navigator = Navigator.of(context);
            final scaffoldMessenger = ScaffoldMessenger.of(context);
            final l10n = AppLocalizations.of(context)!;

            // Just mark as paid without transfer
            await ref.read(entriesNotifierProvider.notifier).markAsPaid(entry.id, settings.hawlDays);

            if (mounted) {
              navigator.pop();
              scaffoldMessenger.showSnackBar(
                SnackBar(content: Text(l10n.zakatMarkedPaid)),
              );
            }
          },
        ),
      );
    } else {
      // Setting disabled, just mark as paid
      await ref.read(entriesNotifierProvider.notifier).markAsPaid(entry.id, settings.hawlDays);
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.zakatMarkedPaid)),
        );
      }
    }
  }

  void _showEntryDetails(IncomeEntry entry) async {
    final l10n = AppLocalizations.of(context)!;

    // Get income history for this category
    final history = await ref.read(incomeHistoryProvider(entry.id).future);

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // History Dialog
              IncomeHistoryDialog(
                incomeCategory: entry,
                history: history,
              ),
              const SizedBox(height: 8),
              // Delete Option
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: ListTile(
                  leading: const Icon(Icons.delete_outline),
                  title: Text(l10n.deleteEntry),
                  textColor: Colors.red,
                  iconColor: Colors.red,
                  onTap: () async {
                    final l10nDialog = AppLocalizations.of(context)!;
                    final scaffoldMessenger = ScaffoldMessenger.of(context);
                    Navigator.pop(context);
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(l10nDialog.deleteEntry),
                        content: Text(l10nDialog.deleteEntryConfirm),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: Text(l10nDialog.cancel),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            style: TextButton.styleFrom(foregroundColor: Colors.red),
                            child: Text(l10nDialog.delete),
                          ),
                        ],
                      ),
                    );

                    if (confirmed == true) {
                      await ref.read(entriesNotifierProvider.notifier).deleteEntry(entry.id);
                      if (mounted) {
                        scaffoldMessenger.showSnackBar(
                          SnackBar(content: Text(l10nDialog.entryDeleted)),
                        );
                      }
                    }
                  },
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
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
    final l10n = AppLocalizations.of(context)!;
    return Container(
      color: theme.colorScheme.surface,
      child: summaryAsync.when(
        data: (summary) => Container(
          height: 50,
          margin: const EdgeInsets.symmetric(vertical: 8),
          child: GestureDetector(
            onHorizontalDragStart: (_) {},
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
              buildPill(
                label: l10n.all,
                value: summary['totalEntries'].toString(),
                color: theme.colorScheme.primary,
                icon: Icons.list_rounded,
                filterStatus: null,
                summary: summary,
              ),
              buildPill(
                label: l10n.dueNow,
                value: summary['dueCount'].toString(),
                color: const Color(0xFFEF4444),
                icon: Icons.warning_rounded,
                filterStatus: EntryStatus.due,
                summary: summary,
              ),
              buildPill(
                label: l10n.dueSoon,
                value: summary['soonCount'].toString(),
                color: const Color(0xFFF59E0B),
                icon: Icons.schedule_rounded,
                filterStatus: EntryStatus.soon,
                summary: summary,
              ),
              buildPill(
                label: l10n.notDue,
                value: summary['notDueCount'].toString(),
                color: const Color(0xFF6B7280),
                icon: Icons.access_time_rounded,
                filterStatus: EntryStatus.notDue,
                summary: summary,
              ),
              buildPill(
                label: l10n.paid,
                value: summary['paidTotal'].toStringAsFixed(0),
                color: const Color(0xFF22C55E),
                icon: Icons.check_circle_rounded,
                filterStatus: EntryStatus.paid,
                summary: summary,
              ),
            ],
            ),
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
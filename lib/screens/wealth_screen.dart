import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../providers/providers.dart';
import '../data/models/enums.dart';
import '../data/models/wealth_entry.dart';
import '../widgets/wealth_card.dart';
import '../l10n/app_localizations.dart';
import '../data/models/zakat_summary.dart';
import '../l10n/l10n_extensions.dart';
import '../data/models/zakat_cycle.dart';
import '../widgets/payment_dialog.dart';
import '../widgets/payment_history_dialog.dart';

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
      case EntryStatus.partiallyPaid:
        return 1;
      case EntryStatus.soon:
        return 2;
      case EntryStatus.notDue:
        return 3;
      case EntryStatus.paid:
        return 4; // Lowest priority
    }
  }

  /// Sort entries by: Status → Hawl Date → Name (alphabetically)
  List<WealthEntry> _sortEntries(List<WealthEntry> entries, DateTime now, int reminderDays) {
    return entries..sort((a, b) {
      // Get status for both entries
      final statusA = a.getStatus(now, reminderDays: reminderDays);
      final statusB = b.getStatus(now, reminderDays: reminderDays);

      // Level 1: Sort by status priority
      final statusCompare = _getStatusPriority(statusA).compareTo(_getStatusPriority(statusB));
      if (statusCompare != 0) return statusCompare;

      // Level 2: Sort by hawl date (earliest first within same status)
      final dateCompare = a.hawlDate.compareTo(b.hawlDate);
      if (dateCompare != 0) return dateCompare;

      // Level 3: Sort alphabetically by asset name
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
  }

  Widget _buildInteractiveSummaryCard({
    required String label,
    required String value,
    required Color color,
    required IconData icon,
    EntryStatus? filterStatus,
    bool isMonetary = false,
  }) {
    final isActive = _selectedFilter == filterStatus;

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
              ? color.withValues(alpha: 0.2)
              : color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isActive ? color : color.withValues(alpha: 0.5),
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
                color: color.withValues(alpha: 0.15),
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
                  value,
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
    final summaryAsync = ref.watch(wealthSummaryProvider);
    final entriesAsync = ref.watch(wealthNotifierProvider);
    final reminderDays = ref.watch(reminderDaysProvider);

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
                      : allEntries
                          .where((e) => e.getStatus(now, reminderDays: reminderDays) == _selectedFilter)
                          .toList();

                  // Sort entries
                  entries = _sortEntries(entries, now, reminderDays);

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
                                  ? l10n.noWealthFound
                                  : l10n.noAssetsFilter(l10n.statusLabel(_selectedFilter!)),
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              l10n.addFirstAsset,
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
                            reminderDays: reminderDays,
                            onTap: () {
                              _showEntryDetails(entry);
                            },
                            onPay: () => _handlePay(entry),
                            onPaymentHistory: () => _showPaymentHistory(entry),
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

  Future<void> _handlePay(WealthEntry entry) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final owes = entry.openCycles.isNotEmpty;

    final paid = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => PaymentDialog(
        title: entry.name,
        currencySymbol: entry.currency.symbol,
        totalZakat: owes ? entry.openZakatDue : entry.zakatAmount,
        alreadyPaid: owes ? entry.openZakatPaid : 0,
        earlyForHawl: owes ? null : entry.hawlDate,
        onPayment: (amount, notes) async {
          await ref.read(wealthNotifierProvider.notifier).payZakat(
                entryId: entry.id,
                amount: amount,
                notes: notes,
              );
        },
      ),
    );

    if (paid == true && mounted) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.paymentRecorded)));
    }
  }

  void _showPaymentHistory(WealthEntry entry) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => PaymentHistoryDialog(
        ownerType: ZakatOwnerType.wealth,
        ownerId: entry.id,
        title: entry.name,
        currencySymbol: entry.currency.symbol,
        onDelete: (paymentId) =>
            ref.read(wealthNotifierProvider.notifier).deletePayment(paymentId),
      ),
    );
  }

  void _showUpdateBalanceDialog(WealthEntry entry) {
    final balanceController = TextEditingController(text: entry.currentBalance.toStringAsFixed(2));
    final notesController = TextEditingController();
    final l10n = AppLocalizations.of(context)!;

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
              l10n.updateBalance,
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
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: l10n.newBalance,
                prefixText: '€',
                border: const OutlineInputBorder(),
              ),
              autofocus: true,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: notesController,
              decoration: InputDecoration(
                labelText: l10n.notesOptional,
                border: const OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l10n.cancel),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () async {
                    final newBalance = double.tryParse(balanceController.text);
                    if (newBalance != null) {
                      final navigator = Navigator.of(context);
                      final scaffoldMessenger = ScaffoldMessenger.of(context);
                      final l10nDialog = AppLocalizations.of(context)!;
                      await ref.read(wealthNotifierProvider.notifier).updateBalance(
                            id: entry.id,
                            newBalance: newBalance,
                            notes: notesController.text.isEmpty ? null : notesController.text,
                          );
                      if (mounted) {
                        navigator.pop();
                        scaffoldMessenger.showSnackBar(
                          SnackBar(content: Text(l10nDialog.balanceUpdated)),
                        );
                      }
                    }
                  },
                  child: Text(l10n.update),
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
    final l10n = AppLocalizations.of(context)!;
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
              title: Text(l10n.balanceHistory),
              onTap: () {
                Navigator.pop(context);
                _showBalanceHistory(entry);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: Text(l10n.deleteAsset),
              textColor: Colors.red,
              iconColor: Colors.red,
              onTap: () async {
                final l10nDialog = AppLocalizations.of(context)!;
                final scaffoldMessenger = ScaffoldMessenger.of(context);
                Navigator.pop(context);
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(l10nDialog.deleteAsset),
                    content: Text(l10nDialog.deleteAssetConfirm),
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
                  await ref.read(wealthNotifierProvider.notifier).deleteEntry(entry.id);
                  if (mounted) {
                    scaffoldMessenger.showSnackBar(
                      SnackBar(content: Text(l10nDialog.assetDeleted)),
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

          final l10n = AppLocalizations.of(context)!;
          return Container(
            height: MediaQuery.of(context).size.height * 0.75,
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.balanceHistory,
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
                        l10n.noBalanceChanges,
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
                                            l10n.previous,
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
                                            l10n.newLabel,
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
  final AsyncValue<ZakatSummary> summaryAsync;
  final EntryStatus? selectedFilter;
  final ValueChanged<EntryStatus?> onFilterChanged;
  final Widget Function({
    required String label,
    required String value,
    required Color color,
    required IconData icon,
    EntryStatus? filterStatus,
    bool isMonetary,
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
                value: summary.totalEntries.toString(),
                color: theme.colorScheme.primary,
                icon: Icons.list_rounded,
                filterStatus: null,
              ),
              buildPill(
                label: l10n.dueNow,
                value: summary.dueCount.toString(),
                color: const Color(0xFFEF4444),
                icon: Icons.warning_rounded,
                filterStatus: EntryStatus.due,
              ),
              buildPill(
                label: l10n.dueSoon,
                value: summary.soonCount.toString(),
                color: const Color(0xFFF59E0B),
                icon: Icons.schedule_rounded,
                filterStatus: EntryStatus.soon,
              ),
              buildPill(
                label: l10n.notDue,
                value: summary.notDueCount.toString(),
                color: const Color(0xFF6B7280),
                icon: Icons.access_time_rounded,
                filterStatus: EntryStatus.notDue,
              ),
              buildPill(
                label: l10n.partiallyPaid,
                value: summary.partiallyPaidCount.toString(),
                color: const Color(0xFFD97706),
                icon: Icons.hourglass_bottom_rounded,
                filterStatus: EntryStatus.partiallyPaid,
              ),
              buildPill(
                label: l10n.paid,
                value: summary.paidTotal.toStringAsFixed(0),
                color: const Color(0xFF22C55E),
                icon: Icons.check_circle_rounded,
                filterStatus: EntryStatus.paid,
                isMonetary: true,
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
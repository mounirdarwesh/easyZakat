import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/providers.dart';
import '../data/models/enums.dart';
import '../data/models/income_entry.dart';
import '../widgets/entry_card.dart';
import '../widgets/transfer_income_dialog.dart';
import '../widgets/income_history_dialog.dart';
import '../l10n/app_localizations.dart';
import '../data/models/zakat_summary.dart';
import '../l10n/l10n_extensions.dart';
import '../data/models/zakat_cycle.dart';
import '../widgets/payment_dialog.dart';
import '../widgets/payment_history_dialog.dart';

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

  /// Sort entries by: Current Month → Status → Month Order
  List<IncomeEntry> _sortEntries(List<IncomeEntry> entries, DateTime now, int reminderDays) {
    final currentMonth = now.month;

    return entries..sort((a, b) {
      final monthA = a.monthNumber;
      final monthB = b.monthNumber;

      // Level 1: Current month always first
      final isCurrentA = monthA == currentMonth;
      final isCurrentB = monthB == currentMonth;
      if (isCurrentA && !isCurrentB) return -1;
      if (!isCurrentA && isCurrentB) return 1;

      // Get status for both entries
      final statusA = a.getStatus(now, reminderDays: reminderDays);
      final statusB = b.getStatus(now, reminderDays: reminderDays);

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
    final summaryAsync = ref.watch(summaryProvider);
    final entriesAsync = ref.watch(entriesNotifierProvider);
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
                              Icons.inbox_outlined,
                              size: 64,
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _selectedFilter == null
                                  ? l10n.noIncomeFound
                                  : l10n.noEntriesFilter(l10n.statusLabel(_selectedFilter!)),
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
                            reminderDays: reminderDays,
                            onTap: () {
                              _showEntryDetails(entry);
                            },
                            onPay: () => _handlePay(entry),
                            onPaymentHistory: () => _showPaymentHistory(entry),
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

  /// Record a zakat payment, then offer the bank transfer if the setting is
  /// on and nothing is owed any more.
  Future<void> _handlePay(IncomeEntry entry) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final owes = entry.openCycles.isNotEmpty;
    var fullyPaid = false;

    final paid = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => PaymentDialog(
        title: l10n.monthName(entry.monthNumber),
        currencySymbol: entry.currency.symbol,
        totalZakat: owes ? entry.openZakatDue : entry.zakatAmount,
        alreadyPaid: owes ? entry.openZakatPaid : 0,
        earlyForHawl: owes ? null : entry.hawlDate,
        onPayment: (amount, notes) async {
          final result = await ref.read(entriesNotifierProvider.notifier).payZakat(
                entryId: entry.id,
                amount: amount,
                notes: notes,
              );
          fullyPaid = result.fullyPaid;
        },
      ),
    );

    if (paid != true || !mounted) return;
    messenger.showSnackBar(SnackBar(content: Text(l10n.paymentRecorded)));

    final settings = await ref.read(settingsProvider.future);
    if (!mounted || !fullyPaid || !settings.autoTransferIncomeToBank || entry.currentBalance <= 0) {
      return;
    }

    final wealthEntries = ref.read(wealthNotifierProvider).value ?? [];
    final bankAccounts = wealthEntries.where((e) => e.type == WealthType.bankAccount).toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => TransferIncomeDialog(
        incomeEntry: entry,
        bankAccounts: bankAccounts,
        onTransfer: (bankAccountId) async {
          final navigator = Navigator.of(context);
          await ref.read(entriesNotifierProvider.notifier).transferToBank(
                entryId: entry.id,
                bankAccountId: bankAccountId,
              );
          if (mounted) {
            navigator.pop();
            messenger.showSnackBar(
              SnackBar(content: Text(l10n.incomeTransferredToBank)),
            );
          }
        },
        onSkip: () => Navigator.of(context).pop(),
      ),
    );
  }

  void _showPaymentHistory(IncomeEntry entry) {
    final l10n = AppLocalizations.of(context)!;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => PaymentHistoryDialog(
        ownerType: ZakatOwnerType.income,
        ownerId: entry.id,
        title: l10n.monthName(entry.monthNumber),
        currencySymbol: entry.currency.symbol,
        onDelete: (paymentId) =>
            ref.read(entriesNotifierProvider.notifier).deletePayment(paymentId),
      ),
    );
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
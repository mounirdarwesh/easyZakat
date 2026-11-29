import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/providers.dart';
import '../l10n/app_localizations.dart';
import '../widgets/charts/net_worth_line_chart.dart';

class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final combinedSummaryAsync = ref.watch(combinedSummaryProvider);

    return combinedSummaryAsync.when(
      data: (data) {
        final combined = data.combined;
        final income = data.income;
        final wealth = data.wealth;

        return CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Top Summary Cards
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.overview,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildLargeSummaryCard(
                      context: context,
                      label: l10n.totalZakatDue,
                      value: '€${combined.pendingTotal.toStringAsFixed(0)}',
                      icon: Icons.account_balance_wallet_rounded,
                      color: const Color(0xFFEF4444),
                    ),
                    const SizedBox(height: 12),
                    _buildLargeSummaryCard(
                      context: context,
                      label: l10n.totalZakatPaid,
                      value: '€${combined.paidTotal.toStringAsFixed(0)}',
                      icon: Icons.check_circle_rounded,
                      color: const Color(0xFF22C55E),
                    ),
                    const SizedBox(height: 12),
                    _buildLargeSummaryCard(
                      context: context,
                      label: l10n.totalEntries,
                      value: combined.totalEntries.toString(),
                      icon: Icons.list_rounded,
                      color: theme.colorScheme.primary,
                    ),
                  ],
                ),
              ),
            ),

            // Status Breakdown
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),
                    Text(
                      l10n.statusBreakdown,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 50,
                child: GestureDetector(
                  onHorizontalDragStart: (_) {},
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                    _buildCompactPill(
                      context: context,
                      label: l10n.dueNow,
                      value: combined.dueCount.toString(),
                      icon: Icons.warning_rounded,
                      color: const Color(0xFFEF4444),
                    ),
                    _buildCompactPill(
                      context: context,
                      label: l10n.partiallyPaid,
                      value: combined.partiallyPaidCount.toString(),
                      icon: Icons.hourglass_bottom_rounded,
                      color: const Color(0xFFD97706),
                    ),
                    _buildCompactPill(
                      context: context,
                      label: l10n.dueSoon,
                      value: combined.soonCount.toString(),
                      icon: Icons.schedule_rounded,
                      color: const Color(0xFFF59E0B),
                    ),
                    _buildCompactPill(
                      context: context,
                      label: l10n.notDue,
                      value: combined.notDueCount.toString(),
                      icon: Icons.access_time_rounded,
                      color: const Color(0xFF6B7280),
                    ),
                  ],
                  ),
                ),
              ),
            ),

            // Comparison Section
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    Text(
                      l10n.incomeVsWealth,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _buildComparisonCard(
                            context: context,
                            title: l10n.income,
                            icon: Icons.attach_money_rounded,
                            color: const Color(0xFF3B82F6),
                            metrics: [
                              _MetricData(l10n.entries, income.totalEntries.toString()),
                              _MetricData(l10n.dueNow, income.dueCount.toString()),
                              _MetricData(l10n.dueSoon, income.soonCount.toString()),
                              _MetricData(l10n.notDue, income.notDueCount.toString()),
                              _MetricData(l10n.paid, '€${income.paidTotal.toStringAsFixed(0)}'),
                              _MetricData(l10n.zakatable, '€${income.pendingTotal.toStringAsFixed(0)}'),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildComparisonCard(
                            context: context,
                            title: l10n.wealth,
                            icon: Icons.savings_rounded,
                            color: const Color(0xFF8B5CF6),
                            metrics: [
                              _MetricData(l10n.assets, wealth.totalEntries.toString()),
                              _MetricData(l10n.dueNow, wealth.dueCount.toString()),
                              _MetricData(l10n.dueSoon, wealth.soonCount.toString()),
                              _MetricData(l10n.notDue, wealth.notDueCount.toString()),
                              _MetricData(l10n.paid, '€${wealth.paidTotal.toStringAsFixed(0)}'),
                              _MetricData(l10n.zakatable, '€${wealth.pendingTotal.toStringAsFixed(0)}'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Net Worth Chart
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: NetWorthLineChart(),
              ),
            ),

            // Bottom padding
            const SliverToBoxAdapter(
              child: SizedBox(height: 80),
            ),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text('Error loading statistics: $err'),
        ),
      ),
    );
  }

  Widget _buildLargeSummaryCard({
    required BuildContext context,
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactPill({
    required BuildContext context,
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(right: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: color.withValues(alpha: 0.2),
          width: 1,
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
            child: Icon(icon, color: color, size: 14),
          ),
          const SizedBox(width: 8),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface,
                  fontSize: value.length > 5 ? 12 : 13,
                ),
              ),
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                  fontSize: 10,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildComparisonCard({
    required BuildContext context,
    required String title,
    required IconData icon,
    required Color color,
    required List<_MetricData> metrics,
  }) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...metrics.map((metric) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  metric.label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                Text(
                  metric.value,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }
}

class _MetricData {
  final String label;
  final String value;

  _MetricData(this.label, this.value);
}

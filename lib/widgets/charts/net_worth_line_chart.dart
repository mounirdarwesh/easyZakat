import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../data/models/net_worth_snapshot.dart';
import '../../providers/chart_data_providers.dart';
import '../../l10n/app_localizations.dart';

class NetWorthLineChart extends ConsumerStatefulWidget {
  const NetWorthLineChart({super.key});

  @override
  ConsumerState<NetWorthLineChart> createState() => _NetWorthLineChartState();
}

class _NetWorthLineChartState extends ConsumerState<NetWorthLineChart> {
  String _selectedTimeRange = '12months';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final snapshotsAsync = ref.watch(netWorthSnapshotsProvider(_selectedTimeRange));

    final timeRangeLabels = {
      '3months': l10n.last3Months,
      '6months': l10n.last6Months,
      '12months': l10n.lastYear,
      'all': l10n.allTime,
    };

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with title
            Text(
              l10n.netWorthTimeline,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.totalMoneyDevelopment,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 16),

            // Time range filter buttons
            GestureDetector(
              onHorizontalDragStart: (_) {},
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: timeRangeLabels.entries.map((entry) {
                    final isSelected = _selectedTimeRange == entry.key;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(entry.value),
                        selected: isSelected,
                        onSelected: (selected) {
                          if (selected) {
                            setState(() {
                              _selectedTimeRange = entry.key;
                            });
                          }
                        },
                        backgroundColor: theme.colorScheme.surface,
                        selectedColor: theme.colorScheme.primaryContainer,
                        checkmarkColor: theme.colorScheme.onPrimaryContainer,
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Chart
            SizedBox(
              height: 250,
              child: snapshotsAsync.when(
                data: (snapshots) {
                  if (snapshots.isEmpty) {
                    return Center(
                      child: Text(
                        l10n.noDataAvailable,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                        ),
                      ),
                    );
                  }

                  return _buildChart(snapshots, theme);
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stack) => Center(
                  child: Text(
                    'Error loading chart',
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Legend
            _buildLegend(theme),
          ],
        ),
      ),
    );
  }

  Widget _buildChart(List<NetWorthSnapshot> snapshots, ThemeData theme) {
    final currencyFormat = NumberFormat.currency(symbol: '€', decimalDigits: 0);

    // Calculate min and max values for Y-axis
    final values = snapshots.map((s) => s.total).toList();
    final minY = values.isEmpty ? 0.0 : values.reduce((a, b) => a < b ? a : b);
    final maxY = values.isEmpty ? 100.0 : values.reduce((a, b) => a > b ? a : b);
    final yRange = maxY - minY;
    final yPadding = yRange > 0 ? yRange * 0.1 : 10.0; // 10% padding or minimum 10

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: yRange > 0 ? yRange / 5 : 2.0,
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: theme.colorScheme.outline.withValues(alpha: 0.2),
              strokeWidth: 1,
            );
          },
        ),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 60,
              getTitlesWidget: (value, meta) {
                return Text(
                  currencyFormat.format(value),
                  style: theme.textTheme.labelSmall,
                );
              },
            ),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 45,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= snapshots.length) {
                  return const SizedBox();
                }

                final date = snapshots[index].date;
                final dateFormat = DateFormat('MMM\nyy');

                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    dateFormat.format(date),
                    style: theme.textTheme.labelSmall,
                    textAlign: TextAlign.center,
                  ),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(
          show: true,
          border: Border.all(
            color: theme.colorScheme.outline.withValues(alpha: 0.2),
          ),
        ),
        minX: 0,
        maxX: (snapshots.length - 1).toDouble(),
        minY: minY - yPadding,
        maxY: maxY + yPadding,
        lineBarsData: [
          LineChartBarData(
            spots: snapshots.asMap().entries.map((entry) {
              return FlSpot(entry.key.toDouble(), entry.value.total);
            }).toList(),
            isCurved: true,
            color: theme.colorScheme.primary,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, barData, index) {
                return FlDotCirclePainter(
                  radius: 4,
                  color: theme.colorScheme.primary,
                  strokeWidth: 2,
                  strokeColor: theme.colorScheme.surface,
                );
              },
            ),
            belowBarData: BarAreaData(
              show: true,
              color: theme.colorScheme.primary.withValues(alpha: 0.1),
            ),
          ),
        ],
        lineTouchData: LineTouchData(
          enabled: true,
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((spot) {
                final snapshot = snapshots[spot.x.toInt()];
                final dateFormat = DateFormat.yMMMd();

                return LineTooltipItem(
                  '${dateFormat.format(snapshot.date)}\n',
                  theme.textTheme.bodySmall!.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                  children: [
                    TextSpan(
                      text: 'Total: ${currencyFormat.format(snapshot.total)}\n',
                      style: theme.textTheme.bodySmall!.copyWith(
                        color: Colors.white,
                      ),
                    ),
                    TextSpan(
                      text: 'Income: ${currencyFormat.format(snapshot.incomeBalance)}\n',
                      style: theme.textTheme.bodySmall!.copyWith(
                        color: Colors.white70,
                      ),
                    ),
                    TextSpan(
                      text: 'Wealth: ${currencyFormat.format(snapshot.wealthBalance)}',
                      style: theme.textTheme.bodySmall!.copyWith(
                        color: Colors.white70,
                      ),
                    ),
                  ],
                );
              }).toList();
            },
          ),
        ),
      ),
    );
  }

  Widget _buildLegend(ThemeData theme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildLegendItem(
          theme,
          color: theme.colorScheme.primary,
          label: 'Total Net Worth',
        ),
      ],
    );
  }

  Widget _buildLegendItem(ThemeData theme, {required Color color, required String label}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 3,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}

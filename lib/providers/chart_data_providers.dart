import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/net_worth_snapshot.dart';
import '../services/balance_calculator_service.dart';
import 'providers.dart';

/// Provider for balance calculator service
final balanceCalculatorProvider = Provider<BalanceCalculatorService>((ref) {
  final db = ref.watch(databaseProvider);
  return BalanceCalculatorService(db);
});

/// Provider for net worth snapshots with time range filter
/// timeRange: '3months', '6months', '12months', or 'all'
final netWorthSnapshotsProvider =
    FutureProvider.family<List<NetWorthSnapshot>, String>((ref, timeRange) async {
  final calculator = ref.watch(balanceCalculatorProvider);

  // Watch entry providers to trigger rebuild when data changes
  ref.watch(entriesNotifierProvider);
  ref.watch(wealthNotifierProvider);

  final now = DateTime.now();

  // Determine start date based on time range
  final startDate = calculator.getStartDateForFilter(timeRange);

  // Generate monthly snapshots
  final snapshots = await calculator.generateMonthlySnapshots(
    startDate: startDate,
    endDate: now,
  );

  return snapshots;
});

/// Provider for current net worth (today's snapshot)
final currentNetWorthProvider = FutureProvider<NetWorthSnapshot>((ref) async {
  final calculator = ref.watch(balanceCalculatorProvider);

  // Watch entry providers to trigger rebuild when data changes
  ref.watch(entriesNotifierProvider);
  ref.watch(wealthNotifierProvider);

  final now = DateTime.now();

  final incomeBalance = await calculator.calculateIncomeBalanceAt(now);
  final wealthBalance = await calculator.calculateWealthBalanceAt(now);

  return NetWorthSnapshot(
    date: now,
    incomeBalance: incomeBalance,
    wealthBalance: wealthBalance,
  );
});

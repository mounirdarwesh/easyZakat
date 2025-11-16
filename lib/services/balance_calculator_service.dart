import '../data/database/database_helper.dart';
import '../data/models/net_worth_snapshot.dart';

/// Service for calculating historical balances from database records
class BalanceCalculatorService {
  final DatabaseHelper _db;

  BalanceCalculatorService(this._db);

  /// Calculate total income balance at a specific date
  /// Sums all income_history entries where received_date <= date
  Future<double> calculateIncomeBalanceAt(DateTime date) async {
    final allEntries = await _db.getAllEntries();
    double total = 0.0;

    // Get history for each income category and sum deposits up to target date
    for (final entry in allEntries) {
      final history = await _db.getIncomeHistory(entry.id);

      final relevantDeposits = history
          .where((h) =>
              h.receivedDate.isBefore(date) ||
              h.receivedDate.isAtSameMomentAs(date))
          .fold<double>(0.0, (sum, h) => sum + h.amount);

      total += relevantDeposits;
    }

    return total;
  }

  /// Calculate total wealth balance at a specific date
  /// Reconstructs balance by applying all wealth_history changes up to date
  Future<double> calculateWealthBalanceAt(DateTime date) async {
    final allEntries = await _db.getAllWealthEntries();
    double total = 0.0;

    for (final entry in allEntries) {
      // Skip entries not yet acquired at target date
      if (entry.dateAcquired.isAfter(date)) continue;

      // Get history for this entry up to target date
      final history = await _db.getWealthHistory(entry.id);
      final relevantHistory = history
          .where((h) =>
              h.changedAt.isBefore(date) || h.changedAt.isAtSameMomentAs(date))
          .toList()
        ..sort((a, b) => a.changedAt.compareTo(b.changedAt));

      // If no history exists yet, check if entry was acquired by this date
      if (relevantHistory.isEmpty) {
        // If entry was acquired on or before target date, use current balance
        // This handles entries that haven't had any balance changes yet
        if (entry.dateAcquired.isBefore(date) ||
            entry.dateAcquired.isAtSameMomentAs(date)) {
          total += entry.currentBalance;
        }
        continue;
      }

      // Use the most recent balance from history
      total += relevantHistory.last.newBalance;
    }

    return total;
  }

  /// Generate monthly snapshots for a date range
  /// Returns a snapshot for the end of each month
  Future<List<NetWorthSnapshot>> generateMonthlySnapshots({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final snapshots = <NetWorthSnapshot>[];

    // Normalize start date to end of first month
    DateTime currentDate = DateTime(startDate.year, startDate.month + 1, 0);

    while (currentDate.isBefore(endDate) ||
        currentDate.isAtSameMomentAs(endDate)) {
      final incomeBalance = await calculateIncomeBalanceAt(currentDate);
      final wealthBalance = await calculateWealthBalanceAt(currentDate);

      snapshots.add(NetWorthSnapshot(
        date: currentDate,
        incomeBalance: incomeBalance,
        wealthBalance: wealthBalance,
      ));

      // Move to end of next month
      currentDate = DateTime(currentDate.year, currentDate.month + 2, 0);
    }

    // Add current snapshot if endDate is today
    final now = DateTime.now();
    if (endDate.isAfter(now.subtract(const Duration(days: 1)))) {
      final incomeBalance = await calculateIncomeBalanceAt(now);
      final wealthBalance = await calculateWealthBalanceAt(now);

      snapshots.add(NetWorthSnapshot(
        date: now,
        incomeBalance: incomeBalance,
        wealthBalance: wealthBalance,
      ));
    }

    return snapshots;
  }

  /// Get date range for time filter selection
  DateTime getStartDateForFilter(String filter) {
    final now = DateTime.now();

    switch (filter) {
      case '3months':
        return DateTime(now.year, now.month - 3, now.day);
      case '6months':
        return DateTime(now.year, now.month - 6, now.day);
      case '12months':
      case '1year':
        return DateTime(now.year - 1, now.month, now.day);
      case 'all':
      default:
        // Return a date far enough in the past to capture all data
        return DateTime(2000, 1, 1);
    }
  }
}

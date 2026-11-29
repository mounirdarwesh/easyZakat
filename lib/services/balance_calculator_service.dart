import '../data/database/database_helper.dart';
import '../data/models/income_history.dart';
import '../data/models/net_worth_snapshot.dart';
import '../data/models/wealth_entry.dart';
import '../data/models/wealth_history.dart';

/// Everything needed to rebuild past balances, loaded once
class _BalanceData {
  final List<IncomeHistory> incomeHistory;
  final List<WealthEntry> wealthEntries;

  /// Balance changes per wealth entry, oldest first
  final Map<String, List<WealthHistory>> wealthHistory;

  _BalanceData(this.incomeHistory, this.wealthEntries, this.wealthHistory);
}

/// Service for calculating historical balances from database records
class BalanceCalculatorService {
  final DatabaseHelper _db;

  BalanceCalculatorService(this._db);

  Future<_BalanceData> _load() async {
    final incomeHistory = await _db.getAllIncomeHistory();
    final wealthEntries = await _db.getAllWealthEntries();

    final wealthHistory = <String, List<WealthHistory>>{};
    for (final change in await _db.getAllWealthHistory()) {
      (wealthHistory[change.wealthEntryId] ??= []).add(change);
    }

    return _BalanceData(incomeHistory, wealthEntries, wealthHistory);
  }

  double _incomeBalanceAt(_BalanceData data, DateTime date) {
    double total = 0.0;
    for (final record in data.incomeHistory) {
      // Deposits are positive, transfers out to a wealth asset negative
      if (!record.receivedDate.isAfter(date)) {
        total += record.amount;
      }
    }
    return total;
  }

  double _wealthBalanceAt(_BalanceData data, DateTime date) {
    double total = 0.0;

    for (final entry in data.wealthEntries) {
      // Skip entries not yet acquired at target date
      if (entry.dateAcquired.isAfter(date)) continue;

      final history = data.wealthHistory[entry.id] ?? const <WealthHistory>[];
      if (history.isEmpty) {
        // The balance never changed
        total += entry.currentBalance;
        continue;
      }

      // Last change on or before the date
      WealthHistory? latest;
      for (final change in history) {
        if (change.changedAt.isAfter(date)) break;
        latest = change;
      }

      // Before the first recorded change the entry held what that change
      // started from, not today's balance.
      total += latest?.newBalance ?? history.first.previousBalance;
    }

    return total;
  }

  /// Calculate total income balance at a specific date
  /// Sums all income_history entries where received_date <= date
  Future<double> calculateIncomeBalanceAt(DateTime date) async {
    return _incomeBalanceAt(await _load(), date);
  }

  /// Calculate total wealth balance at a specific date
  /// Reconstructs balance by applying all wealth_history changes up to date
  Future<double> calculateWealthBalanceAt(DateTime date) async {
    return _wealthBalanceAt(await _load(), date);
  }

  /// Income and wealth balance at [date] in one snapshot
  Future<NetWorthSnapshot> snapshotAt(DateTime date) async {
    final data = await _load();
    return NetWorthSnapshot(
      date: date,
      incomeBalance: _incomeBalanceAt(data, date),
      wealthBalance: _wealthBalanceAt(data, date),
    );
  }

  /// The last moment of the month that [year]/[month] falls in.
  /// A month outside 1-12 rolls over into the neighbouring year.
  static DateTime endOfMonth(int year, int month) {
    return DateTime(year, month + 1, 1).subtract(const Duration(milliseconds: 1));
  }

  /// Generate monthly snapshots for a date range
  /// Returns a snapshot for the end of each month
  Future<List<NetWorthSnapshot>> generateMonthlySnapshots({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final data = await _load();
    final snapshots = <NetWorthSnapshot>[];

    NetWorthSnapshot snapshot(DateTime date) => NetWorthSnapshot(
          date: date,
          incomeBalance: _incomeBalanceAt(data, date),
          wealthBalance: _wealthBalanceAt(data, date),
        );

    // End of the day, so changes made on the last day of a month count
    var year = startDate.year;
    var month = startDate.month;
    var currentDate = endOfMonth(year, month);

    while (!currentDate.isAfter(endDate)) {
      snapshots.add(snapshot(currentDate));

      month++;
      if (month > 12) {
        month = 1;
        year++;
      }
      currentDate = endOfMonth(year, month);
    }

    // Add current snapshot if endDate is today
    final now = DateTime.now();
    if (endDate.isAfter(now.subtract(const Duration(days: 1)))) {
      snapshots.add(snapshot(now));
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

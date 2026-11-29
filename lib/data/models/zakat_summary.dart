import '../../services/zakat_calculator.dart';
import 'enums.dart';

/// What income categories and wealth assets have in common for zakat:
/// a balance, a hawl date and a payment date.
mixin ZakatTrackable {
  double get currentBalance;
  DateTime get hawlDate;
  double get zakatAmount;
  DateTime? get paidAt;

  /// Zakat status on [now]. [reminderDays] is the "due soon" window.
  EntryStatus getStatus(
    DateTime now, {
    int reminderDays = ZakatCalculator.defaultReminderDays,
  }) {
    return ZakatCalculator.calculateStatus(
      hawlDate: hawlDate,
      paidAt: paidAt,
      balance: currentBalance,
      now: now,
      reminderDays: reminderDays,
    );
  }

  /// Hawl date reached and not paid for
  bool isDue(DateTime now) => getStatus(now) == EntryStatus.due;
}

/// Totals over a list of income categories or wealth assets
class ZakatSummary {
  final int dueCount;
  final int soonCount;
  final int notDueCount;
  final int paidCount;

  /// Zakat of entries currently in the paid state
  final double paidTotal;

  /// Zakat of entries that are due or due soon
  final double pendingTotal;

  final double totalBalance;
  final int totalEntries;

  const ZakatSummary({
    this.dueCount = 0,
    this.soonCount = 0,
    this.notDueCount = 0,
    this.paidCount = 0,
    this.paidTotal = 0,
    this.pendingTotal = 0,
    this.totalBalance = 0,
    this.totalEntries = 0,
  });

  factory ZakatSummary.fromEntries(
    Iterable<ZakatTrackable> entries,
    DateTime now, {
    int reminderDays = ZakatCalculator.defaultReminderDays,
  }) {
    int dueCount = 0;
    int soonCount = 0;
    int notDueCount = 0;
    int paidCount = 0;
    double paidTotal = 0;
    double pendingTotal = 0;
    double totalBalance = 0;
    int totalEntries = 0;

    for (final entry in entries) {
      totalEntries++;
      totalBalance += entry.currentBalance;

      switch (entry.getStatus(now, reminderDays: reminderDays)) {
        case EntryStatus.due:
          dueCount++;
          pendingTotal += entry.zakatAmount;
        case EntryStatus.soon:
          soonCount++;
          pendingTotal += entry.zakatAmount;
        case EntryStatus.paid:
          paidCount++;
          paidTotal += entry.zakatAmount;
        case EntryStatus.notDue:
          notDueCount++;
      }
    }

    return ZakatSummary(
      dueCount: dueCount,
      soonCount: soonCount,
      notDueCount: notDueCount,
      paidCount: paidCount,
      paidTotal: paidTotal,
      pendingTotal: pendingTotal,
      totalBalance: totalBalance,
      totalEntries: totalEntries,
    );
  }

  ZakatSummary operator +(ZakatSummary other) {
    return ZakatSummary(
      dueCount: dueCount + other.dueCount,
      soonCount: soonCount + other.soonCount,
      notDueCount: notDueCount + other.notDueCount,
      paidCount: paidCount + other.paidCount,
      paidTotal: paidTotal + other.paidTotal,
      pendingTotal: pendingTotal + other.pendingTotal,
      totalBalance: totalBalance + other.totalBalance,
      totalEntries: totalEntries + other.totalEntries,
    );
  }
}

/// Income and wealth summaries side by side, plus their sum
class CombinedSummary {
  final ZakatSummary income;
  final ZakatSummary wealth;

  const CombinedSummary({required this.income, required this.wealth});

  ZakatSummary get combined => income + wealth;
}

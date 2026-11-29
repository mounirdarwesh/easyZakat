import '../../services/zakat_calculator.dart';
import 'enums.dart';
import 'zakat_cycle.dart';

/// What income categories and wealth assets have in common for zakat:
/// a balance, the next hawl date and the zakat cycles of past hawls.
mixin ZakatTrackable {
  String get id;
  double get currentBalance;

  /// The next anniversary. Hawl dates that have passed live in [cycles].
  DateTime get hawlDate;

  /// 2.5% of the current balance: an estimate of what the next hawl will owe
  double get zakatAmount;

  /// Zakat cycles of this entry, oldest hawl first
  List<ZakatCycle> get cycles;

  /// Cycles that still have zakat owed, oldest first
  List<ZakatCycle> get openCycles => cycles.where((c) => c.isOpen).toList();

  /// Zakat still owed across all open cycles
  double get outstandingZakat => cycles.fold(0.0, (sum, c) => sum + c.remaining);

  /// Zakat owed for the open cycles before any payment
  double get openZakatDue =>
      cycles.where((c) => c.isOpen).fold(0.0, (sum, c) => sum + c.zakatDue);

  /// Paid so far towards the open cycles
  double get openZakatPaid =>
      cycles.where((c) => c.isOpen).fold(0.0, (sum, c) => sum + c.totalPaid);

  /// Everything ever paid for this entry
  double get totalZakatPaid => cycles.fold(0.0, (sum, c) => sum + c.totalPaid);

  bool get hasPayments => cycles.any((c) => c.totalPaid > 0);

  /// When the most recent cycle was settled, if any was
  DateTime? get lastPaidAt {
    DateTime? latest;
    for (final cycle in cycles) {
      final closedAt = cycle.closedAt;
      if (closedAt != null && (latest == null || closedAt.isAfter(latest))) {
        latest = closedAt;
      }
    }
    return latest;
  }

  /// Zakat status on [now]. [reminderDays] is the "due soon" window.
  EntryStatus getStatus(
    DateTime now, {
    int reminderDays = ZakatCalculator.defaultReminderDays,
  }) {
    return ZakatCalculator.calculateStatus(
      hawlDate: hawlDate,
      cycles: cycles,
      balance: currentBalance,
      now: now,
      reminderDays: reminderDays,
    );
  }

  /// A hawl has passed and nothing was paid for it yet
  bool isDue(DateTime now) => getStatus(now) == EntryStatus.due;
}

/// Totals over a list of income categories or wealth assets
class ZakatSummary {
  final int dueCount;
  final int soonCount;
  final int notDueCount;
  final int partiallyPaidCount;
  final int paidCount;

  /// Everything paid so far, across all hawls
  final double paidTotal;

  /// Zakat still owed for hawls that have passed, plus the estimate for
  /// entries whose hawl is inside the reminder window
  final double pendingTotal;

  final double totalBalance;
  final int totalEntries;

  const ZakatSummary({
    this.dueCount = 0,
    this.soonCount = 0,
    this.notDueCount = 0,
    this.partiallyPaidCount = 0,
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
    int partiallyPaidCount = 0;
    int paidCount = 0;
    double paidTotal = 0;
    double pendingTotal = 0;
    double totalBalance = 0;
    int totalEntries = 0;

    for (final entry in entries) {
      totalEntries++;
      totalBalance += entry.currentBalance;
      paidTotal += entry.totalZakatPaid;
      pendingTotal += entry.outstandingZakat;

      switch (entry.getStatus(now, reminderDays: reminderDays)) {
        case EntryStatus.due:
          dueCount++;
        case EntryStatus.partiallyPaid:
          partiallyPaidCount++;
        case EntryStatus.soon:
          soonCount++;
          pendingTotal += entry.zakatAmount;
        case EntryStatus.paid:
          paidCount++;
        case EntryStatus.notDue:
          notDueCount++;
      }
    }

    return ZakatSummary(
      dueCount: dueCount,
      soonCount: soonCount,
      notDueCount: notDueCount,
      partiallyPaidCount: partiallyPaidCount,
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
      partiallyPaidCount: partiallyPaidCount + other.partiallyPaidCount,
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

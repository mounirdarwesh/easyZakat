import 'package:easyzakat/data/models/enums.dart';
import 'package:easyzakat/data/models/wealth_entry.dart';
import 'package:easyzakat/data/models/zakat_cycle.dart';
import 'package:easyzakat/data/models/zakat_summary.dart';
import 'package:easyzakat/services/zakat_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

ZakatCycle cycle({
  required double due,
  double paid = 0,
  DateTime? closedAt,
  DateTime? hawlDate,
}) {
  return ZakatCycle(
    id: 'c-$due-$paid-$closedAt',
    ownerType: ZakatOwnerType.wealth,
    ownerId: 'owner',
    hawlDate: hawlDate ?? DateTime(2024, 6, 21),
    balanceAtHawl: due / 0.025,
    zakatDue: due,
    totalPaid: paid,
    closedAt: closedAt,
  );
}

WealthEntry asset({
  required double balance,
  required DateTime hawlDate,
  List<ZakatCycle> cycles = const [],
}) {
  return WealthEntry(
    id: 'a-$balance-$hawlDate',
    name: 'Asset',
    type: WealthType.bankAccount,
    currentBalance: balance,
    currency: Currency.eur,
    dateAcquired: DateTime(2020, 1, 1),
    hawlDate: hawlDate,
    zakatAmount: ZakatCalculator.calculateZakat(balance),
    lastUpdated: DateTime(2020, 1, 1),
    cycles: cycles,
  );
}

void main() {
  group('calculateZakat', () {
    test('is 2.5% of the balance', () {
      expect(ZakatCalculator.calculateZakat(10000), 250);
      expect(ZakatCalculator.calculateZakat(1), closeTo(0.025, 1e-12));
    });

    test('is zero for an empty or negative balance', () {
      expect(ZakatCalculator.calculateZakat(0), 0);
      expect(ZakatCalculator.calculateZakat(-500), 0);
    });
  });

  group('hawl dates', () {
    test('the hawl date is hawlDays calendar days after the start', () {
      expect(
        ZakatCalculator.calculateHawlDate(DateTime(2025, 1, 1), 354),
        DateTime(2025, 12, 21),
      );
    });

    test('the time of day survives a daylight saving change', () {
      final start = DateTime(2025, 3, 1, 9, 30);
      final hawl = ZakatCalculator.calculateHawlDate(start, 354);
      expect(hawl.hour, 9);
      expect(hawl.minute, 30);
    });

    test('the next hawl is counted from the previous hawl date', () {
      final hawl = DateTime(2025, 12, 21);
      expect(ZakatCalculator.nextHawlDate(hawl, 354), DateTime(2026, 12, 10));
    });

    test('daysUntilHawl counts calendar days, not 24 hour blocks', () {
      final hawl = DateTime(2025, 6, 10, 8);
      expect(ZakatCalculator.daysUntilHawl(hawl, DateTime(2025, 6, 9, 23, 59)), 1);
      expect(ZakatCalculator.daysUntilHawl(hawl, DateTime(2025, 6, 10, 0, 1)), 0);
      expect(ZakatCalculator.daysUntilHawl(hawl, DateTime(2025, 6, 10, 23, 59)), 0);
      expect(ZakatCalculator.daysUntilHawl(hawl, DateTime(2025, 6, 11, 0, 1)), -1);
    });
  });

  group('calculateStatus', () {
    final hawl = DateTime(2025, 6, 10, 12);

    EntryStatus status(
      DateTime now, {
      List<ZakatCycle> cycles = const [],
      double balance = 1000,
      int reminderDays = 30,
    }) {
      return ZakatCalculator.calculateStatus(
        hawlDate: hawl,
        cycles: cycles,
        balance: balance,
        now: now,
        reminderDays: reminderDays,
      );
    }

    final settled = cycle(due: 25, paid: 25, closedAt: DateTime(2024, 6, 25));

    test('not due before the reminder window', () {
      expect(status(DateTime(2025, 5, 10)), EntryStatus.notDue);
    });

    test('due soon inside the reminder window', () {
      expect(status(DateTime(2025, 5, 11)), EntryStatus.soon);
      expect(status(DateTime(2025, 6, 9)), EntryStatus.soon);
    });

    test('due on the hawl date itself, from the start of the day', () {
      expect(status(DateTime(2025, 6, 10, 0, 1)), EntryStatus.due);
      expect(status(DateTime(2025, 6, 10, 23)), EntryStatus.due);
      expect(status(DateTime(2025, 7, 1)), EntryStatus.due);
    });

    test('the reminder window follows the setting', () {
      final now = DateTime(2025, 5, 1); // 40 days before
      expect(status(now, reminderDays: 30), EntryStatus.notDue);
      expect(status(now, reminderDays: 60), EntryStatus.soon);
      expect(status(DateTime(2025, 6, 5), reminderDays: 3), EntryStatus.notDue);
    });

    test('an unsettled cycle is due, whatever the next hawl date says', () {
      expect(status(DateTime(2025, 1, 1), cycles: [cycle(due: 25)]), EntryStatus.due);
    });

    test('an unsettled cycle with a payment is partially paid', () {
      expect(
        status(DateTime(2025, 1, 1), cycles: [cycle(due: 25, paid: 10)]),
        EntryStatus.partiallyPaid,
      );
    });

    test('one settled and one unsettled cycle is still due', () {
      expect(
        status(DateTime(2025, 1, 1), cycles: [settled, cycle(due: 30)]),
        EntryStatus.due,
      );
    });

    test('paid lasts only until the next hawl comes close', () {
      expect(status(DateTime(2025, 1, 1), cycles: [settled]), EntryStatus.paid);
      expect(status(DateTime(2025, 6, 1), cycles: [settled]), EntryStatus.soon);
      expect(status(DateTime(2025, 6, 10), cycles: [settled]), EntryStatus.due);
    });

    test('an empty entry never becomes due, but a passed hawl stays owed', () {
      expect(status(DateTime(2025, 7, 1), balance: 0), EntryStatus.notDue);
      expect(status(DateTime(2025, 7, 1), balance: 0, cycles: [settled]), EntryStatus.paid);
      expect(status(DateTime(2025, 7, 1), balance: 0, cycles: [cycle(due: 25)]), EntryStatus.due);
    });
  });

  group('ZakatSummary', () {
    test('counts and totals by status', () {
      final now = DateTime(2025, 6, 10);
      final summary = ZakatSummary.fromEntries([
        // due: a passed hawl owes 25
        asset(balance: 1000, hawlDate: DateTime(2026, 5, 20), cycles: [cycle(due: 25)]),
        // partially paid: 20 of 50
        asset(balance: 2000, hawlDate: DateTime(2026, 5, 20), cycles: [cycle(due: 50, paid: 20)]),
        // due soon: estimate of 100 for the coming hawl
        asset(balance: 4000, hawlDate: DateTime(2025, 6, 20)),
        // not due
        asset(balance: 8000, hawlDate: DateTime(2026, 1, 1)),
        // paid
        asset(
          balance: 16000,
          hawlDate: DateTime(2026, 1, 1),
          cycles: [cycle(due: 400, paid: 400, closedAt: DateTime(2025, 2, 1))],
        ),
      ], now);

      expect(summary.totalEntries, 5);
      expect(summary.dueCount, 1);
      expect(summary.partiallyPaidCount, 1);
      expect(summary.soonCount, 1);
      expect(summary.notDueCount, 1);
      expect(summary.paidCount, 1);
      expect(summary.pendingTotal, 25 + 30 + 100);
      expect(summary.paidTotal, 20 + 400);
      expect(summary.totalBalance, 31000);
    });

    test('summaries add up', () {
      const a = ZakatSummary(dueCount: 1, pendingTotal: 10, totalEntries: 2, notDueCount: 1);
      const b = ZakatSummary(dueCount: 2, pendingTotal: 5, totalEntries: 3, paidTotal: 7);
      final sum = const CombinedSummary(income: a, wealth: b).combined;

      expect(sum.dueCount, 3);
      expect(sum.pendingTotal, 15);
      expect(sum.totalEntries, 5);
      expect(sum.notDueCount, 1);
      expect(sum.paidTotal, 7);
    });
  });
}

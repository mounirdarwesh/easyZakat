import 'package:easyzakat/data/models/enums.dart';
import 'package:easyzakat/data/models/wealth_entry.dart';
import 'package:easyzakat/data/models/zakat_summary.dart';
import 'package:easyzakat/services/zakat_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

WealthEntry asset({
  required double balance,
  required DateTime hawlDate,
  DateTime? paidAt,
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
    paidAt: paidAt,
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
      DateTime? paidAt,
      double balance = 1000,
      int reminderDays = 30,
    }) {
      return ZakatCalculator.calculateStatus(
        hawlDate: hawl,
        paidAt: paidAt,
        balance: balance,
        now: now,
        reminderDays: reminderDays,
      );
    }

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

    test('paid lasts only until the next hawl comes close', () {
      final paidAt = DateTime(2024, 6, 25);
      expect(status(DateTime(2025, 1, 1), paidAt: paidAt), EntryStatus.paid);
      expect(status(DateTime(2025, 6, 1), paidAt: paidAt), EntryStatus.soon);
      expect(status(DateTime(2025, 6, 10), paidAt: paidAt), EntryStatus.due);
    });

    test('an empty entry never becomes due', () {
      expect(status(DateTime(2025, 7, 1), balance: 0), EntryStatus.notDue);
      expect(
        status(DateTime(2025, 7, 1), balance: 0, paidAt: DateTime(2025, 6, 10)),
        EntryStatus.paid,
      );
    });
  });

  group('ZakatSummary', () {
    test('counts and totals by status', () {
      final now = DateTime(2025, 6, 10);
      final summary = ZakatSummary.fromEntries([
        asset(balance: 1000, hawlDate: DateTime(2025, 6, 1)), // due
        asset(balance: 2000, hawlDate: DateTime(2025, 6, 20)), // soon
        asset(balance: 4000, hawlDate: DateTime(2026, 1, 1)), // not due
        asset(balance: 8000, hawlDate: DateTime(2026, 1, 1), paidAt: DateTime(2025, 2, 1)), // paid
      ], now);

      expect(summary.totalEntries, 4);
      expect(summary.dueCount, 1);
      expect(summary.soonCount, 1);
      expect(summary.notDueCount, 1);
      expect(summary.paidCount, 1);
      expect(summary.pendingTotal, 25 + 50);
      expect(summary.paidTotal, 200);
      expect(summary.totalBalance, 15000);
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

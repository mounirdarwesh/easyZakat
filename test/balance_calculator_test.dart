import 'package:easyzakat/data/models/enums.dart';
import 'package:easyzakat/data/models/income_entry.dart';
import 'package:easyzakat/data/models/income_history.dart';
import 'package:easyzakat/data/models/wealth_entry.dart';
import 'package:easyzakat/data/models/wealth_history.dart';
import 'package:easyzakat/services/balance_calculator_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_database.dart';

void main() {
  late TestDatabase testDb;
  late BalanceCalculatorService calculator;

  setUp(() async {
    testDb = await TestDatabase.create();
    calculator = BalanceCalculatorService(testDb.helper);
  });

  tearDown(() async {
    await testDb.dispose();
  });

  Future<void> addAsset(String id, double balance, DateTime acquired) {
    return testDb.helper.insertWealthEntry(WealthEntry(
      id: id,
      name: id,
      type: WealthType.bankAccount,
      currentBalance: balance,
      currency: Currency.eur,
      dateAcquired: acquired,
      hawlDate: acquired,
      zakatAmount: 0,
      lastUpdated: acquired,
    ));
  }

  Future<void> addChange(String assetId, double from, double to, DateTime at) {
    return testDb.helper.insertWealthHistory(WealthHistory(
      id: '$assetId-$at',
      wealthEntryId: assetId,
      previousBalance: from,
      newBalance: to,
      changedAt: at,
    ));
  }

  Future<void> addIncome(String id, List<(double, DateTime)> records) async {
    await testDb.helper.insertEntry(IncomeEntry(
      id: id,
      monthNumber: 1,
      monthName: 'January',
      currentBalance: records.fold(0, (sum, r) => sum + r.$1),
      dateFirstReceived: records.first.$2,
      lastUpdated: records.last.$2,
      currency: Currency.eur,
      hawlDate: records.first.$2,
      zakatAmount: 0,
    ));
    for (final (amount, date) in records) {
      await testDb.helper.insertIncomeHistory(IncomeHistory(
        id: '$id-$date',
        incomeCategoryId: id,
        type: EntryType.salary,
        amount: amount,
        receivedDate: date,
      ));
    }
  }

  group('wealth balance at a date', () {
    test('before the first change it is the balance that change started from', () async {
      await addAsset('bank', 5000, DateTime(2025, 1, 1));
      await addChange('bank', 1000, 3000, DateTime(2025, 3, 10));
      await addChange('bank', 3000, 5000, DateTime(2025, 5, 10));

      expect(await calculator.calculateWealthBalanceAt(DateTime(2025, 2, 1)), 1000);
      expect(await calculator.calculateWealthBalanceAt(DateTime(2025, 4, 1)), 3000);
      expect(await calculator.calculateWealthBalanceAt(DateTime(2025, 6, 1)), 5000);
    });

    test('an asset counts only from the day it was acquired', () async {
      await addAsset('gold', 700, DateTime(2025, 4, 1));

      expect(await calculator.calculateWealthBalanceAt(DateTime(2025, 3, 31)), 0);
      expect(await calculator.calculateWealthBalanceAt(DateTime(2025, 4, 2)), 700);
    });
  });

  group('income balance at a date', () {
    test('adds deposits up to the date and subtracts transfers out', () async {
      await addIncome('jan', [
        (1000, DateTime(2025, 1, 5)),
        (500, DateTime(2025, 2, 5)),
        (-1500, DateTime(2025, 3, 5)),
      ]);

      expect(await calculator.calculateIncomeBalanceAt(DateTime(2025, 1, 31)), 1000);
      expect(await calculator.calculateIncomeBalanceAt(DateTime(2025, 2, 28)), 1500);
      expect(await calculator.calculateIncomeBalanceAt(DateTime(2025, 3, 31)), 0);
    });
  });

  group('monthly snapshots', () {
    test('a change on the last day of a month belongs to that month', () async {
      await addAsset('bank', 900, DateTime(2025, 1, 1));
      await addChange('bank', 100, 900, DateTime(2025, 1, 31, 15));

      final snapshots = await calculator.generateMonthlySnapshots(
        startDate: DateTime(2025, 1, 10),
        endDate: DateTime(2025, 3, 15),
      );

      expect(snapshots.map((s) => s.date.month), [1, 2]);
      expect(snapshots.first.date.day, 31);
      expect(snapshots.first.wealthBalance, 900);
      expect(snapshots.last.date.day, 28);
    });

    test('month ends roll over the year', () async {
      final snapshots = await calculator.generateMonthlySnapshots(
        startDate: DateTime(2024, 11, 1),
        endDate: DateTime(2025, 2, 1),
      );

      expect(
        snapshots.map((s) => '${s.date.year}-${s.date.month}-${s.date.day}'),
        ['2024-11-30', '2024-12-31', '2025-1-31'],
      );
    });
  });
}

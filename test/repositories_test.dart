import 'package:easyzakat/data/models/enums.dart';
import 'package:easyzakat/data/repositories/entries_repository.dart';
import 'package:easyzakat/data/repositories/settings_repository.dart';
import 'package:easyzakat/data/repositories/wealth_repository.dart';
import 'package:easyzakat/services/balance_calculator_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_database.dart';

void main() {
  late TestDatabase testDb;
  late EntriesRepository income;
  late WealthRepository wealth;

  setUp(() async {
    testDb = await TestDatabase.create();
    income = EntriesRepository(testDb.helper);
    wealth = WealthRepository(testDb.helper);
  });

  tearDown(() async {
    await testDb.dispose();
  });

  Future<int> count(String table) async {
    final db = await testDb.helper.database;
    final rows = await db.rawQuery('SELECT COUNT(*) AS c FROM $table');
    return rows.first['c'] as int;
  }

  group('income', () {
    test('the first deposit creates the category and starts its hawl', () async {
      final entry = await income.addIncomeToMonth(
        monthNumber: 3,
        type: EntryType.salary,
        amount: 1000,
        currency: Currency.eur,
        hawlDays: 354,
        receivedDate: DateTime(2025, 3, 1),
      );

      expect(entry.monthName, 'March');
      expect(entry.currentBalance, 1000);
      expect(entry.zakatAmount, 25);
      expect(entry.hawlDate, DateTime(2026, 2, 18));
      expect(await income.getIncomeHistory(entry.id), hasLength(1));
    });

    test('a later deposit adds to the balance and keeps the hawl date', () async {
      final first = await income.addIncomeToMonth(
        monthNumber: 3,
        type: EntryType.salary,
        amount: 1000,
        currency: Currency.eur,
        hawlDays: 354,
        receivedDate: DateTime(2025, 3, 1),
      );
      final second = await income.addIncomeToMonth(
        monthNumber: 3,
        type: EntryType.gift,
        amount: 500,
        currency: Currency.eur,
        hawlDays: 354,
        receivedDate: DateTime(2025, 9, 1),
      );

      expect(second.id, first.id);
      expect(second.currentBalance, 1500);
      expect(second.zakatAmount, 37.5);
      expect(second.hawlDate, first.hawlDate);
      expect(await income.getAllEntries(), hasLength(1));
      expect(await income.getIncomeHistory(first.id), hasLength(2));
    });

    test('deleting a category deletes its deposits', () async {
      final entry = await income.addIncomeToMonth(
        monthNumber: 5,
        type: EntryType.salary,
        amount: 100,
        currency: Currency.eur,
        hawlDays: 354,
      );
      expect(await count('income_history'), 1);

      await income.deleteEntry(entry.id);

      expect(await count('income_entries'), 0);
      expect(await count('income_history'), 0);
    });
  });

  group('wealth', () {
    test('updating the balance records history and recalculates zakat', () async {
      final asset = await wealth.createEntry(
        name: 'Bank',
        type: WealthType.bankAccount,
        currentBalance: 2000,
        currency: Currency.eur,
        dateAcquired: DateTime(2025, 1, 1),
        hawlDays: 354,
      );

      final updated = await wealth.updateBalance(id: asset.id, newBalance: 3000);
      final history = await wealth.getHistory(asset.id);

      expect(updated.currentBalance, 3000);
      expect(updated.zakatAmount, 75);
      expect(updated.hawlDate, asset.hawlDate);
      expect(history, hasLength(1));
      expect(history.single.previousBalance, 2000);
      expect(history.single.newBalance, 3000);
    });

    test('a failed balance update leaves nothing behind', () async {
      await expectLater(
        wealth.updateBalance(id: 'missing', newBalance: 1),
        throwsException,
      );
      expect(await count('wealth_history'), 0);
    });

    test('deleting an asset deletes its history', () async {
      final asset = await wealth.createEntry(
        name: 'Bank',
        type: WealthType.bankAccount,
        currentBalance: 2000,
        currency: Currency.eur,
        dateAcquired: DateTime(2025, 1, 1),
        hawlDays: 354,
      );
      await wealth.updateBalance(id: asset.id, newBalance: 2500);
      expect(await count('wealth_history'), 1);

      await wealth.deleteEntry(asset.id);

      expect(await count('wealth_history'), 0);
    });

  });

  group('transfer to bank', () {
    test('moves the money: counted once, history on both sides', () async {
      final bank = await wealth.createEntry(
        name: 'Bank',
        type: WealthType.bankAccount,
        currentBalance: 2000,
        currency: Currency.eur,
        dateAcquired: DateTime(2025, 1, 1),
        hawlDays: 354,
      );
      final entry = await income.addIncomeToMonth(
        monthNumber: 2,
        type: EntryType.salary,
        amount: 1000,
        currency: Currency.eur,
        hawlDays: 354,
        receivedDate: DateTime(2025, 2, 1),
      );

      await testDb.helper.transaction((txn) async {
        final amount = await income.transferOut(entry.id, notes: 'moved', txn: txn);
        await wealth.deposit(id: bank.id, amount: amount, notes: 'moved', txn: txn);
      });

      final category = (await income.getEntry(entry.id))!;
      final account = (await wealth.getEntry(bank.id))!;

      expect(category.currentBalance, 0);
      // Nothing is held any more, so nothing is estimated or becomes due
      expect(category.zakatAmount, 0);
      expect(category.getStatus(DateTime(2030, 1, 1)), EntryStatus.notDue);
      expect(account.currentBalance, 3000);
      expect(account.zakatAmount, 75);

      final calculator = BalanceCalculatorService(testDb.helper);
      final today = await calculator.snapshotAt(DateTime.now());
      expect(today.incomeBalance, 0);
      expect(today.wealthBalance, 3000);
    });

    test('a failure rolls the whole transfer back', () async {
      final entry = await income.addIncomeToMonth(
        monthNumber: 2,
        type: EntryType.salary,
        amount: 1000,
        currency: Currency.eur,
        hawlDays: 354,
      );

      await expectLater(
        testDb.helper.transaction((txn) async {
          final amount = await income.transferOut(entry.id, txn: txn);
          await wealth.deposit(id: 'no-such-bank', amount: amount, txn: txn);
        }),
        throwsException,
      );

      final category = (await income.getEntry(entry.id))!;
      expect(category.currentBalance, 1000);
      expect(category.zakatAmount, 25);
      expect(await income.getIncomeHistory(entry.id), hasLength(1));
    });

    test('a deposit into an emptied category starts a new hawl', () async {
      final entry = await income.addIncomeToMonth(
        monthNumber: 2,
        type: EntryType.salary,
        amount: 1000,
        currency: Currency.eur,
        hawlDays: 354,
        receivedDate: DateTime(2024, 2, 1),
      );
      await testDb.helper.transaction((txn) async {
        await income.transferOut(entry.id, txn: txn);
      });

      final refilled = await income.addIncomeToMonth(
        monthNumber: 2,
        type: EntryType.salary,
        amount: 400,
        currency: Currency.eur,
        hawlDays: 354,
        receivedDate: DateTime(2025, 2, 1),
      );

      expect(refilled.id, entry.id);
      expect(refilled.currentBalance, 400);
      expect(refilled.zakatAmount, 10);
      expect(refilled.paidAt, isNull);
      expect(refilled.hawlDate, DateTime(2026, 1, 21));
    });
  });

  group('summary', () {
    test('uses the reminder window from settings', () async {
      await wealth.createEntry(
        name: 'Bank',
        type: WealthType.bankAccount,
        currentBalance: 1000,
        currency: Currency.eur,
        // hawl in 40 days
        dateAcquired: DateTime.now().subtract(const Duration(days: 314)),
        hawlDays: 354,
      );

      var summary = await wealth.getSummary();
      expect(summary.notDueCount, 1);
      expect(summary.soonCount, 0);

      await SettingsRepository(testDb.helper).updateReminderDays(60);

      summary = await wealth.getSummary();
      expect(summary.soonCount, 1);
      expect(summary.pendingTotal, 25);
      expect(await wealth.getEntriesByStatus(EntryStatus.soon), hasLength(1));
    });
  });
}

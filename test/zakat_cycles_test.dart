import 'package:easyzakat/data/models/enums.dart';
import 'package:easyzakat/data/models/wealth_entry.dart';
import 'package:easyzakat/data/models/wealth_history.dart';
import 'package:easyzakat/data/models/zakat_cycle.dart';
import 'package:easyzakat/data/repositories/entries_repository.dart';
import 'package:easyzakat/data/repositories/wealth_repository.dart';
import 'package:easyzakat/data/repositories/zakat_cycles_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_database.dart';

void main() {
  late TestDatabase testDb;
  late EntriesRepository income;
  late WealthRepository wealth;
  late ZakatCyclesRepository cycles;

  // A fixed "today" so hawl dates do not depend on when the tests run
  final today = DateTime(2026, 6, 15, 12);
  DateTime daysAgo(int days) => DateTime(today.year, today.month, today.day - days, 9);

  setUp(() async {
    testDb = await TestDatabase.create();
    income = EntriesRepository(testDb.helper);
    wealth = WealthRepository(testDb.helper);
    cycles = ZakatCyclesRepository(testDb.helper);
  });

  tearDown(() async {
    await testDb.dispose();
  });

  Future<int> count(String table) async {
    final db = await testDb.helper.database;
    final rows = await db.rawQuery('SELECT COUNT(*) AS c FROM $table');
    return rows.first['c'] as int;
  }

  /// An asset whose first hawl was [hawlDaysAgo] days before today
  Future<WealthEntry> assetWithHawl({required int hawlDaysAgo, double balance = 1000}) {
    return wealth.createEntry(
      name: 'Bank',
      type: WealthType.bankAccount,
      currentBalance: balance,
      currency: Currency.eur,
      dateAcquired: daysAgo(hawlDaysAgo + 354),
      hawlDays: 354,
    );
  }

  Future<WealthEntry> reload(String id) async => (await wealth.getEntry(id))!;

  Future<ZakatPaymentResult> payWealth(String id, double amount) {
    return cycles.pay(
      ownerType: ZakatOwnerType.wealth,
      ownerId: id,
      amount: amount,
      paidAt: today,
    );
  }

  group('rollForward', () {
    test('creates a cycle for a reached hawl and moves on to the next anniversary', () async {
      final asset = await assetWithHawl(hawlDaysAgo: 46);
      final firstHawl = asset.hawlDate;

      await cycles.rollForward(now: today);
      final entry = await reload(asset.id);

      expect(entry.cycles, hasLength(1));
      expect(entry.cycles.single.hawlDate, firstHawl);
      expect(entry.cycles.single.zakatDue, 25);
      expect(entry.hawlDate, DateTime(firstHawl.year, firstHawl.month, firstHawl.day + 354, 9));
      expect(entry.getStatus(today), EntryStatus.due);
      expect(entry.outstandingZakat, 25);
    });

    test('the hawl date itself already counts as reached', () async {
      final asset = await assetWithHawl(hawlDaysAgo: 0);

      await cycles.rollForward(now: today);

      expect((await reload(asset.id)).cycles, hasLength(1));
    });

    test('does nothing before the hawl date', () async {
      final asset = await assetWithHawl(hawlDaysAgo: -1);

      await cycles.rollForward(now: today);
      final entry = await reload(asset.id);

      expect(entry.cycles, isEmpty);
      expect(entry.hawlDate, asset.hawlDate);
      expect(entry.getStatus(today), EntryStatus.soon);
    });

    test('running it again changes nothing', () async {
      final asset = await assetWithHawl(hawlDaysAgo: 46);

      await cycles.rollForward(now: today);
      await cycles.rollForward(now: today);

      expect((await reload(asset.id)).cycles, hasLength(1));
    });

    test('freezes the income balance of the hawl date: later deposits wait for the next hawl', () async {
      final entry = await income.addIncomeToMonth(
        monthNumber: 3,
        type: EntryType.salary,
        amount: 1000,
        currency: Currency.eur,
        hawlDays: 354,
        receivedDate: daysAgo(400), // hawl 46 days ago
      );
      await income.addIncomeToMonth(
        monthNumber: 3,
        type: EntryType.salary,
        amount: 500,
        currency: Currency.eur,
        hawlDays: 354,
        receivedDate: daysAgo(10), // after the hawl
      );

      await cycles.rollForward(now: today);
      final category = (await income.getEntry(entry.id))!;

      expect(category.currentBalance, 1500);
      expect(category.cycles.single.balanceAtHawl, 1000);
      expect(category.outstandingZakat, 25);
      // The estimate for the next hawl follows the current balance
      expect(category.zakatAmount, 37.5);
    });

    test('freezes the wealth balance of the hawl date from the balance history', () async {
      final asset = await assetWithHawl(hawlDaysAgo: 46, balance: 5000);
      await testDb.helper.insertWealthHistory(WealthHistory(
        id: 'before',
        wealthEntryId: asset.id,
        previousBalance: 1000,
        newBalance: 3000,
        changedAt: daysAgo(100), // before the hawl
      ));
      await testDb.helper.insertWealthHistory(WealthHistory(
        id: 'after',
        wealthEntryId: asset.id,
        previousBalance: 3000,
        newBalance: 5000,
        changedAt: daysAgo(5), // after the hawl
      ));

      await cycles.rollForward(now: today);
      final entry = await reload(asset.id);

      expect(entry.cycles.single.balanceAtHawl, 3000);
      expect(entry.cycles.single.zakatDue, 75);
    });

    test('several hawls behind gives one cycle each', () async {
      final asset = await assetWithHawl(hawlDaysAgo: 2 * 354 + 30, balance: 2000);

      await cycles.rollForward(now: today);
      final entry = await reload(asset.id);

      expect(entry.cycles, hasLength(3));
      expect(entry.openCycles, hasLength(3));
      expect(entry.outstandingZakat, 150);
      expect(entry.getStatus(today), EntryStatus.due);
    });

    test('an empty balance on the hawl date owes nothing', () async {
      final asset = await assetWithHawl(hawlDaysAgo: 46, balance: 0);

      await cycles.rollForward(now: today);
      final entry = await reload(asset.id);

      expect(entry.cycles, isEmpty);
      expect(entry.hawlDate.isAfter(today), isTrue);
      expect(entry.getStatus(today), EntryStatus.notDue);
    });
  });

  group('payments', () {
    late WealthEntry asset;

    setUp(() async {
      asset = await assetWithHawl(hawlDaysAgo: 46); // owes 25
      await cycles.rollForward(now: today);
    });

    test('a partial payment leaves the cycle open and the hawl date alone', () async {
      final before = await reload(asset.id);

      final result = await payWealth(asset.id, 10);
      final entry = await reload(asset.id);

      expect(result.fullyPaid, isFalse);
      expect(result.outstanding, 15);
      expect(entry.getStatus(today), EntryStatus.partiallyPaid);
      expect(entry.outstandingZakat, 15);
      expect(entry.openZakatPaid, 10);
      expect(entry.hawlDate, before.hawlDate);
    });

    test('paying the rest settles the cycle', () async {
      await payWealth(asset.id, 10);

      final result = await payWealth(asset.id, 15);
      final entry = await reload(asset.id);

      expect(result.fullyPaid, isTrue);
      expect(entry.openCycles, isEmpty);
      expect(entry.getStatus(today), EntryStatus.paid);
      expect(entry.totalZakatPaid, 25);
      expect(entry.lastPaidAt, today);
      expect(
        await cycles.getPayments(ZakatOwnerType.wealth, asset.id),
        hasLength(2),
      );
    });

    test('a later balance change does not change what a passed hawl owes', () async {
      await wealth.updateBalance(id: asset.id, newBalance: 9000);

      final entry = await reload(asset.id);

      expect(entry.outstandingZakat, 25);
      expect(entry.zakatAmount, 225);
    });

    test('paying more than is owed is refused and nothing is stored', () async {
      await expectLater(
        payWealth(asset.id, 30),
        throwsA(isA<ZakatPaymentException>()),
      );

      expect(await count('zakat_payments'), 0);
      expect((await reload(asset.id)).outstandingZakat, 25);
    });

    test('a zero or negative payment is refused', () async {
      await expectLater(payWealth(asset.id, 0), throwsA(isA<ZakatPaymentException>()));
      await expectLater(payWealth(asset.id, -5), throwsA(isA<ZakatPaymentException>()));
    });

    test('an amount rounded to cents still settles the cycle', () async {
      final odd = await assetWithHawl(hawlDaysAgo: 46, balance: 333.33); // owes 8.33325
      await cycles.rollForward(now: today);

      final result = await payWealth(odd.id, 8.33);

      expect(result.fullyPaid, isTrue);
      expect((await reload(odd.id)).getStatus(today), EntryStatus.paid);
    });

    test('deleting a payment makes its amount owed again', () async {
      await payWealth(asset.id, 25);
      final payment = (await cycles.getPayments(ZakatOwnerType.wealth, asset.id)).single;

      await cycles.deletePayment(payment.id);
      final entry = await reload(asset.id);

      expect(entry.openCycles, hasLength(1));
      expect(entry.outstandingZakat, 25);
      expect(entry.getStatus(today), EntryStatus.due);
      expect(await count('zakat_payments'), 0);
    });

    test('deleting the asset deletes its cycles and payments', () async {
      await payWealth(asset.id, 10);

      await wealth.deleteEntry(asset.id);

      expect(await count('zakat_cycles'), 0);
      expect(await count('zakat_payments'), 0);
    });
  });

  test('a payment covers the oldest hawl first and carries over', () async {
    final asset = await assetWithHawl(hawlDaysAgo: 2 * 354 + 30, balance: 2000); // 3 x 50
    await cycles.rollForward(now: today);

    final result = await payWealth(asset.id, 70);
    final entry = await reload(asset.id);

    expect(result.outstanding, 80);
    expect(entry.cycles[0].isOpen, isFalse);
    expect(entry.cycles[1].totalPaid, 20);
    expect(entry.cycles[2].totalPaid, 0);
    expect(entry.openCycles, hasLength(2));
    expect(entry.getStatus(today), EntryStatus.partiallyPaid);
    expect(await count('zakat_payments'), 2);
  });

  group('paying before the hawl', () {
    test('settles the coming hawl with today\'s balance', () async {
      final asset = await assetWithHawl(hawlDaysAgo: -20); // hawl in 20 days
      await cycles.rollForward(now: today);
      expect((await reload(asset.id)).getStatus(today), EntryStatus.soon);

      final result = await payWealth(asset.id, 25);
      final entry = await reload(asset.id);

      expect(result.fullyPaid, isTrue);
      expect(entry.cycles.single.hawlDate, asset.hawlDate);
      expect(entry.cycles.single.isOpen, isFalse);
      expect(entry.hawlDate, DateTime(asset.hawlDate.year, asset.hawlDate.month, asset.hawlDate.day + 354, 9));
      expect(entry.getStatus(today), EntryStatus.paid);

      // The hawl date that was paid for early does not become due again
      await cycles.rollForward(now: DateTime(today.year, today.month, today.day + 30));
      expect((await reload(asset.id)).cycles, hasLength(1));
    });

    test('a partial early payment shows as partially paid', () async {
      final asset = await assetWithHawl(hawlDaysAgo: -20);

      await payWealth(asset.id, 10);
      final entry = await reload(asset.id);

      expect(entry.getStatus(today), EntryStatus.partiallyPaid);
      expect(entry.outstandingZakat, 15);
    });

    test('is refused on an empty balance', () async {
      final asset = await assetWithHawl(hawlDaysAgo: -20, balance: 0);

      await expectLater(payWealth(asset.id, 5), throwsA(isA<ZakatPaymentException>()));
      expect(await count('zakat_cycles'), 0);
    });
  });

  test('the summary takes owed and paid amounts from the cycles', () async {
    final due = await assetWithHawl(hawlDaysAgo: 46); // owes 25
    final partly = await assetWithHawl(hawlDaysAgo: 46, balance: 2000); // owes 50
    await assetWithHawl(hawlDaysAgo: -200); // not due
    await cycles.rollForward(now: today);
    await payWealth(partly.id, 20);

    final entries = await wealth.getAllEntries();
    final byId = {for (final e in entries) e.id: e};

    expect(byId[due.id]!.getStatus(today), EntryStatus.due);
    expect(byId[partly.id]!.getStatus(today), EntryStatus.partiallyPaid);
    expect(entries.fold(0.0, (sum, e) => sum + e.outstandingZakat), 25 + 30);
    expect(entries.fold(0.0, (sum, e) => sum + e.totalZakatPaid), 20);
  });
}

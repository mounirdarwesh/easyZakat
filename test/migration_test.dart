import 'package:easyzakat/data/database/database_helper.dart';
import 'package:easyzakat/data/models/enums.dart';
import 'package:easyzakat/data/repositories/entries_repository.dart';
import 'package:easyzakat/data/repositories/wealth_repository.dart';
import 'package:easyzakat/data/repositories/zakat_cycles_repository.dart';
import 'package:easyzakat/data/models/zakat_cycle.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'test_database.dart';

const _v1IncomeEntries = '''
  CREATE TABLE income_entries (
    id TEXT PRIMARY KEY,
    type TEXT NOT NULL,
    amount REAL NOT NULL,
    currency TEXT NOT NULL,
    date_received TEXT NOT NULL,
    hawl_date TEXT NOT NULL,
    zakat_amount REAL NOT NULL,
    notes TEXT,
    paid_at TEXT
  )
''';

const _v1Settings = '''
  CREATE TABLE settings (
    id INTEGER PRIMARY KEY CHECK (id = 1),
    hawl_days INTEGER NOT NULL DEFAULT 354,
    default_currency TEXT NOT NULL DEFAULT 'EUR',
    reminder_days_before INTEGER NOT NULL DEFAULT 30,
    use_hijri_calendar INTEGER NOT NULL DEFAULT 0
  )
''';

const _v5IncomeEntries = '''
  CREATE TABLE income_entries (
    id TEXT PRIMARY KEY,
    month_number INTEGER NOT NULL,
    month_name TEXT NOT NULL,
    current_balance REAL NOT NULL,
    date_first_received TEXT NOT NULL,
    last_updated TEXT NOT NULL,
    currency TEXT NOT NULL,
    hawl_date TEXT NOT NULL,
    zakat_amount REAL NOT NULL,
    paid_at TEXT,
    notes TEXT
  )
''';

const _wealthEntries = '''
  CREATE TABLE wealth_entries (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    type TEXT NOT NULL,
    current_balance REAL NOT NULL,
    currency TEXT NOT NULL,
    date_acquired TEXT NOT NULL,
    hawl_date TEXT NOT NULL,
    zakat_amount REAL NOT NULL,
    last_updated TEXT NOT NULL,
    paid_at TEXT,
    notes TEXT
  )
''';

const _wealthHistory = '''
  CREATE TABLE wealth_history (
    id TEXT PRIMARY KEY,
    wealth_entry_id TEXT NOT NULL,
    previous_balance REAL NOT NULL,
    new_balance REAL NOT NULL,
    changed_at TEXT NOT NULL,
    notes TEXT,
    FOREIGN KEY (wealth_entry_id) REFERENCES wealth_entries (id) ON DELETE CASCADE
  )
''';

void main() {
  late TestDatabase testDb;

  setUp(() async {
    testDb = await TestDatabase.create();
  });

  tearDown(() async {
    await testDb.dispose();
  });

  /// Build a database file at an old schema version, as the app left it then
  Future<void> seed(int version, Future<void> Function(Database db) build) async {
    final db = await TestDatabase.factory.openDatabase(
      testDb.path,
      options: OpenDatabaseOptions(
        version: version,
        onCreate: (db, _) => build(db),
      ),
    );
    await db.close();
  }

  Future<List<String>> foreignKeyViolations() async {
    final db = await testDb.helper.database;
    final rows = await db.rawQuery('PRAGMA foreign_key_check');
    return rows.map((r) => r.toString()).toList();
  }

  test('a new install is created at the current version with foreign keys on', () async {
    final db = await testDb.helper.database;

    expect(await db.getVersion(), DatabaseHelper.schemaVersion);
    final pragma = await db.rawQuery('PRAGMA foreign_keys');
    expect(pragma.first.values.first, 1);
    expect((await testDb.helper.getSettings()).hawlDays, 354);
  });

  test('v1 with one-time entries migrates to monthly categories', () async {
    await seed(1, (db) async {
      await db.execute(_v1IncomeEntries);
      await db.execute(_v1Settings);
      await db.insert('settings', {'id': 1, 'hawl_days': 360, 'reminder_days_before': 14});
      await db.insert('income_entries', {
        'id': 'a',
        'type': 'salary',
        'amount': 1000,
        'currency': 'EUR',
        'date_received': '2025-01-05T00:00:00.000',
        'hawl_date': '2025-12-25T00:00:00.000',
        'zakat_amount': 25,
        'notes': 'first',
      });
      await db.insert('income_entries', {
        'id': 'b',
        'type': 'gift',
        'amount': 500,
        'currency': 'EUR',
        'date_received': '2025-01-20T00:00:00.000',
        'hawl_date': '2026-01-09T00:00:00.000',
        'zakat_amount': 12.5,
      });
      await db.insert('income_entries', {
        'id': 'c',
        'type': 'rent',
        'amount': 300,
        'currency': 'USD',
        'date_received': '2025-02-01T00:00:00.000',
        'hawl_date': '2026-01-21T00:00:00.000',
        'zakat_amount': 7.5,
        'paid_at': '2026-01-22T00:00:00.000',
      });
    });

    final repository = EntriesRepository(testDb.helper);
    final entries = await repository.getAllEntries();
    final january = entries.singleWhere((e) => e.monthNumber == 1);
    final february = entries.singleWhere((e) => e.monthNumber == 2);

    expect(entries, hasLength(2));
    expect(january.currentBalance, 1500);
    expect(january.zakatAmount, 37.5);
    expect(january.hawlDate, DateTime(2025, 12, 25));
    expect(january.paidAt, isNull);
    expect(february.currency, Currency.usd);
    expect(february.paidAt, DateTime(2026, 1, 22));
    expect(await repository.getIncomeHistory(january.id), hasLength(2));

    final settings = await testDb.helper.getSettings();
    expect(settings.hawlDays, 360);
    expect(settings.reminderDaysBefore, 14);
    expect(settings.languageCode, 'en');
    expect(settings.autoTransferIncomeToBank, isFalse);

    expect(await foreignKeyViolations(), isEmpty);

    // The migrated tables accept writes with foreign keys enforced
    final updated = await repository.addIncomeToMonth(
      monthNumber: 1,
      type: EntryType.salary,
      amount: 100,
      currency: Currency.eur,
      hawlDays: 360,
    );
    expect(updated.currentBalance, 1600);
    expect(await testDb.helper.getAllWealthEntries(), isEmpty);
  });

  test('v1 without data migrates to an empty current schema', () async {
    await seed(1, (db) async {
      await db.execute(_v1IncomeEntries);
      await db.execute(_v1Settings);
    });

    final repository = EntriesRepository(testDb.helper);
    expect(await repository.getAllEntries(), isEmpty);

    final entry = await repository.addIncomeToMonth(
      monthNumber: 6,
      type: EntryType.salary,
      amount: 10,
      currency: Currency.eur,
      hawlDays: 354,
    );
    expect(await repository.getIncomeHistory(entry.id), hasLength(1));
  });

  test('v5 with a history table pointing at the dropped old table is repaired', () async {
    await seed(5, (db) async {
      await db.execute(_v5IncomeEntries);
      // What the v5 migration left behind on SQLite versions that rewrite
      // foreign keys on rename: the parent table no longer exists.
      await db.execute('''
        CREATE TABLE income_history (
          id TEXT PRIMARY KEY,
          income_category_id TEXT NOT NULL,
          type TEXT NOT NULL,
          amount REAL NOT NULL,
          received_date TEXT NOT NULL,
          notes TEXT,
          FOREIGN KEY (income_category_id) REFERENCES "income_entries_old" (id) ON DELETE CASCADE
        )
      ''');
      await db.execute('''
        CREATE TABLE settings (
          id INTEGER PRIMARY KEY CHECK (id = 1),
          hawl_days INTEGER NOT NULL DEFAULT 354,
          default_currency TEXT NOT NULL DEFAULT 'EUR',
          reminder_days_before INTEGER NOT NULL DEFAULT 30,
          use_hijri_calendar INTEGER NOT NULL DEFAULT 0,
          auto_transfer_income_to_bank INTEGER NOT NULL DEFAULT 0,
          language_code TEXT NOT NULL DEFAULT 'en'
        )
      ''');
      await db.execute(_wealthEntries);
      await db.execute(_wealthHistory);

      await db.insert('income_entries', {
        'id': 'jan',
        'month_number': 1,
        'month_name': 'January',
        'current_balance': 1000,
        'date_first_received': '2025-01-05T00:00:00.000',
        'last_updated': '2025-01-05T00:00:00.000',
        'currency': 'EUR',
        'hawl_date': '2025-12-25T00:00:00.000',
        'zakat_amount': 25,
      });
      await db.insert('income_history', {
        'id': 'h1',
        'income_category_id': 'jan',
        'type': 'salary',
        'amount': 1000,
        'received_date': '2025-01-05T00:00:00.000',
      });
      // Left over from a category deleted while cascades were not enforced
      await db.insert('income_history', {
        'id': 'orphan',
        'income_category_id': 'deleted-category',
        'type': 'salary',
        'amount': 77,
        'received_date': '2024-01-05T00:00:00.000',
      });
      await db.insert('wealth_history', {
        'id': 'orphan',
        'wealth_entry_id': 'deleted-asset',
        'previous_balance': 1,
        'new_balance': 2,
        'changed_at': '2024-01-05T00:00:00.000',
      });
    });

    // The problem being repaired: with foreign keys enforced, this table
    // rejects every insert.
    final raw = await TestDatabase.factory.openDatabase(
      testDb.path,
      options: OpenDatabaseOptions(
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      ),
    );
    await expectLater(
      raw.insert('income_history', {
        'id': 'h2',
        'income_category_id': 'jan',
        'type': 'salary',
        'amount': 1,
        'received_date': '2025-02-05T00:00:00.000',
      }),
      throwsA(isA<DatabaseException>()),
    );
    await raw.close();

    final repository = EntriesRepository(testDb.helper);

    expect(await repository.getIncomeHistory('jan'), hasLength(1));
    expect(await testDb.helper.getAllIncomeHistory(), hasLength(1));
    expect(await testDb.helper.getAllWealthHistory(), isEmpty);
    expect(await foreignKeyViolations(), isEmpty);

    // Inserting history failed here before the repair
    final updated = await repository.addIncomeToMonth(
      monthNumber: 1,
      type: EntryType.gift,
      amount: 200,
      currency: Currency.eur,
      hawlDays: 354,
    );
    expect(updated.currentBalance, 1200);
    expect(await repository.getIncomeHistory('jan'), hasLength(2));

    await repository.deleteEntry('jan');
    expect(await testDb.helper.getAllIncomeHistory(), isEmpty);
  });

  test('v6 paid entries become settled zakat cycles with one payment', () async {
    await seed(6, (db) async {
      await db.execute(_v5IncomeEntries);
      await db.execute("""
        CREATE TABLE income_history (
          id TEXT PRIMARY KEY,
          income_category_id TEXT NOT NULL,
          type TEXT NOT NULL,
          amount REAL NOT NULL,
          received_date TEXT NOT NULL,
          notes TEXT,
          FOREIGN KEY (income_category_id) REFERENCES income_entries (id) ON DELETE CASCADE
        )
      """);
      await db.execute("""
        CREATE TABLE settings (
          id INTEGER PRIMARY KEY CHECK (id = 1),
          hawl_days INTEGER NOT NULL DEFAULT 354,
          default_currency TEXT NOT NULL DEFAULT 'EUR',
          reminder_days_before INTEGER NOT NULL DEFAULT 30,
          use_hijri_calendar INTEGER NOT NULL DEFAULT 0,
          auto_transfer_income_to_bank INTEGER NOT NULL DEFAULT 0,
          language_code TEXT NOT NULL DEFAULT 'en'
        )
      """);
      await db.insert('settings', {'id': 1, 'hawl_days': 354});
      await db.execute(_wealthEntries);
      await db.execute(_wealthHistory);

      Map<String, Object?> incomeRow(String id, int month, double balance, double zakat, {String? paidAt, required String hawl}) => {
            'id': id,
            'month_number': month,
            'month_name': 'Month $month',
            'current_balance': balance,
            'date_first_received': '2020-01-05T00:00:00.000',
            'last_updated': '2020-01-05T00:00:00.000',
            'currency': 'EUR',
            'hawl_date': hawl,
            'zakat_amount': zakat,
            'paid_at': paidAt,
          };

      // Paid: the stored hawl date is already the one after the paid hawl
      await db.insert('income_entries',
          incomeRow('paid', 1, 1000, 25, paidAt: '2090-02-01T00:00:00.000', hawl: '2090-12-21T00:00:00.000'));
      // Paid and then emptied by a transfer to a bank account
      await db.insert('income_entries',
          incomeRow('emptied', 2, 0, 50, paidAt: '2090-03-01T00:00:00.000', hawl: '2090-12-21T00:00:00.000'));
      // Never paid, hawl far in the future
      await db.insert('income_entries', incomeRow('unpaid', 3, 400, 10, hawl: '2090-12-21T00:00:00.000'));

      await db.insert('wealth_entries', {
        'id': 'gold',
        'name': 'Gold',
        'type': 'gold',
        'current_balance': 4000,
        'currency': 'EUR',
        'date_acquired': '2020-01-01T00:00:00.000',
        'hawl_date': '2090-12-21T00:00:00.000',
        'zakat_amount': 100,
        'last_updated': '2020-01-01T00:00:00.000',
        'paid_at': '2090-01-15T00:00:00.000',
      });
    });

    final incomeEntries = await EntriesRepository(testDb.helper).getAllEntries();
    final paid = incomeEntries.singleWhere((e) => e.id == 'paid');
    final emptied = incomeEntries.singleWhere((e) => e.id == 'emptied');
    final unpaid = incomeEntries.singleWhere((e) => e.id == 'unpaid');
    final gold = (await WealthRepository(testDb.helper).getEntry('gold'))!;
    final now = DateTime(2090, 6, 1);

    // One settled cycle for the hawl that was paid, 354 days before the stored one
    expect(paid.cycles, hasLength(1));
    expect(paid.cycles.single.isOpen, isFalse);
    expect(paid.cycles.single.hawlDate, DateTime(2090, 1, 1));
    expect(paid.cycles.single.zakatDue, 25);
    expect(paid.totalZakatPaid, 25);
    expect(paid.lastPaidAt, DateTime(2090, 2, 1));
    expect(paid.hawlDate, DateTime(2090, 12, 21));
    expect(paid.getStatus(now), EntryStatus.paid);

    // The emptied category keeps what was paid, but estimates nothing now
    expect(emptied.totalZakatPaid, 50);
    expect(emptied.zakatAmount, 0);
    expect(emptied.getStatus(now), EntryStatus.paid);

    expect(unpaid.cycles, isEmpty);
    expect(unpaid.getStatus(now), EntryStatus.notDue);

    expect(gold.cycles.single.zakatDue, 100);
    expect(gold.getStatus(now), EntryStatus.paid);

    final payments = await ZakatCyclesRepository(testDb.helper).getPayments(ZakatOwnerType.income, 'paid');
    expect(payments.single.amount, 25);
    expect(payments.single.notes, 'Migrated from v6');
    expect(await foreignKeyViolations(), isEmpty);
  });
}

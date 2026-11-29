import 'dart:io';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../models/income_entry.dart';
import '../models/income_history.dart';
import '../models/settings.dart';
import '../models/wealth_entry.dart';
import '../models/wealth_history.dart';
import '../models/zakat_cycle.dart';

/// SQLite database helper for zakat tracker
class DatabaseHelper {
  /// Current schema version
  static const int schemaVersion = 7;

  static final DatabaseHelper _instance = DatabaseHelper._();

  final String? _path;
  final DatabaseFactory? _factory;
  Future<Database>? _database;

  DatabaseHelper._()
      : _path = null,
        _factory = null;

  /// The app-wide instance, stored in the application documents directory
  factory DatabaseHelper() => _instance;

  /// A separate instance on an explicit database file. Used by tests.
  DatabaseHelper.withPath(String path, {required DatabaseFactory factory})
      : _path = path,
        _factory = factory;

  Future<Database> get database => _database ??= _initDatabase();

  Future<Database> _initDatabase() async {
    var factory = _factory;
    if (factory == null) {
      // Initialize FFI for desktop platforms
      if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
        sqfliteFfiInit();
        databaseFactory = databaseFactoryFfi;
      }
      factory = databaseFactory;
    }

    var path = _path;
    if (path == null) {
      final directory = await getApplicationDocumentsDirectory();
      path = join(directory.path, 'zakat_tracker.db');
    }

    return await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (db) async {
          // SQLite ignores ON DELETE CASCADE unless this is switched on
          // for every connection.
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _createTables,
        onUpgrade: _upgradeTables,
        onOpen: (db) async {
          await _insertDefaultSettings(db);
        },
      ),
    );
  }

  /// Run several writes as one unit: either all of them are stored or none.
  ///
  /// Inside [action], pass the transaction as `txn` to every helper or
  /// repository call. Calls without it wait for the transaction to finish
  /// and deadlock.
  Future<T> transaction<T>(Future<T> Function(Transaction txn) action) async {
    final db = await database;
    return db.transaction(action);
  }

  static const String _createIncomeEntriesSql = '''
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

  static String _createIncomeHistorySql(String tableName) => '''
    CREATE TABLE $tableName (
      id TEXT PRIMARY KEY,
      income_category_id TEXT NOT NULL,
      type TEXT NOT NULL,
      amount REAL NOT NULL,
      received_date TEXT NOT NULL,
      notes TEXT,
      FOREIGN KEY (income_category_id) REFERENCES income_entries (id) ON DELETE CASCADE
    )
  ''';

  static const String _createWealthEntriesSql = '''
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

  static const String _createWealthHistorySql = '''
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

  static const String _createZakatCyclesSql = '''
    CREATE TABLE zakat_cycles (
      id TEXT PRIMARY KEY,
      owner_type TEXT NOT NULL,
      owner_id TEXT NOT NULL,
      hawl_date TEXT NOT NULL,
      balance_at_hawl REAL NOT NULL,
      zakat_due REAL NOT NULL,
      total_paid REAL NOT NULL DEFAULT 0,
      closed_at TEXT
    )
  ''';

  static const String _createZakatCyclesIndexSql =
      'CREATE INDEX idx_zakat_cycles_owner ON zakat_cycles (owner_type, owner_id)';

  static const String _createZakatPaymentsSql = '''
    CREATE TABLE zakat_payments (
      id TEXT PRIMARY KEY,
      cycle_id TEXT NOT NULL,
      amount REAL NOT NULL,
      paid_at TEXT NOT NULL,
      notes TEXT,
      FOREIGN KEY (cycle_id) REFERENCES zakat_cycles (id) ON DELETE CASCADE
    )
  ''';

  Future<void> _createTables(Database db, int version) async {
    // Monthly income categories and their deposits
    await db.execute(_createIncomeEntriesSql);
    await db.execute(_createIncomeHistorySql('income_history'));

    // Create settings table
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

    // Wealth assets and their balance changes
    await db.execute(_createWealthEntriesSql);
    await db.execute(_createWealthHistorySql);

    // Zakat owed per hawl and the payments made towards it
    await db.execute(_createZakatCyclesSql);
    await db.execute(_createZakatCyclesIndexSql);
    await db.execute(_createZakatPaymentsSql);

    await _insertDefaultSettings(db);
  }

  Future<void> _upgradeTables(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Add wealth tracking tables
      await db.execute(_createWealthEntriesSql);
      await db.execute(_createWealthHistorySql);
    }

    if (oldVersion < 3) {
      // Add auto_transfer_income_to_bank setting
      await db.execute('''
        ALTER TABLE settings ADD COLUMN auto_transfer_income_to_bank INTEGER NOT NULL DEFAULT 0
      ''');
    }

    if (oldVersion < 4) {
      // Add language_code setting
      await db.execute('''
        ALTER TABLE settings ADD COLUMN language_code TEXT NOT NULL DEFAULT 'en'
      ''');
    }

    if (oldVersion < 5) {
      // Migrate from one-time income entries to monthly recurring categories
      await _migrateToMonthlyIncome(db);
    }

    if (oldVersion < 6) {
      await _repairHistoryTables(db);
    }

    if (oldVersion < 7) {
      await _migrateToZakatCycles(db);
    }
  }

  /// Migrate income entries from one-time entries to monthly categories
  Future<void> _migrateToMonthlyIncome(Database db) async {
    // Get all existing income entries
    final oldEntries = await db.query('income_entries');

    // Replace the old table. income_history is created only after the new
    // income_entries exists: SQLite rewrites foreign keys when a table is
    // renamed, so creating it earlier would leave it pointing at the old,
    // dropped table.
    await db.execute('ALTER TABLE income_entries RENAME TO income_entries_old');
    await db.execute(_createIncomeEntriesSql);
    await db.execute(_createIncomeHistorySql('income_history'));

    // Group old entries by month and migrate
    final monthGroups = <int, List<Map<String, dynamic>>>{};
    for (final entry in oldEntries) {
      final dateReceived = DateTime.parse(entry['date_received'] as String);
      final monthNumber = dateReceived.month;
      monthGroups[monthNumber] ??= [];
      monthGroups[monthNumber]!.add(entry);
    }

    // Month names for conversion
    const monthNames = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];

    // Create monthly categories and history records
    for (final monthNumber in monthGroups.keys) {
      final entries = monthGroups[monthNumber]!;

      // Sort by date to get earliest and latest
      entries.sort((a, b) {
        final dateA = DateTime.parse(a['date_received'] as String);
        final dateB = DateTime.parse(b['date_received'] as String);
        return dateA.compareTo(dateB);
      });

      final firstEntry = entries.first;
      final lastEntry = entries.last;

      // Calculate total balance for this month
      double totalBalance = 0;
      for (final entry in entries) {
        totalBalance += (entry['amount'] as num).toDouble();
      }

      // Get earliest date and latest date
      final dateFirstReceived = DateTime.parse(firstEntry['date_received'] as String);
      final hawlDate = DateTime.parse(firstEntry['hawl_date'] as String);
      final lastUpdated = DateTime.parse(lastEntry['date_received'] as String);
      final currency = firstEntry['currency'] as String;

      // Calculate zakat for total balance
      final zakatAmount = totalBalance * 0.025;

      // Check if any entry in this month was paid
      DateTime? paidAt;
      for (final entry in entries) {
        if (entry['paid_at'] != null) {
          paidAt = DateTime.parse(entry['paid_at'] as String);
          break;
        }
      }

      // Create category ID
      final categoryId = 'month_${monthNumber}_${dateFirstReceived.year}';

      // Insert monthly category
      await db.insert('income_entries', {
        'id': categoryId,
        'month_number': monthNumber,
        'month_name': monthNames[monthNumber - 1],
        'current_balance': totalBalance,
        'date_first_received': dateFirstReceived.toIso8601String(),
        'last_updated': lastUpdated.toIso8601String(),
        'currency': currency,
        'hawl_date': hawlDate.toIso8601String(),
        'zakat_amount': zakatAmount,
        'paid_at': paidAt?.toIso8601String(),
        'notes': null,
      });

      // Create history records for each old entry
      for (final entry in entries) {
        await db.insert('income_history', {
          'id': 'hist_${entry['id']}',
          'income_category_id': categoryId,
          'type': entry['type'],
          'amount': entry['amount'],
          'received_date': entry['date_received'],
          'notes': entry['notes'],
        });
      }
    }

    // Drop old table
    await db.execute('DROP TABLE income_entries_old');
  }

  /// v6: make the history tables safe to use with foreign keys switched on.
  ///
  /// Databases that went through the v5 migration can have an income_history
  /// table whose foreign key points at the dropped income_entries_old table,
  /// which makes every insert fail once foreign keys are enforced. The table
  /// is rebuilt with the correct reference. History rows whose entry was
  /// deleted while cascades were not enforced are dropped on the way.
  Future<void> _repairHistoryTables(Database db) async {
    await db.execute('DROP TABLE IF EXISTS income_history_new');
    await db.execute(_createIncomeHistorySql('income_history_new'));
    await db.execute('''
      INSERT INTO income_history_new (id, income_category_id, type, amount, received_date, notes)
      SELECT id, income_category_id, type, amount, received_date, notes
      FROM income_history
      WHERE income_category_id IN (SELECT id FROM income_entries)
    ''');
    await db.execute('DROP TABLE income_history');
    await db.execute('ALTER TABLE income_history_new RENAME TO income_history');

    await db.execute('''
      DELETE FROM wealth_history
      WHERE wealth_entry_id NOT IN (SELECT id FROM wealth_entries)
    ''');
  }

  /// v7: zakat is tracked per hawl in zakat_cycles, with its payments.
  ///
  /// Before, an entry only knew whether it was paid (paid_at) and its
  /// hawl_date already pointed at the following hawl. Each paid entry gets
  /// one settled cycle for the hawl it was paid for, with a single payment.
  /// Unpaid entries need nothing: their cycles are created when a hawl date
  /// passes.
  Future<void> _migrateToZakatCycles(Database db) async {
    await db.execute(_createZakatCyclesSql);
    await db.execute(_createZakatCyclesIndexSql);
    await db.execute(_createZakatPaymentsSql);

    final settings = await db.query('settings', where: 'id = 1');
    final hawlDays = settings.isEmpty ? 354 : settings.first['hawl_days'] as int;

    for (final (table, ownerType) in const [
      ('income_entries', 'income'),
      ('wealth_entries', 'wealth'),
    ]) {
      final paid = await db.query(table, where: 'paid_at IS NOT NULL');
      for (final row in paid) {
        final ownerId = row['id'] as String;
        final zakat = (row['zakat_amount'] as num).toDouble();
        if (zakat <= 0) continue;

        // The stored hawl date is the one after the hawl that was paid
        final nextHawl = DateTime.parse(row['hawl_date'] as String);
        final paidHawl = DateTime(
          nextHawl.year,
          nextHawl.month,
          nextHawl.day - hawlDays,
          nextHawl.hour,
          nextHawl.minute,
          nextHawl.second,
        );
        final cycleId = 'cycle_v6_${ownerType}_$ownerId';

        await db.insert('zakat_cycles', {
          'id': cycleId,
          'owner_type': ownerType,
          'owner_id': ownerId,
          'hawl_date': paidHawl.toIso8601String(),
          'balance_at_hawl': zakat / 0.025,
          'zakat_due': zakat,
          'total_paid': zakat,
          'closed_at': row['paid_at'],
        });
        await db.insert('zakat_payments', {
          'id': 'payment_v6_${ownerType}_$ownerId',
          'cycle_id': cycleId,
          'amount': zakat,
          'paid_at': row['paid_at'],
          'notes': 'Migrated from v6',
        });
      }
    }

    // An income category emptied by a transfer kept its last zakat amount
    // only so the paid totals still counted it. Payments carry that now.
    await db.execute('UPDATE income_entries SET zakat_amount = 0 WHERE current_balance <= 0');
  }

  Future<void> _insertDefaultSettings(Database db) async {
    final result = await db.query('settings', where: 'id = 1');
    if (result.isEmpty) {
      await db.insert('settings', {
        'id': 1,
        'hawl_days': 354,
        'default_currency': 'EUR',
        'reminder_days_before': 30,
        'use_hijri_calendar': 0,
        'auto_transfer_income_to_bank': 0,
        'language_code': 'en',
      });
    }
  }

  // Every operation below takes an optional [txn]. Pass it when the call is
  // part of a transaction() block.

  // Income Entries CRUD operations

  Future<List<IncomeEntry>> getAllEntries({DatabaseExecutor? txn}) async {
    final db = txn ?? await database;
    final results = await db.query('income_entries', orderBy: 'date_first_received DESC');

    return results.map((row) => IncomeEntry.fromMap(row)).toList();
  }

  Future<IncomeEntry?> getEntry(String id, {DatabaseExecutor? txn}) async {
    final db = txn ?? await database;
    final results = await db.query('income_entries', where: 'id = ?', whereArgs: [id]);

    if (results.isEmpty) return null;
    return IncomeEntry.fromMap(results.first);
  }

  Future<void> insertEntry(IncomeEntry entry, {DatabaseExecutor? txn}) async {
    final db = txn ?? await database;
    await db.insert('income_entries', entry.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateEntry(IncomeEntry entry, {DatabaseExecutor? txn}) async {
    final db = txn ?? await database;
    await db.update(
      'income_entries',
      entry.toMap(),
      where: 'id = ?',
      whereArgs: [entry.id],
    );
  }

  /// Deletes the category with its deposit history (ON DELETE CASCADE) and
  /// its zakat cycles.
  Future<void> deleteEntry(String id, {DatabaseExecutor? txn}) async {
    if (txn == null) {
      return transaction((t) => deleteEntry(id, txn: t));
    }
    await deleteCyclesOf(ZakatOwnerType.income, id, txn: txn);
    await txn.delete('income_entries', where: 'id = ?', whereArgs: [id]);
  }

  // Settings operations

  Future<AppSettings> getSettings({DatabaseExecutor? txn}) async {
    final db = txn ?? await database;
    final results = await db.query('settings', where: 'id = 1');

    if (results.isEmpty) {
      return const AppSettings();
    }

    return AppSettings.fromMap(results.first);
  }

  Future<void> updateSettings(AppSettings settings, {DatabaseExecutor? txn}) async {
    final db = txn ?? await database;
    await db.update(
      'settings',
      settings.toMap(),
      where: 'id = 1',
    );
  }

  // Wealth Entries CRUD operations

  Future<List<WealthEntry>> getAllWealthEntries({DatabaseExecutor? txn}) async {
    final db = txn ?? await database;
    final results = await db.query('wealth_entries', orderBy: 'date_acquired DESC');

    return results.map((row) => WealthEntry.fromMap(row)).toList();
  }

  Future<WealthEntry?> getWealthEntry(String id, {DatabaseExecutor? txn}) async {
    final db = txn ?? await database;
    final results = await db.query('wealth_entries', where: 'id = ?', whereArgs: [id]);

    if (results.isEmpty) return null;
    return WealthEntry.fromMap(results.first);
  }

  Future<void> insertWealthEntry(WealthEntry entry, {DatabaseExecutor? txn}) async {
    final db = txn ?? await database;
    await db.insert('wealth_entries', entry.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateWealthEntry(WealthEntry entry, {DatabaseExecutor? txn}) async {
    final db = txn ?? await database;
    await db.update(
      'wealth_entries',
      entry.toMap(),
      where: 'id = ?',
      whereArgs: [entry.id],
    );
  }

  /// Deletes the asset with its balance history (ON DELETE CASCADE) and its
  /// zakat cycles.
  Future<void> deleteWealthEntry(String id, {DatabaseExecutor? txn}) async {
    if (txn == null) {
      return transaction((t) => deleteWealthEntry(id, txn: t));
    }
    await deleteCyclesOf(ZakatOwnerType.wealth, id, txn: txn);
    await txn.delete('wealth_entries', where: 'id = ?', whereArgs: [id]);
  }

  // Wealth History operations

  Future<List<WealthHistory>> getWealthHistory(String wealthEntryId, {DatabaseExecutor? txn}) async {
    final db = txn ?? await database;
    final results = await db.query(
      'wealth_history',
      where: 'wealth_entry_id = ?',
      whereArgs: [wealthEntryId],
      orderBy: 'changed_at DESC',
    );

    return results.map((row) => WealthHistory.fromMap(row)).toList();
  }

  /// Balance changes of every asset, oldest first
  Future<List<WealthHistory>> getAllWealthHistory({DatabaseExecutor? txn}) async {
    final db = txn ?? await database;
    final results = await db.query('wealth_history', orderBy: 'changed_at ASC');

    return results.map((row) => WealthHistory.fromMap(row)).toList();
  }

  Future<void> insertWealthHistory(WealthHistory history, {DatabaseExecutor? txn}) async {
    final db = txn ?? await database;
    await db.insert('wealth_history', history.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // Income History operations

  Future<List<IncomeHistory>> getIncomeHistory(String incomeCategoryId, {DatabaseExecutor? txn}) async {
    final db = txn ?? await database;
    final results = await db.query(
      'income_history',
      where: 'income_category_id = ?',
      whereArgs: [incomeCategoryId],
      orderBy: 'received_date DESC',
    );

    return results.map((row) => IncomeHistory.fromMap(row)).toList();
  }

  /// Deposits and transfers of every income category, oldest first
  Future<List<IncomeHistory>> getAllIncomeHistory({DatabaseExecutor? txn}) async {
    final db = txn ?? await database;
    final results = await db.query('income_history', orderBy: 'received_date ASC');

    return results.map((row) => IncomeHistory.fromMap(row)).toList();
  }

  Future<void> insertIncomeHistory(IncomeHistory history, {DatabaseExecutor? txn}) async {
    final db = txn ?? await database;
    await db.insert('income_history', history.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // Zakat cycles and payments

  /// Cycles of one kind of owner, oldest hawl first
  Future<List<ZakatCycle>> getCycles(ZakatOwnerType ownerType, {DatabaseExecutor? txn}) async {
    final db = txn ?? await database;
    final results = await db.query(
      'zakat_cycles',
      where: 'owner_type = ?',
      whereArgs: [ownerType.name],
      orderBy: 'hawl_date ASC',
    );

    return results.map((row) => ZakatCycle.fromMap(row)).toList();
  }

  /// Cycles of one income category or wealth asset, oldest hawl first
  Future<List<ZakatCycle>> getCyclesOf(
    ZakatOwnerType ownerType,
    String ownerId, {
    DatabaseExecutor? txn,
  }) async {
    final db = txn ?? await database;
    final results = await db.query(
      'zakat_cycles',
      where: 'owner_type = ? AND owner_id = ?',
      whereArgs: [ownerType.name, ownerId],
      orderBy: 'hawl_date ASC',
    );

    return results.map((row) => ZakatCycle.fromMap(row)).toList();
  }

  Future<ZakatCycle?> getCycle(String id, {DatabaseExecutor? txn}) async {
    final db = txn ?? await database;
    final results = await db.query('zakat_cycles', where: 'id = ?', whereArgs: [id]);

    if (results.isEmpty) return null;
    return ZakatCycle.fromMap(results.first);
  }

  Future<void> insertCycle(ZakatCycle cycle, {DatabaseExecutor? txn}) async {
    final db = txn ?? await database;
    await db.insert('zakat_cycles', cycle.toMap());
  }

  Future<void> updateCycle(ZakatCycle cycle, {DatabaseExecutor? txn}) async {
    final db = txn ?? await database;
    await db.update('zakat_cycles', cycle.toMap(), where: 'id = ?', whereArgs: [cycle.id]);
  }

  /// Deletes the cycles of an owner. Their payments go with them.
  Future<void> deleteCyclesOf(
    ZakatOwnerType ownerType,
    String ownerId, {
    DatabaseExecutor? txn,
  }) async {
    final db = txn ?? await database;
    await db.delete(
      'zakat_cycles',
      where: 'owner_type = ? AND owner_id = ?',
      whereArgs: [ownerType.name, ownerId],
    );
  }

  /// Payments towards the cycles of one owner, newest first
  Future<List<ZakatPayment>> getPaymentsOf(
    ZakatOwnerType ownerType,
    String ownerId, {
    DatabaseExecutor? txn,
  }) async {
    final db = txn ?? await database;
    final results = await db.rawQuery(
      '''
      SELECT p.* FROM zakat_payments p
      JOIN zakat_cycles c ON c.id = p.cycle_id
      WHERE c.owner_type = ? AND c.owner_id = ?
      ORDER BY p.paid_at DESC
      ''',
      [ownerType.name, ownerId],
    );

    return results.map((row) => ZakatPayment.fromMap(row)).toList();
  }

  /// Payments towards one cycle
  Future<List<ZakatPayment>> getPaymentsOfCycle(String cycleId, {DatabaseExecutor? txn}) async {
    final db = txn ?? await database;
    final results = await db.query(
      'zakat_payments',
      where: 'cycle_id = ?',
      whereArgs: [cycleId],
      orderBy: 'paid_at ASC',
    );

    return results.map((row) => ZakatPayment.fromMap(row)).toList();
  }

  Future<ZakatPayment?> getPayment(String id, {DatabaseExecutor? txn}) async {
    final db = txn ?? await database;
    final results = await db.query('zakat_payments', where: 'id = ?', whereArgs: [id]);

    if (results.isEmpty) return null;
    return ZakatPayment.fromMap(results.first);
  }

  Future<void> insertPayment(ZakatPayment payment, {DatabaseExecutor? txn}) async {
    final db = txn ?? await database;
    await db.insert('zakat_payments', payment.toMap());
  }

  Future<void> deletePayment(String id, {DatabaseExecutor? txn}) async {
    final db = txn ?? await database;
    await db.delete('zakat_payments', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> close() async {
    final pending = _database;
    if (pending == null) return;
    _database = null;
    final db = await pending;
    await db.close();
  }
}

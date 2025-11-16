import 'dart:io';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../models/income_entry.dart';
import '../models/income_history.dart';
import '../models/settings.dart';
import '../models/wealth_entry.dart';
import '../models/wealth_history.dart';

/// SQLite database helper for zakat tracker
class DatabaseHelper {
  static DatabaseHelper? _instance;
  static Database? _database;

  DatabaseHelper._();

  factory DatabaseHelper() {
    _instance ??= DatabaseHelper._();
    return _instance!;
  }

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    // Initialize FFI for desktop platforms
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final directory = await getApplicationDocumentsDirectory();
    final path = join(directory.path, 'zakat_tracker.db');

    return await openDatabase(
      path,
      version: 5,
      onCreate: _createTables,
      onUpgrade: _upgradeTables,
      onOpen: (db) async {
        await _insertDefaultSettings(db);
      },
    );
  }

  Future<void> _createTables(Database db, int version) async {
    // Create income_entries table (monthly categories)
    await db.execute('''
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
    ''');

    // Create income_history table
    await db.execute('''
      CREATE TABLE income_history (
        id TEXT PRIMARY KEY,
        income_category_id TEXT NOT NULL,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        received_date TEXT NOT NULL,
        notes TEXT,
        FOREIGN KEY (income_category_id) REFERENCES income_entries (id) ON DELETE CASCADE
      )
    ''');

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

    // Create wealth_entries table
    await db.execute('''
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
    ''');

    // Create wealth_history table
    await db.execute('''
      CREATE TABLE wealth_history (
        id TEXT PRIMARY KEY,
        wealth_entry_id TEXT NOT NULL,
        previous_balance REAL NOT NULL,
        new_balance REAL NOT NULL,
        changed_at TEXT NOT NULL,
        notes TEXT,
        FOREIGN KEY (wealth_entry_id) REFERENCES wealth_entries (id) ON DELETE CASCADE
      )
    ''');

    // Insert default settings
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

  Future<void> _upgradeTables(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Add wealth tracking tables
      await db.execute('''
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
      ''');

      await db.execute('''
        CREATE TABLE wealth_history (
          id TEXT PRIMARY KEY,
          wealth_entry_id TEXT NOT NULL,
          previous_balance REAL NOT NULL,
          new_balance REAL NOT NULL,
          changed_at TEXT NOT NULL,
          notes TEXT,
          FOREIGN KEY (wealth_entry_id) REFERENCES wealth_entries (id) ON DELETE CASCADE
        )
      ''');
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
  }

  /// Migrate income entries from one-time entries to monthly categories
  Future<void> _migrateToMonthlyIncome(Database db) async {
    // Create income_history table
    await db.execute('''
      CREATE TABLE income_history (
        id TEXT PRIMARY KEY,
        income_category_id TEXT NOT NULL,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        received_date TEXT NOT NULL,
        notes TEXT,
        FOREIGN KEY (income_category_id) REFERENCES income_entries (id) ON DELETE CASCADE
      )
    ''');

    // Get all existing income entries
    final oldEntries = await db.query('income_entries');

    if (oldEntries.isEmpty) {
      // No data to migrate, just recreate the table
      await db.execute('DROP TABLE income_entries');
      await db.execute('''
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
      ''');
      return;
    }

    // Rename old table
    await db.execute('ALTER TABLE income_entries RENAME TO income_entries_old');

    // Create new income_entries table
    await db.execute('''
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
    ''');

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

  // Income Entries CRUD operations

  Future<List<IncomeEntry>> getAllEntries() async {
    final db = await database;
    final results = await db.query('income_entries', orderBy: 'date_first_received DESC');

    return results.map((row) => IncomeEntry.fromMap(row)).toList();
  }

  Future<IncomeEntry?> getEntry(String id) async {
    final db = await database;
    final results = await db.query('income_entries', where: 'id = ?', whereArgs: [id]);

    if (results.isEmpty) return null;
    return IncomeEntry.fromMap(results.first);
  }

  Future<void> insertEntry(IncomeEntry entry) async {
    final db = await database;
    await db.insert('income_entries', entry.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateEntry(IncomeEntry entry) async {
    final db = await database;
    await db.update(
      'income_entries',
      entry.toMap(),
      where: 'id = ?',
      whereArgs: [entry.id],
    );
  }

  Future<void> deleteEntry(String id) async {
    final db = await database;
    await db.delete('income_entries', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> markAsPaid(String id, DateTime paidDate) async {
    final db = await database;
    await db.update(
      'income_entries',
      {'paid_at': paidDate.toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Settings operations

  Future<AppSettings> getSettings() async {
    final db = await database;
    final results = await db.query('settings', where: 'id = 1');

    if (results.isEmpty) {
      return const AppSettings();
    }

    return AppSettings.fromMap(results.first);
  }

  Future<void> updateSettings(AppSettings settings) async {
    final db = await database;
    await db.update(
      'settings',
      settings.toMap(),
      where: 'id = 1',
    );
  }

  // Wealth Entries CRUD operations

  Future<List<WealthEntry>> getAllWealthEntries() async {
    final db = await database;
    final results = await db.query('wealth_entries', orderBy: 'date_acquired DESC');

    return results.map((row) => WealthEntry.fromMap(row)).toList();
  }

  Future<WealthEntry?> getWealthEntry(String id) async {
    final db = await database;
    final results = await db.query('wealth_entries', where: 'id = ?', whereArgs: [id]);

    if (results.isEmpty) return null;
    return WealthEntry.fromMap(results.first);
  }

  Future<void> insertWealthEntry(WealthEntry entry) async {
    final db = await database;
    await db.insert('wealth_entries', entry.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateWealthEntry(WealthEntry entry) async {
    final db = await database;
    await db.update(
      'wealth_entries',
      entry.toMap(),
      where: 'id = ?',
      whereArgs: [entry.id],
    );
  }

  Future<void> deleteWealthEntry(String id) async {
    final db = await database;
    await db.delete('wealth_entries', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> markWealthAsPaid(String id, DateTime paidDate) async {
    final db = await database;
    await db.update(
      'wealth_entries',
      {'paid_at': paidDate.toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Wealth History operations

  Future<List<WealthHistory>> getWealthHistory(String wealthEntryId) async {
    final db = await database;
    final results = await db.query(
      'wealth_history',
      where: 'wealth_entry_id = ?',
      whereArgs: [wealthEntryId],
      orderBy: 'changed_at DESC',
    );

    return results.map((row) => WealthHistory.fromMap(row)).toList();
  }

  Future<void> insertWealthHistory(WealthHistory history) async {
    final db = await database;
    await db.insert('wealth_history', history.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteWealthHistory(String wealthEntryId) async {
    final db = await database;
    await db.delete('wealth_history', where: 'wealth_entry_id = ?', whereArgs: [wealthEntryId]);
  }

  // Income History operations

  Future<List<IncomeHistory>> getIncomeHistory(String incomeCategoryId) async {
    final db = await database;
    final results = await db.query(
      'income_history',
      where: 'income_category_id = ?',
      whereArgs: [incomeCategoryId],
      orderBy: 'received_date DESC',
    );

    return results.map((row) => IncomeHistory.fromMap(row)).toList();
  }

  Future<void> insertIncomeHistory(IncomeHistory history) async {
    final db = await database;
    await db.insert('income_history', history.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteIncomeHistory(String incomeCategoryId) async {
    final db = await database;
    await db.delete('income_history', where: 'income_category_id = ?', whereArgs: [incomeCategoryId]);
  }

  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}

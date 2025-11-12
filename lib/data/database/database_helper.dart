import 'dart:io';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../models/income_entry.dart';
import '../models/settings.dart';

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
      version: 1,
      onCreate: _createTables,
      onOpen: (db) async {
        await _insertDefaultSettings(db);
      },
    );
  }

  Future<void> _createTables(Database db, int version) async {
    // Create income_entries table
    await db.execute('''
      CREATE TABLE income_entries (
        id TEXT PRIMARY KEY,
        date_received TEXT NOT NULL,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        currency TEXT NOT NULL,
        hawl_date TEXT NOT NULL,
        zakat_amount REAL NOT NULL,
        paid_at TEXT,
        notes TEXT
      )
    ''');

    // Create settings table
    await db.execute('''
      CREATE TABLE settings (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        hawl_days INTEGER NOT NULL DEFAULT 354,
        default_currency TEXT NOT NULL DEFAULT 'EUR',
        reminder_days_before INTEGER NOT NULL DEFAULT 30,
        use_hijri_calendar INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // Insert default settings
    await db.insert('settings', {
      'id': 1,
      'hawl_days': 354,
      'default_currency': 'EUR',
      'reminder_days_before': 30,
      'use_hijri_calendar': 0,
    });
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
      });
    }
  }

  // Income Entries CRUD operations

  Future<List<IncomeEntry>> getAllEntries() async {
    final db = await database;
    final results = await db.query('income_entries', orderBy: 'date_received DESC');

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

  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}

import 'package:sqflite_common_ffi/sqflite_ffi.dart' show DatabaseExecutor;
import 'package:uuid/uuid.dart';

import '../../services/zakat_calculator.dart';
import '../database/database_helper.dart';
import '../models/enums.dart';
import '../models/wealth_entry.dart';
import '../models/wealth_history.dart';
import '../models/zakat_summary.dart';

/// Repository for managing wealth entries and their history
class WealthRepository {
  final DatabaseHelper _db;
  final _uuid = const Uuid();

  WealthRepository(this._db);

  /// Get all wealth entries
  Future<List<WealthEntry>> getAllEntries() async {
    return await _db.getAllWealthEntries();
  }

  /// Get single wealth entry by ID
  Future<WealthEntry?> getEntry(String id, {DatabaseExecutor? txn}) async {
    return await _db.getWealthEntry(id, txn: txn);
  }

  /// Get entries filtered by status
  Future<List<WealthEntry>> getEntriesByStatus(EntryStatus status) async {
    final entries = await getAllEntries();
    final settings = await _db.getSettings();
    final now = DateTime.now();
    return entries
        .where((e) => e.getStatus(now, reminderDays: settings.reminderDaysBefore) == status)
        .toList();
  }

  /// Get entries filtered by type
  Future<List<WealthEntry>> getEntriesByType(WealthType type) async {
    final entries = await getAllEntries();
    return entries.where((e) => e.type == type).toList();
  }

  /// Create new wealth entry
  Future<WealthEntry> createEntry({
    required String name,
    required WealthType type,
    required double currentBalance,
    required Currency currency,
    required DateTime dateAcquired,
    required int hawlDays,
    String? notes,
  }) async {
    final hawlDate = ZakatCalculator.calculateHawlDate(dateAcquired, hawlDays);
    final zakatAmount = ZakatCalculator.calculateZakat(currentBalance);
    final now = DateTime.now();

    final entry = WealthEntry(
      id: _uuid.v4(),
      name: name,
      type: type,
      currentBalance: currentBalance,
      currency: currency,
      dateAcquired: dateAcquired,
      hawlDate: hawlDate,
      zakatAmount: zakatAmount,
      lastUpdated: now,
      notes: notes,
    );

    await _db.insertWealthEntry(entry);
    return entry;
  }

  /// Update existing wealth entry
  Future<void> updateEntry(WealthEntry entry) async {
    await _db.updateWealthEntry(entry);
  }

  /// Set a new balance and record the change in the history.
  /// Both are written together.
  Future<WealthEntry> updateBalance({
    required String id,
    required double newBalance,
    String? notes,
    DatabaseExecutor? txn,
  }) async {
    if (txn == null) {
      return _db.transaction(
        (t) => updateBalance(id: id, newBalance: newBalance, notes: notes, txn: t),
      );
    }

    final entry = await getEntry(id, txn: txn);
    if (entry == null) {
      throw Exception('Wealth entry not found');
    }

    final now = DateTime.now();
    await _db.insertWealthHistory(
      WealthHistory(
        id: _uuid.v4(),
        wealthEntryId: id,
        previousBalance: entry.currentBalance,
        newBalance: newBalance,
        changedAt: now,
        notes: notes,
      ),
      txn: txn,
    );

    final updatedEntry = entry.copyWith(
      currentBalance: newBalance,
      zakatAmount: ZakatCalculator.calculateZakat(newBalance),
      lastUpdated: now,
    );

    await _db.updateWealthEntry(updatedEntry, txn: txn);
    return updatedEntry;
  }

  /// Add [amount] to the balance as stored in the database right now.
  Future<WealthEntry> deposit({
    required String id,
    required double amount,
    String? notes,
    required DatabaseExecutor txn,
  }) async {
    final entry = await getEntry(id, txn: txn);
    if (entry == null) {
      throw Exception('Wealth entry not found');
    }

    return updateBalance(
      id: id,
      newBalance: entry.currentBalance + amount,
      notes: notes,
      txn: txn,
    );
  }

  /// Delete entry. Its balance history is deleted with it.
  Future<void> deleteEntry(String id) async {
    await _db.deleteWealthEntry(id);
  }

  /// Mark the current hawl as paid and move on to the next one.
  ///
  /// The next hawl date is the previous hawl date plus [hawlDays], not the
  /// payment date: paying late does not move the anniversary. An entry that
  /// is more than one hawl behind therefore stays due until each is paid.
  Future<void> markAsPaid(String id, int hawlDays) async {
    final entry = await getEntry(id);
    if (entry == null) return;

    final updated = entry.copyWith(
      paidAt: DateTime.now(),
      hawlDate: ZakatCalculator.nextHawlDate(entry.hawlDate, hawlDays),
    );

    await _db.updateWealthEntry(updated);
  }

  /// Get balance history for an entry
  Future<List<WealthHistory>> getHistory(String wealthEntryId) async {
    return await _db.getWealthHistory(wealthEntryId);
  }

  /// Get summary statistics
  Future<ZakatSummary> getSummary() async {
    final entries = await getAllEntries();
    final settings = await _db.getSettings();
    return ZakatSummary.fromEntries(
      entries,
      DateTime.now(),
      reminderDays: settings.reminderDaysBefore,
    );
  }
}

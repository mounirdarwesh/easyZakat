import 'package:sqflite_common_ffi/sqflite_ffi.dart' show DatabaseExecutor;
import 'package:uuid/uuid.dart';

import '../../services/zakat_calculator.dart';
import '../database/database_helper.dart';
import '../models/enums.dart';
import '../models/income_entry.dart';
import '../models/income_history.dart';
import '../models/zakat_cycle.dart';
import '../models/zakat_summary.dart';

/// Repository for managing monthly income categories and their deposits
class EntriesRepository {
  final DatabaseHelper _db;
  final _uuid = const Uuid();

  EntriesRepository(this._db);

  /// English month names as stored in the month_name column.
  /// The UI shows localized names derived from the month number.
  static const monthNames = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];

  /// Get all entries, each with its zakat cycles
  Future<List<IncomeEntry>> getAllEntries() async {
    final entries = await _db.getAllEntries();
    final cycles = <String, List<ZakatCycle>>{};
    for (final cycle in await _db.getCycles(ZakatOwnerType.income)) {
      (cycles[cycle.ownerId] ??= []).add(cycle);
    }
    return [
      for (final entry in entries) entry.copyWith(cycles: cycles[entry.id] ?? const []),
    ];
  }

  /// Get single entry by ID, with its zakat cycles
  Future<IncomeEntry?> getEntry(String id, {DatabaseExecutor? txn}) async {
    final entry = await _db.getEntry(id, txn: txn);
    if (entry == null) return null;
    return entry.copyWith(
      cycles: await _db.getCyclesOf(ZakatOwnerType.income, id, txn: txn),
    );
  }

  /// Get entries filtered by status
  Future<List<IncomeEntry>> getEntriesByStatus(EntryStatus status) async {
    final entries = await getAllEntries();
    final settings = await _db.getSettings();
    final now = DateTime.now();
    return entries
        .where((e) => e.getStatus(now, reminderDays: settings.reminderDaysBefore) == status)
        .toList();
  }

  /// Get entries filtered by month number (1-12)
  Future<List<IncomeEntry>> getEntriesByMonth(int monthNumber, {DatabaseExecutor? txn}) async {
    final entries = await _db.getAllEntries(txn: txn);
    return entries.where((e) => e.monthNumber == monthNumber).toList();
  }

  /// Add income to a monthly category (creates new category or updates existing).
  ///
  /// The category and its history record are written together.
  Future<IncomeEntry> addIncomeToMonth({
    required int monthNumber,
    required EntryType type,
    required double amount,
    required Currency currency,
    required int hawlDays,
    DateTime? receivedDate,
    String? notes,
  }) async {
    final now = DateTime.now();
    final effectiveDate = receivedDate ?? now;

    return _db.transaction((txn) async {
      final existing = await getEntriesByMonth(monthNumber, txn: txn);
      final IncomeEntry saved;

      if (existing.isEmpty) {
        // First deposit: the hawl starts with it
        saved = IncomeEntry(
          id: _uuid.v4(),
          monthNumber: monthNumber,
          monthName: monthNames[monthNumber - 1],
          currentBalance: amount,
          dateFirstReceived: effectiveDate,
          lastUpdated: now,
          currency: currency,
          hawlDate: ZakatCalculator.calculateHawlDate(effectiveDate, hawlDays),
          zakatAmount: ZakatCalculator.calculateZakat(amount),
        );
        await _db.insertEntry(saved, txn: txn);
      } else {
        final category = existing.first;

        if (category.currentBalance <= 0) {
          // The category was emptied (transferred to a bank account), so
          // this money starts a hawl of its own.
          saved = category.copyWith(
            currentBalance: amount,
            zakatAmount: ZakatCalculator.calculateZakat(amount),
            hawlDate: ZakatCalculator.calculateHawlDate(effectiveDate, hawlDays),
            lastUpdated: now,
            currency: currency,
            clearPaidAt: true,
          );
        } else {
          // Money is already held here: the running hawl continues
          final newBalance = category.currentBalance + amount;
          saved = category.copyWith(
            currentBalance: newBalance,
            zakatAmount: ZakatCalculator.calculateZakat(newBalance),
            lastUpdated: now,
          );
        }
        await _db.updateEntry(saved, txn: txn);
      }

      await _db.insertIncomeHistory(
        IncomeHistory(
          id: _uuid.v4(),
          incomeCategoryId: saved.id,
          type: type,
          amount: amount,
          receivedDate: effectiveDate,
          notes: notes,
        ),
        txn: txn,
      );

      return saved;
    });
  }

  /// Update existing entry
  Future<void> updateEntry(IncomeEntry entry) async {
    await _db.updateEntry(entry);
  }

  /// Delete entry. Its deposit history and zakat cycles are deleted with it.
  Future<void> deleteEntry(String id) async {
    await _db.deleteEntry(id);
  }

  /// Take the whole balance out of a category because it was moved to a
  /// wealth asset. Returns the amount taken out.
  ///
  /// The balance goes to zero and a negative history record keeps the net
  /// worth history correct. Zakat already owed for passed hawls stays owed.
  Future<double> transferOut(
    String id, {
    String? notes,
    required DatabaseExecutor txn,
  }) async {
    final entry = await getEntry(id, txn: txn);
    if (entry == null) {
      throw Exception('Income entry not found');
    }

    final amount = entry.currentBalance;
    if (amount <= 0) return 0;

    final now = DateTime.now();
    await _db.updateEntry(
      entry.copyWith(currentBalance: 0, zakatAmount: 0, lastUpdated: now),
      txn: txn,
    );
    await _db.insertIncomeHistory(
      IncomeHistory(
        id: _uuid.v4(),
        incomeCategoryId: id,
        type: EntryType.other,
        amount: -amount,
        receivedDate: now,
        notes: notes,
      ),
      txn: txn,
    );

    return amount;
  }

  /// Get income history for a category
  Future<List<IncomeHistory>> getIncomeHistory(String categoryId) async {
    return await _db.getIncomeHistory(categoryId);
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

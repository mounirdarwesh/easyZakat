import '../database/database_helper.dart';
import '../models/income_entry.dart';
import '../models/income_history.dart';
import '../models/enums.dart';
import 'package:uuid/uuid.dart';
import '../../services/zakat_calculator.dart';

/// Repository for managing income entries
class EntriesRepository {
  final DatabaseHelper _db;
  final _uuid = const Uuid();

  EntriesRepository(this._db);

  /// Get all entries
  Future<List<IncomeEntry>> getAllEntries() async {
    return await _db.getAllEntries();
  }

  /// Get single entry by ID
  Future<IncomeEntry?> getEntry(String id) async {
    return await _db.getEntry(id);
  }

  /// Get entries filtered by status
  Future<List<IncomeEntry>> getEntriesByStatus(EntryStatus status) async {
    final entries = await getAllEntries();
    final now = DateTime.now();
    return entries.where((e) => e.getStatus(now) == status).toList();
  }

  /// Get entries filtered by month number (1-12)
  Future<List<IncomeEntry>> getEntriesByMonth(int monthNumber) async {
    final entries = await getAllEntries();
    return entries.where((e) => e.monthNumber == monthNumber).toList();
  }

  /// Add income to a monthly category (creates new category or updates existing)
  Future<IncomeEntry> addIncomeToMonth({
    required int monthNumber,
    required EntryType type,
    required double amount,
    required Currency currency,
    required int hawlDays,
    DateTime? receivedDate,
    String? notes,
  }) async {
    // Month names mapping
    const monthNames = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];

    final monthName = monthNames[monthNumber - 1];
    final now = DateTime.now();
    final effectiveDate = receivedDate ?? now;

    // Check if category for this month already exists
    final existing = await getEntriesByMonth(monthNumber);

    if (existing.isNotEmpty) {
      // Update existing category
      final category = existing.first;
      final newBalance = category.currentBalance + amount;
      final newZakat = ZakatCalculator.calculateZakat(newBalance);

      final updated = category.copyWith(
        currentBalance: newBalance,
        zakatAmount: newZakat,
        lastUpdated: now,
      );

      await _db.updateEntry(updated);

      // Create history record
      final history = IncomeHistory(
        id: _uuid.v4(),
        incomeCategoryId: category.id,
        type: type,
        amount: amount,
        receivedDate: effectiveDate,
        notes: notes,
      );
      await _db.insertIncomeHistory(history);

      return updated;
    } else {
      // Create new category
      final hawlDate = ZakatCalculator.calculateHawlDate(effectiveDate, hawlDays);
      final zakatAmount = ZakatCalculator.calculateZakat(amount);

      final entry = IncomeEntry(
        id: _uuid.v4(),
        monthNumber: monthNumber,
        monthName: monthName,
        currentBalance: amount,
        dateFirstReceived: effectiveDate,
        lastUpdated: now,
        currency: currency,
        hawlDate: hawlDate,
        zakatAmount: zakatAmount,
      );

      await _db.insertEntry(entry);

      // Create history record
      final history = IncomeHistory(
        id: _uuid.v4(),
        incomeCategoryId: entry.id,
        type: type,
        amount: amount,
        receivedDate: effectiveDate,
        notes: notes,
      );
      await _db.insertIncomeHistory(history);

      return entry;
    }
  }

  /// Update existing entry
  Future<void> updateEntry(IncomeEntry entry) async {
    await _db.updateEntry(entry);
  }

  /// Delete entry
  Future<void> deleteEntry(String id) async {
    await _db.deleteEntry(id);
  }

  /// Mark entry as paid and reset hawl cycle
  Future<void> markAsPaid(String id, int hawlDays) async {
    final entry = await getEntry(id);
    if (entry == null) return;

    final now = DateTime.now();
    final newHawlDate = ZakatCalculator.calculateHawlDate(now, hawlDays);

    // Update entry with paid status and new hawl date
    final updated = entry.copyWith(
      paidAt: now,
      hawlDate: newHawlDate,
    );

    await _db.updateEntry(updated);
  }

  /// Get income history for a category
  Future<List<IncomeHistory>> getIncomeHistory(String categoryId) async {
    return await _db.getIncomeHistory(categoryId);
  }

  /// Get summary statistics
  Future<Map<String, dynamic>> getSummary() async {
    final entries = await getAllEntries();
    final now = DateTime.now();

    int dueCount = 0;
    int soonCount = 0;
    int notDueCount = 0;
    double paidTotal = 0;
    double pendingTotal = 0;

    for (final entry in entries) {
      final status = entry.getStatus(now);
      switch (status) {
        case EntryStatus.due:
          dueCount++;
          pendingTotal += entry.zakatAmount;
          break;
        case EntryStatus.soon:
          soonCount++;
          pendingTotal += entry.zakatAmount;
          break;
        case EntryStatus.paid:
          paidTotal += entry.zakatAmount;
          break;
        case EntryStatus.notDue:
          notDueCount++;
          break;
      }
    }

    return {
      'dueCount': dueCount,
      'soonCount': soonCount,
      'notDueCount': notDueCount,
      'paidTotal': paidTotal,
      'pendingTotal': pendingTotal,
      'totalEntries': entries.length,
    };
  }
}

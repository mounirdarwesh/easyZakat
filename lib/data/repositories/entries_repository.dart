import '../database/database_helper.dart';
import '../models/income_entry.dart';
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

  /// Get entries filtered by type
  Future<List<IncomeEntry>> getEntriesByType(EntryType type) async {
    final entries = await getAllEntries();
    return entries.where((e) => e.type == type).toList();
  }

  /// Create new entry
  Future<IncomeEntry> createEntry({
    required DateTime dateReceived,
    required EntryType type,
    required double amount,
    required Currency currency,
    required int hawlDays,
    String? notes,
  }) async {
    final hawlDate = ZakatCalculator.calculateHawlDate(dateReceived, hawlDays);
    final zakatAmount = ZakatCalculator.calculateZakat(amount);

    final entry = IncomeEntry(
      id: _uuid.v4(),
      dateReceived: dateReceived,
      type: type,
      amount: amount,
      currency: currency,
      hawlDate: hawlDate,
      zakatAmount: zakatAmount,
      notes: notes,
    );

    await _db.insertEntry(entry);
    return entry;
  }

  /// Update existing entry
  Future<void> updateEntry(IncomeEntry entry) async {
    await _db.updateEntry(entry);
  }

  /// Delete entry
  Future<void> deleteEntry(String id) async {
    await _db.deleteEntry(id);
  }

  /// Mark entry as paid
  Future<void> markAsPaid(String id) async {
    await _db.markAsPaid(id, DateTime.now());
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

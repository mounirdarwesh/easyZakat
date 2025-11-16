import '../database/database_helper.dart';
import '../models/wealth_entry.dart';
import '../models/wealth_history.dart';
import '../models/enums.dart';
import 'package:uuid/uuid.dart';
import '../../services/zakat_calculator.dart';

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
  Future<WealthEntry?> getEntry(String id) async {
    return await _db.getWealthEntry(id);
  }

  /// Get entries filtered by status
  Future<List<WealthEntry>> getEntriesByStatus(EntryStatus status) async {
    final entries = await getAllEntries();
    final now = DateTime.now();
    return entries.where((e) => e.getStatus(now) == status).toList();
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

  /// Update balance and record history
  Future<WealthEntry> updateBalance({
    required String id,
    required double newBalance,
    String? notes,
  }) async {
    final entry = await getEntry(id);
    if (entry == null) {
      throw Exception('Wealth entry not found');
    }

    // Record history
    final history = WealthHistory(
      id: _uuid.v4(),
      wealthEntryId: id,
      previousBalance: entry.currentBalance,
      newBalance: newBalance,
      changedAt: DateTime.now(),
      notes: notes,
    );
    await _db.insertWealthHistory(history);

    // Update entry with new balance
    final zakatAmount = ZakatCalculator.calculateZakat(newBalance);
    final updatedEntry = entry.copyWith(
      currentBalance: newBalance,
      zakatAmount: zakatAmount,
      lastUpdated: DateTime.now(),
    );

    await _db.updateWealthEntry(updatedEntry);
    return updatedEntry;
  }

  /// Delete entry (also deletes associated history via CASCADE)
  Future<void> deleteEntry(String id) async {
    await _db.deleteWealthEntry(id);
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

    await _db.updateWealthEntry(updated);
  }

  /// Get balance history for an entry
  Future<List<WealthHistory>> getHistory(String wealthEntryId) async {
    return await _db.getWealthHistory(wealthEntryId);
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
    double totalBalance = 0;

    for (final entry in entries) {
      totalBalance += entry.currentBalance;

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
      'totalBalance': totalBalance,
      'totalEntries': entries.length,
    };
  }
}

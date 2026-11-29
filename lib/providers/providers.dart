import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../data/database/database_helper.dart';
import '../data/repositories/entries_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/wealth_repository.dart';
import '../data/models/income_entry.dart';
import '../data/models/income_history.dart';
import '../data/models/wealth_entry.dart';
import '../data/models/wealth_history.dart';
import '../data/models/settings.dart';
import '../data/models/enums.dart';
import '../data/models/zakat_summary.dart';
import '../services/zakat_calculator.dart';

// Database provider
final databaseProvider = Provider<DatabaseHelper>((ref) {
  return DatabaseHelper();
});

// Repositories
final entriesRepositoryProvider = Provider<EntriesRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return EntriesRepository(db);
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return SettingsRepository(db);
});

final wealthRepositoryProvider = Provider<WealthRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return WealthRepository(db);
});

// Settings provider
final settingsProvider = FutureProvider<AppSettings>((ref) async {
  final repository = ref.watch(settingsRepositoryProvider);
  return await repository.getSettings();
});

// "Due soon" window from settings, with the default until they are loaded
final reminderDaysProvider = Provider<int>((ref) {
  return ref.watch(settingsProvider).valueOrNull?.reminderDaysBefore ??
      ZakatCalculator.defaultReminderDays;
});

// All entries provider
final entriesProvider = FutureProvider<List<IncomeEntry>>((ref) async {
  final repository = ref.watch(entriesRepositoryProvider);
  return await repository.getAllEntries();
});

// Filtered entries provider
final filteredEntriesProvider = FutureProvider.family<List<IncomeEntry>, EntryStatus?>((ref, status) async {
  final repository = ref.watch(entriesRepositoryProvider);
  ref.watch(reminderDaysProvider);

  if (status == null) {
    return await repository.getAllEntries();
  } else {
    return await repository.getEntriesByStatus(status);
  }
});

// Summary provider
final summaryProvider = FutureProvider<ZakatSummary>((ref) async {
  final repository = ref.watch(entriesRepositoryProvider);
  // Status depends on the reminder window, so recompute when it changes
  ref.watch(reminderDaysProvider);
  return await repository.getSummary();
});

// Selected filter provider (for UI state)
final selectedFilterProvider = StateProvider<EntryStatus?>((ref) => null);

// Income history provider
final incomeHistoryProvider = FutureProvider.family<List<IncomeHistory>, String>((ref, categoryId) async {
  final repository = ref.watch(entriesRepositoryProvider);
  return await repository.getIncomeHistory(categoryId);
});

// Notifier for managing entries actions
class EntriesNotifier extends StateNotifier<AsyncValue<List<IncomeEntry>>> {
  final EntriesRepository _repository;
  final Ref _ref;

  EntriesNotifier(this._repository, this._ref) : super(const AsyncValue.loading()) {
    _loadEntries();
  }

  Future<void> _loadEntries() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _repository.getAllEntries());
  }

  /// Reload the list and everything derived from it
  Future<void> _refresh() async {
    await _loadEntries();
    _ref.invalidate(summaryProvider);
    _ref.invalidate(combinedSummaryProvider);
    _ref.invalidate(incomeHistoryProvider);
  }

  Future<void> addIncomeToMonth({
    required int monthNumber,
    required EntryType type,
    required double amount,
    required Currency currency,
    required int hawlDays,
    DateTime? receivedDate,
    String? notes,
  }) async {
    await _repository.addIncomeToMonth(
      monthNumber: monthNumber,
      type: type,
      amount: amount,
      currency: currency,
      hawlDays: hawlDays,
      receivedDate: receivedDate,
      notes: notes,
    );
    await _refresh();
  }

  Future<void> updateEntry(IncomeEntry entry) async {
    await _repository.updateEntry(entry);
    await _refresh();
  }

  Future<void> deleteEntry(String id) async {
    await _repository.deleteEntry(id);
    await _refresh();
  }

  Future<void> markAsPaid(String id, int hawlDays) async {
    await _repository.markAsPaid(id, hawlDays);
    await _refresh();
  }

  /// Mark the income as paid and move its balance into a bank account.
  ///
  /// The money leaves the income category, so it is counted once. All three
  /// writes happen together or not at all.
  Future<void> markAsPaidWithTransfer({
    required String entryId,
    required String bankAccountId,
    required int hawlDays,
  }) async {
    final entry = await _repository.getEntry(entryId);
    if (entry == null) return;

    // Generate descriptive note for history
    final dateFormat = DateFormat('MMM yyyy');
    final note = 'Income from ${entry.monthName} (${dateFormat.format(entry.dateFirstReceived)}) - Zakat paid';

    final wealthRepository = _ref.read(wealthRepositoryProvider);
    await _ref.read(databaseProvider).transaction((txn) async {
      await _repository.markAsPaid(entryId, hawlDays, txn: txn);
      final amount = await _repository.transferOut(entryId, notes: note, txn: txn);
      await wealthRepository.deposit(
        id: bankAccountId,
        amount: amount,
        notes: note,
        txn: txn,
      );
    });

    await _refresh();
    await _ref.read(wealthNotifierProvider.notifier).reload();
  }

  Future<List<IncomeHistory>> getIncomeHistory(String categoryId) async {
    return await _repository.getIncomeHistory(categoryId);
  }
}

final entriesNotifierProvider = StateNotifierProvider<EntriesNotifier, AsyncValue<List<IncomeEntry>>>((ref) {
  final repository = ref.watch(entriesRepositoryProvider);
  return EntriesNotifier(repository, ref);
});

// ============= WEALTH PROVIDERS =============

// All wealth entries provider
final wealthEntriesProvider = FutureProvider<List<WealthEntry>>((ref) async {
  final repository = ref.watch(wealthRepositoryProvider);
  return await repository.getAllEntries();
});

// Filtered wealth entries provider
final filteredWealthEntriesProvider = FutureProvider.family<List<WealthEntry>, EntryStatus?>((ref, status) async {
  final repository = ref.watch(wealthRepositoryProvider);
  ref.watch(reminderDaysProvider);

  if (status == null) {
    return await repository.getAllEntries();
  } else {
    return await repository.getEntriesByStatus(status);
  }
});

// Wealth summary provider
final wealthSummaryProvider = FutureProvider<ZakatSummary>((ref) async {
  final repository = ref.watch(wealthRepositoryProvider);
  // Status depends on the reminder window, so recompute when it changes
  ref.watch(reminderDaysProvider);
  return await repository.getSummary();
});

// Selected wealth filter provider (for UI state)
final selectedWealthFilterProvider = StateProvider<EntryStatus?>((ref) => null);

// Wealth history provider
final wealthHistoryProvider = FutureProvider.family<List<WealthHistory>, String>((ref, wealthEntryId) async {
  final repository = ref.watch(wealthRepositoryProvider);
  return await repository.getHistory(wealthEntryId);
});

// Combined summary provider (income + wealth)
final combinedSummaryProvider = FutureProvider<CombinedSummary>((ref) async {
  final incomeSummary = await ref.watch(summaryProvider.future);
  final wealthSummary = await ref.watch(wealthSummaryProvider.future);

  return CombinedSummary(income: incomeSummary, wealth: wealthSummary);
});

// Notifier for managing wealth entries actions
class WealthNotifier extends StateNotifier<AsyncValue<List<WealthEntry>>> {
  final WealthRepository _repository;
  final Ref _ref;

  WealthNotifier(this._repository, this._ref) : super(const AsyncValue.loading()) {
    _loadEntries();
  }

  Future<void> _loadEntries() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _repository.getAllEntries());
  }

  /// Reload the list and everything derived from it
  Future<void> reload() async {
    await _loadEntries();
    _ref.invalidate(wealthSummaryProvider);
    _ref.invalidate(combinedSummaryProvider);
    _ref.invalidate(wealthHistoryProvider);
  }

  Future<void> addEntry({
    required String name,
    required WealthType type,
    required double currentBalance,
    required Currency currency,
    required DateTime dateAcquired,
    required int hawlDays,
    String? notes,
  }) async {
    await _repository.createEntry(
      name: name,
      type: type,
      currentBalance: currentBalance,
      currency: currency,
      dateAcquired: dateAcquired,
      hawlDays: hawlDays,
      notes: notes,
    );
    await reload();
  }

  Future<void> updateEntry(WealthEntry entry) async {
    await _repository.updateEntry(entry);
    await reload();
  }

  Future<void> updateBalance({
    required String id,
    required double newBalance,
    String? notes,
  }) async {
    await _repository.updateBalance(
      id: id,
      newBalance: newBalance,
      notes: notes,
    );
    await reload();
  }

  Future<void> deleteEntry(String id) async {
    await _repository.deleteEntry(id);
    await reload();
  }

  Future<void> markAsPaid(String id, int hawlDays) async {
    await _repository.markAsPaid(id, hawlDays);
    await reload();
  }
}

final wealthNotifierProvider = StateNotifierProvider<WealthNotifier, AsyncValue<List<WealthEntry>>>((ref) {
  final repository = ref.watch(wealthRepositoryProvider);
  return WealthNotifier(repository, ref);
});

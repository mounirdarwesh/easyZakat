import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/database/database_helper.dart';
import '../data/repositories/entries_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/models/income_entry.dart';
import '../data/models/settings.dart';
import '../data/models/enums.dart';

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

// Settings provider
final settingsProvider = FutureProvider<AppSettings>((ref) async {
  final repository = ref.watch(settingsRepositoryProvider);
  return await repository.getSettings();
});

// All entries provider
final entriesProvider = FutureProvider<List<IncomeEntry>>((ref) async {
  final repository = ref.watch(entriesRepositoryProvider);
  return await repository.getAllEntries();
});

// Filtered entries provider
final filteredEntriesProvider = FutureProvider.family<List<IncomeEntry>, EntryStatus?>((ref, status) async {
  final repository = ref.watch(entriesRepositoryProvider);

  if (status == null) {
    return await repository.getAllEntries();
  } else {
    return await repository.getEntriesByStatus(status);
  }
});

// Summary provider
final summaryProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final repository = ref.watch(entriesRepositoryProvider);
  return await repository.getSummary();
});

// Selected filter provider (for UI state)
final selectedFilterProvider = StateProvider<EntryStatus?>((ref) => null);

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

  Future<void> addEntry({
    required DateTime dateReceived,
    required EntryType type,
    required double amount,
    required Currency currency,
    required int hawlDays,
    String? notes,
  }) async {
    await _repository.createEntry(
      dateReceived: dateReceived,
      type: type,
      amount: amount,
      currency: currency,
      hawlDays: hawlDays,
      notes: notes,
    );
    await _loadEntries();
    _ref.invalidate(summaryProvider);
  }

  Future<void> updateEntry(IncomeEntry entry) async {
    await _repository.updateEntry(entry);
    await _loadEntries();
    _ref.invalidate(summaryProvider);
  }

  Future<void> deleteEntry(String id) async {
    await _repository.deleteEntry(id);
    await _loadEntries();
    _ref.invalidate(summaryProvider);
  }

  Future<void> markAsPaid(String id) async {
    await _repository.markAsPaid(id);
    await _loadEntries();
    _ref.invalidate(summaryProvider);
  }
}

final entriesNotifierProvider = StateNotifierProvider<EntriesNotifier, AsyncValue<List<IncomeEntry>>>((ref) {
  final repository = ref.watch(entriesRepositoryProvider);
  return EntriesNotifier(repository, ref);
});

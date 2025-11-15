import '../database/database_helper.dart';
import '../models/settings.dart';
import '../models/enums.dart';

/// Repository for managing app settings
class SettingsRepository {
  final DatabaseHelper _db;

  SettingsRepository(this._db);

  /// Get current settings
  Future<AppSettings> getSettings() async {
    return await _db.getSettings();
  }

  /// Update settings
  Future<void> updateSettings(AppSettings settings) async {
    await _db.updateSettings(settings);
  }

  /// Update hawl days
  Future<void> updateHawlDays(int days) async {
    final settings = await getSettings();
    await updateSettings(settings.copyWith(hawlDays: days));
  }

  /// Update default currency
  Future<void> updateDefaultCurrency(Currency currency) async {
    final settings = await getSettings();
    await updateSettings(settings.copyWith(defaultCurrency: currency));
  }

  /// Update reminder days
  Future<void> updateReminderDays(int days) async {
    final settings = await getSettings();
    await updateSettings(settings.copyWith(reminderDaysBefore: days));
  }

  /// Update auto transfer income to bank setting
  Future<void> updateAutoTransferIncomeToBank(bool enabled) async {
    final settings = await getSettings();
    await updateSettings(settings.copyWith(autoTransferIncomeToBank: enabled));
  }

  /// Update language code
  Future<void> updateLanguageCode(String languageCode) async {
    final settings = await getSettings();
    await updateSettings(settings.copyWith(languageCode: languageCode));
  }
}

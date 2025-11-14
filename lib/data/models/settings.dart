import 'enums.dart';

/// App settings for zakat calculation
class AppSettings {
  final int hawlDays;
  final Currency defaultCurrency;
  final int reminderDaysBefore;
  final bool useHijriCalendar;
  final bool autoTransferIncomeToBank;

  const AppSettings({
    this.hawlDays = 354,
    this.defaultCurrency = Currency.eur,
    this.reminderDaysBefore = 30,
    this.useHijriCalendar = false,
    this.autoTransferIncomeToBank = false,
  });

  AppSettings copyWith({
    int? hawlDays,
    Currency? defaultCurrency,
    int? reminderDaysBefore,
    bool? useHijriCalendar,
    bool? autoTransferIncomeToBank,
  }) {
    return AppSettings(
      hawlDays: hawlDays ?? this.hawlDays,
      defaultCurrency: defaultCurrency ?? this.defaultCurrency,
      reminderDaysBefore: reminderDaysBefore ?? this.reminderDaysBefore,
      useHijriCalendar: useHijriCalendar ?? this.useHijriCalendar,
      autoTransferIncomeToBank: autoTransferIncomeToBank ?? this.autoTransferIncomeToBank,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'hawl_days': hawlDays,
      'default_currency': defaultCurrency.code,
      'reminder_days_before': reminderDaysBefore,
      'use_hijri_calendar': useHijriCalendar ? 1 : 0,
      'auto_transfer_income_to_bank': autoTransferIncomeToBank ? 1 : 0,
    };
  }

  factory AppSettings.fromMap(Map<String, dynamic> map) {
    return AppSettings(
      hawlDays: map['hawl_days'] as int,
      defaultCurrency: Currency.values.firstWhere(
        (c) => c.code == map['default_currency'],
        orElse: () => Currency.eur,
      ),
      reminderDaysBefore: map['reminder_days_before'] as int,
      useHijriCalendar: (map['use_hijri_calendar'] as int) == 1,
      autoTransferIncomeToBank: ((map['auto_transfer_income_to_bank'] as int?) ?? 0) == 1,
    );
  }
}

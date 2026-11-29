import '../data/models/enums.dart';
import 'app_localizations.dart';

/// Localized names for values that are stored in English or as enum names
extension AppLocalizationsLabels on AppLocalizations {
  /// Month name for a month number (1-12)
  String monthName(int monthNumber) {
    const fallback = '';
    switch (monthNumber) {
      case 1:
        return january;
      case 2:
        return february;
      case 3:
        return march;
      case 4:
        return april;
      case 5:
        return may;
      case 6:
        return june;
      case 7:
        return july;
      case 8:
        return august;
      case 9:
        return september;
      case 10:
        return october;
      case 11:
        return november;
      case 12:
        return december;
      default:
        return fallback;
    }
  }

  String statusLabel(EntryStatus status) {
    switch (status) {
      case EntryStatus.due:
        return dueNow;
      case EntryStatus.soon:
        return dueSoon;
      case EntryStatus.notDue:
        return notDue;
      case EntryStatus.partiallyPaid:
        return partiallyPaid;
      case EntryStatus.paid:
        return paid;
    }
  }

  String entryTypeLabel(EntryType type) {
    switch (type) {
      case EntryType.salary:
        return salary;
      case EntryType.gift:
        return gift;
      case EntryType.profit:
        return profit;
      case EntryType.rent:
        return rent;
      case EntryType.investment:
        return investment;
      case EntryType.other:
        return other;
    }
  }

  String wealthTypeLabel(WealthType type) {
    switch (type) {
      case WealthType.bankAccount:
        return bankAccount;
      case WealthType.cash:
        return cash;
      case WealthType.gold:
        return gold;
      case WealthType.silver:
        return silver;
      case WealthType.stocks:
        return stocks;
      case WealthType.realEstate:
        return realEstate;
      case WealthType.crypto:
        return crypto;
      case WealthType.other:
        return other;
    }
  }
}

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'easyZakat';

  @override
  String get incomeEntries => 'Income Entries';

  @override
  String get wealthAssets => 'Wealth Assets';

  @override
  String get statistics => 'Statistics';

  @override
  String get settings => 'Settings';

  @override
  String get trackIncomeHawl => 'Track each income\'s hawl cycle';

  @override
  String get trackWealthAssets => 'Track your wealth and assets';

  @override
  String get combinedOverview => 'Combined overview of all zakat';

  @override
  String get all => 'All';

  @override
  String get dueNow => 'Due Now';

  @override
  String get dueSoon => 'Due Soon';

  @override
  String get notDue => 'Not Due';

  @override
  String get paid => 'Paid';

  @override
  String get addIncome => 'Add Income';

  @override
  String get addAsset => 'Add Asset';

  @override
  String get exportCSV => 'Export CSV';

  @override
  String get incomeEntriesExported => 'Income entries exported successfully!';

  @override
  String get wealthAssetsExported => 'Wealth assets exported successfully!';

  @override
  String get noIncomeFound => 'No income entries found';

  @override
  String get noWealthFound => 'No wealth assets found';

  @override
  String noEntriesFilter(String status) {
    return 'No $status entries';
  }

  @override
  String noAssetsFilter(String status) {
    return 'No $status assets';
  }

  @override
  String get addFirstIncome => 'Add your first income to start tracking';

  @override
  String get addFirstAsset => 'Add your first wealth asset to start tracking';

  @override
  String get entryDetails => 'Entry Details';

  @override
  String get deleteEntry => 'Delete Entry';

  @override
  String get deleteEntryConfirm =>
      'Are you sure you want to delete this entry?';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get entryDeleted => 'Entry deleted';

  @override
  String get updateBalance => 'Update Balance';

  @override
  String get newBalance => 'New Balance';

  @override
  String get notesOptional => 'Notes (optional)';

  @override
  String get update => 'Update';

  @override
  String get balanceUpdated => 'Balance updated';

  @override
  String get balanceHistory => 'Balance History';

  @override
  String get noBalanceChanges => 'No balance changes recorded';

  @override
  String get previous => 'Previous';

  @override
  String get newLabel => 'New';

  @override
  String get deleteAsset => 'Delete Asset';

  @override
  String get deleteAssetConfirm =>
      'Are you sure you want to delete this asset? This will also delete all balance history.';

  @override
  String get assetDeleted => 'Asset deleted';

  @override
  String get transferIncomeToBank => 'Transfer Income to Bank?';

  @override
  String get addIncomeToBank => 'Add income to your bank account';

  @override
  String get incomeAmount => 'Income Amount';

  @override
  String get selectBankAccount => 'Select Bank Account';

  @override
  String get noBankAccounts =>
      'No bank accounts found. Create a bank account in the Wealth tab first.';

  @override
  String get differentCurrency => 'Different currency';

  @override
  String get balance => 'Balance';

  @override
  String get skipTransfer => 'Skip Transfer';

  @override
  String get transferAndMarkPaid => 'Transfer & Mark Paid';

  @override
  String get incomeTransferred =>
      'Income transferred to bank and marked as paid';

  @override
  String get zakatMarkedPaid => 'Zakat marked as paid';

  @override
  String get zakatCalculation => 'Zakat Calculation';

  @override
  String get hawlPeriodDays => 'Hawl Period (Days)';

  @override
  String get defaultCurrency => 'Default Currency';

  @override
  String get reminders => 'Reminders';

  @override
  String get reminderDaysBefore => 'Reminder Days Before';

  @override
  String get calendar => 'Calendar';

  @override
  String get useHijriCalendar => 'Use Hijri Calendar';

  @override
  String get displayDatesIslamic => 'Display dates in Islamic calendar';

  @override
  String get incomeManagement => 'Income Management';

  @override
  String get autoTransferToBank => 'Auto-transfer to Bank';

  @override
  String get promptTransferIncome =>
      'Prompt to add income to bank account when marking zakat as paid';

  @override
  String get about => 'About';

  @override
  String get appVersion => 'App Version';

  @override
  String get aboutZakat => 'About Zakat';

  @override
  String get learnAboutZakat => 'Learn about zakat calculation';

  @override
  String get hawlPeriod => 'Hawl Period';

  @override
  String get enterHawlDays =>
      'Enter the number of days in a hawl period (lunar year is 354 days):';

  @override
  String get days => 'Days';

  @override
  String get save => 'Save';

  @override
  String get enterReminderDays =>
      'Show \"Due Soon\" status this many days before hawl date:';

  @override
  String get close => 'Close';

  @override
  String get whatIsZakat => 'What is Zakat?';

  @override
  String get zakatDescription =>
      'Zakat is one of the Five Pillars of Islam. It is a mandatory charitable contribution, calculated as 2.5% of a Muslim\'s total savings and wealth above a minimum amount known as nisab.';

  @override
  String get hawlPeriodTitle => 'Hawl Period';

  @override
  String get hawlPeriodDescription =>
      'Zakat becomes obligatory after wealth has been in one\'s possession for a lunar year (hawl), which is 354 days.';

  @override
  String get calculationTitle => 'Calculation';

  @override
  String get calculationDescription =>
      'Zakat = 2.5% × (Total Wealth Above Nisab)\n\nThis app helps you track both income and wealth assets, calculating zakat for each item individually based on its own hawl cycle.';

  @override
  String get nisabThreshold => 'Nisab Threshold';

  @override
  String get nisabValues => '• Gold: 85 grams\n• Silver: 595 grams';

  @override
  String get overview => 'Overview';

  @override
  String get totalZakatDue => 'Total Zakat Due';

  @override
  String get totalZakatPaid => 'Total Zakat Paid';

  @override
  String get totalEntries => 'Total Entries';

  @override
  String get statusBreakdown => 'Status Breakdown';

  @override
  String get incomeVsWealth => 'Income vs Wealth';

  @override
  String get income => 'Income';

  @override
  String get wealth => 'Wealth';

  @override
  String get entries => 'entries';

  @override
  String get assets => 'assets';

  @override
  String get zakatable => 'Zakatable';

  @override
  String get salary => 'Salary';

  @override
  String get gift => 'Gift';

  @override
  String get profit => 'Profit';

  @override
  String get rent => 'Rent';

  @override
  String get investment => 'Investment';

  @override
  String get other => 'Other';

  @override
  String get bankAccount => 'Bank Account';

  @override
  String get cash => 'Cash';

  @override
  String get gold => 'Gold';

  @override
  String get silver => 'Silver';

  @override
  String get stocks => 'Stocks & Investments';

  @override
  String get realEstate => 'Real Estate';

  @override
  String get crypto => 'Cryptocurrency';

  @override
  String get eur => 'EUR';

  @override
  String get usd => 'USD';

  @override
  String get sar => 'SAR';

  @override
  String get gbp => 'GBP';

  @override
  String get language => 'Language';

  @override
  String get selectLanguage => 'Select Language';

  @override
  String get english => 'English';

  @override
  String get arabic => 'Arabic';

  @override
  String get january => 'January';

  @override
  String get february => 'February';

  @override
  String get march => 'March';

  @override
  String get april => 'April';

  @override
  String get may => 'May';

  @override
  String get june => 'June';

  @override
  String get july => 'July';

  @override
  String get august => 'August';

  @override
  String get september => 'September';

  @override
  String get october => 'October';

  @override
  String get november => 'November';

  @override
  String get december => 'December';

  @override
  String get addMonthlyIncome => 'Add Monthly Income';

  @override
  String get selectMonth => 'Select Month';

  @override
  String get incomeHistory => 'Income History';

  @override
  String get totalBalance => 'Total Balance';

  @override
  String get monthlyIncomeExplainer =>
      'Track savings from your monthly income. Each month accumulates over years.';

  @override
  String get deposit => 'Deposit';

  @override
  String get netWorthTimeline => 'Net Worth Timeline';

  @override
  String get totalMoneyDevelopment => 'Total Money Development';

  @override
  String get last3Months => 'Last 3 Months';

  @override
  String get last6Months => 'Last 6 Months';

  @override
  String get lastYear => 'Last Year';

  @override
  String get allTime => 'All Time';

  @override
  String get noDataAvailable => 'No data available';

  @override
  String get hawl => 'Hawl';

  @override
  String get zakat => 'Zakat';

  @override
  String get markPaid => 'Mark Paid';

  @override
  String paidOn(String date) {
    return 'Paid on $date';
  }

  @override
  String get lastUpdated => 'Updated';

  @override
  String get transferredToBank => 'Transferred to bank';

  @override
  String get depositAdded => 'Deposit added';

  @override
  String get partiallyPaid => 'Partially Paid';

  @override
  String get payZakat => 'Pay Zakat';

  @override
  String get payMore => 'Pay More';

  @override
  String get zakatDue => 'Zakat due';

  @override
  String get zakatEstimate => 'Zakat (estimate)';

  @override
  String paidOfTotal(String paid, String total) {
    return '$paid of $total paid';
  }

  @override
  String hawlsOutstanding(String count) {
    return '$count hawls outstanding';
  }

  @override
  String get totalZakat => 'Total Zakat';

  @override
  String get alreadyPaid => 'Already Paid';

  @override
  String get remaining => 'Remaining';

  @override
  String get quickSelect => 'Quick Select';

  @override
  String get fullAmount => 'Full';

  @override
  String get paymentAmount => 'Payment Amount';

  @override
  String get recordPayment => 'Record Payment';

  @override
  String get enterAmount => 'Please enter an amount';

  @override
  String get amountMustBePositive => 'The amount must be more than zero';

  @override
  String get amountExceedsRemaining =>
      'The amount is more than the remaining zakat';

  @override
  String get paymentRecorded => 'Payment recorded';

  @override
  String get paymentHistory => 'Payment History';

  @override
  String get noPayments => 'No payments recorded yet';

  @override
  String get totalPaid => 'Total Paid';

  @override
  String get deletePayment => 'Delete Payment';

  @override
  String get deletePaymentConfirm =>
      'Delete this payment? The amount becomes owed again.';

  @override
  String get paymentDeleted => 'Payment deleted';

  @override
  String payingEarly(String date) {
    return 'Paying early for the hawl on $date. The amount is based on today\'s balance.';
  }

  @override
  String get transferToBankAction => 'Transfer to Bank';

  @override
  String get incomeTransferredToBank => 'Income transferred to bank';
}

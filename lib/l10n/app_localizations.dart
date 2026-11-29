import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// The name of the application
  ///
  /// In en, this message translates to:
  /// **'easyZakat'**
  String get appName;

  /// No description provided for @incomeEntries.
  ///
  /// In en, this message translates to:
  /// **'Income Entries'**
  String get incomeEntries;

  /// No description provided for @wealthAssets.
  ///
  /// In en, this message translates to:
  /// **'Wealth Assets'**
  String get wealthAssets;

  /// No description provided for @statistics.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get statistics;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @trackIncomeHawl.
  ///
  /// In en, this message translates to:
  /// **'Track each income\'s hawl cycle'**
  String get trackIncomeHawl;

  /// No description provided for @trackWealthAssets.
  ///
  /// In en, this message translates to:
  /// **'Track your wealth and assets'**
  String get trackWealthAssets;

  /// No description provided for @combinedOverview.
  ///
  /// In en, this message translates to:
  /// **'Combined overview of all zakat'**
  String get combinedOverview;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @dueNow.
  ///
  /// In en, this message translates to:
  /// **'Due Now'**
  String get dueNow;

  /// No description provided for @dueSoon.
  ///
  /// In en, this message translates to:
  /// **'Due Soon'**
  String get dueSoon;

  /// No description provided for @notDue.
  ///
  /// In en, this message translates to:
  /// **'Not Due'**
  String get notDue;

  /// No description provided for @paid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paid;

  /// No description provided for @addIncome.
  ///
  /// In en, this message translates to:
  /// **'Add Income'**
  String get addIncome;

  /// No description provided for @addAsset.
  ///
  /// In en, this message translates to:
  /// **'Add Asset'**
  String get addAsset;

  /// No description provided for @exportCSV.
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get exportCSV;

  /// No description provided for @incomeEntriesExported.
  ///
  /// In en, this message translates to:
  /// **'Income entries exported successfully!'**
  String get incomeEntriesExported;

  /// No description provided for @wealthAssetsExported.
  ///
  /// In en, this message translates to:
  /// **'Wealth assets exported successfully!'**
  String get wealthAssetsExported;

  /// No description provided for @noIncomeFound.
  ///
  /// In en, this message translates to:
  /// **'No income entries found'**
  String get noIncomeFound;

  /// No description provided for @noWealthFound.
  ///
  /// In en, this message translates to:
  /// **'No wealth assets found'**
  String get noWealthFound;

  /// No description provided for @noEntriesFilter.
  ///
  /// In en, this message translates to:
  /// **'No {status} entries'**
  String noEntriesFilter(String status);

  /// No description provided for @noAssetsFilter.
  ///
  /// In en, this message translates to:
  /// **'No {status} assets'**
  String noAssetsFilter(String status);

  /// No description provided for @addFirstIncome.
  ///
  /// In en, this message translates to:
  /// **'Add your first income to start tracking'**
  String get addFirstIncome;

  /// No description provided for @addFirstAsset.
  ///
  /// In en, this message translates to:
  /// **'Add your first wealth asset to start tracking'**
  String get addFirstAsset;

  /// No description provided for @entryDetails.
  ///
  /// In en, this message translates to:
  /// **'Entry Details'**
  String get entryDetails;

  /// No description provided for @deleteEntry.
  ///
  /// In en, this message translates to:
  /// **'Delete Entry'**
  String get deleteEntry;

  /// No description provided for @deleteEntryConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this entry?'**
  String get deleteEntryConfirm;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @entryDeleted.
  ///
  /// In en, this message translates to:
  /// **'Entry deleted'**
  String get entryDeleted;

  /// No description provided for @updateBalance.
  ///
  /// In en, this message translates to:
  /// **'Update Balance'**
  String get updateBalance;

  /// No description provided for @newBalance.
  ///
  /// In en, this message translates to:
  /// **'New Balance'**
  String get newBalance;

  /// No description provided for @notesOptional.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get notesOptional;

  /// No description provided for @update.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get update;

  /// No description provided for @balanceUpdated.
  ///
  /// In en, this message translates to:
  /// **'Balance updated'**
  String get balanceUpdated;

  /// No description provided for @balanceHistory.
  ///
  /// In en, this message translates to:
  /// **'Balance History'**
  String get balanceHistory;

  /// No description provided for @noBalanceChanges.
  ///
  /// In en, this message translates to:
  /// **'No balance changes recorded'**
  String get noBalanceChanges;

  /// No description provided for @previous.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previous;

  /// No description provided for @newLabel.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get newLabel;

  /// No description provided for @deleteAsset.
  ///
  /// In en, this message translates to:
  /// **'Delete Asset'**
  String get deleteAsset;

  /// No description provided for @deleteAssetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this asset? This will also delete all balance history.'**
  String get deleteAssetConfirm;

  /// No description provided for @assetDeleted.
  ///
  /// In en, this message translates to:
  /// **'Asset deleted'**
  String get assetDeleted;

  /// No description provided for @transferIncomeToBank.
  ///
  /// In en, this message translates to:
  /// **'Transfer Income to Bank?'**
  String get transferIncomeToBank;

  /// No description provided for @addIncomeToBank.
  ///
  /// In en, this message translates to:
  /// **'Add income to your bank account'**
  String get addIncomeToBank;

  /// No description provided for @incomeAmount.
  ///
  /// In en, this message translates to:
  /// **'Income Amount'**
  String get incomeAmount;

  /// No description provided for @selectBankAccount.
  ///
  /// In en, this message translates to:
  /// **'Select Bank Account'**
  String get selectBankAccount;

  /// No description provided for @noBankAccounts.
  ///
  /// In en, this message translates to:
  /// **'No bank accounts found. Create a bank account in the Wealth tab first.'**
  String get noBankAccounts;

  /// No description provided for @differentCurrency.
  ///
  /// In en, this message translates to:
  /// **'Different currency'**
  String get differentCurrency;

  /// No description provided for @balance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get balance;

  /// No description provided for @skipTransfer.
  ///
  /// In en, this message translates to:
  /// **'Skip Transfer'**
  String get skipTransfer;

  /// No description provided for @transferAndMarkPaid.
  ///
  /// In en, this message translates to:
  /// **'Transfer & Mark Paid'**
  String get transferAndMarkPaid;

  /// No description provided for @incomeTransferred.
  ///
  /// In en, this message translates to:
  /// **'Income transferred to bank and marked as paid'**
  String get incomeTransferred;

  /// No description provided for @zakatMarkedPaid.
  ///
  /// In en, this message translates to:
  /// **'Zakat marked as paid'**
  String get zakatMarkedPaid;

  /// No description provided for @zakatCalculation.
  ///
  /// In en, this message translates to:
  /// **'Zakat Calculation'**
  String get zakatCalculation;

  /// No description provided for @hawlPeriodDays.
  ///
  /// In en, this message translates to:
  /// **'Hawl Period (Days)'**
  String get hawlPeriodDays;

  /// No description provided for @defaultCurrency.
  ///
  /// In en, this message translates to:
  /// **'Default Currency'**
  String get defaultCurrency;

  /// No description provided for @reminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get reminders;

  /// No description provided for @reminderDaysBefore.
  ///
  /// In en, this message translates to:
  /// **'Reminder Days Before'**
  String get reminderDaysBefore;

  /// No description provided for @calendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get calendar;

  /// No description provided for @useHijriCalendar.
  ///
  /// In en, this message translates to:
  /// **'Use Hijri Calendar'**
  String get useHijriCalendar;

  /// No description provided for @displayDatesIslamic.
  ///
  /// In en, this message translates to:
  /// **'Display dates in Islamic calendar'**
  String get displayDatesIslamic;

  /// No description provided for @incomeManagement.
  ///
  /// In en, this message translates to:
  /// **'Income Management'**
  String get incomeManagement;

  /// No description provided for @autoTransferToBank.
  ///
  /// In en, this message translates to:
  /// **'Auto-transfer to Bank'**
  String get autoTransferToBank;

  /// No description provided for @promptTransferIncome.
  ///
  /// In en, this message translates to:
  /// **'Prompt to add income to bank account when marking zakat as paid'**
  String get promptTransferIncome;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'App Version'**
  String get appVersion;

  /// No description provided for @aboutZakat.
  ///
  /// In en, this message translates to:
  /// **'About Zakat'**
  String get aboutZakat;

  /// No description provided for @learnAboutZakat.
  ///
  /// In en, this message translates to:
  /// **'Learn about zakat calculation'**
  String get learnAboutZakat;

  /// No description provided for @hawlPeriod.
  ///
  /// In en, this message translates to:
  /// **'Hawl Period'**
  String get hawlPeriod;

  /// No description provided for @enterHawlDays.
  ///
  /// In en, this message translates to:
  /// **'Enter the number of days in a hawl period (lunar year is 354 days):'**
  String get enterHawlDays;

  /// No description provided for @days.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get days;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @enterReminderDays.
  ///
  /// In en, this message translates to:
  /// **'Show \"Due Soon\" status this many days before hawl date:'**
  String get enterReminderDays;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @whatIsZakat.
  ///
  /// In en, this message translates to:
  /// **'What is Zakat?'**
  String get whatIsZakat;

  /// No description provided for @zakatDescription.
  ///
  /// In en, this message translates to:
  /// **'Zakat is one of the Five Pillars of Islam. It is a mandatory charitable contribution, calculated as 2.5% of a Muslim\'s total savings and wealth above a minimum amount known as nisab.'**
  String get zakatDescription;

  /// No description provided for @hawlPeriodTitle.
  ///
  /// In en, this message translates to:
  /// **'Hawl Period'**
  String get hawlPeriodTitle;

  /// No description provided for @hawlPeriodDescription.
  ///
  /// In en, this message translates to:
  /// **'Zakat becomes obligatory after wealth has been in one\'s possession for a lunar year (hawl), which is 354 days.'**
  String get hawlPeriodDescription;

  /// No description provided for @calculationTitle.
  ///
  /// In en, this message translates to:
  /// **'Calculation'**
  String get calculationTitle;

  /// No description provided for @calculationDescription.
  ///
  /// In en, this message translates to:
  /// **'Zakat = 2.5% × (Total Wealth Above Nisab)\n\nThis app helps you track both income and wealth assets, calculating zakat for each item individually based on its own hawl cycle.'**
  String get calculationDescription;

  /// No description provided for @nisabThreshold.
  ///
  /// In en, this message translates to:
  /// **'Nisab Threshold'**
  String get nisabThreshold;

  /// No description provided for @nisabValues.
  ///
  /// In en, this message translates to:
  /// **'• Gold: 85 grams\n• Silver: 595 grams'**
  String get nisabValues;

  /// No description provided for @overview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get overview;

  /// No description provided for @totalZakatDue.
  ///
  /// In en, this message translates to:
  /// **'Total Zakat Due'**
  String get totalZakatDue;

  /// No description provided for @totalZakatPaid.
  ///
  /// In en, this message translates to:
  /// **'Total Zakat Paid'**
  String get totalZakatPaid;

  /// No description provided for @totalEntries.
  ///
  /// In en, this message translates to:
  /// **'Total Entries'**
  String get totalEntries;

  /// No description provided for @statusBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Status Breakdown'**
  String get statusBreakdown;

  /// No description provided for @incomeVsWealth.
  ///
  /// In en, this message translates to:
  /// **'Income vs Wealth'**
  String get incomeVsWealth;

  /// No description provided for @income.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get income;

  /// No description provided for @wealth.
  ///
  /// In en, this message translates to:
  /// **'Wealth'**
  String get wealth;

  /// No description provided for @entries.
  ///
  /// In en, this message translates to:
  /// **'entries'**
  String get entries;

  /// No description provided for @assets.
  ///
  /// In en, this message translates to:
  /// **'assets'**
  String get assets;

  /// No description provided for @zakatable.
  ///
  /// In en, this message translates to:
  /// **'Zakatable'**
  String get zakatable;

  /// No description provided for @salary.
  ///
  /// In en, this message translates to:
  /// **'Salary'**
  String get salary;

  /// No description provided for @gift.
  ///
  /// In en, this message translates to:
  /// **'Gift'**
  String get gift;

  /// No description provided for @profit.
  ///
  /// In en, this message translates to:
  /// **'Profit'**
  String get profit;

  /// No description provided for @rent.
  ///
  /// In en, this message translates to:
  /// **'Rent'**
  String get rent;

  /// No description provided for @investment.
  ///
  /// In en, this message translates to:
  /// **'Investment'**
  String get investment;

  /// No description provided for @other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get other;

  /// No description provided for @bankAccount.
  ///
  /// In en, this message translates to:
  /// **'Bank Account'**
  String get bankAccount;

  /// No description provided for @cash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get cash;

  /// No description provided for @gold.
  ///
  /// In en, this message translates to:
  /// **'Gold'**
  String get gold;

  /// No description provided for @silver.
  ///
  /// In en, this message translates to:
  /// **'Silver'**
  String get silver;

  /// No description provided for @stocks.
  ///
  /// In en, this message translates to:
  /// **'Stocks & Investments'**
  String get stocks;

  /// No description provided for @realEstate.
  ///
  /// In en, this message translates to:
  /// **'Real Estate'**
  String get realEstate;

  /// No description provided for @crypto.
  ///
  /// In en, this message translates to:
  /// **'Cryptocurrency'**
  String get crypto;

  /// No description provided for @eur.
  ///
  /// In en, this message translates to:
  /// **'EUR'**
  String get eur;

  /// No description provided for @usd.
  ///
  /// In en, this message translates to:
  /// **'USD'**
  String get usd;

  /// No description provided for @sar.
  ///
  /// In en, this message translates to:
  /// **'SAR'**
  String get sar;

  /// No description provided for @gbp.
  ///
  /// In en, this message translates to:
  /// **'GBP'**
  String get gbp;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @selectLanguage.
  ///
  /// In en, this message translates to:
  /// **'Select Language'**
  String get selectLanguage;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @arabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get arabic;

  /// No description provided for @january.
  ///
  /// In en, this message translates to:
  /// **'January'**
  String get january;

  /// No description provided for @february.
  ///
  /// In en, this message translates to:
  /// **'February'**
  String get february;

  /// No description provided for @march.
  ///
  /// In en, this message translates to:
  /// **'March'**
  String get march;

  /// No description provided for @april.
  ///
  /// In en, this message translates to:
  /// **'April'**
  String get april;

  /// No description provided for @may.
  ///
  /// In en, this message translates to:
  /// **'May'**
  String get may;

  /// No description provided for @june.
  ///
  /// In en, this message translates to:
  /// **'June'**
  String get june;

  /// No description provided for @july.
  ///
  /// In en, this message translates to:
  /// **'July'**
  String get july;

  /// No description provided for @august.
  ///
  /// In en, this message translates to:
  /// **'August'**
  String get august;

  /// No description provided for @september.
  ///
  /// In en, this message translates to:
  /// **'September'**
  String get september;

  /// No description provided for @october.
  ///
  /// In en, this message translates to:
  /// **'October'**
  String get october;

  /// No description provided for @november.
  ///
  /// In en, this message translates to:
  /// **'November'**
  String get november;

  /// No description provided for @december.
  ///
  /// In en, this message translates to:
  /// **'December'**
  String get december;

  /// No description provided for @addMonthlyIncome.
  ///
  /// In en, this message translates to:
  /// **'Add Monthly Income'**
  String get addMonthlyIncome;

  /// No description provided for @selectMonth.
  ///
  /// In en, this message translates to:
  /// **'Select Month'**
  String get selectMonth;

  /// No description provided for @incomeHistory.
  ///
  /// In en, this message translates to:
  /// **'Income History'**
  String get incomeHistory;

  /// No description provided for @totalBalance.
  ///
  /// In en, this message translates to:
  /// **'Total Balance'**
  String get totalBalance;

  /// No description provided for @monthlyIncomeExplainer.
  ///
  /// In en, this message translates to:
  /// **'Track savings from your monthly income. Each month accumulates over years.'**
  String get monthlyIncomeExplainer;

  /// No description provided for @deposit.
  ///
  /// In en, this message translates to:
  /// **'Deposit'**
  String get deposit;

  /// No description provided for @netWorthTimeline.
  ///
  /// In en, this message translates to:
  /// **'Net Worth Timeline'**
  String get netWorthTimeline;

  /// No description provided for @totalMoneyDevelopment.
  ///
  /// In en, this message translates to:
  /// **'Total Money Development'**
  String get totalMoneyDevelopment;

  /// No description provided for @last3Months.
  ///
  /// In en, this message translates to:
  /// **'Last 3 Months'**
  String get last3Months;

  /// No description provided for @last6Months.
  ///
  /// In en, this message translates to:
  /// **'Last 6 Months'**
  String get last6Months;

  /// No description provided for @lastYear.
  ///
  /// In en, this message translates to:
  /// **'Last Year'**
  String get lastYear;

  /// No description provided for @allTime.
  ///
  /// In en, this message translates to:
  /// **'All Time'**
  String get allTime;

  /// No description provided for @noDataAvailable.
  ///
  /// In en, this message translates to:
  /// **'No data available'**
  String get noDataAvailable;

  /// No description provided for @hawl.
  ///
  /// In en, this message translates to:
  /// **'Hawl'**
  String get hawl;

  /// No description provided for @zakat.
  ///
  /// In en, this message translates to:
  /// **'Zakat'**
  String get zakat;

  /// No description provided for @markPaid.
  ///
  /// In en, this message translates to:
  /// **'Mark Paid'**
  String get markPaid;

  /// No description provided for @paidOn.
  ///
  /// In en, this message translates to:
  /// **'Paid on {date}'**
  String paidOn(String date);

  /// No description provided for @lastUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated'**
  String get lastUpdated;

  /// No description provided for @transferredToBank.
  ///
  /// In en, this message translates to:
  /// **'Transferred to bank'**
  String get transferredToBank;

  /// No description provided for @depositAdded.
  ///
  /// In en, this message translates to:
  /// **'Deposit added'**
  String get depositAdded;

  /// No description provided for @partiallyPaid.
  ///
  /// In en, this message translates to:
  /// **'Partially Paid'**
  String get partiallyPaid;

  /// No description provided for @payZakat.
  ///
  /// In en, this message translates to:
  /// **'Pay Zakat'**
  String get payZakat;

  /// No description provided for @payMore.
  ///
  /// In en, this message translates to:
  /// **'Pay More'**
  String get payMore;

  /// No description provided for @zakatDue.
  ///
  /// In en, this message translates to:
  /// **'Zakat due'**
  String get zakatDue;

  /// No description provided for @zakatEstimate.
  ///
  /// In en, this message translates to:
  /// **'Zakat (estimate)'**
  String get zakatEstimate;

  /// No description provided for @paidOfTotal.
  ///
  /// In en, this message translates to:
  /// **'{paid} of {total} paid'**
  String paidOfTotal(String paid, String total);

  /// No description provided for @hawlsOutstanding.
  ///
  /// In en, this message translates to:
  /// **'{count} hawls outstanding'**
  String hawlsOutstanding(String count);

  /// No description provided for @totalZakat.
  ///
  /// In en, this message translates to:
  /// **'Total Zakat'**
  String get totalZakat;

  /// No description provided for @alreadyPaid.
  ///
  /// In en, this message translates to:
  /// **'Already Paid'**
  String get alreadyPaid;

  /// No description provided for @remaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get remaining;

  /// No description provided for @quickSelect.
  ///
  /// In en, this message translates to:
  /// **'Quick Select'**
  String get quickSelect;

  /// No description provided for @fullAmount.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get fullAmount;

  /// No description provided for @paymentAmount.
  ///
  /// In en, this message translates to:
  /// **'Payment Amount'**
  String get paymentAmount;

  /// No description provided for @recordPayment.
  ///
  /// In en, this message translates to:
  /// **'Record Payment'**
  String get recordPayment;

  /// No description provided for @enterAmount.
  ///
  /// In en, this message translates to:
  /// **'Please enter an amount'**
  String get enterAmount;

  /// No description provided for @amountMustBePositive.
  ///
  /// In en, this message translates to:
  /// **'The amount must be more than zero'**
  String get amountMustBePositive;

  /// No description provided for @amountExceedsRemaining.
  ///
  /// In en, this message translates to:
  /// **'The amount is more than the remaining zakat'**
  String get amountExceedsRemaining;

  /// No description provided for @paymentRecorded.
  ///
  /// In en, this message translates to:
  /// **'Payment recorded'**
  String get paymentRecorded;

  /// No description provided for @paymentHistory.
  ///
  /// In en, this message translates to:
  /// **'Payment History'**
  String get paymentHistory;

  /// No description provided for @noPayments.
  ///
  /// In en, this message translates to:
  /// **'No payments recorded yet'**
  String get noPayments;

  /// No description provided for @totalPaid.
  ///
  /// In en, this message translates to:
  /// **'Total Paid'**
  String get totalPaid;

  /// No description provided for @deletePayment.
  ///
  /// In en, this message translates to:
  /// **'Delete Payment'**
  String get deletePayment;

  /// No description provided for @deletePaymentConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this payment? The amount becomes owed again.'**
  String get deletePaymentConfirm;

  /// No description provided for @paymentDeleted.
  ///
  /// In en, this message translates to:
  /// **'Payment deleted'**
  String get paymentDeleted;

  /// No description provided for @payingEarly.
  ///
  /// In en, this message translates to:
  /// **'Paying early for the hawl on {date}. The amount is based on today\'s balance.'**
  String payingEarly(String date);

  /// No description provided for @transferToBankAction.
  ///
  /// In en, this message translates to:
  /// **'Transfer to Bank'**
  String get transferToBankAction;

  /// No description provided for @incomeTransferredToBank.
  ///
  /// In en, this message translates to:
  /// **'Income transferred to bank'**
  String get incomeTransferredToBank;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

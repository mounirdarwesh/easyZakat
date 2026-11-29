// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'زكاتي السهلة';

  @override
  String get incomeEntries => 'إدخالات الدخل';

  @override
  String get wealthAssets => 'أصول الثروة';

  @override
  String get statistics => 'الإحصائيات';

  @override
  String get settings => 'الإعدادات';

  @override
  String get trackIncomeHawl => 'تتبع دورة الحول لكل دخل';

  @override
  String get trackWealthAssets => 'تتبع ثروتك وأصولك';

  @override
  String get combinedOverview => 'نظرة شاملة على جميع الزكاة';

  @override
  String get all => 'الكل';

  @override
  String get dueNow => 'مستحقة الآن';

  @override
  String get dueSoon => 'مستحقة قريباً';

  @override
  String get notDue => 'غير مستحقة';

  @override
  String get paid => 'مدفوعة';

  @override
  String get addIncome => 'إضافة دخل';

  @override
  String get addAsset => 'إضافة أصل';

  @override
  String get exportCSV => 'تصدير CSV';

  @override
  String get incomeEntriesExported => 'تم تصدير إدخالات الدخل بنجاح!';

  @override
  String get wealthAssetsExported => 'تم تصدير أصول الثروة بنجاح!';

  @override
  String get noIncomeFound => 'لم يتم العثور على إدخالات دخل';

  @override
  String get noWealthFound => 'لم يتم العثور على أصول ثروة';

  @override
  String noEntriesFilter(String status) {
    return 'لا توجد إدخالات $status';
  }

  @override
  String noAssetsFilter(String status) {
    return 'لا توجد أصول $status';
  }

  @override
  String get addFirstIncome => 'أضف أول دخل لك لبدء التتبع';

  @override
  String get addFirstAsset => 'أضف أول أصل ثروة لك لبدء التتبع';

  @override
  String get entryDetails => 'تفاصيل الإدخال';

  @override
  String get deleteEntry => 'حذف الإدخال';

  @override
  String get deleteEntryConfirm => 'هل أنت متأكد من رغبتك في حذف هذا الإدخال؟';

  @override
  String get cancel => 'إلغاء';

  @override
  String get delete => 'حذف';

  @override
  String get entryDeleted => 'تم حذف الإدخال';

  @override
  String get updateBalance => 'تحديث الرصيد';

  @override
  String get newBalance => 'الرصيد الجديد';

  @override
  String get notesOptional => 'ملاحظات (اختياري)';

  @override
  String get update => 'تحديث';

  @override
  String get balanceUpdated => 'تم تحديث الرصيد';

  @override
  String get balanceHistory => 'سجل الرصيد';

  @override
  String get noBalanceChanges => 'لم يتم تسجيل أي تغييرات في الرصيد';

  @override
  String get previous => 'السابق';

  @override
  String get newLabel => 'الجديد';

  @override
  String get deleteAsset => 'حذف الأصل';

  @override
  String get deleteAssetConfirm =>
      'هل أنت متأكد من رغبتك في حذف هذا الأصل؟ سيؤدي هذا أيضاً إلى حذف جميع سجلات الرصيد.';

  @override
  String get assetDeleted => 'تم حذف الأصل';

  @override
  String get transferIncomeToBank => 'تحويل الدخل إلى البنك؟';

  @override
  String get addIncomeToBank => 'إضافة الدخل إلى حسابك البنكي';

  @override
  String get incomeAmount => 'مبلغ الدخل';

  @override
  String get selectBankAccount => 'اختر الحساب البنكي';

  @override
  String get noBankAccounts =>
      'لم يتم العثور على حسابات بنكية. قم بإنشاء حساب بنكي في تبويب الثروة أولاً.';

  @override
  String get differentCurrency => 'عملة مختلفة';

  @override
  String get balance => 'الرصيد';

  @override
  String get skipTransfer => 'تخطي التحويل';

  @override
  String get transferAndMarkPaid => 'تحويل وتعليم كمدفوعة';

  @override
  String get incomeTransferred => 'تم تحويل الدخل إلى البنك وتعليمه كمدفوع';

  @override
  String get zakatMarkedPaid => 'تم تعليم الزكاة كمدفوعة';

  @override
  String get zakatCalculation => 'حساب الزكاة';

  @override
  String get hawlPeriodDays => 'فترة الحول (أيام)';

  @override
  String get defaultCurrency => 'العملة الافتراضية';

  @override
  String get reminders => 'التذكيرات';

  @override
  String get reminderDaysBefore => 'أيام التذكير قبل';

  @override
  String get calendar => 'التقويم';

  @override
  String get useHijriCalendar => 'استخدام التقويم الهجري';

  @override
  String get displayDatesIslamic => 'عرض التواريخ بالتقويم الإسلامي';

  @override
  String get incomeManagement => 'إدارة الدخل';

  @override
  String get autoTransferToBank => 'التحويل التلقائي إلى البنك';

  @override
  String get promptTransferIncome =>
      'المطالبة بإضافة الدخل إلى الحساب البنكي عند تعليم الزكاة كمدفوعة';

  @override
  String get about => 'حول';

  @override
  String get appVersion => 'إصدار التطبيق';

  @override
  String get aboutZakat => 'حول الزكاة';

  @override
  String get learnAboutZakat => 'تعلم عن حساب الزكاة';

  @override
  String get hawlPeriod => 'فترة الحول';

  @override
  String get enterHawlDays =>
      'أدخل عدد الأيام في فترة الحول (السنة القمرية 354 يوماً):';

  @override
  String get days => 'أيام';

  @override
  String get save => 'حفظ';

  @override
  String get enterReminderDays =>
      'إظهار حالة \"مستحقة قريباً\" قبل هذا العدد من الأيام من تاريخ الحول:';

  @override
  String get close => 'إغلاق';

  @override
  String get whatIsZakat => 'ما هي الزكاة؟';

  @override
  String get zakatDescription =>
      'الزكاة أحد أركان الإسلام الخمسة. وهي مساهمة خيرية إلزامية، تُحسب بنسبة 2.5٪ من إجمالي مدخرات المسلم وثروته فوق الحد الأدنى المعروف بالنصاب.';

  @override
  String get hawlPeriodTitle => 'فترة الحول';

  @override
  String get hawlPeriodDescription =>
      'تصبح الزكاة واجبة بعد أن تكون الثروة في حوزة الشخص لمدة سنة قمرية (حول)، وهي 354 يوماً.';

  @override
  String get calculationTitle => 'الحساب';

  @override
  String get calculationDescription =>
      'الزكاة = 2.5٪ × (إجمالي الثروة فوق النصاب)\n\nيساعدك هذا التطبيق على تتبع كل من الدخل وأصول الثروة، وحساب الزكاة لكل عنصر بشكل فردي بناءً على دورة الحول الخاصة به.';

  @override
  String get nisabThreshold => 'نصاب الزكاة';

  @override
  String get nisabValues => '• الذهب: 85 جراماً\n• الفضة: 595 جراماً';

  @override
  String get overview => 'نظرة عامة';

  @override
  String get totalZakatDue => 'إجمالي الزكاة المستحقة';

  @override
  String get totalZakatPaid => 'إجمالي الزكاة المدفوعة';

  @override
  String get totalEntries => 'إجمالي الإدخالات';

  @override
  String get statusBreakdown => 'تفصيل الحالة';

  @override
  String get incomeVsWealth => 'الدخل مقابل الثروة';

  @override
  String get income => 'الدخل';

  @override
  String get wealth => 'الثروة';

  @override
  String get entries => 'إدخالات';

  @override
  String get assets => 'أصول';

  @override
  String get zakatable => 'خاضع للزكاة';

  @override
  String get salary => 'راتب';

  @override
  String get gift => 'هدية';

  @override
  String get profit => 'ربح';

  @override
  String get rent => 'إيجار';

  @override
  String get investment => 'استثمار';

  @override
  String get other => 'أخرى';

  @override
  String get bankAccount => 'حساب بنكي';

  @override
  String get cash => 'نقد';

  @override
  String get gold => 'ذهب';

  @override
  String get silver => 'فضة';

  @override
  String get stocks => 'أسهم واستثمارات';

  @override
  String get realEstate => 'عقارات';

  @override
  String get crypto => 'عملات رقمية';

  @override
  String get eur => 'يورو';

  @override
  String get usd => 'دولار أمريكي';

  @override
  String get sar => 'ريال سعودي';

  @override
  String get gbp => 'جنيه إسترليني';

  @override
  String get language => 'اللغة';

  @override
  String get selectLanguage => 'اختر اللغة';

  @override
  String get english => 'English';

  @override
  String get arabic => 'العربية';

  @override
  String get january => 'يناير';

  @override
  String get february => 'فبراير';

  @override
  String get march => 'مارس';

  @override
  String get april => 'أبريل';

  @override
  String get may => 'مايو';

  @override
  String get june => 'يونيو';

  @override
  String get july => 'يوليو';

  @override
  String get august => 'أغسطس';

  @override
  String get september => 'سبتمبر';

  @override
  String get october => 'أكتوبر';

  @override
  String get november => 'نوفمبر';

  @override
  String get december => 'ديسمبر';

  @override
  String get addMonthlyIncome => 'إضافة دخل شهري';

  @override
  String get selectMonth => 'اختر الشهر';

  @override
  String get incomeHistory => 'سجل الدخل';

  @override
  String get totalBalance => 'الرصيد الإجمالي';

  @override
  String get monthlyIncomeExplainer =>
      'تتبع المدخرات من دخلك الشهري. كل شهر يتراكم عبر السنوات.';

  @override
  String get deposit => 'إيداع';

  @override
  String get netWorthTimeline => 'الخط الزمني للثروة الصافية';

  @override
  String get totalMoneyDevelopment => 'تطور إجمالي المال';

  @override
  String get last3Months => 'آخر 3 أشهر';

  @override
  String get last6Months => 'آخر 6 أشهر';

  @override
  String get lastYear => 'السنة الماضية';

  @override
  String get allTime => 'كل الوقت';

  @override
  String get noDataAvailable => 'لا توجد بيانات متاحة';

  @override
  String get hawl => 'الحول';

  @override
  String get zakat => 'الزكاة';

  @override
  String get markPaid => 'تحديد كمدفوعة';

  @override
  String paidOn(String date) {
    return 'دُفعت في $date';
  }

  @override
  String get lastUpdated => 'آخر تحديث';

  @override
  String get transferredToBank => 'تم التحويل إلى البنك';

  @override
  String get depositAdded => 'تمت إضافة الإيداع';

  @override
  String get partiallyPaid => 'مدفوعة جزئياً';

  @override
  String get payZakat => 'دفع الزكاة';

  @override
  String get payMore => 'دفع المزيد';

  @override
  String get zakatDue => 'الزكاة المستحقة';

  @override
  String get zakatEstimate => 'الزكاة (تقديرية)';

  @override
  String paidOfTotal(String paid, String total) {
    return 'دُفع $paid من $total';
  }

  @override
  String hawlsOutstanding(String count) {
    return '$count أحوال مستحقة';
  }

  @override
  String get totalZakat => 'إجمالي الزكاة';

  @override
  String get alreadyPaid => 'المدفوع سابقاً';

  @override
  String get remaining => 'المتبقي';

  @override
  String get quickSelect => 'اختيار سريع';

  @override
  String get fullAmount => 'كامل';

  @override
  String get paymentAmount => 'مبلغ الدفعة';

  @override
  String get recordPayment => 'تسجيل الدفعة';

  @override
  String get enterAmount => 'الرجاء إدخال المبلغ';

  @override
  String get amountMustBePositive => 'يجب أن يكون المبلغ أكبر من صفر';

  @override
  String get amountExceedsRemaining => 'المبلغ أكبر من الزكاة المتبقية';

  @override
  String get paymentRecorded => 'تم تسجيل الدفعة';

  @override
  String get paymentHistory => 'سجل الدفعات';

  @override
  String get noPayments => 'لا توجد دفعات مسجلة';

  @override
  String get totalPaid => 'إجمالي المدفوع';

  @override
  String get deletePayment => 'حذف الدفعة';

  @override
  String get deletePaymentConfirm =>
      'هل تريد حذف هذه الدفعة؟ سيعود المبلغ مستحقاً.';

  @override
  String get paymentDeleted => 'تم حذف الدفعة';

  @override
  String payingEarly(String date) {
    return 'دفع مبكر للحول بتاريخ $date. المبلغ محسوب على رصيد اليوم.';
  }

  @override
  String get transferToBankAction => 'تحويل إلى البنك';

  @override
  String get incomeTransferredToBank => 'تم تحويل الدخل إلى البنك';
}

import '../data/models/enums.dart';

/// Service for zakat calculations
class ZakatCalculator {
  /// Standard zakat rate: 2.5%
  static const double zakatRate = 0.025;

  /// Default "due soon" window, used when settings are not available
  static const int defaultReminderDays = 30;

  /// Calculate zakat amount for a given principal.
  /// A zero or negative balance owes nothing.
  static double calculateZakat(double amount) {
    if (amount <= 0) return 0;
    return amount * zakatRate;
  }

  /// Hawl date for wealth first held on [startDate].
  ///
  /// Adds calendar days, so the time of day is kept across daylight saving
  /// changes (adding a Duration would shift it by an hour).
  static DateTime calculateHawlDate(DateTime startDate, int hawlDays) {
    return DateTime(
      startDate.year,
      startDate.month,
      startDate.day + hawlDays,
      startDate.hour,
      startDate.minute,
      startDate.second,
      startDate.millisecond,
      startDate.microsecond,
    );
  }

  /// The anniversary after [hawlDate].
  ///
  /// The hawl is fixed: the next one is counted from the previous hawl date,
  /// never from the day the zakat was paid, so paying late does not move it.
  static DateTime nextHawlDate(DateTime hawlDate, int hawlDays) {
    return calculateHawlDate(hawlDate, hawlDays);
  }

  /// Format currency amount with symbol
  static String formatAmount(double amount, String symbol) {
    return '$symbol${amount.toStringAsFixed(2)}';
  }

  /// Whole calendar days from [now] until [hawlDate].
  /// 0 on the hawl date itself, negative once it has passed.
  static int daysUntilHawl(DateTime hawlDate, DateTime now) {
    final hawlDay = DateTime.utc(hawlDate.year, hawlDate.month, hawlDate.day);
    final today = DateTime.utc(now.year, now.month, now.day);
    return hawlDay.difference(today).inDays;
  }

  /// Zakat status of one entry.
  ///
  /// [hawlDate] is the next anniversary that has not been paid for and
  /// [paidAt] is when the previous one was paid, so an entry counts as paid
  /// only until its next hawl comes into the reminder window.
  static EntryStatus calculateStatus({
    required DateTime hawlDate,
    required DateTime? paidAt,
    required double balance,
    required DateTime now,
    int reminderDays = defaultReminderDays,
  }) {
    // Nothing is held, so nothing can become due.
    if (balance <= 0) {
      return paidAt != null ? EntryStatus.paid : EntryStatus.notDue;
    }

    final days = daysUntilHawl(hawlDate, now);
    if (days <= 0) return EntryStatus.due;
    if (days <= reminderDays) return EntryStatus.soon;
    if (paidAt != null) return EntryStatus.paid;
    return EntryStatus.notDue;
  }

  /// Check if amount reaches nisab (not implemented - requires gold price)
  static bool reachesNisab(double amount, {double? nisabAmount}) {
    if (nisabAmount == null) return true; // Assume reaches nisab if not specified
    return amount >= nisabAmount;
  }

  /// Nisab threshold in grams of gold
  static const double nisabGoldGrams = 85.0;

  /// Nisab threshold in grams of silver
  static const double nisabSilverGrams = 595.0;

  /// Calculate value from gold weight in grams
  static double calculateGoldValue(double grams, double pricePerGram) {
    return grams * pricePerGram;
  }

  /// Calculate value from silver weight in grams
  static double calculateSilverValue(double grams, double pricePerGram) {
    return grams * pricePerGram;
  }

  /// Check if gold amount reaches nisab
  static bool goldReachesNisab(double grams) {
    return grams >= nisabGoldGrams;
  }

  /// Check if silver amount reaches nisab
  static bool silverReachesNisab(double grams) {
    return grams >= nisabSilverGrams;
  }
}

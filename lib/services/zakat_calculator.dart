/// Service for zakat calculations
class ZakatCalculator {
  /// Standard zakat rate: 2.5%
  static const double zakatRate = 0.025;

  /// Calculate zakat amount for a given principal
  static double calculateZakat(double amount) {
    return amount * zakatRate;
  }

  /// Calculate hawl date from received date
  static DateTime calculateHawlDate(DateTime receivedDate, int hawlDays) {
    return receivedDate.add(Duration(days: hawlDays));
  }

  /// Format currency amount with symbol
  static String formatAmount(double amount, String symbol) {
    return '$symbol${amount.toStringAsFixed(2)}';
  }

  /// Calculate days remaining until hawl
  static int daysUntilHawl(DateTime hawlDate, DateTime now) {
    return hawlDate.difference(now).inDays;
  }

  /// Check if amount reaches nisab (not implemented - requires gold price)
  static bool reachesNisab(double amount, {double? nisabAmount}) {
    if (nisabAmount == null) return true; // Assume reaches nisab if not specified
    return amount >= nisabAmount;
  }
}

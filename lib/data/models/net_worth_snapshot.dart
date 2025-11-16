/// Represents a snapshot of net worth at a specific point in time
class NetWorthSnapshot {
  final DateTime date;
  final double incomeBalance;
  final double wealthBalance;

  NetWorthSnapshot({
    required this.date,
    required this.incomeBalance,
    required this.wealthBalance,
  });

  /// Total net worth (income + wealth)
  double get total => incomeBalance + wealthBalance;

  /// Copy with method for creating modified copies
  NetWorthSnapshot copyWith({
    DateTime? date,
    double? incomeBalance,
    double? wealthBalance,
  }) {
    return NetWorthSnapshot(
      date: date ?? this.date,
      incomeBalance: incomeBalance ?? this.incomeBalance,
      wealthBalance: wealthBalance ?? this.wealthBalance,
    );
  }

  @override
  String toString() {
    return 'NetWorthSnapshot(date: $date, income: $incomeBalance, wealth: $wealthBalance, total: $total)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is NetWorthSnapshot &&
        other.date == date &&
        other.incomeBalance == incomeBalance &&
        other.wealthBalance == wealthBalance;
  }

  @override
  int get hashCode => Object.hash(date, incomeBalance, wealthBalance);
}

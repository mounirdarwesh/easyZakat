import 'enums.dart';

/// Represents a monthly income category with its zakat calculation
/// Each month (January-December) is a separate category with accumulating balance
class IncomeEntry {
  final String id;
  final int monthNumber; // 1-12 (January = 1, December = 12)
  final String monthName; // "January", "February", etc.
  final double currentBalance; // Accumulating total from all deposits
  final DateTime dateFirstReceived; // When first deposit was made
  final DateTime lastUpdated; // Last time balance was updated
  final Currency currency;
  final DateTime hawlDate;
  final double zakatAmount;
  final DateTime? paidAt;
  final String? notes;

  const IncomeEntry({
    required this.id,
    required this.monthNumber,
    required this.monthName,
    required this.currentBalance,
    required this.dateFirstReceived,
    required this.lastUpdated,
    required this.currency,
    required this.hawlDate,
    required this.zakatAmount,
    this.paidAt,
    this.notes,
  });

  /// Calculate zakat status based on current date
  EntryStatus getStatus(DateTime now) {
    if (paidAt != null) return EntryStatus.paid;

    final daysUntilHawl = hawlDate.difference(now).inDays;

    if (daysUntilHawl < 0) return EntryStatus.due;
    if (daysUntilHawl <= 30) return EntryStatus.soon;
    return EntryStatus.notDue;
  }

  /// Check if entry is due (past hawl date and not paid)
  bool isDue(DateTime now) => getStatus(now) == EntryStatus.due;

  /// Check if entry is paid
  bool get isPaid => paidAt != null;

  /// Copy with method for immutability
  IncomeEntry copyWith({
    String? id,
    int? monthNumber,
    String? monthName,
    double? currentBalance,
    DateTime? dateFirstReceived,
    DateTime? lastUpdated,
    Currency? currency,
    DateTime? hawlDate,
    double? zakatAmount,
    DateTime? paidAt,
    String? notes,
  }) {
    return IncomeEntry(
      id: id ?? this.id,
      monthNumber: monthNumber ?? this.monthNumber,
      monthName: monthName ?? this.monthName,
      currentBalance: currentBalance ?? this.currentBalance,
      dateFirstReceived: dateFirstReceived ?? this.dateFirstReceived,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      currency: currency ?? this.currency,
      hawlDate: hawlDate ?? this.hawlDate,
      zakatAmount: zakatAmount ?? this.zakatAmount,
      paidAt: paidAt ?? this.paidAt,
      notes: notes ?? this.notes,
    );
  }

  /// Convert to map for database storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'month_number': monthNumber,
      'month_name': monthName,
      'current_balance': currentBalance,
      'date_first_received': dateFirstReceived.toIso8601String(),
      'last_updated': lastUpdated.toIso8601String(),
      'currency': currency.code,
      'hawl_date': hawlDate.toIso8601String(),
      'zakat_amount': zakatAmount,
      'paid_at': paidAt?.toIso8601String(),
      'notes': notes,
    };
  }

  /// Create from map (database row)
  factory IncomeEntry.fromMap(Map<String, dynamic> map) {
    return IncomeEntry(
      id: map['id'] as String,
      monthNumber: map['month_number'] as int,
      monthName: map['month_name'] as String,
      currentBalance: (map['current_balance'] as num).toDouble(),
      dateFirstReceived: DateTime.parse(map['date_first_received'] as String),
      lastUpdated: DateTime.parse(map['last_updated'] as String),
      currency: Currency.values.firstWhere((c) => c.code == map['currency']),
      hawlDate: DateTime.parse(map['hawl_date'] as String),
      zakatAmount: (map['zakat_amount'] as num).toDouble(),
      paidAt: map['paid_at'] != null ? DateTime.parse(map['paid_at'] as String) : null,
      notes: map['notes'] as String?,
    );
  }

  @override
  String toString() {
    return 'IncomeEntry(id: $id, month: $monthName, balance: $currentBalance $currency)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is IncomeEntry && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

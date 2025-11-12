import 'enums.dart';

/// Represents a single income entry with its zakat calculation
class IncomeEntry {
  final String id;
  final DateTime dateReceived;
  final EntryType type;
  final double amount;
  final Currency currency;
  final DateTime hawlDate;
  final double zakatAmount;
  final DateTime? paidAt;
  final String? notes;

  const IncomeEntry({
    required this.id,
    required this.dateReceived,
    required this.type,
    required this.amount,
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
    DateTime? dateReceived,
    EntryType? type,
    double? amount,
    Currency? currency,
    DateTime? hawlDate,
    double? zakatAmount,
    DateTime? paidAt,
    String? notes,
  }) {
    return IncomeEntry(
      id: id ?? this.id,
      dateReceived: dateReceived ?? this.dateReceived,
      type: type ?? this.type,
      amount: amount ?? this.amount,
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
      'date_received': dateReceived.toIso8601String(),
      'type': type.name,
      'amount': amount,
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
      dateReceived: DateTime.parse(map['date_received'] as String),
      type: EntryType.values.firstWhere((e) => e.name == map['type']),
      amount: (map['amount'] as num).toDouble(),
      currency: Currency.values.firstWhere((c) => c.code == map['currency']),
      hawlDate: DateTime.parse(map['hawl_date'] as String),
      zakatAmount: (map['zakat_amount'] as num).toDouble(),
      paidAt: map['paid_at'] != null ? DateTime.parse(map['paid_at'] as String) : null,
      notes: map['notes'] as String?,
    );
  }

  @override
  String toString() {
    return 'IncomeEntry(id: $id, date: $dateReceived, type: $type, amount: $amount $currency)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is IncomeEntry && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

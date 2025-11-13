import 'enums.dart';

/// Represents a wealth asset with its zakat calculation
class WealthEntry {
  final String id;
  final String name;
  final WealthType type;
  final double currentBalance;
  final Currency currency;
  final DateTime dateAcquired;
  final DateTime hawlDate;
  final double zakatAmount;
  final DateTime lastUpdated;
  final DateTime? paidAt;
  final String? notes;

  const WealthEntry({
    required this.id,
    required this.name,
    required this.type,
    required this.currentBalance,
    required this.currency,
    required this.dateAcquired,
    required this.hawlDate,
    required this.zakatAmount,
    required this.lastUpdated,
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
  WealthEntry copyWith({
    String? id,
    String? name,
    WealthType? type,
    double? currentBalance,
    Currency? currency,
    DateTime? dateAcquired,
    DateTime? hawlDate,
    double? zakatAmount,
    DateTime? lastUpdated,
    DateTime? paidAt,
    String? notes,
  }) {
    return WealthEntry(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      currentBalance: currentBalance ?? this.currentBalance,
      currency: currency ?? this.currency,
      dateAcquired: dateAcquired ?? this.dateAcquired,
      hawlDate: hawlDate ?? this.hawlDate,
      zakatAmount: zakatAmount ?? this.zakatAmount,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      paidAt: paidAt ?? this.paidAt,
      notes: notes ?? this.notes,
    );
  }

  /// Convert to map for database storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'type': type.name,
      'current_balance': currentBalance,
      'currency': currency.code,
      'date_acquired': dateAcquired.toIso8601String(),
      'hawl_date': hawlDate.toIso8601String(),
      'zakat_amount': zakatAmount,
      'last_updated': lastUpdated.toIso8601String(),
      'paid_at': paidAt?.toIso8601String(),
      'notes': notes,
    };
  }

  /// Create from map (database row)
  factory WealthEntry.fromMap(Map<String, dynamic> map) {
    return WealthEntry(
      id: map['id'] as String,
      name: map['name'] as String,
      type: WealthType.values.firstWhere((e) => e.name == map['type']),
      currentBalance: (map['current_balance'] as num).toDouble(),
      currency: Currency.values.firstWhere((c) => c.code == map['currency']),
      dateAcquired: DateTime.parse(map['date_acquired'] as String),
      hawlDate: DateTime.parse(map['hawl_date'] as String),
      zakatAmount: (map['zakat_amount'] as num).toDouble(),
      lastUpdated: DateTime.parse(map['last_updated'] as String),
      paidAt: map['paid_at'] != null ? DateTime.parse(map['paid_at'] as String) : null,
      notes: map['notes'] as String?,
    );
  }

  @override
  String toString() {
    return 'WealthEntry(id: $id, name: $name, type: $type, balance: $currentBalance $currency)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is WealthEntry && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

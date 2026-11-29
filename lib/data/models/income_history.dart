import 'enums.dart';

/// Represents a single deposit/addition to a monthly income category
class IncomeHistory {
  final String id;
  final String incomeCategoryId;
  final EntryType type;
  final double amount;
  final DateTime receivedDate;
  final String? notes;

  IncomeHistory({
    required this.id,
    required this.incomeCategoryId,
    required this.type,
    required this.amount,
    required this.receivedDate,
    this.notes,
  });

  /// Create from database map
  factory IncomeHistory.fromMap(Map<String, dynamic> map) {
    return IncomeHistory(
      id: map['id'] as String,
      incomeCategoryId: map['income_category_id'] as String,
      type: EntryType.values.firstWhere((e) => e.name == map['type']),
      amount: (map['amount'] as num).toDouble(),
      receivedDate: DateTime.parse(map['received_date'] as String),
      notes: map['notes'] as String?,
    );
  }

  /// Convert to database map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'income_category_id': incomeCategoryId,
      'type': type.name,
      'amount': amount,
      'received_date': receivedDate.toIso8601String(),
      'notes': notes,
    };
  }

  /// Create a copy with updated fields
  IncomeHistory copyWith({
    String? id,
    String? incomeCategoryId,
    EntryType? type,
    double? amount,
    DateTime? receivedDate,
    String? notes,
  }) {
    return IncomeHistory(
      id: id ?? this.id,
      incomeCategoryId: incomeCategoryId ?? this.incomeCategoryId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      receivedDate: receivedDate ?? this.receivedDate,
      notes: notes ?? this.notes,
    );
  }
}

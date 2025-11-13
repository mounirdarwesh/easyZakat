/// Represents a historical balance change for a wealth entry
class WealthHistory {
  final String id;
  final String wealthEntryId;
  final double previousBalance;
  final double newBalance;
  final DateTime changedAt;
  final String? notes;

  const WealthHistory({
    required this.id,
    required this.wealthEntryId,
    required this.previousBalance,
    required this.newBalance,
    required this.changedAt,
    this.notes,
  });

  /// Calculate the change amount (can be positive or negative)
  double get changeAmount => newBalance - previousBalance;

  /// Check if this was an increase
  bool get isIncrease => changeAmount > 0;

  /// Check if this was a decrease
  bool get isDecrease => changeAmount < 0;

  /// Get percentage change
  double get changePercentage {
    if (previousBalance == 0) return 0;
    return (changeAmount / previousBalance) * 100;
  }

  /// Copy with method for immutability
  WealthHistory copyWith({
    String? id,
    String? wealthEntryId,
    double? previousBalance,
    double? newBalance,
    DateTime? changedAt,
    String? notes,
  }) {
    return WealthHistory(
      id: id ?? this.id,
      wealthEntryId: wealthEntryId ?? this.wealthEntryId,
      previousBalance: previousBalance ?? this.previousBalance,
      newBalance: newBalance ?? this.newBalance,
      changedAt: changedAt ?? this.changedAt,
      notes: notes ?? this.notes,
    );
  }

  /// Convert to map for database storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'wealth_entry_id': wealthEntryId,
      'previous_balance': previousBalance,
      'new_balance': newBalance,
      'changed_at': changedAt.toIso8601String(),
      'notes': notes,
    };
  }

  /// Create from map (database row)
  factory WealthHistory.fromMap(Map<String, dynamic> map) {
    return WealthHistory(
      id: map['id'] as String,
      wealthEntryId: map['wealth_entry_id'] as String,
      previousBalance: (map['previous_balance'] as num).toDouble(),
      newBalance: (map['new_balance'] as num).toDouble(),
      changedAt: DateTime.parse(map['changed_at'] as String),
      notes: map['notes'] as String?,
    );
  }

  @override
  String toString() {
    return 'WealthHistory(id: $id, wealthEntryId: $wealthEntryId, change: $changeAmount, date: $changedAt)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is WealthHistory && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

/// What a zakat cycle belongs to
enum ZakatOwnerType {
  income,
  wealth,
}

/// The zakat owed for one hawl of one income category or wealth asset.
///
/// The amount is frozen when the cycle is created: later deposits or balance
/// changes belong to the next hawl and do not change what this one owes.
class ZakatCycle {
  /// Payments within this distance of the amount due settle the cycle.
  /// Amounts are entered with two decimals while 2.5% can have more.
  static const double tolerance = 0.01;

  final String id;
  final ZakatOwnerType ownerType;
  final String ownerId;

  /// The anniversary this cycle belongs to
  final DateTime hawlDate;

  /// Balance held on the hawl date
  final double balanceAtHawl;

  /// Zakat owed for this hawl
  final double zakatDue;

  final double totalPaid;

  /// When the cycle was paid in full; null while something is still owed
  final DateTime? closedAt;

  const ZakatCycle({
    required this.id,
    required this.ownerType,
    required this.ownerId,
    required this.hawlDate,
    required this.balanceAtHawl,
    required this.zakatDue,
    this.totalPaid = 0,
    this.closedAt,
  });

  bool get isOpen => closedAt == null;

  /// What is still owed for this hawl
  double get remaining {
    if (!isOpen) return 0;
    final left = zakatDue - totalPaid;
    return left > 0 ? left : 0;
  }

  /// Whether [paid] settles this cycle
  bool isSettledBy(double paid) => paid >= zakatDue - tolerance;

  ZakatCycle copyWith({
    double? totalPaid,
    DateTime? closedAt,
    bool reopen = false,
  }) {
    return ZakatCycle(
      id: id,
      ownerType: ownerType,
      ownerId: ownerId,
      hawlDate: hawlDate,
      balanceAtHawl: balanceAtHawl,
      zakatDue: zakatDue,
      totalPaid: totalPaid ?? this.totalPaid,
      closedAt: reopen ? null : (closedAt ?? this.closedAt),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'owner_type': ownerType.name,
      'owner_id': ownerId,
      'hawl_date': hawlDate.toIso8601String(),
      'balance_at_hawl': balanceAtHawl,
      'zakat_due': zakatDue,
      'total_paid': totalPaid,
      'closed_at': closedAt?.toIso8601String(),
    };
  }

  factory ZakatCycle.fromMap(Map<String, dynamic> map) {
    return ZakatCycle(
      id: map['id'] as String,
      ownerType: ZakatOwnerType.values.firstWhere((t) => t.name == map['owner_type']),
      ownerId: map['owner_id'] as String,
      hawlDate: DateTime.parse(map['hawl_date'] as String),
      balanceAtHawl: (map['balance_at_hawl'] as num).toDouble(),
      zakatDue: (map['zakat_due'] as num).toDouble(),
      totalPaid: (map['total_paid'] as num).toDouble(),
      closedAt: map['closed_at'] != null ? DateTime.parse(map['closed_at'] as String) : null,
    );
  }
}

/// One payment towards a zakat cycle
class ZakatPayment {
  final String id;
  final String cycleId;
  final double amount;
  final DateTime paidAt;
  final String? notes;

  const ZakatPayment({
    required this.id,
    required this.cycleId,
    required this.amount,
    required this.paidAt,
    this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'cycle_id': cycleId,
      'amount': amount,
      'paid_at': paidAt.toIso8601String(),
      'notes': notes,
    };
  }

  factory ZakatPayment.fromMap(Map<String, dynamic> map) {
    return ZakatPayment(
      id: map['id'] as String,
      cycleId: map['cycle_id'] as String,
      amount: (map['amount'] as num).toDouble(),
      paidAt: DateTime.parse(map['paid_at'] as String),
      notes: map['notes'] as String?,
    );
  }
}

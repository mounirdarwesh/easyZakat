import 'package:sqflite_common_ffi/sqflite_ffi.dart' show DatabaseExecutor;
import 'package:uuid/uuid.dart';

import '../../services/zakat_calculator.dart';
import '../database/database_helper.dart';
import '../models/zakat_cycle.dart';

/// Thrown when a payment cannot be recorded
class ZakatPaymentException implements Exception {
  final String message;

  const ZakatPaymentException(this.message);

  @override
  String toString() => message;
}

/// What a payment did
class ZakatPaymentResult {
  /// Zakat still owed for passed hawls after the payment
  final double outstanding;

  const ZakatPaymentResult({required this.outstanding});

  /// Every passed hawl is settled
  bool get fullyPaid => outstanding <= 0;
}

/// Zakat cycles (one per hawl) and the payments made towards them, for both
/// income categories and wealth assets.
class ZakatCyclesRepository {
  final DatabaseHelper _db;
  final _uuid = const Uuid();

  ZakatCyclesRepository(this._db);

  /// Cycles of every income category or every wealth asset, by owner id
  Future<Map<String, List<ZakatCycle>>> getCyclesByOwner(ZakatOwnerType ownerType) async {
    final byOwner = <String, List<ZakatCycle>>{};
    for (final cycle in await _db.getCycles(ownerType)) {
      (byOwner[cycle.ownerId] ??= []).add(cycle);
    }
    return byOwner;
  }

  /// Payments made for one income category or wealth asset, newest first
  Future<List<ZakatPayment>> getPayments(ZakatOwnerType ownerType, String ownerId) {
    return _db.getPaymentsOf(ownerType, ownerId);
  }

  /// Create a cycle for every hawl date that has been reached.
  ///
  /// Each cycle freezes the balance held on its hawl date. The entry's
  /// hawl_date then moves on to the next anniversary (previous hawl date
  /// plus the hawl length), so it always names the next hawl.
  Future<void> rollForward({DateTime? now}) async {
    final today = now ?? DateTime.now();

    await _db.transaction((txn) async {
      final settings = await _db.getSettings(txn: txn);
      // A hawl shorter than a day would never move past today
      final hawlDays = settings.hawlDays < 1 ? 354 : settings.hawlDays;

      for (final ownerType in ZakatOwnerType.values) {
        for (final owner in await _owners(ownerType, txn)) {
          var hawlDate = owner.hawlDate;
          var changed = false;

          while (ZakatCalculator.daysUntilHawl(hawlDate, today) <= 0) {
            final balance = await _balanceAt(ownerType, owner, hawlDate, txn);
            if (balance > 0) {
              await _db.insertCycle(
                ZakatCycle(
                  id: _uuid.v4(),
                  ownerType: ownerType,
                  ownerId: owner.id,
                  hawlDate: hawlDate,
                  balanceAtHawl: balance,
                  zakatDue: ZakatCalculator.calculateZakat(balance),
                ),
                txn: txn,
              );
            }
            hawlDate = ZakatCalculator.nextHawlDate(hawlDate, hawlDays);
            changed = true;
          }

          if (changed) {
            await _setHawlDate(ownerType, owner.id, hawlDate, txn);
          }
        }
      }
    });
  }

  /// Record a payment of [amount].
  ///
  /// It goes to the oldest unsettled hawl first and carries over to the
  /// next. When no hawl has passed yet, the payment is made early for the
  /// coming hawl: that cycle is created now with today's balance, and the
  /// entry moves on to the anniversary after it.
  ///
  /// Paying more than is owed is refused.
  Future<ZakatPaymentResult> pay({
    required ZakatOwnerType ownerType,
    required String ownerId,
    required double amount,
    String? notes,
    DateTime? paidAt,
  }) async {
    if (amount <= 0) {
      throw const ZakatPaymentException('The payment must be more than zero');
    }
    final when = paidAt ?? DateTime.now();

    return _db.transaction((txn) async {
      var open = (await _db.getCyclesOf(ownerType, ownerId, txn: txn))
          .where((c) => c.isOpen)
          .toList();

      if (open.isEmpty) {
        open = [await _openEarlyCycle(ownerType, ownerId, txn)];
      }

      final owed = open.fold(0.0, (sum, c) => sum + c.remaining);
      if (amount > owed + ZakatCycle.tolerance) {
        throw ZakatPaymentException(
          'The payment (${amount.toStringAsFixed(2)}) is more than the zakat owed (${owed.toStringAsFixed(2)})',
        );
      }

      var left = amount;
      var outstanding = 0.0;
      for (final cycle in open) {
        if (left <= 0) {
          outstanding += cycle.remaining;
          continue;
        }

        final part = left < cycle.remaining ? left : cycle.remaining;
        // The last cycle takes any rounding remainder
        final paidNow = identical(cycle, open.last) ? left : part;
        left -= paidNow;

        final totalPaid = cycle.totalPaid + paidNow;
        final updated = cycle.isSettledBy(totalPaid)
            ? cycle.copyWith(totalPaid: totalPaid, closedAt: when)
            : cycle.copyWith(totalPaid: totalPaid);

        await _db.updateCycle(updated, txn: txn);
        await _db.insertPayment(
          ZakatPayment(
            id: _uuid.v4(),
            cycleId: cycle.id,
            amount: paidNow,
            paidAt: when,
            notes: notes,
          ),
          txn: txn,
        );
        outstanding += updated.remaining;
      }

      return ZakatPaymentResult(outstanding: outstanding);
    });
  }

  /// Remove a payment that was recorded by mistake. Its cycle gets the
  /// amount back as owed and is open again if that leaves it unsettled.
  Future<void> deletePayment(String paymentId) async {
    await _db.transaction((txn) async {
      final payment = await _db.getPayment(paymentId, txn: txn);
      if (payment == null) return;

      await _db.deletePayment(paymentId, txn: txn);

      final cycle = await _db.getCycle(payment.cycleId, txn: txn);
      if (cycle == null) return;

      final remaining = await _db.getPaymentsOfCycle(cycle.id, txn: txn);
      final totalPaid = remaining.fold(0.0, (sum, p) => sum + p.amount);

      final ZakatCycle updated;
      if (!cycle.isSettledBy(totalPaid)) {
        updated = cycle.copyWith(totalPaid: totalPaid, reopen: true);
      } else {
        updated = cycle.copyWith(totalPaid: totalPaid);
      }
      await _db.updateCycle(updated, txn: txn);
    });
  }

  /// The cycle of the coming hawl, created ahead of time for an early payment
  Future<ZakatCycle> _openEarlyCycle(
    ZakatOwnerType ownerType,
    String ownerId,
    DatabaseExecutor txn,
  ) async {
    final owner = (await _owners(ownerType, txn)).where((o) => o.id == ownerId).firstOrNull;
    if (owner == null) {
      throw const ZakatPaymentException('The entry no longer exists');
    }
    if (owner.balance <= 0) {
      throw const ZakatPaymentException('There is no zakat to pay on an empty balance');
    }

    final settings = await _db.getSettings(txn: txn);
    final cycle = ZakatCycle(
      id: _uuid.v4(),
      ownerType: ownerType,
      ownerId: ownerId,
      hawlDate: owner.hawlDate,
      balanceAtHawl: owner.balance,
      zakatDue: ZakatCalculator.calculateZakat(owner.balance),
    );
    await _db.insertCycle(cycle, txn: txn);
    await _setHawlDate(
      ownerType,
      ownerId,
      ZakatCalculator.nextHawlDate(owner.hawlDate, settings.hawlDays),
      txn,
    );
    return cycle;
  }

  Future<List<_Owner>> _owners(ZakatOwnerType ownerType, DatabaseExecutor txn) async {
    switch (ownerType) {
      case ZakatOwnerType.income:
        final entries = await _db.getAllEntries(txn: txn);
        return [for (final e in entries) _Owner(e.id, e.hawlDate, e.currentBalance)];
      case ZakatOwnerType.wealth:
        final entries = await _db.getAllWealthEntries(txn: txn);
        return [for (final e in entries) _Owner(e.id, e.hawlDate, e.currentBalance)];
    }
  }

  Future<void> _setHawlDate(
    ZakatOwnerType ownerType,
    String ownerId,
    DateTime hawlDate,
    DatabaseExecutor txn,
  ) async {
    switch (ownerType) {
      case ZakatOwnerType.income:
        final entry = await _db.getEntry(ownerId, txn: txn);
        if (entry != null) {
          await _db.updateEntry(entry.copyWith(hawlDate: hawlDate), txn: txn);
        }
      case ZakatOwnerType.wealth:
        final entry = await _db.getWealthEntry(ownerId, txn: txn);
        if (entry != null) {
          await _db.updateWealthEntry(entry.copyWith(hawlDate: hawlDate), txn: txn);
        }
    }
  }

  /// The balance an owner held at the end of [date], rebuilt from history
  Future<double> _balanceAt(
    ZakatOwnerType ownerType,
    _Owner owner,
    DateTime date,
    DatabaseExecutor txn,
  ) async {
    final endOfDay = DateTime(date.year, date.month, date.day + 1)
        .subtract(const Duration(milliseconds: 1));

    switch (ownerType) {
      case ZakatOwnerType.income:
        // Deposits are positive, transfers out negative
        final history = await _db.getIncomeHistory(owner.id, txn: txn);
        if (history.isEmpty) return owner.balance;
        return history
            .where((h) => !h.receivedDate.isAfter(endOfDay))
            .fold<double>(0.0, (sum, h) => sum + h.amount);

      case ZakatOwnerType.wealth:
        // Newest first
        final history = await _db.getWealthHistory(owner.id, txn: txn);
        if (history.isEmpty) return owner.balance;
        for (final change in history) {
          if (!change.changedAt.isAfter(endOfDay)) return change.newBalance;
        }
        // Before the first recorded change
        return history.last.previousBalance;
    }
  }
}

class _Owner {
  final String id;
  final DateTime hawlDate;
  final double balance;

  const _Owner(this.id, this.hawlDate, this.balance);
}

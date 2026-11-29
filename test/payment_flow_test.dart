import 'package:easyzakat/data/models/enums.dart';
import 'package:easyzakat/data/models/zakat_cycle.dart';
import 'package:easyzakat/data/repositories/entries_repository.dart';
import 'package:easyzakat/data/repositories/zakat_cycles_repository.dart';
import 'package:easyzakat/main.dart';
import 'package:easyzakat/providers/providers.dart';
import 'package:easyzakat/widgets/payment_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_database.dart';

void main() {
  /// Let database work finish and build what it produced
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 350));
    }
  }

  testWidgets('paying part and then the rest of a due zakat', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    late TestDatabase testDb;
    late String entryId;

    await tester.runAsync(() async {
      testDb = await TestDatabase.create();
      // The hawl of this income passed 46 days ago: 25.00 is owed
      final entry = await EntriesRepository(testDb.helper).addIncomeToMonth(
        monthNumber: 3,
        type: EntryType.salary,
        amount: 1000,
        currency: Currency.eur,
        hawlDays: 354,
        receivedDate: DateTime.now().subtract(const Duration(days: 400)),
      );
      entryId = entry.id;
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(testDb.helper)],
        child: const EasyZakatApp(),
      ),
    );
    await settle(tester);

    // Loading the list turned the passed hawl into a cycle
    expect(find.textContaining('Zakat due'), findsOneWidget);
    expect(find.textContaining('25.00'), findsOneWidget);

    // Pay 10 of the 25
    await tester.tap(find.text('Pay Zakat'));
    await settle(tester);
    expect(find.byType(PaymentDialog), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, '10');
    await tester.tap(find.text('Record Payment'));
    await settle(tester);

    expect(find.byType(PaymentDialog), findsNothing);
    expect(find.text('Pay More'), findsOneWidget);
    expect(find.textContaining('15.00'), findsOneWidget);
    expect(find.textContaining('10.00 of'), findsOneWidget);

    // More than what is left is rejected in the form
    await tester.tap(find.text('Pay More'));
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).first, '99');
    await tester.tap(find.text('Record Payment'));
    await settle(tester);
    expect(find.text('The amount is more than the remaining zakat'), findsOneWidget);

    // "Full" fills in the rest
    await tester.tap(find.text('Full'));
    await tester.tap(find.text('Record Payment'));
    await settle(tester);

    expect(find.byType(PaymentDialog), findsNothing);
    expect(find.textContaining('Paid on'), findsOneWidget);
    expect(find.text('Pay More'), findsNothing);

    late List<ZakatPayment> payments;
    await tester.runAsync(() async {
      payments = await ZakatCyclesRepository(testDb.helper)
          .getPayments(ZakatOwnerType.income, entryId);
    });
    expect(payments.map((p) => p.amount).toList()..sort(), [10, 15]);

    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(testDb.dispose);
  });
}

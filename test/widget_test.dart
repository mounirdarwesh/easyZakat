import 'package:easyzakat/data/models/enums.dart';
import 'package:easyzakat/data/repositories/entries_repository.dart';
import 'package:easyzakat/main.dart';
import 'package:easyzakat/providers/providers.dart';
import 'package:easyzakat/widgets/entry_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_database.dart';

void main() {
  testWidgets('the app starts and lists stored income', (tester) async {
    late TestDatabase testDb;

    // Database work is real I/O, which only runs inside runAsync
    await tester.runAsync(() async {
      testDb = await TestDatabase.create();
      await EntriesRepository(testDb.helper).addIncomeToMonth(
        monthNumber: 3,
        type: EntryType.salary,
        amount: 1000,
        currency: Currency.eur,
        hawlDays: 354,
      );
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(testDb.helper)],
        child: const EasyZakatApp(),
      ),
    );

    // Let settings and entries load, then build the result
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
    }

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(EntryCard), findsOneWidget);
    expect(find.text('March'), findsOneWidget);
    expect(find.textContaining('1000.00'), findsOneWidget);
    // Nothing is owed yet, so the card shows the estimate and offers to pay early
    expect(find.textContaining('25.00'), findsOneWidget);
    expect(find.text('Pay Zakat'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(testDb.dispose);
  });
}

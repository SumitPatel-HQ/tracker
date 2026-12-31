import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_spend/application/session.dart';
import 'package:mindful_spend/app/spend.dart';
import 'package:mindful_spend/data/db/ledger_db.dart';

void main() {
  testWidgets('New ledger, purchase, budget, charts, history, void and Undo', (
    t,
  ) async {
    t.view.physicalSize = const Size(390, 850);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = LedgerDb(NativeDatabase.memory());
    final s = Session(db: db);
    await t.runAsync(s.start);
    await t.pumpWidget(
      ProviderScope(
        overrides: [sessionProvider.overrideWith((_) => s)],
        child: const SpendApp(),
      ),
    );
    await t.pumpAndSettle();
    Future<void> tap(Finder item) async {
      await t.ensureVisible(item.first);
      await t.pumpAndSettle();
      await t.tap(item.first);
      await t.pumpAndSettle();
    }

    Future<void> save(String label) async {
      await t.tap(find.text(label).last);
      await t.pump();
      await t.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 250));
      });
      await t.pumpAndSettle();
    }

    await t.enterText(find.byType(TextFormField).first, 'Test Bank');
    await t.pumpAndSettle();
    await save('Start tracking');
    await tap(find.byTooltip('Add transaction'));
    await t.enterText(find.byType(TextFormField).first, '2450');
    await t.pumpAndSettle();
    await tap(find.text('Groceries'));
    await save('Save');
    expect(s.book!.owned, -245000);
    for (final tab in ['Budget', 'Insights', 'History']) {
      await tap(find.byTooltip(tab));
      expect(t.takeException(), isNull);
    }
    await tap(find.text('Groceries'));
    await tap(find.text('Delete transaction'));
    await t.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 250));
    });
    await t.pumpAndSettle();
    expect(s.book!.owned, 0);
    await tap(find.text('Undo'));
    await t.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 250));
    });
    await t.pumpAndSettle();
    expect(s.book!.owned, -245000);
    await t.pumpWidget(const SizedBox());
    await t.runAsync(db.close);
  });
}

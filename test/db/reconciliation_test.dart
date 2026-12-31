import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_spend/data/db/ledger_db.dart';
import 'package:mindful_spend/domain/ledger.dart';
import 'package:mindful_spend/domain/report.dart';

void main() {
  test(
    'Frozen lines, exact sums, idempotent retry, consistent snapshots',
    () async {
      final db = LedgerDb(NativeDatabase.memory());
      addTearDown(db.close);
      await db.setup('Bank', 'bank', 1000000, 1);
      final b = await db.load(),
          a = b.accounts.single.id,
          c = b.categories.where((c) => c.kind == 'expense').toList();
      final d = DateTime(2026, 1, 10);
      Entry receipt(int total, List<Line> lines) => Entry(
        id: 'receipt',
        kind: 'purchase',
        date: d,
        accountId: a,
        amount: total,
        lines: lines,
      );
      final lines = [
        Line(c[0].id, 160000),
        Line(c[1].id, 65000),
        Line(c[2].id, 20000),
      ];
      final original = receipt(245000, lines);
      final pending = db.save(original);
      lines.clear();
      await pending;
      final snapshot = await db.load(),
          report = Report(snapshot, b.cycle(d), d);
      expect(report.total, 245000);
      expect(report.daily[d], 245000);
      expect(report.slices.fold<int>(0, (s, v) => s + v.value), 245000);
      expect(snapshot.owned, 755000);
      expect(original.matched({c[1].id}), 65000);
      const max = 9223372036854775807;
      await expectLater(
        db.save(
          receipt(1, [
            Line(c[0].id, max),
            Line(c[1].id, max),
            Line(c[2].id, 3),
          ]),
          edit: true,
        ),
        throwsArgumentError,
      );
      await Future.wait([
        db.save(receipt(100, [Line(c.first.id, 100)]), edit: true),
        db.load().then((s) {
          expect(Report(s, b.cycle(d), d).total + s.owned, 1000000);
        }),
      ]);
      await db.save(original);
      expect((await db.load()).owned, 999900);
      await expectLater(
        db.save(
          Entry(
            id: 'second',
            kind: 'opening',
            accountId: a,
            amount: 12,
            date: d,
          ),
        ),
        throwsStateError,
      );
      await expectLater(db.budget(d, 100, {}), throwsArgumentError);
      await expectLater(
        db.save(
          Entry(
            id: 'large',
            kind: 'purchase',
            accountId: a,
            date: d,
            amount: max,
            lines: [Line(c[0].id, max)],
          ),
        ),
        throwsFormatException,
      );
      expect((await db.load()).owned, 999900);
    },
  );
}

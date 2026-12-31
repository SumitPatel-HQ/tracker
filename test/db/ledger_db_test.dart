import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_spend/data/db/ledger_db.dart';
import 'package:mindful_spend/domain/ledger.dart';

void main() {
  late LedgerDb db;

  setUp(() {
    db = LedgerDb(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  Category categoryNamed(Ledger ledger, String name, String kind) =>
      ledger.categories.firstWhere((c) => c.name == name && c.kind == kind);

  int cycleSpend(Ledger ledger, DateTime start) {
    final end = shiftCycle(start, ledger.anchor, 1);
    var total = 0;
    for (final entry in ledger.entries) {
      if (entry.kind != 'purchase') continue;
      if (!entry.date.isBefore(start) && entry.date.isBefore(end)) {
        for (final line in entry.lines) {
          total += line.amount;
        }
      }
    }
    return total;
  }

  int cycleIncome(Ledger ledger, DateTime start) {
    final end = shiftCycle(start, ledger.anchor, 1);
    var total = 0;
    for (final entry in ledger.entries) {
      if (entry.kind != 'income') continue;
      if (!entry.date.isBefore(start) && entry.date.isBefore(end)) {
        for (final line in entry.lines) {
          total += line.amount;
        }
      }
    }
    return total;
  }

  group('Schema v1 (docs/DATABASE.md)', () {
    test(
      'creates exactly 10 tables, 5 indexes, zero REAL columns, zero V1.5 tables',
      () async {
        await db.load();

        final tables =
            (await db
                    .customSelect(
                      "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%' ORDER BY name;",
                    )
                    .get())
                .map((r) => r.read<String>('name'))
                .toList();

        expect(tables, const [
          'accounts',
          'allocations',
          'app_preferences',
          'budget_cycles',
          'categories',
          'category_caps',
          'events',
          'ledgers',
          'postings',
          'schema_meta',
        ]);

        final indexes =
            (await db
                    .customSelect(
                      "SELECT name FROM sqlite_master WHERE type = 'index' AND name NOT LIKE 'sqlite_%' ORDER BY name;",
                    )
                    .get())
                .map((r) => r.read<String>('name'))
                .toList();

        expect(indexes, const [
          'idx_alloc_category',
          'idx_alloc_event',
          'idx_events_ledger_date',
          'idx_postings_account',
          'idx_postings_event',
        ]);

        // Verify zero REAL/FLOAT columns and no deferred V1.5 columns.
        const forbiddenColumns = <String>{
          'original_event_id',
          'original_allocation_id',
          'parent_id',
          'carry_minor',
        };
        for (final table in tables) {
          final cols = await db
              .customSelect('PRAGMA table_info($table);')
              .get();
          for (final col in cols) {
            final type = col.read<String>('type').toUpperCase();
            final name = col.read<String>('name');
            expect(
              type.contains('REAL') || type.contains('FLOAT'),
              isFalse,
              reason: 'Forbidden floating-point column $table.$name ($type)',
            );
            expect(
              forbiddenColumns.contains(name),
              isFalse,
              reason: 'Deferred V1.5 column present: $table.$name',
            );
          }
        }

        // Foreign keys enforced.
        final fk = await db.customSelect('PRAGMA foreign_keys;').getSingle();
        expect(fk.read<int>('foreign_keys'), 1);

        expect(
          () => db.customInsert(
            "INSERT INTO postings (id, event_id, account_id, amount_minor) VALUES ('p-bad', 'no-event', 'no-acc', 100);",
          ),
          throwsA(anything),
        );
      },
    );

    test('load() returns empty Ledger before setup()', () async {
      final ledger = await db.load();
      expect(ledger.accounts, isEmpty);
      expect(ledger.categories, isEmpty);
      expect(ledger.entries, isEmpty);
      expect(ledger.owned, 0);
      expect(ledger.anchor, 1);
    });
  });

  group('Core accounting invariants (T01-T04, E01-E02, E07-E09, E11-E13)', () {
    test('T01: ₹2,450 split receipt reconciles exactly', () async {
      await db.setup('HDFC Bank', 'bank', 1000000, 1);
      var ledger = await db.load();
      final bank = ledger.accounts.single;
      final groc = categoryNamed(ledger, 'Groceries', 'expense');
      final house = categoryNamed(ledger, 'Household', 'expense');
      final care = categoryNamed(ledger, 'Personal Care', 'expense');
      final start = DateTime(2024, 5, 1);

      await db.budget(start, 800000, const {});
      await db.save(
        Entry(
          id: 'purchase-t01',
          kind: 'purchase',
          date: DateTime(2024, 5, 10),
          accountId: bank.id,
          amount: 245000,
          lines: [
            Line(groc.id, 160000, 'Vegetables & staples'),
            Line(house.id, 65000),
            Line(care.id, 20000),
          ],
          merchant: 'DMart',
          method: 'UPI',
        ),
      );

      ledger = await db.load();
      final nonOpening = ledger.entries
          .where((e) => e.kind != 'opening')
          .toList();
      expect(nonOpening.length, 1);
      expect(ledger.balance(bank.id), 755000);
      expect(cycleSpend(ledger, start), 245000);
      expect(cycleIncome(ledger, start), 0);
      expect(
        BudgetStatus(cycleSpend(ledger, start), ledger.limit(start)).left,
        555000,
      );

      final saved = nonOpening.single;
      expect(saved.lines.map((l) => l.amount).toList(), [160000, 65000, 20000]);
      expect(saved.lines.first.note, 'Vegetables & staples');
      expect(saved.merchant, 'DMart');
      expect(saved.method, 'UPI');
    });

    test(
      'T02 / E01 / E02: rejects ±1 mismatch, double-save commits once, throw rolls back',
      () async {
        await db.setup('HDFC Bank', 'bank', 500000, 1);
        var ledger = await db.load();
        final bank = ledger.accounts.single;
        final groc = categoryNamed(ledger, 'Groceries', 'expense');
        final house = categoryNamed(ledger, 'Household', 'expense');
        final care = categoryNamed(ledger, 'Personal Care', 'expense');

        // +1 short
        await expectLater(
          () => db.save(
            Entry(
              id: 'bad-short',
              kind: 'purchase',
              date: DateTime(2024, 5, 1),
              accountId: bank.id,
              amount: 245000,
              lines: [
                Line(groc.id, 160000),
                Line(house.id, 65000),
                Line(care.id, 19999),
              ],
            ),
          ),
          throwsArgumentError,
        );

        // -1 over
        await expectLater(
          () => db.save(
            Entry(
              id: 'bad-over',
              kind: 'purchase',
              date: DateTime(2024, 5, 1),
              accountId: bank.id,
              amount: 245000,
              lines: [
                Line(groc.id, 160000),
                Line(house.id, 65000),
                Line(care.id, 20001),
              ],
            ),
          ),
          throwsArgumentError,
        );

        final afterReject = await db.load();
        expect(afterReject.entries.where((e) => e.kind == 'purchase'), isEmpty);

        // Double save with same Entry id commits exactly 1 event, 1 posting, 3 allocations.
        final entry = Entry(
          id: 'double-tap-id',
          kind: 'purchase',
          date: DateTime(2024, 5, 2),
          accountId: bank.id,
          amount: 245000,
          lines: [
            Line(groc.id, 160000),
            Line(house.id, 65000),
            Line(care.id, 20000),
          ],
        );
        await db.save(entry);
        await db.save(entry);

        final eventCount =
            (await db
                    .customSelect(
                      'SELECT COUNT(*) AS c FROM events WHERE id = ?;',
                      variables: [Variable.withString(entry.id)],
                    )
                    .getSingle())
                .read<int>('c');
        final postingCount =
            (await db
                    .customSelect(
                      'SELECT COUNT(*) AS c FROM postings WHERE event_id = ?;',
                      variables: [Variable.withString(entry.id)],
                    )
                    .getSingle())
                .read<int>('c');
        final allocCount =
            (await db
                    .customSelect(
                      'SELECT COUNT(*) AS c FROM allocations WHERE event_id = ?;',
                      variables: [Variable.withString(entry.id)],
                    )
                    .getSingle())
                .read<int>('c');
        expect(eventCount, 1);
        expect(postingCount, 1);
        expect(allocCount, 3);

        // Duplicate raw idempotency_key blocked by UNIQUE constraint.
        final ledgerId =
            (await db
                    .customSelect('SELECT id FROM ledgers LIMIT 1;')
                    .getSingle())
                .read<String>('id');
        await expectLater(
          () => db.customInsert(
            'INSERT INTO events (id, ledger_id, kind, status, effective_local_date, created_at_utc, updated_at_utc, idempotency_key) '
            "VALUES ('dup-id', ?, 'purchase', 'posted', '2024-05-02', 0, 0, ?);",
            variables: [
              Variable.withString(ledgerId),
              Variable.withString(entry.id),
            ],
          ),
          throwsA(anything),
        );

        // Forced throw inside transaction rolls back completely.
        await expectLater(
          () => db.transaction(() async {
            await db.save(
              Entry(
                id: 'rolled-back',
                kind: 'purchase',
                date: DateTime(2024, 5, 3),
                accountId: bank.id,
                amount: 1000,
                lines: [Line(groc.id, 1000)],
              ),
            );
            throw StateError('Simulated crash before commit');
          }),
          throwsStateError,
        );

        ledger = await db.load();
        expect(ledger.entries.any((e) => e.id == 'rolled-back'), isFalse);
        expect(ledger.balance(bank.id), 255000);
      },
    );

    test(
      'T03: persists even split [3334, 3333, 3333] in identical order',
      () async {
        await db.setup('Cash', 'cash', 50000, 1);
        var ledger = await db.load();
        final cash = ledger.accounts.single;
        final groc = categoryNamed(ledger, 'Groceries', 'expense');
        final house = categoryNamed(ledger, 'Household', 'expense');
        final care = categoryNamed(ledger, 'Personal Care', 'expense');
        final split = evenSplit(10000, 3);

        await db.save(
          Entry(
            id: 'even-t03',
            kind: 'purchase',
            date: DateTime(2024, 5, 5),
            accountId: cash.id,
            amount: 10000,
            lines: [
              Line(groc.id, split[0]),
              Line(house.id, split[1]),
              Line(care.id, split[2]),
            ],
          ),
        );

        ledger = await db.load();
        final loaded = ledger.entries.firstWhere((e) => e.id == 'even-t03');
        expect(loaded.lines.map((l) => l.amount).toList(), [3334, 3333, 3333]);
        expect(loaded.lines.map((l) => l.categoryId).toList(), [
          groc.id,
          house.id,
          care.id,
        ]);
      },
    );

    test(
      'T04 & E13: transfer nets owned to 0 and edits both legs atomically',
      () async {
        await db.setup('HDFC Bank', 'bank', 1000000, 1);
        await db.account(null, 'Cash', 'cash');
        var ledger = await db.load();
        final bank = ledger.accounts.firstWhere((a) => a.name == 'HDFC Bank');
        final cash = ledger.accounts.firstWhere((a) => a.name == 'Cash');

        await db.save(
          Entry(
            id: 'tr-1',
            kind: 'transfer',
            date: DateTime(2024, 5, 4),
            accountId: bank.id,
            toId: cash.id,
            amount: 50000,
          ),
        );

        ledger = await db.load();
        expect(ledger.balance(bank.id), 950000);
        expect(ledger.balance(cash.id), 50000);
        expect(ledger.owned, 1000000);
        expect(cycleSpend(ledger, DateTime(2024, 5, 1)), 0);
        expect(cycleIncome(ledger, DateTime(2024, 5, 1)), 0);

        // E13: atomic edit 50000 -> 75000 updates both postings.
        await db.save(
          Entry(
            id: 'tr-1',
            kind: 'transfer',
            date: DateTime(2024, 5, 4),
            accountId: bank.id,
            toId: cash.id,
            amount: 75000,
          ),
          edit: true,
        );
        ledger = await db.load();
        expect(ledger.balance(bank.id), 925000);
        expect(ledger.balance(cash.id), 75000);
        expect(ledger.owned, 1000000);

        // Invalid edit rolls back, preserving 75000 legs.
        await expectLater(
          () => db.save(
            Entry(
              id: 'tr-1',
              kind: 'transfer',
              date: DateTime(2024, 5, 4),
              accountId: bank.id,
              toId: bank.id,
              amount: 99999,
            ),
          ),
          throwsArgumentError,
        );
        ledger = await db.load();
        expect(ledger.balance(bank.id), 925000);
        expect(ledger.balance(cash.id), 75000);
      },
    );

    test(
      'E09: voidEvent toggles voided and Undo restores exact prior state',
      () async {
        await db.setup('HDFC Bank', 'bank', 100000, 1);
        await db.account(null, 'Cash', 'cash');
        var ledger = await db.load();
        final bank = ledger.accounts.firstWhere((a) => a.name == 'HDFC Bank');
        final cash = ledger.accounts.firstWhere((a) => a.name == 'Cash');
        final groc = categoryNamed(ledger, 'Groceries', 'expense');

        await db.save(
          Entry(
            id: 'p-void',
            kind: 'purchase',
            date: DateTime(2024, 5, 6),
            accountId: bank.id,
            amount: 25000,
            lines: [Line(groc.id, 25000)],
          ),
        );
        await db.save(
          Entry(
            id: 't-void',
            kind: 'transfer',
            date: DateTime(2024, 5, 6),
            accountId: bank.id,
            toId: cash.id,
            amount: 10000,
          ),
        );

        await db.voidEvent('p-void', true);
        await db.voidEvent('t-void', true);
        ledger = await db.load();
        expect(ledger.balance(bank.id), 100000);
        expect(ledger.balance(cash.id), 0);
        expect(
          ledger.entries.where((e) => e.id == 'p-void' || e.id == 't-void'),
          isEmpty,
        );

        // Undo
        await db.voidEvent('p-void', false);
        await db.voidEvent('t-void', false);
        ledger = await db.load();
        expect(ledger.balance(bank.id), 65000);
        expect(ledger.balance(cash.id), 10000);
      },
    );

    test(
      'E11 & E12: rejects mismatched income and failed split edit preserves original rows',
      () async {
        await db.setup('HDFC Bank', 'bank', 0, 1);
        var ledger = await db.load();
        final bank = ledger.accounts.single;
        final salary = categoryNamed(ledger, 'Salary', 'income');
        final groc = categoryNamed(ledger, 'Groceries', 'expense');
        final house = categoryNamed(ledger, 'Household', 'expense');
        final care = categoryNamed(ledger, 'Personal Care', 'expense');

        // E11: mismatched income rejected.
        await expectLater(
          () => db.save(
            Entry(
              id: 'inc-bad',
              kind: 'income',
              date: DateTime(2024, 5, 1),
              accountId: bank.id,
              amount: 500000,
              lines: [Line(salary.id, 499999)],
            ),
          ),
          throwsArgumentError,
        );

        // Cross-kind category rejected (expense category in income event).
        await expectLater(
          () => db.save(
            Entry(
              id: 'inc-wrong-cat',
              kind: 'income',
              date: DateTime(2024, 5, 1),
              accountId: bank.id,
              amount: 5000,
              lines: [Line(groc.id, 5000)],
            ),
          ),
          throwsArgumentError,
        );

        // Valid income accepted.
        await db.save(
          Entry(
            id: 'inc-ok',
            kind: 'income',
            date: DateTime(2024, 5, 1),
            accountId: bank.id,
            amount: 500000,
            lines: [Line(salary.id, 500000)],
          ),
        );
        expect(cycleIncome(await db.load(), DateTime(2024, 5, 1)), 500000);

        // E12: valid split edited to unbalanced / zero-row preserves original rows.
        await db.save(
          Entry(
            id: 'split-e12',
            kind: 'purchase',
            date: DateTime(2024, 5, 2),
            accountId: bank.id,
            amount: 245000,
            lines: [
              Line(groc.id, 160000),
              Line(house.id, 65000),
              Line(care.id, 20000),
            ],
          ),
        );

        await expectLater(
          () => db.save(
            Entry(
              id: 'split-e12',
              kind: 'purchase',
              date: DateTime(2024, 5, 2),
              accountId: bank.id,
              amount: 245000,
              lines: [
                Line(groc.id, 160000),
                Line(house.id, 65000),
                Line(care.id, 19999),
              ],
            ),
          ),
          throwsArgumentError,
        );
        await expectLater(
          () => db.save(
            Entry(
              id: 'split-e12',
              kind: 'purchase',
              date: DateTime(2024, 5, 2),
              accountId: bank.id,
              amount: 2,
              lines: [Line(groc.id, 1), Line(house.id, 1), Line(care.id, 0)],
            ),
          ),
          throwsArgumentError,
        );

        ledger = await db.load();
        final intact = ledger.entries.firstWhere((e) => e.id == 'split-e12');
        expect(intact.amount, 245000);
        expect(intact.lines.map((l) => l.amount).toList(), [
          160000,
          65000,
          20000,
        ]);
      },
    );

    test(
      'correction events adjust balance without affecting spend or income',
      () async {
        await db.setup('HDFC Bank', 'bank', 100000, 1);
        var ledger = await db.load();
        final bank = ledger.accounts.single;

        await db.save(
          Entry(
            id: 'corr-1',
            kind: 'correction',
            date: DateTime(2024, 5, 3),
            accountId: bank.id,
            amount: -2500,
            note: 'Bank fee adjustment',
          ),
        );

        ledger = await db.load();
        expect(ledger.balance(bank.id), 97500);
        expect(cycleSpend(ledger, DateTime(2024, 5, 1)), 0);
        expect(cycleIncome(ledger, DateTime(2024, 5, 1)), 0);
      },
    );
  });

  group('Accounts, categories, reorder, budget, prefs, anchor, reset', () {
    test(
      'account create/edit/archive/default preserves archived balance in owned',
      () async {
        await db.setup('HDFC', 'bank', 50000, 1);
        await db.account(null, 'Cash', 'cash', opening: 10000, isDefault: true);

        var ledger = await db.load();
        final hdfc = ledger.accounts.firstWhere((a) => a.name == 'HDFC');
        final cash = ledger.accounts.firstWhere((a) => a.name == 'Cash');
        expect(cash.isDefault, isTrue);
        expect(hdfc.isDefault, isFalse);

        await db.account(hdfc.id, 'HDFC Old', 'bank', archived: true);
        ledger = await db.load();
        final updated = ledger.accounts.firstWhere((a) => a.id == hdfc.id);
        expect(updated.name, 'HDFC Old');
        expect(updated.archived, isTrue);
        expect(ledger.balance(hdfc.id), 50000);
        expect(ledger.owned, 60000);
      },
    );

    test(
      'category CRUD, reorder, duplicate protection, system & kind guards',
      () async {
        await db.setup('HDFC', 'bank', 100000, 1);
        var ledger = await db.load();
        final bank = ledger.accounts.single;
        final sysCat = ledger.categories.firstWhere(
          (c) => c.system && c.kind == 'expense',
        );
        final groc = categoryNamed(ledger, 'Groceries', 'expense');
        final dining = categoryNamed(ledger, 'Dining', 'expense');

        // Duplicate active name rejected (case-insensitive).
        await expectLater(
          () => db.category(null, 'groceries', 'expense', 'shopping_basket'),
          throwsArgumentError,
        );

        // System category cannot be archived.
        await expectLater(
          () => db.category(
            sysCat.id,
            sysCat.name,
            sysCat.kind,
            sysCat.icon,
            archived: true,
          ),
          throwsStateError,
        );

        // Create & reorder.
        await db.category(null, 'Pets', 'expense', 'pets');
        ledger = await db.load();
        final pets = categoryNamed(ledger, 'Pets', 'expense');
        await db.reorder([pets.id, dining.id, groc.id]);

        ledger = await db.load();
        final firstThree = ledger.categories
            .where((c) => c.kind == 'expense')
            .take(3)
            .map((c) => c.id)
            .toList();
        expect(firstThree, [pets.id, dining.id, groc.id]);

        // Kind flip rejected once referenced by an allocation.
        await db.save(
          Entry(
            id: 'p-pet',
            kind: 'purchase',
            date: DateTime(2024, 5, 1),
            accountId: bank.id,
            amount: 5000,
            lines: [Line(pets.id, 5000)],
          ),
        );
        await expectLater(
          () => db.category(pets.id, 'Pets', 'income', 'pets'),
          throwsStateError,
        );

        // Archiving preserves historical allocation.
        await db.category(pets.id, 'Pets', 'expense', 'pets', archived: true);
        ledger = await db.load();
        expect(
          ledger.categories.firstWhere((c) => c.id == pets.id).archived,
          isTrue,
        );
        expect(
          ledger.entries
              .firstWhere((e) => e.id == 'p-pet')
              .lines
              .single
              .categoryId,
          pets.id,
        );
      },
    );

    test(
      'budget upsert (E07), setAnchor, preferences, integrity_check, reset',
      () async {
        await db.setup('HDFC', 'bank', 0, 31);
        var ledger = await db.load();
        final groc = categoryNamed(ledger, 'Groceries', 'expense');
        final house = categoryNamed(ledger, 'Household', 'expense');

        final jan31 = DateTime(2024, 1, 31);
        await db.budget(jan31, 800000, {groc.id: 300000, house.id: 200000});

        final cycleRow = await db
            .customSelect(
              'SELECT start_date, end_date, total_limit_minor FROM budget_cycles;',
            )
            .getSingle();
        expect(cycleRow.read<String>('start_date'), '2024-01-31');
        expect(cycleRow.read<String>('end_date'), '2024-02-29');
        expect(cycleRow.read<int>('total_limit_minor'), 800000);

        ledger = await db.load();
        expect(ledger.limit(jan31), 800000);
        expect(ledger.limit(jan31, groc.id), 300000);
        expect(ledger.limit(jan31, house.id), 200000);

        await db.budget(jan31, 900000, {groc.id: 350000});
        ledger = await db.load();
        expect(ledger.limit(jan31), 900000);
        expect(ledger.limit(jan31, groc.id), 350000);
        expect(ledger.limit(jan31, house.id), 0);

        await db.setAnchor(15);
        expect((await db.load()).limit(DateTime(2024, 1, 15)), 900000);
        await db.preferences({'theme_mode': 'dark', 'hide_amounts': '1'});
        await db.preferences({'theme_mode': 'light'});
        ledger = await db.load();
        expect(ledger.anchor, 15);
        expect(ledger.prefs, {'hide_amounts': '1', 'theme_mode': 'light'});

        // DB integrity checks pass.
        final integrity = await db
            .customSelect('PRAGMA integrity_check;')
            .getSingle();
        expect(integrity.read<String>('integrity_check'), 'ok');
        final fkCheck = await db
            .customSelect('PRAGMA foreign_key_check;')
            .get();
        expect(fkCheck, isEmpty);

        // Reset clears user data and preserves schema_meta.
        await db.reset();
        ledger = await db.load();
        expect(ledger.accounts, isEmpty);
        expect(ledger.categories, isEmpty);
        expect(ledger.entries, isEmpty);
        expect(ledger.prefs, isEmpty);
        final meta = await db
            .customSelect('SELECT key, value FROM schema_meta ORDER BY key;')
            .get();
        expect(meta.length, 2);
      },
    );
  });
}

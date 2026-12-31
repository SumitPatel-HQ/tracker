/// Simplified V1.0 Drift SQLite ledger database (`schemaVersion = 1`).
///
/// Implements the 10-table, 5-index schema from `docs/DATABASE.md` using
/// custom SQL on `GeneratedDatabase` (no `build_runner` code generation
/// required) with a caller-supplied [QueryExecutor].
library;

import 'package:drift/drift.dart';

import '../../domain/ledger.dart';

/// Default seeded V1.0 categories (`name`, `kind`, `iconKey`, `colorHex`, `isSystem`).
const List<({String name, String kind, String icon, String color, bool system})>
_seedCategories = [
  (
    name: 'Groceries',
    kind: 'expense',
    icon: 'shopping_basket',
    color: '#4d6450',
    system: false,
  ),
  (
    name: 'Dining',
    kind: 'expense',
    icon: 'restaurant',
    color: '#7e5700',
    system: false,
  ),
  (
    name: 'Transport',
    kind: 'expense',
    icon: 'directions_bus',
    color: '#4a6b6e',
    system: false,
  ),
  (
    name: 'Household',
    kind: 'expense',
    icon: 'home',
    color: '#5c6f52',
    system: false,
  ),
  (
    name: 'Bills',
    kind: 'expense',
    icon: 'receipt_long',
    color: '#6b5d4d',
    system: false,
  ),
  (
    name: 'Personal Care',
    kind: 'expense',
    icon: 'spa',
    color: '#8fa891',
    system: false,
  ),
  (
    name: 'Health',
    kind: 'expense',
    icon: 'medical_services',
    color: '#4d6450',
    system: false,
  ),
  (
    name: 'Shopping',
    kind: 'expense',
    icon: 'shopping_bag',
    color: '#7e5700',
    system: false,
  ),
  (
    name: 'Uncategorized',
    kind: 'expense',
    icon: 'label_outline',
    color: '#434842',
    system: true,
  ),
  (
    name: 'Salary',
    kind: 'income',
    icon: 'payments',
    color: '#4d6450',
    system: false,
  ),
  (
    name: 'Freelance',
    kind: 'income',
    icon: 'work',
    color: '#5c6f52',
    system: false,
  ),
  (
    name: 'Gift',
    kind: 'income',
    icon: 'card_giftcard',
    color: '#7e5700',
    system: false,
  ),
  (
    name: 'Other Income',
    kind: 'income',
    icon: 'account_balance_wallet',
    color: '#8fa891',
    system: true,
  ),
];

/// Palette-validated calm sage/amber tokens for newly created categories.
const List<String> _categoryPalette = <String>[
  '#4d6450',
  '#7e5700',
  '#5c6f52',
  '#4a6b6e',
  '#6b5d4d',
  '#8fa891',
  '#434842',
];

/// Drift database implementing the simplified V1.0 Mindful Spend schema.
class LedgerDb extends GeneratedDatabase {
  LedgerDb(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await _createSchemaV1();
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON;');
    },
  );

  Future<void> _createSchemaV1() async {
    await customStatement('''
      CREATE TABLE ledgers (
        id TEXT PRIMARY KEY NOT NULL,
        name TEXT NOT NULL,
        currency_code TEXT NOT NULL,
        minor_unit_scale INTEGER NOT NULL DEFAULT 2,
        cycle_anchor_day INTEGER NOT NULL CHECK(cycle_anchor_day BETWEEN 1 AND 31),
        created_at_utc INTEGER NOT NULL
      );
    ''');

    await customStatement('''
      CREATE TABLE accounts (
        id TEXT PRIMARY KEY NOT NULL,
        ledger_id TEXT NOT NULL REFERENCES ledgers(id),
        name TEXT NOT NULL,
        kind TEXT NOT NULL CHECK(kind IN ('bank','cash')),
        is_default INTEGER NOT NULL DEFAULT 0 CHECK(is_default IN (0,1)),
        is_archived INTEGER NOT NULL DEFAULT 0 CHECK(is_archived IN (0,1)),
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at_utc INTEGER NOT NULL
      );
    ''');

    await customStatement('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY NOT NULL,
        ledger_id TEXT NOT NULL REFERENCES ledgers(id),
        name TEXT NOT NULL,
        kind TEXT NOT NULL CHECK(kind IN ('expense','income')),
        icon_key TEXT NOT NULL,
        color_hex TEXT NOT NULL,
        is_system INTEGER NOT NULL DEFAULT 0 CHECK(is_system IN (0,1)),
        is_archived INTEGER NOT NULL DEFAULT 0 CHECK(is_archived IN (0,1)),
        sort_order INTEGER NOT NULL DEFAULT 0
      );
    ''');

    await customStatement('''
      CREATE TABLE events (
        id TEXT PRIMARY KEY NOT NULL,
        ledger_id TEXT NOT NULL REFERENCES ledgers(id),
        kind TEXT NOT NULL CHECK(kind IN ('opening','purchase','income','transfer','correction')),
        status TEXT NOT NULL DEFAULT 'posted' CHECK(status IN ('posted','voided')),
        effective_local_date TEXT NOT NULL,
        created_at_utc INTEGER NOT NULL,
        updated_at_utc INTEGER NOT NULL,
        merchant TEXT,
        note TEXT,
        idempotency_key TEXT NOT NULL UNIQUE,
        payment_method TEXT,
        voided_at_utc INTEGER
      );
    ''');

    await customStatement('''
      CREATE TABLE postings (
        id TEXT PRIMARY KEY NOT NULL,
        event_id TEXT NOT NULL REFERENCES events(id),
        account_id TEXT NOT NULL REFERENCES accounts(id),
        amount_minor INTEGER NOT NULL CHECK(amount_minor != 0)
      );
    ''');

    await customStatement('''
      CREATE TABLE allocations (
        id TEXT PRIMARY KEY NOT NULL,
        event_id TEXT NOT NULL REFERENCES events(id),
        category_id TEXT NOT NULL REFERENCES categories(id),
        amount_minor INTEGER NOT NULL CHECK(amount_minor > 0),
        sort_order INTEGER NOT NULL DEFAULT 0,
        line_note TEXT
      );
    ''');

    await customStatement('''
      CREATE TABLE budget_cycles (
        id TEXT PRIMARY KEY NOT NULL,
        ledger_id TEXT NOT NULL REFERENCES ledgers(id),
        start_date TEXT NOT NULL,
        end_date TEXT NOT NULL,
        total_limit_minor INTEGER NOT NULL CHECK(total_limit_minor >= 0),
        UNIQUE(ledger_id, start_date)
      );
    ''');

    await customStatement('''
      CREATE TABLE category_caps (
        id TEXT PRIMARY KEY NOT NULL,
        budget_cycle_id TEXT NOT NULL REFERENCES budget_cycles(id),
        category_id TEXT NOT NULL REFERENCES categories(id),
        cap_minor INTEGER NOT NULL CHECK(cap_minor >= 0),
        UNIQUE(budget_cycle_id, category_id)
      );
    ''');

    await customStatement('''
      CREATE TABLE app_preferences (
        key TEXT PRIMARY KEY NOT NULL,
        value TEXT NOT NULL
      );
    ''');

    await customStatement('''
      CREATE TABLE schema_meta (
        key TEXT PRIMARY KEY NOT NULL,
        value TEXT NOT NULL
      );
    ''');

    // Exactly 5 V1.0 indexes per docs/DATABASE.md §3.
    await customStatement(
      'CREATE INDEX idx_events_ledger_date '
      'ON events(ledger_id, status, effective_local_date DESC);',
    );
    await customStatement(
      'CREATE INDEX idx_postings_account ON postings(account_id, event_id);',
    );
    await customStatement(
      'CREATE INDEX idx_postings_event ON postings(event_id);',
    );
    await customStatement(
      'CREATE INDEX idx_alloc_event ON allocations(event_id, sort_order);',
    );
    await customStatement(
      'CREATE INDEX idx_alloc_category ON allocations(category_id, event_id);',
    );

    await customInsert(
      'INSERT INTO schema_meta (key, value) VALUES (?, ?), (?, ?);',
      variables: [
        Variable.withString('schema_version'),
        Variable.withString('1'),
        Variable.withString('export_format_version'),
        Variable.withString('1'),
      ],
    );
  }

  /// Loads the current posted [Ledger] snapshot. Returns an empty [Ledger]
  /// before [setup] has been called.
  Future<Ledger> load() => transaction(_snapshot);

  // Bound both sides independently so every filtered subtotal and account
  // balance fits SQLite's integer range, including after a later Undo.
  Future<void> checkTotals() async {
    try {
      await customSelect(
        'SELECT SUM(CASE WHEN amount_minor>0 THEN amount_minor ELSE 0 END), '
        'SUM(CASE WHEN amount_minor<0 THEN -amount_minor ELSE 0 END) FROM postings',
      ).getSingle();
    } catch (_) {
      throw const FormatException(
        'The ledger total exceeds the supported range.',
      );
    }
  }

  Future<Ledger> _snapshot() async {
    await checkTotals();
    final prefRows = await customSelect(
      'SELECT key, value FROM app_preferences ORDER BY key ASC;',
    ).get();
    final prefs = <String, String>{
      for (final row in prefRows)
        row.read<String>('key'): row.read<String>('value'),
    };

    final ledgerRows = await customSelect(
      'SELECT id, cycle_anchor_day FROM ledgers LIMIT 1;',
    ).get();
    if (ledgerRows.isEmpty) {
      return Ledger(prefs: prefs);
    }

    final ledgerId = ledgerRows.first.read<String>('id');
    final anchor = ledgerRows.first.read<int>('cycle_anchor_day');

    final accountRows = await customSelect(
      'SELECT id, name, kind, is_archived, is_default '
      'FROM accounts WHERE ledger_id = ? '
      'ORDER BY is_archived ASC, sort_order ASC, created_at_utc ASC, name ASC;',
      variables: [Variable.withString(ledgerId)],
    ).get();
    final accounts = [
      for (final row in accountRows)
        Account(
          id: row.read<String>('id'),
          name: row.read<String>('name'),
          kind: row.read<String>('kind'),
          archived: row.read<int>('is_archived') != 0,
          isDefault: row.read<int>('is_default') != 0,
        ),
    ];

    final categoryRows = await customSelect(
      'SELECT id, name, kind, icon_key, is_archived, is_system '
      'FROM categories WHERE ledger_id = ? '
      'ORDER BY kind ASC, is_archived ASC, sort_order ASC, name ASC;',
      variables: [Variable.withString(ledgerId)],
    ).get();
    final categories = [
      for (final row in categoryRows)
        Category(
          id: row.read<String>('id'),
          name: row.read<String>('name'),
          kind: row.read<String>('kind'),
          icon: row.read<String>('icon_key'),
          archived: row.read<int>('is_archived') != 0,
          system: row.read<int>('is_system') != 0,
        ),
    ];

    final eventRows = await customSelect(
      'SELECT id, kind, effective_local_date, merchant, note, payment_method '
      'FROM events WHERE ledger_id = ? AND status = ? '
      'ORDER BY effective_local_date DESC, created_at_utc DESC, id DESC;',
      variables: [Variable.withString(ledgerId), Variable.withString('posted')],
    ).get();

    final entries = <Entry>[];
    if (eventRows.isNotEmpty) {
      final postingRows = await customSelect(
        'SELECT p.event_id, p.account_id, p.amount_minor '
        'FROM postings p '
        'INNER JOIN events e ON e.id = p.event_id '
        'WHERE e.ledger_id = ? AND e.status = ? '
        'ORDER BY p.amount_minor ASC, p.id ASC;',
        variables: [
          Variable.withString(ledgerId),
          Variable.withString('posted'),
        ],
      ).get();

      final postingsByEvent =
          <String, List<({String accountId, int amount})>>{};
      for (final row in postingRows) {
        final eventId = row.read<String>('event_id');
        postingsByEvent.putIfAbsent(eventId, () => []).add((
          accountId: row.read<String>('account_id'),
          amount: row.read<int>('amount_minor'),
        ));
      }

      final allocRows = await customSelect(
        'SELECT a.event_id, a.category_id, a.amount_minor, a.line_note '
        'FROM allocations a '
        'INNER JOIN events e ON e.id = a.event_id '
        'WHERE e.ledger_id = ? AND e.status = ? '
        'ORDER BY a.sort_order ASC, a.id ASC;',
        variables: [
          Variable.withString(ledgerId),
          Variable.withString('posted'),
        ],
      ).get();

      final linesByEvent = <String, List<Line>>{};
      for (final row in allocRows) {
        final eventId = row.read<String>('event_id');
        linesByEvent
            .putIfAbsent(eventId, () => [])
            .add(
              Line(
                row.read<String>('category_id'),
                row.read<int>('amount_minor'),
                row.readNullable<String>('line_note') ?? '',
              ),
            );
      }

      for (final row in eventRows) {
        final id = row.read<String>('id');
        final kind = row.read<String>('kind');
        final date = parseLocalDate(row.read<String>('effective_local_date'));
        final postings = postingsByEvent[id] ?? const [];
        final lines = linesByEvent[id] ?? const <Line>[];
        final merchant = row.readNullable<String>('merchant') ?? '';
        final note = row.readNullable<String>('note') ?? '';
        final method = row.readNullable<String>('payment_method') ?? '';

        switch (kind) {
          case 'purchase':
            if (postings.length != 1 || postings.first.amount >= 0) {
              throw StateError('Corrupt purchase postings for event $id.');
            }
            entries.add(
              Entry(
                id: id,
                kind: kind,
                date: date,
                accountId: postings.first.accountId,
                amount: -postings.first.amount,
                lines: List.unmodifiable(lines),
                merchant: merchant,
                note: note,
                method: method,
              ),
            );
          case 'income':
            if (postings.length != 1 || postings.first.amount <= 0) {
              throw StateError('Corrupt income postings for event $id.');
            }
            entries.add(
              Entry(
                id: id,
                kind: kind,
                date: date,
                accountId: postings.first.accountId,
                amount: postings.first.amount,
                lines: List.unmodifiable(lines),
                merchant: merchant,
                note: note,
                method: method,
              ),
            );
          case 'transfer':
            if (postings.length != 2 ||
                postings[0].amount + postings[1].amount != 0 ||
                postings[0].amount >= 0) {
              throw StateError('Corrupt transfer postings for event $id.');
            }
            // Sorted ascending above: postings[0] is negative (source), postings[1] is positive (destination).
            entries.add(
              Entry(
                id: id,
                kind: kind,
                date: date,
                accountId: postings[0].accountId,
                toId: postings[1].accountId,
                amount: postings[1].amount,
                merchant: merchant,
                note: note,
                method: method,
              ),
            );
          case 'opening':
          case 'correction':
            if (postings.length != 1 || postings.first.amount == 0) {
              throw StateError('Corrupt $kind postings for event $id.');
            }
            entries.add(
              Entry(
                id: id,
                kind: kind,
                date: date,
                accountId: postings.first.accountId,
                amount: postings.first.amount,
                merchant: merchant,
                note: note,
                method: method,
              ),
            );
          default:
            throw StateError('Unsupported event kind $kind for event $id.');
        }
      }
    }

    final cycleRows = await customSelect(
      'SELECT id, start_date, total_limit_minor '
      'FROM budget_cycles WHERE ledger_id = ?;',
      variables: [Variable.withString(ledgerId)],
    ).get();

    final cycleLimits = <String, int>{};
    final cycleIdToStart = <String, String>{};
    for (final row in cycleRows) {
      final cycleId = row.read<String>('id');
      final start = row.read<String>('start_date');
      cycleIdToStart[cycleId] = start;
      cycleLimits[start] = row.read<int>('total_limit_minor');
    }

    final categoryCaps = <String, Map<String, int>>{};
    if (cycleIdToStart.isNotEmpty) {
      final capRows = await customSelect(
        'SELECT c.budget_cycle_id, c.category_id, c.cap_minor '
        'FROM category_caps c '
        'INNER JOIN budget_cycles b ON b.id = c.budget_cycle_id '
        'WHERE b.ledger_id = ?;',
        variables: [Variable.withString(ledgerId)],
      ).get();
      for (final row in capRows) {
        final start = cycleIdToStart[row.read<String>('budget_cycle_id')];
        if (start == null) continue;
        categoryCaps.putIfAbsent(start, () => {})[row.read<String>(
          'category_id',
        )] = row.read<int>(
          'cap_minor',
        );
      }
    }

    return Ledger(
      anchor: anchor,
      accounts: accounts,
      categories: categories,
      entries: entries,
      prefs: prefs,
      cycleLimits: cycleLimits,
      categoryCaps: categoryCaps,
    );
  }

  /// Initializes the single V1.0 ledger, first account, optional opening
  /// balance, and default expense + income categories.
  Future<void> setup(String name, String kind, int opening, int anchor) async {
    final accountName = name.trim();
    if (accountName.isEmpty) {
      throw ArgumentError.value(
        name,
        'name',
        'Account name must not be empty.',
      );
    }
    if (!validAccountKinds.contains(kind)) {
      throw ArgumentError.value(kind, 'kind', 'Must be bank or cash.');
    }
    if (anchor < 1 || anchor > 31) {
      throw ArgumentError.value(anchor, 'anchor', 'Must be between 1 and 31.');
    }

    await transaction(() async {
      final existing = await customSelect(
        'SELECT id FROM ledgers LIMIT 1;',
      ).get();
      if (existing.isNotEmpty) {
        throw StateError('Ledger is already set up.');
      }

      final now = DateTime.now().toUtc().millisecondsSinceEpoch;
      final ledgerId = newId();
      final accountId = newId();

      await customInsert(
        'INSERT INTO ledgers '
        '(id, name, currency_code, minor_unit_scale, cycle_anchor_day, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?);',
        variables: [
          Variable.withString(ledgerId),
          Variable.withString('Mindful Spend'),
          Variable.withString('INR'),
          Variable.withInt(2),
          Variable.withInt(anchor),
          Variable.withInt(now),
        ],
      );

      await customInsert(
        'INSERT INTO accounts '
        '(id, ledger_id, name, kind, is_default, is_archived, sort_order, created_at_utc) '
        'VALUES (?, ?, ?, ?, 1, 0, 0, ?);',
        variables: [
          Variable.withString(accountId),
          Variable.withString(ledgerId),
          Variable.withString(accountName),
          Variable.withString(kind),
          Variable.withInt(now),
        ],
      );

      var expenseOrder = 0;
      var incomeOrder = 0;
      for (final cat in _seedCategories) {
        final order = cat.kind == 'expense' ? expenseOrder++ : incomeOrder++;
        await customInsert(
          'INSERT INTO categories '
          '(id, ledger_id, name, kind, icon_key, color_hex, is_system, is_archived, sort_order) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, 0, ?);',
          variables: [
            Variable.withString(newId()),
            Variable.withString(ledgerId),
            Variable.withString(cat.name),
            Variable.withString(cat.kind),
            Variable.withString(cat.icon),
            Variable.withString(cat.color),
            Variable.withInt(cat.system ? 1 : 0),
            Variable.withInt(order),
          ],
        );
      }

      if (opening != 0) {
        final eventId = newId();
        await customInsert(
          'INSERT INTO events '
          '(id, ledger_id, kind, status, effective_local_date, created_at_utc, updated_at_utc, idempotency_key) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
          variables: [
            Variable.withString(eventId),
            Variable.withString(ledgerId),
            Variable.withString('opening'),
            Variable.withString('posted'),
            Variable.withString(localDateKey(DateTime.now())),
            Variable.withInt(now),
            Variable.withInt(now),
            Variable.withString('opening-$accountId'),
          ],
        );
        await customInsert(
          'INSERT INTO postings (id, event_id, account_id, amount_minor) '
          'VALUES (?, ?, ?, ?);',
          variables: [
            Variable.withString(newId()),
            Variable.withString(eventId),
            Variable.withString(accountId),
            Variable.withInt(opening),
          ],
        );
        await checkTotals();
      }
    });
  }

  /// Atomically inserts or updates an [Entry] with full V1.0 invariant checks.
  Future<void> save(Entry e, {bool edit = false}) async {
    await transaction(() async {
      validateEntry(e);
      final ledgerId = await _requireLedgerId();
      await _requireAccount(ledgerId, e.accountId);
      if (e.toId != null) {
        await _requireAccount(ledgerId, e.toId!);
      }

      if (e.kind == 'purchase' || e.kind == 'income') {
        final expectedKind = e.kind == 'purchase' ? 'expense' : 'income';
        for (final line in e.lines) {
          final catRows = await customSelect(
            'SELECT kind FROM categories WHERE id = ? AND ledger_id = ?;',
            variables: [
              Variable.withString(line.categoryId),
              Variable.withString(ledgerId),
            ],
          ).get();
          if (catRows.isEmpty) {
            throw ArgumentError.value(
              line.categoryId,
              'categoryId',
              'Category does not exist in ledger.',
            );
          }
          final actualKind = catRows.first.read<String>('kind');
          if (actualKind != expectedKind) {
            throw ArgumentError(
              '${e.kind} allocation requires $expectedKind category, got $actualKind.',
            );
          }
        }
      }

      final now = DateTime.now().toUtc().millisecondsSinceEpoch;
      final dateStr = localDateKey(e.date);
      final merchant = _nullableTrimmed(e.merchant);
      final note = _nullableTrimmed(e.note);
      final method = _nullableTrimmed(e.method);

      final existing = await customSelect(
        'SELECT ledger_id, kind, status FROM events WHERE id = ?;',
        variables: [Variable.withString(e.id)],
      ).get();

      if (edit &&
          (existing.isEmpty ||
              existing.single.data['status'] != 'posted' ||
              existing.single.data['kind'] != e.kind)) {
        throw StateError('Transaction no longer editable');
      }
      if (!edit && existing.isNotEmpty) return;
      if (e.kind == 'opening') {
        final other = await customSelect(
          "SELECT 1 FROM postings p JOIN events e ON e.id=p.event_id WHERE e.kind='opening' AND p.account_id=? AND e.id<>?",
          variables: [
            Variable.withString(e.accountId),
            Variable.withString(e.id),
          ],
        ).get();
        if (other.isNotEmpty) {
          throw StateError('Use a correction for an existing account');
        }
      }
      if (existing.isEmpty) {
        await customInsert(
          'INSERT INTO events '
          '(id, ledger_id, kind, status, effective_local_date, created_at_utc, updated_at_utc, merchant, note, idempotency_key, payment_method) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
          variables: [
            Variable.withString(e.id),
            Variable.withString(ledgerId),
            Variable.withString(e.kind),
            Variable.withString('posted'),
            Variable.withString(dateStr),
            Variable.withInt(now),
            Variable.withInt(now),
            Variable<String>(merchant),
            Variable<String>(note),
            Variable.withString(e.id),
            Variable<String>(method),
          ],
        );
      } else {
        if (existing.first.read<String>('ledger_id') != ledgerId) {
          throw StateError('Event ${e.id} belongs to a different ledger.');
        }
        await customUpdate(
          'UPDATE events SET kind = ?, effective_local_date = ?, updated_at_utc = ?, '
          'merchant = ?, note = ?, payment_method = ? WHERE id = ?;',
          variables: [
            Variable.withString(e.kind),
            Variable.withString(dateStr),
            Variable.withInt(now),
            Variable<String>(merchant),
            Variable<String>(note),
            Variable<String>(method),
            Variable.withString(e.id),
          ],
        );
        await customStatement('DELETE FROM postings WHERE event_id = ?;', [
          e.id,
        ]);
        await customStatement('DELETE FROM allocations WHERE event_id = ?;', [
          e.id,
        ]);
      }

      switch (e.kind) {
        case 'purchase':
          await _insertPosting(e.id, e.accountId, -e.amount);
          await _insertAllocations(e.id, e.lines);
        case 'income':
          await _insertPosting(e.id, e.accountId, e.amount);
          await _insertAllocations(e.id, e.lines);
        case 'transfer':
          await _insertPosting(e.id, e.accountId, -e.amount);
          await _insertPosting(e.id, e.toId!, e.amount);
        case 'opening':
        case 'correction':
          await _insertPosting(e.id, e.accountId, e.amount);
      }
      await checkTotals();
    });
  }

  /// Atomically toggles an event between `'voided'` and `'posted'` (`RULE-007`).
  Future<void> voidEvent(String id, bool voided) async {
    await transaction(() async {
      final ledgerId = await _requireLedgerId();
      final existing = await customSelect(
        'SELECT id FROM events WHERE id = ? AND ledger_id = ?;',
        variables: [Variable.withString(id), Variable.withString(ledgerId)],
      ).get();
      if (existing.isEmpty) {
        throw StateError('Event not found: $id');
      }

      final now = DateTime.now().toUtc().millisecondsSinceEpoch;
      await customUpdate(
        'UPDATE events SET status = ?, voided_at_utc = ?, updated_at_utc = ? '
        'WHERE id = ? AND ledger_id = ?;',
        variables: [
          Variable.withString(voided ? 'voided' : 'posted'),
          Variable<int>(voided ? now : null),
          Variable.withInt(now),
          Variable.withString(id),
          Variable.withString(ledgerId),
        ],
      );
    });
  }

  /// Creates (`id == null`) or updates an account. Never hard-deletes.
  Future<void> account(
    String? id,
    String name,
    String kind, {
    int opening = 0,
    bool archived = false,
    bool isDefault = false,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(
        name,
        'name',
        'Account name must not be empty.',
      );
    }
    if (!validAccountKinds.contains(kind)) {
      throw ArgumentError.value(kind, 'kind', 'Must be bank or cash.');
    }

    await transaction(() async {
      final ledgerId = await _requireLedgerId();
      final now = DateTime.now().toUtc().millisecondsSinceEpoch;

      if (isDefault) {
        await customUpdate(
          'UPDATE accounts SET is_default = 0 WHERE ledger_id = ?;',
          variables: [Variable.withString(ledgerId)],
        );
      }

      if (id == null) {
        final orderRow = await customSelect(
          'SELECT COALESCE(MAX(sort_order), -1) AS max_order '
          'FROM accounts WHERE ledger_id = ?;',
          variables: [Variable.withString(ledgerId)],
        ).getSingle();
        final nextOrder = orderRow.read<int>('max_order') + 1;
        final accountId = newId();

        await customInsert(
          'INSERT INTO accounts '
          '(id, ledger_id, name, kind, is_default, is_archived, sort_order, created_at_utc) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
          variables: [
            Variable.withString(accountId),
            Variable.withString(ledgerId),
            Variable.withString(trimmed),
            Variable.withString(kind),
            Variable.withInt(isDefault ? 1 : 0),
            Variable.withInt(archived ? 1 : 0),
            Variable.withInt(nextOrder),
            Variable.withInt(now),
          ],
        );

        if (opening != 0) {
          await _upsertOpeningEvent(ledgerId, accountId, opening, now);
        }
      } else {
        await _requireAccount(ledgerId, id);
        await customUpdate(
          'UPDATE accounts SET name = ?, kind = ?, is_archived = ?, is_default = ? '
          'WHERE id = ? AND ledger_id = ?;',
          variables: [
            Variable.withString(trimmed),
            Variable.withString(kind),
            Variable.withInt(archived ? 1 : 0),
            Variable.withInt(isDefault ? 1 : 0),
            Variable.withString(id),
            Variable.withString(ledgerId),
          ],
        );
        if (opening != 0) {
          await _upsertOpeningEvent(ledgerId, id, opening, now);
        }
      }
      await checkTotals();
    });
  }

  /// Creates (`id == null`) or updates a category. Never hard-deletes.
  Future<void> category(
    String? id,
    String name,
    String kind,
    String icon, {
    bool archived = false,
  }) async {
    final trimmedName = name.trim();
    final trimmedIcon = icon.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError.value(
        name,
        'name',
        'Category name must not be empty.',
      );
    }
    if (!validCategoryKinds.contains(kind)) {
      throw ArgumentError.value(kind, 'kind', 'Must be expense or income.');
    }
    if (trimmedIcon.isEmpty) {
      throw ArgumentError.value(
        icon,
        'icon',
        'Category icon must not be empty.',
      );
    }

    await transaction(() async {
      final ledgerId = await _requireLedgerId();

      if (!archived) {
        final dupRows = await customSelect(
          'SELECT id FROM categories '
          'WHERE ledger_id = ? AND is_archived = 0 AND LOWER(name) = LOWER(?) '
          'AND id != ?;',
          variables: [
            Variable.withString(ledgerId),
            Variable.withString(trimmedName),
            Variable.withString(id ?? ''),
          ],
        ).get();
        if (dupRows.isNotEmpty) {
          throw ArgumentError(
            'An active category named "$trimmedName" already exists.',
          );
        }
      }

      if (id == null) {
        final orderRow = await customSelect(
          'SELECT COALESCE(MAX(sort_order), -1) AS max_order, COUNT(*) AS cnt '
          'FROM categories WHERE ledger_id = ? AND kind = ?;',
          variables: [Variable.withString(ledgerId), Variable.withString(kind)],
        ).getSingle();
        final nextOrder = orderRow.read<int>('max_order') + 1;
        final color =
            _categoryPalette[orderRow.read<int>('cnt') %
                _categoryPalette.length];

        await customInsert(
          'INSERT INTO categories '
          '(id, ledger_id, name, kind, icon_key, color_hex, is_system, is_archived, sort_order) '
          'VALUES (?, ?, ?, ?, ?, ?, 0, ?, ?);',
          variables: [
            Variable.withString(newId()),
            Variable.withString(ledgerId),
            Variable.withString(trimmedName),
            Variable.withString(kind),
            Variable.withString(trimmedIcon),
            Variable.withString(color),
            Variable.withInt(archived ? 1 : 0),
            Variable.withInt(nextOrder),
          ],
        );
      } else {
        final rows = await customSelect(
          'SELECT kind, is_system FROM categories WHERE id = ? AND ledger_id = ?;',
          variables: [Variable.withString(id), Variable.withString(ledgerId)],
        ).get();
        if (rows.isEmpty) {
          throw StateError('Category not found: $id');
        }
        final existingKind = rows.first.read<String>('kind');
        final isSystem = rows.first.read<int>('is_system') != 0;

        if (isSystem && archived) {
          throw StateError('Cannot archive built-in system category.');
        }
        if (existingKind != kind) {
          final allocCount = await customSelect(
            'SELECT COUNT(*) AS cnt FROM allocations WHERE category_id = ?;',
            variables: [Variable.withString(id)],
          ).getSingle();
          if (allocCount.read<int>('cnt') > 0) {
            throw StateError(
              'Cannot change kind of a category referenced by allocations.',
            );
          }
        }

        await customUpdate(
          'UPDATE categories SET name = ?, kind = ?, icon_key = ?, is_archived = ? '
          'WHERE id = ? AND ledger_id = ?;',
          variables: [
            Variable.withString(trimmedName),
            Variable.withString(kind),
            Variable.withString(trimmedIcon),
            Variable.withInt(archived ? 1 : 0),
            Variable.withString(id),
            Variable.withString(ledgerId),
          ],
        );
      }
    });
  }

  /// Updates `sort_order` of the specified categories in the given order.
  Future<void> reorder(List<String> ids) async {
    if (ids.toSet().length != ids.length) {
      throw ArgumentError('Category reorder list must not contain duplicates.');
    }

    await transaction(() async {
      final ledgerId = await _requireLedgerId();
      for (var i = 0; i < ids.length; i++) {
        await customUpdate(
          'UPDATE categories SET sort_order = ? WHERE ledger_id = ? AND id = ?;',
          variables: [
            Variable.withInt(i),
            Variable.withString(ledgerId),
            Variable.withString(ids[i]),
          ],
        );
      }
    });
  }

  /// Sets the total limit and optional category caps for the cycle at [start].
  ///
  /// Category caps constrain the same spending pool as [total] (`E07`).
  Future<void> budget(DateTime start, int total, Map<String, int> caps) async {
    if (total < 0) {
      throw ArgumentError.value(
        total,
        'total',
        'Budget limit must be non-negative.',
      );
    }
    for (final entry in caps.entries) {
      if (entry.value < 0) {
        throw ArgumentError.value(
          entry.value,
          'caps[${entry.key}]',
          'Category cap must be non-negative.',
        );
      }
    }

    await transaction(() async {
      final ledgerRow = await customSelect(
        'SELECT id, cycle_anchor_day FROM ledgers LIMIT 1;',
      ).get();
      if (ledgerRow.isEmpty) {
        throw StateError('Ledger has not been set up.');
      }
      final ledgerId = ledgerRow.first.read<String>('id');
      final anchor = ledgerRow.first.read<int>('cycle_anchor_day');

      final startDate = DateTime(start.year, start.month, start.day);
      if (cycleStart(startDate, anchor) != startDate) {
        throw ArgumentError('Invalid cycle start');
      }
      final endDate = shiftCycle(startDate, anchor, 1);
      final startKey = localDateKey(startDate);
      final endKey = localDateKey(endDate);

      final existingCycle = await customSelect(
        'SELECT id FROM budget_cycles WHERE ledger_id = ? AND start_date = ?;',
        variables: [
          Variable.withString(ledgerId),
          Variable.withString(startKey),
        ],
      ).get();

      final String cycleId;
      if (existingCycle.isEmpty) {
        cycleId = newId();
        await customInsert(
          'INSERT INTO budget_cycles '
          '(id, ledger_id, start_date, end_date, total_limit_minor) '
          'VALUES (?, ?, ?, ?, ?);',
          variables: [
            Variable.withString(cycleId),
            Variable.withString(ledgerId),
            Variable.withString(startKey),
            Variable.withString(endKey),
            Variable.withInt(total),
          ],
        );
      } else {
        cycleId = existingCycle.first.read<String>('id');
        await customUpdate(
          'UPDATE budget_cycles SET end_date = ?, total_limit_minor = ? WHERE id = ?;',
          variables: [
            Variable.withString(endKey),
            Variable.withInt(total),
            Variable.withString(cycleId),
          ],
        );
      }

      await customStatement(
        'DELETE FROM category_caps WHERE budget_cycle_id = ?;',
        [cycleId],
      );

      for (final cap in caps.entries) {
        final catRows = await customSelect(
          'SELECT id FROM categories WHERE id = ? AND ledger_id = ?;',
          variables: [
            Variable.withString(cap.key),
            Variable.withString(ledgerId),
          ],
        ).get();
        if (catRows.isEmpty) {
          throw ArgumentError.value(
            cap.key,
            'caps',
            'Category does not exist in ledger.',
          );
        }
        await customInsert(
          'INSERT INTO category_caps (id, budget_cycle_id, category_id, cap_minor) '
          'VALUES (?, ?, ?, ?);',
          variables: [
            Variable.withString(newId()),
            Variable.withString(cycleId),
            Variable.withString(cap.key),
            Variable.withInt(cap.value),
          ],
        );
      }
    });
  }

  /// Upserts non-sensitive key/value preferences (never store secrets/DEKs here).
  Future<void> preferences(Map<String, String> values) async {
    await transaction(() async {
      for (final entry in values.entries) {
        await customInsert(
          'INSERT INTO app_preferences (key, value) VALUES (?, ?) '
          'ON CONFLICT(key) DO UPDATE SET value = excluded.value;',
          variables: [
            Variable.withString(entry.key),
            Variable.withString(entry.value),
          ],
        );
      }
    });
  }

  /// Updates the ledger's original budget cycle anchor day (`1..31`).
  Future<void> setAnchor(int day) async {
    if (day < 1 || day > 31) {
      throw ArgumentError.value(
        day,
        'day',
        'Anchor day must be between 1 and 31.',
      );
    }
    await transaction(() async {
      final ledgerId = await _requireLedgerId();
      final cycles = await customSelect(
        'SELECT id,start_date FROM budget_cycles',
      ).get();
      for (final row in cycles) {
        final old = parseLocalDate(row.read<String>('start_date'));
        final start = cycleStart(DateTime(old.year, old.month + 1, 0), day);
        await customStatement(
          'UPDATE budget_cycles SET start_date=?,end_date=? WHERE id=?',
          [
            localDateKey(start),
            localDateKey(shiftCycle(start, day, 1)),
            row.read<String>('id'),
          ],
        );
      }
      await customUpdate(
        'UPDATE ledgers SET cycle_anchor_day = ? WHERE id = ?;',
        variables: [Variable.withInt(day), Variable.withString(ledgerId)],
      );
    });
  }

  /// Clears all user ledger data and preferences while preserving `schema_meta`.
  Future<void> reset() async {
    await transaction(() async {
      await customStatement('DELETE FROM category_caps;');
      await customStatement('DELETE FROM budget_cycles;');
      await customStatement('DELETE FROM allocations;');
      await customStatement('DELETE FROM postings;');
      await customStatement('DELETE FROM events;');
      await customStatement('DELETE FROM categories;');
      await customStatement('DELETE FROM accounts;');
      await customStatement('DELETE FROM ledgers;');
      await customStatement('DELETE FROM app_preferences;');
    });
  }

  Future<String> _requireLedgerId() async {
    final rows = await customSelect('SELECT id FROM ledgers LIMIT 1;').get();
    if (rows.isEmpty) {
      throw StateError('Ledger has not been set up.');
    }
    return rows.first.read<String>('id');
  }

  Future<void> _requireAccount(String ledgerId, String accountId) async {
    final rows = await customSelect(
      'SELECT id FROM accounts WHERE id = ? AND ledger_id = ?;',
      variables: [
        Variable.withString(accountId),
        Variable.withString(ledgerId),
      ],
    ).get();
    if (rows.isEmpty) {
      throw ArgumentError.value(
        accountId,
        'accountId',
        'Account does not exist in ledger.',
      );
    }
  }

  Future<void> _insertPosting(
    String eventId,
    String accountId,
    int amountMinor,
  ) {
    return customInsert(
      'INSERT INTO postings (id, event_id, account_id, amount_minor) '
      'VALUES (?, ?, ?, ?);',
      variables: [
        Variable.withString(newId()),
        Variable.withString(eventId),
        Variable.withString(accountId),
        Variable.withInt(amountMinor),
      ],
    );
  }

  Future<void> _insertAllocations(String eventId, List<Line> lines) async {
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      await customInsert(
        'INSERT INTO allocations '
        '(id, event_id, category_id, amount_minor, sort_order, line_note) '
        'VALUES (?, ?, ?, ?, ?, ?);',
        variables: [
          Variable.withString(newId()),
          Variable.withString(eventId),
          Variable.withString(line.categoryId),
          Variable.withInt(line.amount),
          Variable.withInt(i),
          Variable<String>(_nullableTrimmed(line.note)),
        ],
      );
    }
  }

  Future<void> _upsertOpeningEvent(
    String ledgerId,
    String accountId,
    int opening,
    int now,
  ) async {
    final existing = await customSelect(
      'SELECT e.id FROM events e '
      'INNER JOIN postings p ON p.event_id = e.id '
      'WHERE e.ledger_id = ? AND e.kind = ? AND p.account_id = ? '
      'LIMIT 1;',
      variables: [
        Variable.withString(ledgerId),
        Variable.withString('opening'),
        Variable.withString(accountId),
      ],
    ).get();

    if (existing.isEmpty) {
      final eventId = newId();
      await customInsert(
        'INSERT INTO events '
        '(id, ledger_id, kind, status, effective_local_date, created_at_utc, updated_at_utc, idempotency_key) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
        variables: [
          Variable.withString(eventId),
          Variable.withString(ledgerId),
          Variable.withString('opening'),
          Variable.withString('posted'),
          Variable.withString(localDateKey(DateTime.now())),
          Variable.withInt(now),
          Variable.withInt(now),
          Variable.withString('opening-$accountId'),
        ],
      );
      await _insertPosting(eventId, accountId, opening);
    } else {
      final eventId = existing.first.read<String>('id');
      await customUpdate(
        'UPDATE events SET updated_at_utc = ? WHERE id = ?;',
        variables: [Variable.withInt(now), Variable.withString(eventId)],
      );
      await customUpdate(
        'UPDATE postings SET amount_minor = ? WHERE event_id = ? AND account_id = ?;',
        variables: [
          Variable.withInt(opening),
          Variable.withString(eventId),
          Variable.withString(accountId),
        ],
      );
    }
  }

  String? _nullableTrimmed(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

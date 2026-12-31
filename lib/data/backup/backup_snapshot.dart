/// Lossless, validated V1.0 ledger snapshot export/import for all 10 tables.
///
/// Follows `docs/DATABASE.md` (`schemaVersion = 1`) and `docs/FINANCIAL_LOGIC.md`:
/// strictly integer minor units, foreign-key validation, and full per-event
/// accounting invariants (including voided events). Never writes plaintext to
/// disk and never includes user data in error messages.
library;

import 'package:drift/drift.dart';

import '../../domain/ledger.dart';
import '../db/ledger_db.dart';
import 'backup_crypto.dart';

const int _exportFormatVersionV1 = 1;
const int _schemaVersionV1 = 1;

const Set<String> _validEventStatuses = <String>{'posted', 'voided'};

/// Exports a consistent snapshot of all 10 V1.0 tables from [db] as a
/// JSON-serializable map.
Future<Map<String, Object?>> exportLedgerSnapshot(LedgerDb db) async {
  return db.transaction(() async {
    Future<List<Map<String, Object?>>> dump(
      String sql,
      List<String> columns,
    ) async {
      final rows = await db.customSelect(sql).get();
      return <Map<String, Object?>>[
        for (final row in rows)
          <String, Object?>{for (final col in columns) col: row.data[col]},
      ];
    }

    final tables = <String, Object?>{
      'ledgers': await dump(
        'SELECT id, name, currency_code, minor_unit_scale, cycle_anchor_day, created_at_utc '
        'FROM ledgers ORDER BY id ASC;',
        const [
          'id',
          'name',
          'currency_code',
          'minor_unit_scale',
          'cycle_anchor_day',
          'created_at_utc',
        ],
      ),
      'accounts': await dump(
        'SELECT id, ledger_id, name, kind, is_default, is_archived, sort_order, created_at_utc '
        'FROM accounts ORDER BY ledger_id ASC, sort_order ASC, id ASC;',
        const [
          'id',
          'ledger_id',
          'name',
          'kind',
          'is_default',
          'is_archived',
          'sort_order',
          'created_at_utc',
        ],
      ),
      'categories': await dump(
        'SELECT id, ledger_id, name, kind, icon_key, color_hex, is_system, is_archived, sort_order '
        'FROM categories ORDER BY ledger_id ASC, kind ASC, sort_order ASC, id ASC;',
        const [
          'id',
          'ledger_id',
          'name',
          'kind',
          'icon_key',
          'color_hex',
          'is_system',
          'is_archived',
          'sort_order',
        ],
      ),
      'events': await dump(
        'SELECT id, ledger_id, kind, status, effective_local_date, created_at_utc, updated_at_utc, '
        'merchant, note, idempotency_key, payment_method, voided_at_utc '
        'FROM events ORDER BY id ASC;',
        const [
          'id',
          'ledger_id',
          'kind',
          'status',
          'effective_local_date',
          'created_at_utc',
          'updated_at_utc',
          'merchant',
          'note',
          'idempotency_key',
          'payment_method',
          'voided_at_utc',
        ],
      ),
      'postings': await dump(
        'SELECT id, event_id, account_id, amount_minor FROM postings ORDER BY event_id ASC, id ASC;',
        const ['id', 'event_id', 'account_id', 'amount_minor'],
      ),
      'allocations': await dump(
        'SELECT id, event_id, category_id, amount_minor, sort_order, line_note '
        'FROM allocations ORDER BY event_id ASC, sort_order ASC, id ASC;',
        const [
          'id',
          'event_id',
          'category_id',
          'amount_minor',
          'sort_order',
          'line_note',
        ],
      ),
      'budget_cycles': await dump(
        'SELECT id, ledger_id, start_date, end_date, total_limit_minor '
        'FROM budget_cycles ORDER BY ledger_id ASC, start_date ASC;',
        const [
          'id',
          'ledger_id',
          'start_date',
          'end_date',
          'total_limit_minor',
        ],
      ),
      'category_caps': await dump(
        'SELECT id, budget_cycle_id, category_id, cap_minor '
        'FROM category_caps ORDER BY budget_cycle_id ASC, category_id ASC;',
        const ['id', 'budget_cycle_id', 'category_id', 'cap_minor'],
      ),
      'app_preferences': await dump(
        'SELECT key, value FROM app_preferences ORDER BY key ASC;',
        const ['key', 'value'],
      ),
      'schema_meta': await dump(
        'SELECT key, value FROM schema_meta ORDER BY key ASC;',
        const ['key', 'value'],
      ),
    };

    return <String, Object?>{
      'export_format_version': _exportFormatVersionV1,
      'schema_version': _schemaVersionV1,
      'exported_at_utc': DateTime.now().toUtc().millisecondsSinceEpoch,
      'tables': tables,
    };
  });
}

/// Validates [envelope] thoroughly, imports it atomically into [stagingDb],
/// verifies SQLite integrity + foreign keys, and returns the resulting [Ledger].
///
/// Throws [BackupException] on any structural, type, FK, or accounting failure.
Future<Ledger> validateAndImportSnapshot(
  LedgerDb stagingDb,
  Map<String, Object?> envelope,
) async {
  final exportVersion = _requireInt(envelope, 'export_format_version');
  if (exportVersion != _exportFormatVersionV1) {
    throw const BackupException(
      BackupErrorCode.unsupportedVersion,
      'Unsupported backup export format version.',
    );
  }
  final schemaVersion = _requireInt(envelope, 'schema_version');
  if (schemaVersion != _schemaVersionV1) {
    throw const BackupException(
      BackupErrorCode.unsupportedVersion,
      'Unsupported backup database schema version.',
    );
  }

  final tablesRaw = envelope['tables'];
  if (tablesRaw is! Map<Object?, Object?>) {
    throw const BackupException(
      BackupErrorCode.invalidPayload,
      'Backup payload is missing table data.',
    );
  }
  final tables = <String, Object?>{
    for (final entry in tablesRaw.entries)
      if (entry.key is String) entry.key! as String: entry.value,
  };

  final ledgers = _requireRows(tables, 'ledgers');
  if (ledgers.length > 1) {
    throw const BackupException(
      BackupErrorCode.invalidPayload,
      'V1.0 backup supports at most one ledger.',
    );
  }
  final accounts = _requireRows(tables, 'accounts');
  final categories = _requireRows(tables, 'categories');
  final events = _requireRows(tables, 'events');
  final postings = _requireRows(tables, 'postings');
  final allocations = _requireRows(tables, 'allocations');
  final budgetCycles = _requireRows(tables, 'budget_cycles');
  final categoryCaps = _requireRows(tables, 'category_caps');
  final appPreferences = _requireRows(tables, 'app_preferences');
  final schemaMeta = _requireRows(tables, 'schema_meta');

  // Pre-validate rows and accounting invariants before touching the DB.
  final ledgerIds = <String>{};
  for (final row in ledgers) {
    final id = _requireNonEmptyString(row, 'id');
    _requireNonEmptyString(row, 'name');
    _requireNonEmptyString(row, 'currency_code');
    final scale = _requireInt(row, 'minor_unit_scale');
    final anchor = _requireInt(row, 'cycle_anchor_day');
    _requireInt(row, 'created_at_utc');
    if (scale < 0 || scale > 6) {
      throw const BackupException(
        BackupErrorCode.invalidPayload,
        'Backup contains invalid currency minor unit scale.',
      );
    }
    if (anchor < 1 || anchor > 31) {
      throw const BackupException(
        BackupErrorCode.invalidPayload,
        'Backup contains invalid cycle anchor day.',
      );
    }
    if (!ledgerIds.add(id)) {
      throw const BackupException(
        BackupErrorCode.invalidPayload,
        'Backup contains duplicate ledger IDs.',
      );
    }
  }

  final accountLedger = <String, String>{};
  for (final row in accounts) {
    final id = _requireNonEmptyString(row, 'id');
    final ledgerId = _requireNonEmptyString(row, 'ledger_id');
    _requireNonEmptyString(row, 'name');
    final kind = _requireNonEmptyString(row, 'kind');
    if (!validAccountKinds.contains(kind)) {
      throw const BackupException(
        BackupErrorCode.invalidPayload,
        'Backup contains unsupported account kind.',
      );
    }
    _requireBoolInt(row, 'is_default');
    _requireBoolInt(row, 'is_archived');
    _requireInt(row, 'sort_order');
    _requireInt(row, 'created_at_utc');
    if (!ledgerIds.contains(ledgerId) || accountLedger.containsKey(id)) {
      throw const BackupException(
        BackupErrorCode.invalidPayload,
        'Backup contains invalid account reference.',
      );
    }
    accountLedger[id] = ledgerId;
  }

  final categoryKind = <String, String>{};
  final categoryLedger = <String, String>{};
  for (final row in categories) {
    final id = _requireNonEmptyString(row, 'id');
    final ledgerId = _requireNonEmptyString(row, 'ledger_id');
    _requireNonEmptyString(row, 'name');
    final kind = _requireNonEmptyString(row, 'kind');
    if (!validCategoryKinds.contains(kind)) {
      throw const BackupException(
        BackupErrorCode.invalidPayload,
        'Backup contains unsupported category kind.',
      );
    }
    _requireNonEmptyString(row, 'icon_key');
    _requireNonEmptyString(row, 'color_hex');
    _requireBoolInt(row, 'is_system');
    _requireBoolInt(row, 'is_archived');
    _requireInt(row, 'sort_order');
    if (!ledgerIds.contains(ledgerId) || categoryLedger.containsKey(id)) {
      throw const BackupException(
        BackupErrorCode.invalidPayload,
        'Backup contains invalid category reference.',
      );
    }
    categoryLedger[id] = ledgerId;
    categoryKind[id] = kind;
  }

  final eventInfo = <String, ({String ledgerId, String kind})>{};
  final idempotencyKeys = <String>{};
  for (final row in events) {
    final id = _requireNonEmptyString(row, 'id');
    final ledgerId = _requireNonEmptyString(row, 'ledger_id');
    final kind = _requireNonEmptyString(row, 'kind');
    final status = _requireNonEmptyString(row, 'status');
    final dateStr = _requireNonEmptyString(row, 'effective_local_date');
    _requireInt(row, 'created_at_utc');
    _requireInt(row, 'updated_at_utc');
    _optionalString(row, 'merchant');
    _optionalString(row, 'note');
    final idemp = _requireNonEmptyString(row, 'idempotency_key');
    _optionalString(row, 'payment_method');
    _optionalInt(row, 'voided_at_utc');

    if (!validEventKinds.contains(kind)) {
      throw const BackupException(
        BackupErrorCode.invalidPayload,
        'Backup contains unsupported event kind.',
      );
    }
    if (!_validEventStatuses.contains(status)) {
      throw const BackupException(
        BackupErrorCode.invalidPayload,
        'Backup contains unsupported event status.',
      );
    }
    _requireLocalDate(dateStr);
    if (!ledgerIds.contains(ledgerId) ||
        eventInfo.containsKey(id) ||
        !idempotencyKeys.add(idemp)) {
      throw const BackupException(
        BackupErrorCode.invalidPayload,
        'Backup contains duplicate or invalid event metadata.',
      );
    }
    eventInfo[id] = (ledgerId: ledgerId, kind: kind);
  }

  final postingIds = <String>{};
  final postingsByEvent = <String, List<({String accountId, int amount})>>{};
  for (final row in postings) {
    final id = _requireNonEmptyString(row, 'id');
    final eventId = _requireNonEmptyString(row, 'event_id');
    final accountId = _requireNonEmptyString(row, 'account_id');
    final amount = _requireInt(row, 'amount_minor');
    if (amount == 0) {
      throw const BackupException(
        BackupErrorCode.invalidPayload,
        'Backup contains zero-amount posting.',
      );
    }
    final ev = eventInfo[eventId];
    if (ev == null ||
        accountLedger[accountId] != ev.ledgerId ||
        !postingIds.add(id)) {
      throw const BackupException(
        BackupErrorCode.invalidPayload,
        'Backup contains invalid posting reference.',
      );
    }
    postingsByEvent.putIfAbsent(eventId, () => []).add((
      accountId: accountId,
      amount: amount,
    ));
  }

  final allocationIds = <String>{};
  final allocsByEvent = <String, List<({String categoryId, int amount})>>{};
  for (final row in allocations) {
    final id = _requireNonEmptyString(row, 'id');
    final eventId = _requireNonEmptyString(row, 'event_id');
    final categoryId = _requireNonEmptyString(row, 'category_id');
    final amount = _requireInt(row, 'amount_minor');
    _requireInt(row, 'sort_order');
    _optionalString(row, 'line_note');
    if (amount <= 0) {
      throw const BackupException(
        BackupErrorCode.invalidPayload,
        'Backup contains non-positive allocation amount.',
      );
    }
    final ev = eventInfo[eventId];
    if (ev == null ||
        categoryLedger[categoryId] != ev.ledgerId ||
        !allocationIds.add(id)) {
      throw const BackupException(
        BackupErrorCode.invalidPayload,
        'Backup contains invalid allocation reference.',
      );
    }
    allocsByEvent.putIfAbsent(eventId, () => []).add((
      categoryId: categoryId,
      amount: amount,
    ));
  }

  // Enforce V1.0 per-event accounting invariants (`docs/DATABASE.md` §4).
  for (final entry in eventInfo.entries) {
    final evPostings = postingsByEvent[entry.key] ?? const [];
    final evAllocs = allocsByEvent[entry.key] ?? const [];
    switch (entry.value.kind) {
      case 'purchase':
        if (evPostings.length != 1 ||
            evPostings.first.amount >= 0 ||
            evAllocs.isEmpty) {
          throw const BackupException(
            BackupErrorCode.invalidPayload,
            'Backup contains malformed purchase event.',
          );
        }
        var sum = BigInt.zero;
        for (final alloc in evAllocs) {
          if (categoryKind[alloc.categoryId] != 'expense') {
            throw const BackupException(
              BackupErrorCode.invalidPayload,
              'Backup purchase references non-expense category.',
            );
          }
          sum += BigInt.from(alloc.amount);
        }
        if (sum != -BigInt.from(evPostings.first.amount)) {
          throw const BackupException(
            BackupErrorCode.invalidPayload,
            'Backup contains unbalanced purchase split.',
          );
        }
      case 'income':
        if (evPostings.length != 1 ||
            evPostings.first.amount <= 0 ||
            evAllocs.isEmpty) {
          throw const BackupException(
            BackupErrorCode.invalidPayload,
            'Backup contains malformed income event.',
          );
        }
        var sum = BigInt.zero;
        for (final alloc in evAllocs) {
          if (categoryKind[alloc.categoryId] != 'income') {
            throw const BackupException(
              BackupErrorCode.invalidPayload,
              'Backup income references non-income category.',
            );
          }
          sum += BigInt.from(alloc.amount);
        }
        if (sum != BigInt.from(evPostings.first.amount)) {
          throw const BackupException(
            BackupErrorCode.invalidPayload,
            'Backup contains unbalanced income split.',
          );
        }
      case 'transfer':
        if (evPostings.length != 2 ||
            evPostings[0].accountId == evPostings[1].accountId ||
            evPostings[0].amount + evPostings[1].amount != 0 ||
            evAllocs.isNotEmpty) {
          throw const BackupException(
            BackupErrorCode.invalidPayload,
            'Backup contains malformed transfer event.',
          );
        }
      case 'opening':
      case 'correction':
        if (evPostings.length != 1 ||
            evPostings.first.amount == 0 ||
            evAllocs.isNotEmpty) {
          throw const BackupException(
            BackupErrorCode.invalidPayload,
            'Backup contains malformed adjustment event.',
          );
        }
    }
  }

  final cycleLedger = <String, String>{};
  for (final row in budgetCycles) {
    final id = _requireNonEmptyString(row, 'id');
    final ledgerId = _requireNonEmptyString(row, 'ledger_id');
    _requireLocalDate(_requireNonEmptyString(row, 'start_date'));
    _requireLocalDate(_requireNonEmptyString(row, 'end_date'));
    final limit = _requireInt(row, 'total_limit_minor');
    if (limit < 0 ||
        !ledgerIds.contains(ledgerId) ||
        cycleLedger.containsKey(id)) {
      throw const BackupException(
        BackupErrorCode.invalidPayload,
        'Backup contains invalid budget cycle.',
      );
    }
    cycleLedger[id] = ledgerId;
  }

  final capIds = <String>{};
  for (final row in categoryCaps) {
    final id = _requireNonEmptyString(row, 'id');
    final cycleId = _requireNonEmptyString(row, 'budget_cycle_id');
    final categoryId = _requireNonEmptyString(row, 'category_id');
    final cap = _requireInt(row, 'cap_minor');
    final cLedger = cycleLedger[cycleId];
    if (cap < 0 ||
        cLedger == null ||
        categoryLedger[categoryId] != cLedger ||
        !capIds.add(id)) {
      throw const BackupException(
        BackupErrorCode.invalidPayload,
        'Backup contains invalid category cap.',
      );
    }
  }

  for (final row in appPreferences) {
    _requireNonEmptyString(row, 'key');
    _requireString(row, 'value');
  }
  for (final row in schemaMeta) {
    _requireNonEmptyString(row, 'key');
    _requireString(row, 'value');
  }

  // Trigger schema creation cleanly before importing.
  await stagingDb.load();

  try {
    await stagingDb.transaction(() async {
      await stagingDb.customStatement('DELETE FROM category_caps;');
      await stagingDb.customStatement('DELETE FROM budget_cycles;');
      await stagingDb.customStatement('DELETE FROM allocations;');
      await stagingDb.customStatement('DELETE FROM postings;');
      await stagingDb.customStatement('DELETE FROM events;');
      await stagingDb.customStatement('DELETE FROM categories;');
      await stagingDb.customStatement('DELETE FROM accounts;');
      await stagingDb.customStatement('DELETE FROM ledgers;');
      await stagingDb.customStatement('DELETE FROM app_preferences;');
      await stagingDb.customStatement('DELETE FROM schema_meta;');

      for (final r in ledgers) {
        await stagingDb.customInsert(
          'INSERT INTO ledgers '
          '(id, name, currency_code, minor_unit_scale, cycle_anchor_day, created_at_utc) '
          'VALUES (?, ?, ?, ?, ?, ?);',
          variables: [
            Variable.withString(r['id']! as String),
            Variable.withString(r['name']! as String),
            Variable.withString(r['currency_code']! as String),
            Variable.withInt(r['minor_unit_scale']! as int),
            Variable.withInt(r['cycle_anchor_day']! as int),
            Variable.withInt(r['created_at_utc']! as int),
          ],
        );
      }

      for (final r in accounts) {
        await stagingDb.customInsert(
          'INSERT INTO accounts '
          '(id, ledger_id, name, kind, is_default, is_archived, sort_order, created_at_utc) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
          variables: [
            Variable.withString(r['id']! as String),
            Variable.withString(r['ledger_id']! as String),
            Variable.withString(r['name']! as String),
            Variable.withString(r['kind']! as String),
            Variable.withInt(r['is_default']! as int),
            Variable.withInt(r['is_archived']! as int),
            Variable.withInt(r['sort_order']! as int),
            Variable.withInt(r['created_at_utc']! as int),
          ],
        );
      }

      for (final r in categories) {
        await stagingDb.customInsert(
          'INSERT INTO categories '
          '(id, ledger_id, name, kind, icon_key, color_hex, is_system, is_archived, sort_order) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);',
          variables: [
            Variable.withString(r['id']! as String),
            Variable.withString(r['ledger_id']! as String),
            Variable.withString(r['name']! as String),
            Variable.withString(r['kind']! as String),
            Variable.withString(r['icon_key']! as String),
            Variable.withString(r['color_hex']! as String),
            Variable.withInt(r['is_system']! as int),
            Variable.withInt(r['is_archived']! as int),
            Variable.withInt(r['sort_order']! as int),
          ],
        );
      }

      for (final r in events) {
        await stagingDb.customInsert(
          'INSERT INTO events '
          '(id, ledger_id, kind, status, effective_local_date, created_at_utc, updated_at_utc, '
          'merchant, note, idempotency_key, payment_method, voided_at_utc) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
          variables: [
            Variable.withString(r['id']! as String),
            Variable.withString(r['ledger_id']! as String),
            Variable.withString(r['kind']! as String),
            Variable.withString(r['status']! as String),
            Variable.withString(r['effective_local_date']! as String),
            Variable.withInt(r['created_at_utc']! as int),
            Variable.withInt(r['updated_at_utc']! as int),
            Variable<String>(r['merchant'] as String?),
            Variable<String>(r['note'] as String?),
            Variable.withString(r['idempotency_key']! as String),
            Variable<String>(r['payment_method'] as String?),
            Variable<int>(r['voided_at_utc'] as int?),
          ],
        );
      }

      for (final r in postings) {
        await stagingDb.customInsert(
          'INSERT INTO postings (id, event_id, account_id, amount_minor) '
          'VALUES (?, ?, ?, ?);',
          variables: [
            Variable.withString(r['id']! as String),
            Variable.withString(r['event_id']! as String),
            Variable.withString(r['account_id']! as String),
            Variable.withInt(r['amount_minor']! as int),
          ],
        );
      }

      for (final r in allocations) {
        await stagingDb.customInsert(
          'INSERT INTO allocations (id, event_id, category_id, amount_minor, sort_order, line_note) '
          'VALUES (?, ?, ?, ?, ?, ?);',
          variables: [
            Variable.withString(r['id']! as String),
            Variable.withString(r['event_id']! as String),
            Variable.withString(r['category_id']! as String),
            Variable.withInt(r['amount_minor']! as int),
            Variable.withInt(r['sort_order']! as int),
            Variable<String>(r['line_note'] as String?),
          ],
        );
      }

      for (final r in budgetCycles) {
        await stagingDb.customInsert(
          'INSERT INTO budget_cycles (id, ledger_id, start_date, end_date, total_limit_minor) '
          'VALUES (?, ?, ?, ?, ?);',
          variables: [
            Variable.withString(r['id']! as String),
            Variable.withString(r['ledger_id']! as String),
            Variable.withString(r['start_date']! as String),
            Variable.withString(r['end_date']! as String),
            Variable.withInt(r['total_limit_minor']! as int),
          ],
        );
      }

      for (final r in categoryCaps) {
        await stagingDb.customInsert(
          'INSERT INTO category_caps (id, budget_cycle_id, category_id, cap_minor) '
          'VALUES (?, ?, ?, ?);',
          variables: [
            Variable.withString(r['id']! as String),
            Variable.withString(r['budget_cycle_id']! as String),
            Variable.withString(r['category_id']! as String),
            Variable.withInt(r['cap_minor']! as int),
          ],
        );
      }

      for (final r in appPreferences) {
        await stagingDb.customInsert(
          'INSERT INTO app_preferences (key, value) VALUES (?, ?);',
          variables: [
            Variable.withString(r['key']! as String),
            Variable.withString(r['value']! as String),
          ],
        );
      }

      if (schemaMeta.isEmpty) {
        await stagingDb.customInsert(
          'INSERT INTO schema_meta (key, value) VALUES (?, ?), (?, ?);',
          variables: [
            Variable.withString('schema_version'),
            Variable.withString('$_schemaVersionV1'),
            Variable.withString('export_format_version'),
            Variable.withString('$_exportFormatVersionV1'),
          ],
        );
      } else {
        for (final r in schemaMeta) {
          await stagingDb.customInsert(
            'INSERT INTO schema_meta (key, value) VALUES (?, ?);',
            variables: [
              Variable.withString(r['key']! as String),
              Variable.withString(r['value']! as String),
            ],
          );
        }
      }
    });
  } on BackupException {
    rethrow;
  } catch (_) {
    throw const BackupException(
      BackupErrorCode.invalidPayload,
      'Backup failed database constraint validation.',
    );
  }

  await verifyLedgerDbIntegrity(stagingDb);
  return stagingDb.load();
}

/// Runs `PRAGMA integrity_check`, `PRAGMA foreign_key_check`, and verifies
/// `schema_meta` exists and declares `schema_version == '1'`.
Future<void> verifyLedgerDbIntegrity(LedgerDb db) async {
  final integrity = await db
      .customSelect('PRAGMA integrity_check;')
      .getSingle();
  if (integrity.read<String>('integrity_check') != 'ok') {
    throw const BackupException(
      BackupErrorCode.stagingCorrupt,
      'Database failed integrity_check.',
    );
  }

  final fkIssues = await db.customSelect('PRAGMA foreign_key_check;').get();
  if (fkIssues.isNotEmpty) {
    throw const BackupException(
      BackupErrorCode.stagingCorrupt,
      'Database failed foreign_key_check.',
    );
  }

  final versionRows = await db
      .customSelect(
        'SELECT value FROM schema_meta WHERE key = ?;',
        variables: [Variable.withString('schema_version')],
      )
      .get();
  if (versionRows.isEmpty ||
      versionRows.first.read<String>('value') != '$_schemaVersionV1') {
    throw const BackupException(
      BackupErrorCode.stagingCorrupt,
      'Database schema_meta version is invalid or missing.',
    );
  }
}

List<Map<String, Object?>> _requireRows(
  Map<String, Object?> tables,
  String name,
) {
  final raw = tables[name];
  if (raw is! List<Object?>) {
    throw BackupException(
      BackupErrorCode.invalidPayload,
      'Backup payload is missing table "$name".',
    );
  }
  final result = <Map<String, Object?>>[];
  for (final item in raw) {
    if (item is! Map<Object?, Object?>) {
      throw BackupException(
        BackupErrorCode.invalidPayload,
        'Backup table "$name" contains a non-object row.',
      );
    }
    final map = <String, Object?>{};
    for (final entry in item.entries) {
      if (entry.key is! String) {
        throw BackupException(
          BackupErrorCode.invalidPayload,
          'Backup table "$name" contains a non-string column name.',
        );
      }
      map[entry.key! as String] = entry.value;
    }
    result.add(map);
  }
  return result;
}

String _requireString(Map<String, Object?> map, String key) {
  final value = map[key];
  if (value is! String) {
    throw BackupException(
      BackupErrorCode.invalidPayload,
      'Backup field "$key" must be a string.',
    );
  }
  return value;
}

String _requireNonEmptyString(Map<String, Object?> map, String key) {
  final value = _requireString(map, key);
  if (value.trim().isEmpty) {
    throw BackupException(
      BackupErrorCode.invalidPayload,
      'Backup field "$key" must not be empty.',
    );
  }
  return value;
}

String? _optionalString(Map<String, Object?> map, String key) {
  final value = map[key];
  if (value == null || value is String) return value as String?;
  throw BackupException(
    BackupErrorCode.invalidPayload,
    'Backup field "$key" must be a string or null.',
  );
}

int _requireInt(Map<String, Object?> map, String key) {
  final value = map[key];
  if (value is! int) {
    throw BackupException(
      BackupErrorCode.invalidPayload,
      'Backup field "$key" must be an integer.',
    );
  }
  return value;
}

int? _optionalInt(Map<String, Object?> map, String key) {
  final value = map[key];
  if (value == null || value is int) return value as int?;
  throw BackupException(
    BackupErrorCode.invalidPayload,
    'Backup field "$key" must be an integer or null.',
  );
}

int _requireBoolInt(Map<String, Object?> map, String key) {
  final value = _requireInt(map, key);
  if (value != 0 && value != 1) {
    throw BackupException(
      BackupErrorCode.invalidPayload,
      'Backup field "$key" must be 0 or 1.',
    );
  }
  return value;
}

void _requireLocalDate(String value) {
  try {
    parseLocalDate(value);
  } on FormatException {
    throw const BackupException(
      BackupErrorCode.invalidPayload,
      'Backup contains an invalid local date.',
    );
  }
}

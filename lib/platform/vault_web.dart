/// Dev-only Flutter Web preview adapter for [Vault] and [LedgerDb].
///
/// Provides an in-memory ledger with no `dart:io`, `sqlite3`, KeyStore, or
/// biometric dependencies so Mindful Spend can run in Chrome for fast UI and
/// flow iteration. Do NOT rely on this adapter for persistence or security.
library;

import 'dart:typed_data';

import 'package:drift/drift.dart';

import '../data/db/ledger_db.dart';
import '../domain/ledger.dart';

/// Maximum permitted encrypted backup import size (64 MiB).
const int maxBackupImportBytes = 64 * 1024 * 1024;

/// Reads [stream] up to [maxBytes] actual bytes on web preview builds.
Future<Uint8List> readBoundedBytes(
  Stream<List<int>> stream, {
  int maxBytes = maxBackupImportBytes,
}) async {
  final builder = BytesBuilder(copy: false);
  var total = 0;
  await for (final chunk in stream) {
    total += chunk.length;
    if (total > maxBytes) {
      throw const FormatException('Backup file exceeds the 64 MiB size limit.');
    }
    builder.add(chunk);
  }
  return builder.takeBytes();
}

/// Raised on native when no device lock credential is configured.
class NoDeviceCredentials implements Exception {
  const NoDeviceCredentials();
}

/// Error categories matching the native `VaultException` surface.
enum VaultErrorCode { missingKey, invalidKey, databaseOpenFailed }

class VaultException implements Exception {
  const VaultException(this.code, this.message);

  final VaultErrorCode code;
  final String message;

  @override
  String toString() => 'VaultException(${code.name}): $message';
}

/// Default V1.0 seed categories matching `lib/data/db/ledger_db.dart`.
List<Category> _defaultWebCategories() => const [
  Category(
    id: 'cat-groceries',
    name: 'Groceries',
    kind: 'expense',
    icon: 'shopping_basket',
  ),
  Category(
    id: 'cat-dining',
    name: 'Dining',
    kind: 'expense',
    icon: 'restaurant',
  ),
  Category(
    id: 'cat-transport',
    name: 'Transport',
    kind: 'expense',
    icon: 'directions_bus',
  ),
  Category(
    id: 'cat-household',
    name: 'Household',
    kind: 'expense',
    icon: 'home',
  ),
  Category(
    id: 'cat-bills',
    name: 'Bills',
    kind: 'expense',
    icon: 'receipt_long',
  ),
  Category(
    id: 'cat-personal-care',
    name: 'Personal Care',
    kind: 'expense',
    icon: 'spa',
  ),
  Category(
    id: 'cat-health',
    name: 'Health',
    kind: 'expense',
    icon: 'medical_services',
  ),
  Category(
    id: 'cat-shopping',
    name: 'Shopping',
    kind: 'expense',
    icon: 'shopping_bag',
  ),
  Category(
    id: 'cat-uncategorized',
    name: 'Uncategorized',
    kind: 'expense',
    icon: 'label_outline',
    system: true,
  ),
  Category(
    id: 'cat-salary',
    name: 'Salary',
    kind: 'income',
    icon: 'payments',
  ),
  Category(
    id: 'cat-freelance',
    name: 'Freelance',
    kind: 'income',
    icon: 'work',
  ),
  Category(
    id: 'cat-gift',
    name: 'Gift',
    kind: 'income',
    icon: 'card_giftcard',
  ),
  Category(
    id: 'cat-other-income',
    name: 'Other Income',
    kind: 'income',
    icon: 'account_balance_wallet',
    system: true,
  ),
];

/// No-op [QueryExecutor] used only to construct [WebMemoryLedgerDb].
class _NoopExecutor extends QueryExecutor {
  @override
  SqlDialect get dialect => SqlDialect.sqlite;

  @override
  Future<bool> ensureOpen(QueryExecutorUser user) async => true;

  @override
  TransactionExecutor beginTransaction() =>
      throw UnsupportedError('WebMemoryLedgerDb handles transactions in Dart.');

  @override
  QueryExecutor beginExclusive() => this;

  @override
  Future<void> runBatched(BatchedStatements statements) async {}

  @override
  Future<void> runCustom(String statement, [List<Object?>? args]) async {}

  @override
  Future<int> runDelete(String statement, List<Object?> args) async => 0;

  @override
  Future<int> runInsert(String statement, List<Object?> args) async => 0;

  @override
  Future<List<Map<String, Object?>>> runSelect(
    String statement,
    List<Object?> args,
  ) async => const [];

  @override
  Future<int> runUpdate(String statement, List<Object?> args) async => 0;

  @override
  Future<void> close() async {}
}

/// Pure-Dart in-memory [LedgerDb] for Flutter Web preview sessions.
class WebMemoryLedgerDb extends LedgerDb {
  WebMemoryLedgerDb() : super(_NoopExecutor()) {
    _resetState();
  }

  late int _anchor;
  late List<Account> _accounts;
  late List<Category> _categories;
  late List<Entry> _entries;
  late Set<String> _voidedIds;
  late Map<String, String> _prefs;
  late Map<String, int> _cycleLimits;
  late Map<String, Map<String, int>> _categoryCaps;

  void _resetState() {
    _anchor = 1;
    _accounts = [];
    _categories = List<Category>.from(_defaultWebCategories());
    _entries = [];
    _voidedIds = {};
    _prefs = {};
    _cycleLimits = {};
    _categoryCaps = {};
  }

  @override
  Future<T> transaction<T>(
    Future<T> Function() action, {
    bool requireNew = false,
  }) => action();

  @override
  Future<void> close() async {}

  @override
  Future<Ledger> load() async {
    final visible =
        _entries.where((e) => !_voidedIds.contains(e.id)).toList()..sort((a, b) {
          final cmp = localDateKey(b.date).compareTo(localDateKey(a.date));
          return cmp != 0 ? cmp : b.id.compareTo(a.id);
        });
    return Ledger(
      anchor: _anchor,
      accounts: List<Account>.from(_accounts),
      categories: List<Category>.from(_categories),
      entries: visible,
      prefs: Map<String, String>.from(_prefs),
      cycleLimits: Map<String, int>.from(_cycleLimits),
      categoryCaps: {
        for (final entry in _categoryCaps.entries)
          entry.key: Map<String, int>.from(entry.value),
      },
    );
  }

  @override
  Future<void> setup(String name, String kind, int opening, int anchor) async {
    if (anchor < 1 || anchor > 31) {
      throw ArgumentError.value(anchor, 'anchor', 'Must be between 1 and 31.');
    }
    _anchor = anchor;
    await account(null, name, kind, opening: opening);
  }

  @override
  Future<void> save(Entry e, {bool edit = false}) async {
    validateEntry(e);
    if (edit) {
      final idx = _entries.indexWhere((existing) => existing.id == e.id);
      if (idx == -1) {
        throw StateError('Entry not found for edit: ${e.id}');
      }
      _entries[idx] = e;
    } else {
      _entries.removeWhere((existing) => existing.id == e.id);
      _entries.add(e);
      _voidedIds.remove(e.id);
    }
  }

  @override
  Future<void> voidEvent(String id, bool voided) async {
    if (voided) {
      _voidedIds.add(id);
    } else {
      _voidedIds.remove(id);
    }
  }

  @override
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
      throw ArgumentError.value(name, 'name', 'Account name is required.');
    }
    if (!validAccountKinds.contains(kind)) {
      throw ArgumentError.value(kind, 'kind', 'Invalid account kind.');
    }
    final acctId = id ?? newId();
    final idx = _accounts.indexWhere((a) => a.id == acctId);
    final resolvedDefault = isDefault || (idx == -1 && _accounts.isEmpty);
    if (resolvedDefault) {
      _accounts = [
        for (final a in _accounts)
          Account(
            id: a.id,
            name: a.name,
            kind: a.kind,
            archived: a.archived,
            isDefault: false,
          ),
      ];
    }
    final record = Account(
      id: acctId,
      name: trimmed,
      kind: kind,
      archived: archived,
      isDefault: resolvedDefault
          ? true
          : (idx == -1 ? false : _accounts[idx].isDefault),
    );
    if (idx == -1) {
      _accounts.add(record);
    } else {
      _accounts[idx] = record;
    }

    final openingId = 'opening-$acctId';
    _entries.removeWhere((e) => e.id == openingId);
    if (opening != 0) {
      _entries.add(
        Entry(
          id: openingId,
          kind: 'opening',
          date: DateTime.now(),
          accountId: acctId,
          amount: opening,
          merchant: 'Opening balance',
        ),
      );
    }
  }

  @override
  Future<void> category(
    String? id,
    String name,
    String kind,
    String icon, {
    bool archived = false,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(name, 'name', 'Category name is required.');
    }
    if (!validCategoryKinds.contains(kind)) {
      throw ArgumentError.value(kind, 'kind', 'Invalid category kind.');
    }
    final catId = id ?? newId();
    final idx = _categories.indexWhere((c) => c.id == catId);
    final existing = idx == -1 ? null : _categories[idx];
    final record = Category(
      id: catId,
      name: trimmed,
      kind: kind,
      icon: icon.trim().isEmpty
          ? (existing?.icon ?? 'label_outline')
          : icon.trim(),
      archived: archived,
      system: existing?.system ?? false,
    );
    if (idx == -1) {
      _categories.add(record);
    } else {
      _categories[idx] = record;
    }
  }

  @override
  Future<void> reorder(List<String> ids) async {
    final byId = {for (final c in _categories) c.id: c};
    final ordered = <Category>[];
    for (final id in ids) {
      final c = byId.remove(id);
      if (c != null) ordered.add(c);
    }
    ordered.addAll(byId.values);
    _categories = ordered;
  }

  @override
  Future<void> budget(DateTime start, int total, Map<String, int> caps) async {
    final key = localDateKey(start);
    _cycleLimits[key] = total;
    _categoryCaps[key] = {
      for (final item in caps.entries)
        if (item.value > 0) item.key: item.value,
    };
  }

  @override
  Future<void> preferences(Map<String, String> values) async {
    _prefs.addAll(values);
  }

  @override
  Future<void> setAnchor(int day) async {
    if (day < 1 || day > 31) {
      throw ArgumentError.value(day, 'day', 'Must be between 1 and 31.');
    }
    _anchor = day;
    final remappedLimits = <String, int>{};
    for (final item in _cycleLimits.entries) {
      final oldDate = parseLocalDate(item.key);
      final maxDay = daysInMonth(oldDate.year, oldDate.month);
      final nextDate = DateTime(
        oldDate.year,
        oldDate.month,
        day < maxDay ? day : maxDay,
      );
      remappedLimits[localDateKey(nextDate)] = item.value;
    }
    final remappedCaps = <String, Map<String, int>>{};
    for (final item in _categoryCaps.entries) {
      final oldDate = parseLocalDate(item.key);
      final maxDay = daysInMonth(oldDate.year, oldDate.month);
      final nextDate = DateTime(
        oldDate.year,
        oldDate.month,
        day < maxDay ? day : maxDay,
      );
      remappedCaps[localDateKey(nextDate)] = item.value;
    }
    _cycleLimits = remappedLimits;
    _categoryCaps = remappedCaps;
  }

  @override
  Future<void> reset() async => _resetState();
}

/// Web preview [Vault] backed by [WebMemoryLedgerDb].
///
/// Backup export/restore and biometric lock are Android-only features and
/// raise explicit [UnsupportedError] on the web preview build.
class Vault {
  Future<LedgerDb> open() async => WebMemoryLedgerDb();

  Future<bool> authenticate() async => true;

  Future<Uint8List> export(LedgerDb db, String passphrase) =>
      throw UnsupportedError(
        'Encrypted backup export is available on the Android app.',
      );

  Future<Ledger> preview(Uint8List bytes, String passphrase) =>
      throw UnsupportedError(
        'Encrypted backup restore is available on the Android app.',
      );

  Future<LedgerDb> replace(LedgerDb? live) => throw UnsupportedError(
    'Encrypted backup restore is available on the Android app.',
  );

  Future<void> cancel() async {}

  Future<bool> hasLiveDatabase() async => false;

  Future<Uint8List?> readEncryptedLiveRecoveryBytes() async => null;

  Future<Ledger> verifyBackup(Uint8List bytes, String passphrase) =>
      throw UnsupportedError(
        'Encrypted backup verification is available on the Android app.',
      );
}

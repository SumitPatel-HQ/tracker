import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/ledger.dart';
import '../data/db/demo_seed.dart';
import '../data/db/ledger_db.dart';
import '../platform/vault_platform.dart';
import '../features/format.dart';

const bool _seedDemo = bool.fromEnvironment('SEED_DEMO');

final sessionProvider = ChangeNotifierProvider((ref) => Session()..start());

enum AppLockDelay {
  immediate(0),
  thirtySeconds(30),
  oneMinute(60),
  fiveMinutes(300);

  const AppLockDelay(this.seconds);
  final int seconds;
}

/// Raised when live ledger state changed between staging preview and replace.
class StaleLedgerException implements Exception {
  const StaleLedgerException();
}

class Session extends ChangeNotifier {
  Session({this.db, Vault? vault}) : vault = vault ?? Vault();
  LedgerDb? db;
  final Vault vault;
  bool noCredentials = false;
  Ledger? book;
  bool failed = false,
      hidden = false,
      locked = true,
      authenticating = false,
      obscured = false,
      _restoring = false;
  int _revision = 0;
  DateTime? away;
  bool get hasLock => book?.prefs['lock'] == 'true';
  bool get isRestoring => _restoring;
  int get revision => _revision;
  AppLockDelay get lockDelay {
    final seconds = int.tryParse(book?.prefs['lock_timeout_sec'] ?? '');
    return AppLockDelay.values
            .where((delay) => delay.seconds == seconds)
            .firstOrNull ??
        AppLockDelay.immediate;
  }

  NumberFormatPolicy get numberFormat =>
      NumberFormatPolicy.fromPrefs(book?.prefs ?? const {});

  String show(int amount) =>
      hidden ? '••••' : money(amount, grouping: numberFormat.grouping);

  String showMoney(int amount) =>
      money(amount, grouping: numberFormat.grouping);

  String showPercent(int part, int total) => hidden
      ? '••••'
      : formatPercentRatio(
          part,
          total,
          decimals: numberFormat.percentDecimals,
        );
  void toggle() {
    hidden = !hidden;
    notifyListeners();
  }

  Future<void> start() async {
    failed = false;
    locked = true;
    book = null;
    notifyListeners();
    try {
      db ??= await vault.open();
      book = await db!.load();
      if (_seedDemo && book!.accounts.isEmpty) {
        await seedDemoData(db!);
        book = await db!.load();
      }
      hidden = book!.prefs['hide_amounts'] == 'true';
      locked = hasLock;
    } catch (_) {
      failed = true;
    }
    notifyListeners();
  }

  Future<void> write(Future<void> Function(LedgerDb) action) async {
    if (_restoring) {
      throw StateError('Cannot modify ledger while restore is in progress.');
    }
    await action(db!);
    _revision++;
    book = await db!.load();
    notifyListeners();
  }

  /// Replaces the live ledger from the staged restore preview while blocking
  /// concurrent writes and detecting stale live state.
  Future<void> replaceFromStaging({required int expectedRevision}) async {
    if (_restoring) {
      throw StateError('Restore is already in progress.');
    }
    if (book != null && !failed && _revision != expectedRevision) {
      throw const StaleLedgerException();
    }
    _restoring = true;
    try {
      db = await vault.replace(db);
    } catch (_) {
      db = null;
      _restoring = false;
      await start();
      rethrow;
    } finally {
      _restoring = false;
    }
    _revision++;
    await start();
  }

  Future<void> preference(String key, String value) =>
      preferences({key: value});

  /// Saves related preferences in one Drift transaction and then refreshes
  /// the published ledger. Read saved values from [book].
  Future<void> preferences(Map<String, String> values) =>
      write((d) => d.preferences(values));

  Future<bool> authenticate() async {
    if (authenticating) return false;
    authenticating = true;
    noCredentials = false;
    try {
      return await vault.authenticate();
    } on NoDeviceCredentials {
      noCredentials = true;
      notifyListeners();
      return false;
    } catch (_) {
      return false;
    } finally {
      authenticating = false;
    }
  }

  void background() {
    if (!hasLock || authenticating) return;
    away ??= DateTime.now();
    obscured = true;
    notifyListeners();
  }

  void resume() {
    if (away != null &&
        hasLock &&
        DateTime.now().difference(away!).inSeconds >= lockDelay.seconds) {
      locked = true;
    }
    away = null;
    obscured = false;
    notifyListeners();
  }

  Future<bool> unlock() async {
    if (!await authenticate()) return false;
    locked = false;
    obscured = false;
    away = null;
    notifyListeners();
    return true;
  }

  Future<void> continueWithoutLock() async {
    if (!locked || !noCredentials || authenticating) return;
    // Recheck in case a credential was added while the warning was visible.
    if (!await authenticate() && !noCredentials) return;
    if (noCredentials) await preference('lock', 'false');
    locked = false;
    noCredentials = false;
    notifyListeners();
  }
}

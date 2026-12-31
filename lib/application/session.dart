import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/ledger.dart';
import '../data/db/demo_seed.dart';
import '../data/db/ledger_db.dart';
import '../platform/vault_platform.dart';
import '../features/format.dart';

const bool _seedDemo = bool.fromEnvironment('SEED_DEMO');

final sessionProvider = ChangeNotifierProvider((ref) => Session()..start());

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
      obscured = false;
  DateTime? away;
  bool get hasLock => book?.prefs['lock'] == 'true';
  String show(int amount) => hidden ? '••••' : money(amount);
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
    await action(db!);
    book = await db!.load();
    notifyListeners();
  }

  Future<void> preference(String key, String value) =>
      write((d) => d.preferences({key: value}));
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
        DateTime.now().difference(away!).inSeconds >=
            (int.tryParse(book!.prefs['lock_timeout_sec'] ?? '') ?? 0)) {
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

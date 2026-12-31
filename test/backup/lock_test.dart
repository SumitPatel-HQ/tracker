import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_spend/application/session.dart';
import 'package:mindful_spend/data/db/ledger_db.dart';
import 'package:mindful_spend/platform/vault.dart';

class _Device implements VaultAuthDriver {
  bool absent = false;
  @override
  Future<bool> authenticate({required String reason}) async {
    if (absent) throw const NoDeviceCredentials();
    return false;
  }
}

void main() {
  test(
    'Lock fallback needs confirmed missing credentials, never a cancellation',
    () async {
      final db = LedgerDb(NativeDatabase.memory());
      addTearDown(db.close);
      await db.setup('Bank', 'bank', 0, 1);
      await db.preferences({'lock': 'true'});
      final device = _Device();
      final s = Session(
        db: db,
        vault: Vault(authDriver: device),
      );
      await s.start();
      expect(s.locked, isTrue);
      expect(await s.unlock(), isFalse);
      await s.continueWithoutLock();
      expect(s.locked, isTrue);
      device.absent = true;
      expect(await s.unlock(), isFalse);
      expect(s.noCredentials, isTrue);
      device.absent = false;
      await s.continueWithoutLock();
      expect(s.locked, isTrue);
      device.absent = true;
      await s.unlock();
      await s.continueWithoutLock();
      expect(s.locked, isFalse);
      expect((await db.load()).prefs['lock'], 'false');
    },
  );
}

/// Platform-conditional export for [Vault] and [NoDeviceCredentials].
///
/// - On native platforms (Android/iOS/desktop/tests), exports the encrypted
///   `sqlite3mc` + KeyStore + `local_auth` implementation from `vault.dart`.
/// - On Flutter Web, exports the dev-only in-memory preview adapter from
///   `vault_web.dart` so UI and domain changes can be previewed in a browser
///   without altering Android encryption guarantees.
library;

export 'vault.dart' if (dart.library.js_interop) 'vault_web.dart';

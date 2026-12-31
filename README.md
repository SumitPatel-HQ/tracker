# Mindful Spend

Android-only Flutter preview of the offline V1.0 ledger. Use **synthetic data only** until the physical Galaxy A16 gates in [progress](docs/PROGRESS.md) are signed off. The local release variant uses the Android debug signing key.

## Windows build

Tested toolchain includes Flutter 3.38.9, Dart 3.10.8, JBR 21 and Android SDK 37. Use the Gradle wrapper and retain pubspec.lock. If the Flutter SDK path contains a space, invoke flutter.bat through the Windows short path or a space-free directory junction. Native hook compilation failed with the long path on this host.

~~~powershell
flutter pub get
flutter analyze
flutter test --concurrency=2
flutter test integration_test/vault_test.dart -d <test-device-id>
flutter build apk --release
~~~

Use a disposable test device for integration tests. The Android test runner installs its own build under the application ID. Reinstall the application build after testing. The regular APK is written to build/app/outputs/flutter-apk/app-release.apk.

## Data

The app uses an encrypted Drift ledger, a device key in secure storage and separate passphrase-protected backups. Save an encrypted backup before clearing app storage or uninstalling. A lost passphrase cannot be recovered. No server, account login, analytics or automatic synchronization is provided.

- [V1.0 product contract](docs/planning/MVP.md)
- [Implementation and verification](docs/IMPLEMENTATION_REPORT.md)
- [Product decisions and ticket status](docs/PROGRESS.md)
- [Resolved dependency notices](NOTICE.md)

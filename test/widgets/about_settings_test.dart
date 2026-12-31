import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_spend/features/about_settings.dart';
import 'package:mindful_spend/platform/app_info.dart';
import 'package:mindful_spend/theme/sage.dart';

class _FakeAppInfoAdapter implements AppInfoAdapter {
  _FakeAppInfoAdapter({
    this.version = const AppVersion(versionName: '0.1.0', buildCode: 1),
    this.openResult = true,
    this.readError,
    this.openError,
  });

  final AppVersion version;
  final bool openResult;
  final Object? readError;
  final Object? openError;
  final List<Uri> openedUrls = [];

  @override
  Future<AppVersion> readVersion() async {
    if (readError != null) throw readError!;
    return version;
  }

  @override
  Future<bool> openExternalUrl(Uri uri) async {
    openedUrls.add(uri);
    if (openError != null) throw openError!;
    return openResult;
  }
}

Widget _wrap(Widget child) => MaterialApp(
  theme: spendTheme(Brightness.light),
  darkTheme: spendTheme(Brightness.dark),
  home: child,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Shows exactly two rows and injected version metadata', (
    tester,
  ) async {
    final adapter = _FakeAppInfoAdapter(
      version: const AppVersion(versionName: '0.2.3', buildCode: 14),
    );
    await tester.pumpWidget(_wrap(AboutSettings(adapter: adapter)));
    await tester.pumpAndSettle();

    expect(find.byType(ListTile), findsNWidgets(2));
    final versionTile = find.widgetWithText(
      ListTile,
      'Current application version',
    );
    final updateTile = find.widgetWithText(ListTile, 'Check for updates');
    expect(versionTile, findsOneWidget);
    expect(updateTile, findsOneWidget);
    expect(find.text('0.2.3 (14)'), findsOneWidget);
    expect(tester.widget<ListTile>(versionTile).onTap, isNull);
    expect(find.text('Open-source licenses'), findsNothing);
  });

  testWidgets('Reports unavailable version when metadata is missing or fails', (
    tester,
  ) async {
    for (final (i, adapter) in [
      _FakeAppInfoAdapter(version: const AppVersion()),
      _FakeAppInfoAdapter(readError: StateError('bridge error')),
    ].indexed) {
      await tester.pumpWidget(
        _wrap(AboutSettings(key: ValueKey('missing-$i'), adapter: adapter)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Unavailable'), findsOneWidget);
    }

    await tester.pumpWidget(
      _wrap(
        AboutSettings(
          key: const ValueKey('name-only'),
          adapter: _FakeAppInfoAdapter(
            version: const AppVersion(versionName: '1.2.0'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('1.2.0'), findsOneWidget);

    await tester.pumpWidget(
      _wrap(
        AboutSettings(
          key: const ValueKey('code-only'),
          adapter: _FakeAppInfoAdapter(
            version: const AppVersion(buildCode: 42),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Build 42'), findsOneWidget);
  });

  testWidgets('Private build without configured channel reports unavailable', (
    tester,
  ) async {
    final adapter = _FakeAppInfoAdapter();
    await tester.pumpWidget(
      _wrap(
        AboutSettings(
          adapter: adapter,
          updateConfig: const UpdateChannelConfig(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final updateTile = find.widgetWithText(ListTile, 'Check for updates');
    expect(
      find.text('No update channel configured for this build.'),
      findsOneWidget,
    );
    expect(tester.widget<ListTile>(updateTile).onTap, isNull);
    expect(find.byIcon(Icons.open_in_new), findsNothing);
    expect(adapter.openedUrls, isEmpty);
  });

  testWidgets('Non-HTTPS destination is treated as no configured channel', (
    tester,
  ) async {
    final adapter = _FakeAppInfoAdapter();
    await tester.pumpWidget(
      _wrap(
        AboutSettings(
          adapter: adapter,
          updateConfig: const UpdateChannelConfig(
            destinationUrl: 'http://example.com/releases',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('No update channel configured for this build.'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<ListTile>(find.widgetWithText(ListTile, 'Check for updates'))
          .onTap,
      isNull,
    );
  });

  testWidgets('Approved HTTPS destination opens external browser on tap', (
    tester,
  ) async {
    const releaseUrl = 'https://github.com/SumitPatel-HQ/tracker/releases';
    final adapter = _FakeAppInfoAdapter(openResult: true);
    await tester.pumpWidget(
      _wrap(
        AboutSettings(
          adapter: adapter,
          updateConfig: const UpdateChannelConfig(destinationUrl: releaseUrl),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final updateTile = find.widgetWithText(ListTile, 'Check for updates');
    expect(find.byIcon(Icons.open_in_new), findsOneWidget);
    await tester.tap(updateTile);
    await tester.pumpAndSettle();

    expect(adapter.openedUrls, [Uri.parse(releaseUrl)]);
    expect(find.text('Could not open the release page.'), findsNothing);
  });

  testWidgets('Failed launch reports error in row and snackbar', (
    tester,
  ) async {
    const releaseUrl = 'https://github.com/SumitPatel-HQ/tracker/releases';
    for (final adapter in [
      _FakeAppInfoAdapter(openResult: false),
      _FakeAppInfoAdapter(openError: StateError('no browser')),
    ]) {
      await tester.pumpWidget(
        _wrap(
          AboutSettings(
            adapter: adapter,
            updateConfig: const UpdateChannelConfig(destinationUrl: releaseUrl),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ListTile, 'Check for updates'));
      await tester.pumpAndSettle();

      expect(find.text('Could not open the release page.'), findsNWidgets(2));
      ScaffoldMessenger.of(
        tester.element(find.byType(AboutSettings)),
      ).clearSnackBars();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('Renders cleanly at 320dp width, 2x text scale, dark mode', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await tester.pumpWidget(
      _wrap(
        AboutSettings(
          adapter: _FakeAppInfoAdapter(
            version: const AppVersion(versionName: '0.1.0', buildCode: 7),
          ),
          updateConfig: const UpdateChannelConfig(
            destinationUrl: 'https://github.com/SumitPatel-HQ/tracker/releases',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ListTile), findsNWidgets(2));
    expect(find.text('0.1.0 (7)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('MethodChannelAppInfoAdapter parses platform responses safely', () async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const adapter = MethodChannelAppInfoAdapter();
    addTearDown(
      () => messenger.setMockMethodCallHandler(
        MethodChannelAppInfoAdapter.channel,
        null,
      ),
    );

    messenger.setMockMethodCallHandler(
      MethodChannelAppInfoAdapter.channel,
      (call) async {
        if (call.method == 'getVersionInfo') {
          return {'versionName': '1.0.2', 'buildCode': 102};
        }
        if (call.method == 'openUrl') {
          expect(call.arguments, {'url': 'https://example.com/releases'});
          return true;
        }
        return null;
      },
    );

    final version = await adapter.readVersion();
    expect(version.displayLabel, '1.0.2 (102)');
    expect(
      await adapter.openExternalUrl(Uri.parse('https://example.com/releases')),
      isTrue,
    );

    messenger.setMockMethodCallHandler(
      MethodChannelAppInfoAdapter.channel,
      (_) async => throw PlatformException(code: 'ERR'),
    );
    expect((await adapter.readVersion()).displayLabel, 'Unavailable');
    expect(
      await adapter.openExternalUrl(Uri.parse('https://example.com/releases')),
      isFalse,
    );
  });
}

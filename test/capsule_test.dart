import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_spend/app/capsule.dart';
import 'package:mindful_spend/theme/sage.dart';

void main() {
  for (final brightness in Brightness.values) {
    test('Readable palette $brightness', () {
      final c = spendTheme(brightness).colorScheme;
      for (final (a, b) in [
        (c.onSurface, c.surface),
        (c.onSurfaceVariant, c.surfaceContainerLowest),
        (c.primary, c.surfaceContainer),
        (c.onPrimary, c.primary),
        (ink, amber),
        (c.secondary, c.surface),
        (c.error, c.surfaceContainerLowest),
      ]) {
        final lum = [a.computeLuminance(), b.computeLuminance()]..sort();
        expect((lum.last + .05) / (lum.first + .05), greaterThanOrEqualTo(4.5));
      }
    });
    testWidgets('Compact navigation $brightness', (t) async {
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      int? selected;
      await t.pumpWidget(
        MaterialApp(
          theme: spendTheme(brightness),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 640),
              textScaler: TextScaler.linear(2),
            ),
            child: Scaffold(
              bottomNavigationBar: Capsule(
                index: 0,
                select: (v) => selected = v,
                add: () => selected = 4,
              ),
            ),
          ),
        ),
      );
      for (final (i, title) in [
        'Home',
        'Budget',
        'Insights',
        'History',
        'Add transaction',
      ].indexed) {
        final item = find.byTooltip(title);
        expect(t.getSize(item).width, greaterThanOrEqualTo(48));
        await t.tap(item);
        expect(selected, i);
      }
      expect(t.takeException(), isNull);
    });
  }
}

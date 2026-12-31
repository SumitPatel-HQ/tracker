import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_spend/domain/ledger.dart';
import 'package:mindful_spend/features/entry.dart';
import 'package:mindful_spend/theme/sage.dart';

/// ₹2,450.00 in paise (integer minor units, RULE-001/002).
const _total = 245000;

const _cats = <String, Category>{
  'groceries': Category(
    id: 'groceries',
    name: 'Groceries',
    kind: 'expense',
    icon: 'groceries',
  ),
  'dining': Category(
    id: 'dining',
    name: 'Dining',
    kind: 'expense',
    icon: 'dining',
  ),
  'transport': Category(
    id: 'transport',
    name: 'Transport',
    kind: 'expense',
    icon: 'transport',
  ),
  'shopping': Category(
    id: 'shopping',
    name: 'Shopping',
    kind: 'expense',
    icon: 'shopping',
  ),
};

/// Balanced existing three-line split: ₹1,000.00 + ₹900.00 + ₹550.00.
const _existing = <Line>[
  Line('groceries', 100000, 'weekly'),
  Line('dining', 90000),
  Line('transport', 55000),
];

class _Host extends StatelessWidget {
  const _Host({required this.lines, required this.onResult});

  final List<Line> lines;
  final void Function(List<Line>?) onResult;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: ElevatedButton(
        onPressed: () async {
          final result = await Navigator.of(context).push<List<Line>>(
            MaterialPageRoute<List<Line>>(
              builder: (_) => SplitEditor(_total, _cats, lines, null),
            ),
          );
          onResult(result);
        },
        child: const Text('Open split'),
      ),
    ),
  );
}

Future<void> _openSplit(
  WidgetTester tester, {
  required List<Line> lines,
  required void Function(List<Line>?) onResult,
  Size size = const Size(400, 1600),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: spendTheme(Brightness.light),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child ?? const SizedBox.shrink(),
      ),
      home: _Host(lines: lines, onResult: onResult),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Open split'));
  await tester.pumpAndSettle();
}

/// TextFormFields alternate Allocation/Memo per row, so allocations are
/// at 0, 2, 4 in field order.
Finder _field(int index) => find.byType(TextFormField).at(index);

Future<void> _enterAllocation(
  WidgetTester tester,
  int row,
  String value,
) async {
  await tester.ensureVisible(_field(row * 2));
  await tester.enterText(_field(row * 2), value);
  await tester.pump();
}

String _allocationText(WidgetTester tester, int row) {
  final fields = tester
      .widgetList<EditableText>(find.byType(EditableText))
      .toList();
  return fields[row * 2].controller.text;
}

bool _saveEnabled(WidgetTester tester) =>
    tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Save split'),
            )
            .onPressed !=
        null;

List<(String, int, String)> _tuples(List<Line>? lines) =>
    [for (final l in lines ?? const <Line>[]) (l.categoryId, l.amount, l.note)];

Future<void> _tapSaveAndExpect(
  WidgetTester tester,
  List<(String, int, String)> expected,
  List<Line>? Function() saved,
) async {
  await tester.ensureVisible(find.text('Save split'));
  await tester.tap(find.text('Save split'));
  await tester.pumpAndSettle();
  expect(_tuples(saved()), expected);
}

void main() {
  testWidgets(
    'existing ₹2,450.00 three-line split opens balanced and edits save exactly',
    (tester) async {
      List<Line>? saved;
      await _openSplit(
        tester,
        lines: _existing,
        onResult: (r) => saved = r,
      );

      expect(find.text('Split receipt'), findsOneWidget);
      expect(find.text('₹2,450.00'), findsOneWidget);
      expect(find.text('Balanced ✓'), findsOneWidget);
      expect(_saveEnabled(tester), isTrue);
      expect(find.text('Groceries'), findsOneWidget);
      expect(find.text('Dining'), findsOneWidget);
      expect(find.text('Transport'), findsOneWidget);
      expect(_allocationText(tester, 0), '1000.00');
      expect(_allocationText(tester, 1), '900.00');
      expect(_allocationText(tester, 2), '550.00');
      // SCR-004: remove control appears when there are > 2 rows.
      expect(find.byTooltip('Remove allocation'), findsNWidgets(3));

      // Row 2: ₹900.00 -> ₹950.00 makes the split ₹50.00 over.
      await _enterAllocation(tester, 1, '950.00');
      expect(find.text('₹50.00 over'), findsOneWidget);
      expect(_saveEnabled(tester), isFalse);

      // Row 3: ₹550.00 -> ₹500.00 rebalances; also edit row 2 memo.
      await _enterAllocation(tester, 2, '500.00');
      expect(find.text('Balanced ✓'), findsOneWidget);
      expect(_saveEnabled(tester), isTrue);
      await tester.ensureVisible(_field(3)); // second row's Memo field
      await tester.enterText(_field(3), 'team lunch');
      await tester.pump();

      await _tapSaveAndExpect(tester, const [
        ('groceries', 100000, 'weekly'),
        ('dining', 95000, 'team lunch'),
        ('transport', 50000, ''),
      ], () => saved);
    },
  );

  testWidgets('±1 paise imbalance disables Save split until balanced', (
    tester,
  ) async {
    await _openSplit(tester, lines: _existing, onResult: (_) {});
    expect(find.text('Balanced ✓'), findsOneWidget);
    expect(_saveEnabled(tester), isTrue);

    // +1 paisa over.
    await _enterAllocation(tester, 1, '900.01');
    await tester.pump();
    expect(find.text('₹0.01 over'), findsOneWidget);
    expect(_saveEnabled(tester), isFalse);

    // -1 paisa under.
    await _enterAllocation(tester, 1, '899.99');
    await tester.pump();
    expect(find.text('₹0.01 remaining'), findsOneWidget);
    expect(_saveEnabled(tester), isFalse);

    // Back to exact balance.
    await _enterAllocation(tester, 1, '900.00');
    await tester.pump();
    expect(find.text('Balanced ✓'), findsOneWidget);
    expect(_saveEnabled(tester), isTrue);
  });

  testWidgets('Split evenly applies RULE-003 to ₹2,450.00 over three rows', (
    tester,
  ) async {
    List<Line>? saved;
    await _openSplit(
      tester,
      lines: _existing,
      onResult: (r) => saved = r,
    );

    await tester.ensureVisible(find.text('Split evenly'));
    await tester.tap(find.text('Split evenly'));
    await tester.pump();

    // 245000 = 3 * 81666 + 2, so first two rows get +1 paisa (RULE-003).
    expect(_allocationText(tester, 0), '816.67');
    expect(_allocationText(tester, 1), '816.67');
    expect(_allocationText(tester, 2), '816.66');
    expect(find.text('Balanced ✓'), findsOneWidget);
    expect(_saveEnabled(tester), isTrue);

    await _tapSaveAndExpect(tester, const [
      ('groceries', 81667, 'weekly'),
      ('dining', 81667, ''),
      ('transport', 81666, ''),
    ], () => saved);
  });

  testWidgets('Assign remainder fills selected row to balance the split', (
    tester,
  ) async {
    List<Line>? saved;
    // ₹1,000.00 + ₹900.00 + ₹500.00 = ₹2,400.00, leaving ₹50.00.
    await _openSplit(
      tester,
      lines: const [
        Line('groceries', 100000, 'weekly'),
        Line('dining', 90000),
        Line('transport', 50000),
      ],
      onResult: (r) => saved = r,
    );

    expect(find.text('₹50.00 remaining'), findsOneWidget);
    expect(_saveEnabled(tester), isFalse);

    await tester.ensureVisible(find.text('Assign remainder').first);
    await tester.tap(find.text('Assign remainder').first);
    await tester.pump();

    // First row absorbs the remainder: ₹1,050.00.
    expect(_allocationText(tester, 0), '1050.00');
    expect(_allocationText(tester, 1), '900.00');
    expect(_allocationText(tester, 2), '500.00');
    expect(find.text('Balanced ✓'), findsOneWidget);
    expect(_saveEnabled(tester), isTrue);

    await _tapSaveAndExpect(tester, const [
      ('groceries', 105000, 'weekly'),
      ('dining', 90000, ''),
      ('transport', 50000, ''),
    ], () => saved);
  });

  testWidgets('compact 320dp at 2x text scale lays out and scrolls', (
    tester,
  ) async {
    await _openSplit(
      tester,
      lines: _existing,
      onResult: (_) {},
      size: const Size(320, 800),
      textScale: 2.0,
    );

    expect(find.text('Split receipt'), findsOneWidget);
    expect(find.text('₹2,450.00'), findsOneWidget);
    expect(find.text('Balanced ✓'), findsOneWidget);
    expect(find.text('Save split'), findsOneWidget);
    expect(_saveEnabled(tester), isTrue);
    expect(tester.takeException(), isNull);

    // Scroll the form until the third category panel is built.
    await tester.scrollUntilVisible(
      find.text('Allocation 3'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Allocation 3'), findsOneWidget);
    expect(find.text('550.00'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

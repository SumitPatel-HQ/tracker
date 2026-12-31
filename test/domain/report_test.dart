import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_spend/domain/ledger.dart';
import 'package:mindful_spend/domain/report.dart';

void main() {
  test('T08 elapsed days, flat trend, large slices and grouped filtering', () {
    final start = DateTime(2026, 1, 1), end = DateTime(2026, 1, 4);
    final week = (start: start, end: end);
    Entry purchase(int day, int n, String category) => Entry(
      id: newId(),
      kind: 'purchase',
      accountId: 'bank',
      amount: n,
      date: DateTime(2026, 1, day),
      lines: [Line(category, n)],
    );
    final empty = Report(Ledger(), week, end);
    expect(empty.chartMax, 100);
    expect(empty.slices, isEmpty);
    final flat = Report(
      Ledger(entries: [for (int i = 1; i <= 3; i++) purchase(i, 50000, 'a')]),
      week,
      end,
    );
    expect(flat.chartMax, 625);
    expect(flat.daily.values, [50000, 50000, 50000]);
    final book = Ledger(
      entries: [
        purchase(1, 5000000000000000000, 'large'),
        purchase(2, 12, 'b'),
        purchase(2, 5, 'c'),
        purchase(4, 30, 'future'),
      ],
    );
    final r = Report(book, week, end);
    expect(r.total, 5000000000000000017);
    expect(r.slices.length, 2);
    expect(r.slices.last.ids, {'b', 'c'});
    expect(
      spending(book.search(ids: r.slices.last.ids), r.slices.last.ids),
      17,
    );
    expect(r.daily.values.last, 0);
  });
}

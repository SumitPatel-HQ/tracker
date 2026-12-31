import 'ledger.dart';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime tomorrow(DateTime d) => DateTime(d.year, d.month, d.day + 1);
typedef Period = ({DateTime start, DateTime end});
typedef Slice = ({Set<String> ids, int value});

extension Receipt on Entry {
  String get label => switch (kind) {
    'purchase' => 'Expense',
    'income' => 'Income',
    'transfer' => 'Transfer',
    'opening' => 'Opening balance',
    _ => 'Correction',
  };
  int matched(Set<String> ids) => ids.isEmpty
      ? amount
      : lines
            .where((l) => ids.contains(l.categoryId))
            .fold(0, (s, l) => s + l.amount);
  int get signed => kind == 'purchase' ? -amount : amount;
}

extension Reporting on Ledger {
  String categoryName(String id) => categoryNameOrDefault(id);
  String accountName(String id) => accountNameOrDefault(id);
  Period cycle(DateTime day, [int offset = 0]) {
    final start = shiftCycle(cycleStart(day, anchor), anchor, offset);
    return (start: start, end: shiftCycle(start, anchor, 1));
  }

  String titleOf(Entry e) {
    if (e.merchant.isNotEmpty) return e.merchant;
    if (e.toId != null) {
      return '${accountName(e.accountId)} → ${accountName(e.toId!)}';
    }
    if (e.lines.length > 1) return 'Split purchase';
    return e.lines.isEmpty ? e.label : categoryName(e.lines.first.categoryId);
  }

  Iterable<Entry> search({
    Period? period,
    String? account,
    String? kind,
    Set<String> ids = const {},
    String text = '',
  }) => entries.where((e) {
    if (period != null &&
        (e.date.isBefore(period.start) || !e.date.isBefore(period.end))) {
      return false;
    }
    if (account != null && e.accountId != account && e.toId != account) {
      return false;
    }
    if (kind != null && kind != e.kind) return false;
    if (ids.isNotEmpty && !e.lines.any((l) => ids.contains(l.categoryId))) {
      return false;
    }
    return text.trim().isEmpty ||
        [
          titleOf(e),
          e.note,
          e.method,
          for (final l in e.lines) ...[l.note, categoryName(l.categoryId)],
        ].join(' ').toLowerCase().contains(text.trim().toLowerCase());
  });
}

int spending(Iterable<Entry> rows, [Set<String> ids = const {}]) => rows
    .where((e) => e.kind == 'purchase')
    .expand((e) => e.lines)
    .where((l) => ids.isEmpty || ids.contains(l.categoryId))
    .fold(0, (a, b) => a + b.amount);

class Report {
  final int total, income;
  final Map<String, int> byCategory;
  final Map<DateTime, int> daily;
  final List<Slice> slices;
  final double chartMax;
  Report._(
    this.total,
    this.income,
    this.byCategory,
    this.daily,
    this.slices,
    this.chartMax,
  );
  factory Report(
    Ledger book,
    Period period,
    DateTime today, {
    String? account,
  }) {
    final days = <DateTime, int>{
      for (
        var d = period.start;
        d.isBefore(period.end) && !d.isAfter(today);
        d = tomorrow(d)
      )
        d: 0,
    };
    final sums = <String, int>{};
    var total = 0, income = 0;
    for (final e in book.search(period: period, account: account)) {
      if (e.kind == 'income') {
        for (final l in e.lines) {
          income += l.amount;
        }
      }
      if (e.kind != 'purchase') continue;
      final d = dateOnly(e.date);
      for (final l in e.lines) {
        total += l.amount;
        sums.update(
          l.categoryId,
          (x) => x + l.amount,
          ifAbsent: () => l.amount,
        );
        if (days.containsKey(d)) days[d] = days[d]! + l.amount;
      }
    }
    final sorted = sums.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final slices = <Slice>[];
    final other = <String>{};
    int rest = 0;
    for (final row in sorted) {
      if (slices.length >= 5 || row.value <= (total - 1) ~/ 25) {
        other.add(row.key);
        rest += row.value;
      } else {
        slices.add((ids: Set.unmodifiable({row.key}), value: row.value));
      }
    }
    if (rest > 0) slices.add((ids: Set.unmodifiable(other), value: rest));
    final peak = days.values.fold<int>(0, (a, b) => a > b ? a : b);
    return Report._(
      total,
      income,
      Map.unmodifiable(sums),
      Map.unmodifiable(days),
      List.unmodifiable(slices),
      peak < 8000 ? 100 : peak / 80,
    );
  }
}

extension Peak on Report {
  int get peak => daily.values.fold<int>(0, (a, b) => a > b ? a : b);
}

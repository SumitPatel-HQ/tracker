import 'common.dart';
import 'entry.dart';

class Activity extends StatelessWidget {
  const Activity(this.s, this.e, {super.key, this.ids = const {}});
  final Session s;
  final Entry e;
  final Set<String> ids;
  @override
  Widget build(BuildContext context) {
    final b = s.book!;
    final cat = b.categories
        .where((c) => c.id == e.lines.firstOrNull?.categoryId)
        .firstOrNull;
    final part = ids.isNotEmpty && e.lines.length > 1;
    final value = s.show(part ? e.matched(ids) : e.signed);
    final compact = context.narrow || value.length > 12;
    final amount = Text(
      value,
      style: context.type.labelLarge?.copyWith(
        color: e.kind == 'income' ? context.colors.primary : null,
        fontWeight: FontWeight.w700,
      ),
    );
    return Material(
      color: context.colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => details(context),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            spacing: 12,
            children: [
              badge(context, cat?.icon ?? 'salary', warm: e.kind == 'income'),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      b.titleOf(e),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.type.titleMedium,
                    ),
                    Text(
                      '${b.accountName(e.accountId)} · ${dayLabel(e.date)}',
                      style: context.type.labelSmall,
                    ),
                    if (compact) amount,
                    if (part)
                      Text(
                        'of ${s.show(e.amount)} receipt',
                        style: context.type.labelSmall,
                      ),
                  ],
                ),
              ),
              if (!compact) amount,
            ],
          ),
        ),
      ),
    );
  }

  Future<void> details(BuildContext context) async {
    final b = s.book!;
    final result = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: EdgeInsets.all(c.gutter),
          children: [
            Text(b.titleOf(e), style: c.type.headlineSmall),
            Figure(s.show(e.signed)),
            Text(
              [
                e.label,
                b.accountName(e.accountId),
                if (e.toId != null) b.accountName(e.toId!),
                dayLabel(e.date),
                e.method,
                e.note,
              ].where((x) => x.isNotEmpty).join(' · '),
            ),
            for (final l in e.lines)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(b.categoryName(l.categoryId)),
                subtitle: Text(
                  [
                    s.show(l.amount),
                    l.note,
                  ].where((x) => x.isNotEmpty).join(' · '),
                ),
              ),
            FilledButton(
              onPressed: () => Navigator.pop(c, 'edit'),
              child: const Text('Edit transaction'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, 'delete'),
              child: Text(
                'Delete transaction',
                style: TextStyle(color: c.colors.error),
              ),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    if (result == 'edit') {
      if (!await revealForEdit(context, s) || !context.mounted) return;
      await sheet(context, QuickAdd(s, edit: e));
    }
    if (result == 'delete' && context.mounted) {
      final messenger = ScaffoldMessenger.of(context);
      try {
        await s.write((db) => db.voidEvent(e.id, true));
        messenger.showSnackBar(
          SnackBar(
            content: const Text('Transaction deleted'),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () async {
                try {
                  await s.write((db) => db.voidEvent(e.id, false));
                } catch (_) {
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Could not undo deletion.')),
                  );
                }
              },
            ),
          ),
        );
      } catch (_) {
        if (context.mounted) message(context, 'Could not delete transaction.');
      }
    }
  }
}

class Filter {
  const Filter({this.period, this.ids = const {}, this.account, this.kind});
  final Period? period;
  final Set<String> ids;
  final String? account, kind;
}

class History extends StatefulWidget {
  const History(this.s, this.filter, {super.key});
  final Session s;
  final Filter filter;
  @override
  State<History> createState() => _HistoryState();
}

class _HistoryState extends State<History> {
  late Filter f = widget.filter;
  String query = '';

  @override
  void didUpdateWidget(covariant History oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.filter != oldWidget.filter) {
      f = widget.filter;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s, b = s.book!;
    final groups = <DateTime, List<Entry>>{};
    for (final e in b.search(
      period: f.period,
      account: f.account,
      kind: f.kind,
      ids: f.ids,
      text: query,
    )) {
      (groups[dateOnly(e.date)] ??= []).add(e);
    }
    final items = <Widget>[
      TextField(
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search),
          hintText: 'Search transactions',
        ),
        onChanged: (v) => setState(() => query = v),
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          spacing: 8,
          children: [
            ActionChip(
              avatar: const Icon(Icons.tune),
              label: const Text('All filters'),
              onPressed: filters,
            ),
            for (final text in [
              f.period == null ? 'Time period' : dayLabel(f.period!.start),
              f.ids.isEmpty
                  ? 'Category'
                  : f.ids.map(b.categoryName).join(', '),
              f.account == null ? 'Account' : b.accountName(f.account!),
              f.kind ?? 'Type',
            ])
              ActionChip(label: Text(text), onPressed: filters),
            TextButton(
              onPressed: () => setState(() => f = const Filter()),
              child: const Text('Clear'),
            ),
          ],
        ),
      ),
    ];
    final rows = <(bool, DateTime?, List<Entry>?, Entry?)>[];
    if (groups.isEmpty) {
      items.add(
        const Panel([
          Text('No matching transactions. Try another search or filter.'),
        ]),
      );
    } else {
      for (final g in groups.entries) {
        rows.add((true, g.key, g.value, null));
        for (final e in g.value) {
          rows.add((false, null, null, e));
        }
      }
    }
    final headerCount = items.length;
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(
        context.gutter,
        context.gutter,
        context.gutter,
        92 + MediaQuery.paddingOf(context).bottom,
      ),
      itemCount: headerCount + rows.length,
      itemBuilder: (context, index) {
        if (index < headerCount) return items[index];
        final row = rows[index - headerCount];
        if (row.$1) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              children: [
                Text(dayLabel(row.$2!), style: context.type.labelLarge),
                Text(
                  'Spent ${s.show(spending(row.$3!, f.ids))}',
                  style: context.type.labelLarge,
                ),
              ],
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Activity(s, row.$4!, ids: f.ids),
        );
      },
    );
  }

  void filters() {
    final b = widget.s.book!;
    var period = f.period, account = f.account, kind = f.kind, ids = f.ids;
    sheet(
      context,
      StatefulBuilder(
        builder: (c, update) => FormPage(
          'Filters',
          [
            OutlinedButton(
              onPressed: () async {
                final d = await showDateRangePicker(
                  context: c,
                  firstDate: DateTime(1900),
                  lastDate: DateTime.now(),
                );
                if (d != null && c.mounted) {
                  update(() => period = (start: d.start, end: tomorrow(d.end)));
                }
              },
              child: Text(
                period == null
                    ? 'Choose dates'
                    : 'From ${dayLabel(period!.start)} to ${dayLabel(period!.end.subtract(const Duration(microseconds: 1)))}',
              ),
            ),
            pick(
              'Account',
              account ?? '',
              {'': 'All accounts', for (final a in b.accounts) a.id: a.name},
              (v) => update(() => account = v.isEmpty ? null : v),
            ),
            pick(
              'Category',
              ids.length > 1 ? 'group' : ids.firstOrNull ?? '',
              {
                '': 'All categories',
                if (ids.length > 1) 'group': 'Other (${ids.length} categories)',
                for (final cat in b.categories) cat.id: cat.name,
              },
              (v) {
                if (v != 'group') update(() => ids = v.isEmpty ? {} : {v});
              },
            ),
            pick('Type', kind ?? '', {
              '': 'All types',
              'purchase': 'Expense',
              'income': 'Income',
              'transfer': 'Transfer',
              'opening': 'Opening',
              'correction': 'Correction',
            }, (v) => update(() => kind = v.isEmpty ? null : v)),
            TextButton(
              onPressed: () => update(() {
                period = null;
                account = null;
                kind = null;
                ids = {};
              }),
              child: const Text('Clear filters'),
            ),
          ],
          'Show results',
          () async {
            setState(
              () => f = Filter(
                period: period,
                account: account,
                kind: kind,
                ids: ids,
              ),
            );
          },
          dirty: false,
        ),
      ),
    );
  }
}

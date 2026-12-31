import 'calendar_format_settings.dart';
import 'common.dart';
import 'transaction_entry_settings.dart';

class QuickAdd extends StatefulWidget {
  const QuickAdd(this.session, {this.edit, super.key});
  final Session session;
  final Entry? edit;
  @override
  State<QuickAdd> createState() => _QuickAddState();
}

class _QuickAddState extends State<QuickAdd> {
  late final book = widget.session.book!;
  late final e = widget.edit;
  late final prefs = TransactionEntryPreferences(book.prefs);
  late final calendar = CalendarFormatPreferences.fromPrefs(book.prefs);
  late final id = e?.id ?? newId();
  late String kind = e?.kind ?? prefs.defaultKind,
      raw = e == null ? '' : decimal(e!.amount),
      merchant = e?.merchant ?? '',
      note = e?.note ?? '',
      method = e?.method ?? '';
  late DateTime date = e?.date ?? dateOnly(DateTime.now());
  late final accounts = {
    for (final a in book.accounts)
      if (!a.archived || a.id == e?.accountId || a.id == e?.toId) a.id: a.name,
  };
  late String? account =
          e?.accountId ??
          book.accounts
              .where((a) => !a.archived && a.isDefault)
              .firstOrNull
              ?.id ??
          accounts.keys.firstOrNull,
      to = e?.toId,
      category = e?.lines.firstOrNull?.categoryId;
  late List<Line> split = (e?.lines.length ?? 0) > 1 ? e!.lines : [];
  bool dirty = false;
  void update(VoidCallback f) => setState(() {
    dirty = true;
    f();
  });

  void selectKind(String value) {
    if (value == kind) return;
    update(() {
      kind = value;
      split = [];
      category = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final amount = parseMoney(raw);
    final receipt = kind == 'purchase' || kind == 'income';
    final transfer = kind == 'transfer';
    final cats = {
      for (final c in book.categories)
        if ((!c.archived ||
                e?.lines.any((l) => l.categoryId == c.id) == true) &&
            c.kind == (kind == 'income' ? 'income' : 'expense'))
          c.id: c,
    };
    final recent = {
      for (final r in book.entries.take(30))
        for (final l in r.lines)
          if (cats.containsKey(l.categoryId)) l.categoryId,
      ...cats.keys,
    }.take(6);
    final issue =
        amount == null || amount == 0 || ((receipt || transfer) && amount < 0)
        ? 'Enter amount'
        : account == null
        ? 'Select account'
        : transfer && (to == null || to == account)
        ? 'Select another account'
        : receipt && split.isEmpty && category == null
        ? 'Select category'
        : split.isNotEmpty && remaining(amount, split.map((l) => l.amount)) != 0
        ? 'Balance split'
        : null;
    return FormPage(
      e == null ? 'Quick Add' : 'Edit transaction',
      [
        if (e == null)
          Row(
            children: [
              Expanded(
                child: choices(
                  {
                    ...TransactionEntryPreferences.receiptKinds,
                    if (prefs.showTransferShortcut) 'transfer': 'Transfer',
                  },
                  kind,
                  selectKind,
                ),
              ),
              if (!prefs.showTransferShortcut)
                PopupMenuButton<String>(
                  tooltip: 'More transaction types',
                  onSelected: selectKind,
                  itemBuilder: (_) => [
                    CheckedPopupMenuItem(
                      value: 'transfer',
                      checked: transfer,
                      child: const Text('Transfer'),
                    ),
                  ],
                ),
            ],
          ),
        TextFormField(
          initialValue: raw,
          style: context.type.displayMedium?.copyWith(
            color: context.colors.secondary,
          ),
          textAlign: TextAlign.center,
          keyboardType: TextInputType.numberWithOptions(
            decimal: true,
            signed: !receipt && !transfer,
          ),
          decoration: const InputDecoration(
            prefixText: '₹ ',
            hintText: '0.00',
            labelText: 'Amount',
          ),
          onChanged: (v) => update(() => raw = v),
        ),
        pick(
          transfer ? 'From' : 'Account',
          account,
          accounts,
          (v) => update(() {
            account = v;
            if (to == v) to = null;
          }),
        ),
        if (transfer) ...[
          pick(
            'To',
            to,
            Map.of(accounts)..remove(account),
            (v) => update(() => to = v),
          ),
          if (accounts.length < 2)
            const Text(
              'Add a second account in Local tools to transfer money.',
            ),
        ],
        if (receipt) ...[
          if (split.isEmpty) ...[
            LayoutBuilder(
              builder: (c, b) {
                final columns = MediaQuery.textScalerOf(c).scale(14) > 20
                    ? 2
                    : 3;
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final key in recent)
                      SizedBox(
                        width: (b.maxWidth - 8 * (columns - 1)) / columns,
                        child: Material(
                          color: category == key
                              ? softSage
                              : c.colors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(18),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => update(() => category = key),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 13,
                                horizontal: 3,
                              ),
                              child: Column(
                                spacing: 6,
                                children: [
                                  Icon(
                                    glyphFor(cats[key]!.icon),
                                    color: category == key
                                        ? ink
                                        : c.colors.onSurface,
                                  ),
                                  Text(
                                    cats[key]!.name,
                                    textAlign: TextAlign.center,
                                    style: c.type.labelSmall?.copyWith(
                                      color: category == key
                                          ? ink
                                          : c.colors.onSurface,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            pick(
              'All categories',
              category,
              cats.map((k, v) => MapEntry(k, v.name)),
              (v) => update(() => category = v),
            ),
          ] else ...[
            for (final l in split)
              Text(
                '${book.categoryName(l.categoryId)} · ${widget.session.showMoney(l.amount)}',
              ),
            TextButton(
              onPressed: () => update(() => split = []),
              child: const Text('Use one category'),
            ),
          ],
          if (kind == 'purchase')
            OutlinedButton.icon(
              onPressed: amount == null || amount <= 0
                  ? null
                  : () async {
                      final result = await Navigator.push<List<Line>>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SplitEditor(
                            amount,
                            cats,
                            split,
                            category,
                            grouping: widget.session.numberFormat.grouping,
                          ),
                        ),
                      );
                      if (result != null && mounted) {
                        update(() => split = result);
                      }
                    },
              icon: const Icon(Icons.call_split),
              label: Text(split.isEmpty ? 'Split receipt' : 'Edit split'),
            ),
        ],
        ExpansionTile(
          key: const PageStorageKey('quick-add-more'),
          title: const Text('More'),
          initiallyExpanded: e == null && prefs.expandMore,
          maintainState: true,
          childrenPadding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            field(
              'Merchant or title',
              merchant,
              (v) => update(() => merchant = v),
            ),
            ListTile(
              leading: const Icon(Icons.calendar_today_outlined),
              title: Text(calendar.dateLabel(date)),
              onTap: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: date,
                  firstDate: DateTime(1900),
                  lastDate: DateTime.now(),
                  initialEntryMode: calendar.flutterEntryMode,
                  builder: calendar.pickerBuilder,
                );
                if (d != null && mounted) update(() => date = d);
              },
            ),
            field('Note', note, (v) => update(() => note = v)),
            const SizedBox(height: 12),
            field('Payment method', method, (v) => update(() => method = v)),
          ],
        ),
      ],
      issue ?? 'Save',
      issue != null
          ? null
          : () async {
              final record = Entry(
                id: id,
                kind: kind,
                date: date,
                accountId: account!,
                amount: amount!,
                toId: transfer ? to : null,
                merchant: merchant.trim(),
                note: note.trim(),
                method: method.trim(),
                lines: !receipt
                    ? []
                    : split.isNotEmpty
                    ? split
                    : [Line(category!, amount)],
              );
              await widget.session.write(
                (db) => db.save(record, edit: e != null),
              );
            },
      dirty: dirty,
    );
  }
}

class _Part {
  _Part(this.id, [this.raw = '', this.memo = '']);
  String? id;
  String raw, memo;
  int revision = 0;
  int? get amount => optionalAmount(raw);
  void assign(int value) {
    raw = decimal(value);
    revision++;
  }
}

class SplitEditor extends StatefulWidget {
  const SplitEditor(
    this.total,
    this.cats,
    this.lines,
    this.first, {
    super.key,
    this.grouping = NumberGrouping.indian,
  });
  final int total;
  final Map<String, Category> cats;
  final List<Line> lines;
  final String? first;
  final NumberGrouping grouping;
  @override
  State<SplitEditor> createState() => _SplitEditorState();
}

class _SplitEditorState extends State<SplitEditor> {
  late final rows = widget.lines.isEmpty
      ? [_Part(widget.first), _Part(null)]
      : [
          for (final l in widget.lines)
            _Part(l.categoryId, decimal(l.amount), l.note),
        ];
  bool dirty = false;
  void change(VoidCallback f) => setState(() {
    dirty = true;
    f();
  });
  @override
  Widget build(BuildContext context) {
    final diff = draftRemaining(widget.total, rows.map((r) => r.amount ?? 0));
    final valid =
        diff == 0 && rows.every((r) => r.id != null && (r.amount ?? 0) > 0);
    final color = diff == 0
        ? context.colors.primary
        : diff != null && diff > 0
        ? context.colors.secondary
        : context.colors.error;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 4,
        title: const Text(
          'Split receipt',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: FormPage(
        money(widget.total, grouping: widget.grouping),
        [
          Semantics(
            liveRegion: true,
            child: Text(
              diff == null
                  ? 'Amount out of range'
                  : diff == 0
                  ? 'Balanced ✓'
                  : '${money(diff.abs(), grouping: widget.grouping)} ${diff > 0 ? "remaining" : "over"}',
              style: context.type.titleLarge?.copyWith(color: color),
            ),
          ),
          OutlinedButton(
            onPressed: () => change(() {
              final parts = evenSplit(widget.total, rows.length);
              for (final (i, r) in rows.indexed) {
                r.assign(parts[i]);
              }
            }),
            child: const Text('Split evenly'),
          ),
          for (final (i, r) in rows.indexed)
            Panel([
              pick(
                'Category ${i + 1}',
                r.id,
                widget.cats.map((k, v) => MapEntry(k, v.name)),
                (v) => change(() => r.id = v),
              ),
              field(
                'Allocation ${i + 1}',
                r.raw,
                (v) => change(() => r.raw = v),
                amount: true,
                key: ValueKey(r.revision),
              ),
              field('Memo', r.memo, (v) => change(() => r.memo = v)),
              Wrap(
                children: [
                  TextButton(
                    onPressed:
                        diff != null &&
                            diff > 0 &&
                            rows.every((x) => (x.amount ?? -1) >= 0)
                        ? () => change(
                            () => r.assign(
                              remaining(
                                widget.total,
                                rows
                                    .where((x) => x != r)
                                    .map((x) => x.amount ?? 0),
                              ),
                            ),
                          )
                        : null,
                    child: const Text('Assign remainder'),
                  ),
                  if (rows.length > 2)
                    IconButton(
                      tooltip: 'Remove allocation',
                      onPressed: () => change(() => rows.remove(r)),
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                ],
              ),
            ], key: ObjectKey(r)),
          TextButton.icon(
            onPressed: () => change(() => rows.add(_Part(null))),
            icon: const Icon(Icons.add),
            label: const Text('Add category'),
          ),
          if (!valid)
            const Text(
              'Choose a category and enter at least ₹0.01 for every line.',
            ),
        ],
        'Save split',
        valid
            ? () async {
                Navigator.pop(context, [
                  for (final r in rows) Line(r.id!, r.amount!, r.memo),
                ]);
              }
            : null,
        dirty: dirty,
        close: false,
      ),
    );
  }
}

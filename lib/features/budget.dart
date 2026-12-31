import '../domain/budget_charts.dart';
import 'calendar_format_settings.dart';
import 'common.dart';
import 'activity.dart';
import 'budget_charts.dart';

class BudgetCard extends StatelessWidget {
  const BudgetCard(
    this.s,
    this.title,
    this.status, {
    super.key,
    this.icon,
    this.edit,
  });
  final Session s;
  final String title;
  final BudgetStatus status;
  final String? icon;
  final VoidCallback? edit;
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (color, symbol) = switch (status.label) {
      'Over Budget' => (c.error, Icons.warning_amber_rounded),
      'Nearing Limit' => (c.secondary, Icons.timelapse),
      _ => (c.primary, Icons.check_circle_outline),
    };
    return Panel([
      Row(
        spacing: 10,
        children: [
          if (icon != null) badge(context, icon!),
          Expanded(child: Text(title, style: context.type.titleMedium)),
          if (edit != null)
            IconButton(
              tooltip: 'Edit budget',
              onPressed: edit,
              icon: const Icon(Icons.edit_outlined),
            ),
        ],
      ),
      if (status.limit > 0) ...[
        Figure(
          '${s.show(status.left.abs())} ${status.left < 0 ? "over" : "left"}',
          style: context.type.headlineSmall,
        ),
        Text(
          '${s.show(status.spent)} of ${s.show(status.limit)}',
          style: context.type.bodyMedium,
        ),
        LinearProgressIndicator(
          minHeight: 12,
          borderRadius: BorderRadius.circular(12),
          value: s.hidden ? 0 : status.fraction,
          color: color,
          backgroundColor: c.surfaceContainer,
        ),
        if (!s.hidden)
          Wrap(
            spacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Icon(symbol, color: color, size: 18),
              Text(
                status.label,
                style: context.type.labelMedium?.copyWith(color: color),
              ),
              Text(
                '· ${s.showPercent(status.spent, status.limit)} used',
                style: context.type.labelSmall,
              ),
            ],
          ),
      ] else ...[
        Text('${s.show(status.spent)} spent · No limit set'),
        if (edit != null)
          TextButton(onPressed: edit, child: const Text('Set a budget')),
      ],
    ]);
  }
}

void editBudget(BuildContext context, Session s, DateTime start) async {
  if (!await revealForEdit(context, s) || !context.mounted) return;
  final b = s.book!;
  final calendar = CalendarFormatPreferences.fromPrefs(b.prefs);
  final cats = b.categories.where(
    (c) => c.kind == 'expense' && (!c.archived || b.limit(start, c.id) > 0),
  );
  String initial(int n) => n == 0 ? '' : decimal(n);
  var total = initial(b.limit(start));
  final caps = {for (final c in cats) c.id: initial(b.limit(start, c.id))};
  int read(String value) {
    final n = optionalAmount(value);
    if (n == null || n < 0) {
      throw const FormatException(
        'Use a positive amount with up to two decimals, or leave blank.',
      );
    }
    return n;
  }

  sheet(
    context,
    FormPage(
      'Edit budget',
      [
        Text('Cycle starting ${calendar.dateLabel(start)}'),
        field('Monthly limit', total, (v) => total = v, amount: true),
        const Text('Category caps are independent. Leave blank for no limit.'),
        for (final c in cats)
          field(c.name, caps[c.id]!, (v) => caps[c.id] = v, amount: true),
      ],
      'Save budget',
      () => s.write(
        (db) => db.budget(
          start,
          read(total),
          caps.map((k, v) => MapEntry(k, read(v))),
        ),
      ),
    ),
  );
}

class Budget extends StatefulWidget {
  const Budget(this.s, {super.key});
  final Session s;
  @override
  State<Budget> createState() => _BudgetState();
}

class _BudgetState extends State<Budget> {
  int offset = 0;
  String? selectedCategoryId;
  String? accountId;
  Ledger? _lastBook;
  DateTime? _lastToday;
  int? _lastOffset;
  String? _lastCategoryId;
  String? _lastAccountId;
  Report? _cachedReport;
  Period? _cachedPeriod;
  BudgetPaceProjection? _cachedPace;
  BudgetOverlayProjection? _cachedOverlay;

  @override
  Widget build(BuildContext context) {
    final s = widget.s,
        b = s.book!,
        today = dateOnly(DateTime.now());
    final calendar = CalendarFormatPreferences.fromPrefs(b.prefs);
    final activeCategoryId =
        selectedCategoryId != null &&
            b.categories.any((c) => c.id == selectedCategoryId)
        ? selectedCategoryId
        : null;
    final activeAccountId =
        accountId != null && b.accounts.any((a) => a.id == accountId)
        ? accountId
        : null;

    if (_cachedReport == null ||
        !identical(_lastBook, b) ||
        _lastToday != today ||
        _lastOffset != offset ||
        _lastCategoryId != activeCategoryId ||
        _lastAccountId != activeAccountId) {
      _lastBook = b;
      _lastToday = today;
      _lastOffset = offset;
      _lastCategoryId = activeCategoryId;
      _lastAccountId = activeAccountId;
      _cachedPeriod = b.cycle(today, offset);
      _cachedReport = Report(b, _cachedPeriod!, today);
      _cachedPace = BudgetPaceProjection.fromLedger(
        b,
        _cachedPeriod!,
        today,
        categoryId: activeCategoryId,
        accountId: activeAccountId,
      );
      _cachedOverlay = BudgetOverlayProjection.fromLedger(
        b,
        _cachedPeriod!,
        today,
        categoryId: activeCategoryId,
        accountId: activeAccountId,
      );
    }
    final period = _cachedPeriod!,
        r = _cachedReport!,
        pace = _cachedPace!,
        overlay = _cachedOverlay!;
    final visibleCategories = [
      for (final c in b.categories)
        if (c.kind == 'expense' &&
            (b.limit(period.start, c.id) > 0 ||
                r.byCategory.containsKey(c.id)))
          c,
    ];
    final chartTitle = activeCategoryId == null
        ? 'Monthly budget'
        : b.categoryName(activeCategoryId);
    return ListView(
      padding: EdgeInsets.fromLTRB(
        context.gutter,
        context.gutter,
        context.gutter,
        92 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Previous cycle',
              onPressed: () => setState(() => offset--),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${calendar.dateLabel(period.start)} – '
                  '${calendar.dateLabel(period.end.subtract(const Duration(microseconds: 1)))}',
                ),
              ),
            ),
            IconButton(
              tooltip: 'Next cycle',
              onPressed: () => setState(() => offset++),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        BudgetCard(
          s,
          'Monthly budget',
          BudgetStatus(r.total, b.limit(period.start)),
          edit: () => editBudget(context, s, period.start),
        ),
        if (visibleCategories.isNotEmpty) ...[
          const SizedBox(height: 8),
          choices<String>(
            {
              '': 'Total budget',
              for (final c in visibleCategories) c.id: c.name,
            },
            activeCategoryId ?? '',
            (id) => setState(
              () => selectedCategoryId =
                  (id.isEmpty || id == activeCategoryId) ? null : id,
            ),
          ),
        ],
        if (b.accounts.length > 1) ...[
          const SizedBox(height: 8),
          pick(
            'Account',
            activeAccountId ?? '',
            {'': 'All accounts', for (final a in b.accounts) a.id: a.name},
            (v) => setState(() => accountId = v.isEmpty ? null : v),
          ),
        ],
        BudgetPaceChart(
          session: s,
          projection: pace,
          title: chartTitle,
        ),
        BudgetOverlayChart(
          session: s,
          projection: overlay,
          title: chartTitle,
        ),
        const SizedBox(height: 16),
        Text('Category caps', style: context.type.titleLarge),
        for (final c in visibleCategories)
          BudgetCard(
            s,
            c.name,
            BudgetStatus(
              r.byCategory[c.id] ?? 0,
              b.limit(period.start, c.id),
            ),
            icon: c.icon,
          ),
        TextButton.icon(
          onPressed: () => editBudget(context, s, period.start),
          icon: const Icon(Icons.tune),
          label: const Text('Manage limits'),
        ),
      ],
    );
  }
}

class Home extends StatelessWidget {
  const Home(this.s, {super.key});
  final Session s;
  @override
  Widget build(BuildContext context) {
    final today = dateOnly(DateTime.now()),
        b = s.book!,
        period = b.cycle(today),
        r = Report(b, period, today);
    return ListView(
      padding: EdgeInsets.fromLTRB(
        context.gutter,
        context.gutter,
        context.gutter,
        92 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        Center(child: Text('Today’s spend', style: context.type.labelLarge)),
        Center(
          child: Figure(
            s.show(r.daily[today] ?? 0),
            style: context.type.displayMedium?.copyWith(
              color: context.colors.secondary,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            'This cycle · ${s.show(r.total)}',
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 16),
        BudgetCard(
          s,
          'Monthly budget',
          BudgetStatus(r.total, b.limit(period.start)),
          edit: () => editBudget(context, s, period.start),
        ),
        Panel([
          Text('Total owned balance', style: context.type.labelMedium),
          Figure(s.show(b.owned), style: context.type.headlineSmall),
          Text(
            'Income this cycle · ${s.show(r.income)}',
            style: context.type.labelMedium,
          ),
        ], tint: context.colors.surfaceContainer),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Recent activity', style: context.type.titleLarge),
            TextButton(
              onPressed: () => context.go('/history'),
              child: const Text('View all'),
            ),
          ],
        ),
        if (b.entries.isEmpty)
          const Panel([
            Text('No spending logged yet. Tap + to add your first purchase.'),
          ]),
        for (final e in b.entries.take(5))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Activity(s, e),
          ),
      ],
    );
  }
}

import 'activity.dart';
import 'calendar_format_settings.dart';
import 'common.dart';

const historyRowDensityKey = 'history_row_density';
const historyShowAccountKey = 'history_show_account';
const historyShowDailyTotalKey = 'history_show_daily_total';
const historyShowRowActionsKey = 'history_show_row_actions';

enum TransactionListDensity {
  standard('standard', 'Standard'),
  detailed('detailed', 'Detailed');

  const TransactionListDensity(this.value, this.label);
  final String value;
  final String label;

  static TransactionListDensity fromPref(String? raw) =>
      raw == detailed.value ? detailed : standard;
}

class TransactionListLayout {
  const TransactionListLayout({
    this.density = TransactionListDensity.standard,
    this.showAccount = true,
    this.showDailyTotal = true,
    this.showRowActions = false,
  });

  static const defaults = TransactionListLayout();

  final TransactionListDensity density;
  final bool showAccount;
  final bool showDailyTotal;
  final bool showRowActions;

  bool get isDetailed => density == TransactionListDensity.detailed;

  factory TransactionListLayout.fromPrefs(Map<String, String> prefs) =>
      TransactionListLayout(
        density: TransactionListDensity.fromPref(prefs[historyRowDensityKey]),
        showAccount: prefs[historyShowAccountKey] != 'false',
        showDailyTotal: prefs[historyShowDailyTotalKey] != 'false',
        showRowActions: prefs[historyShowRowActionsKey] == 'true',
      );
}

Future<void> _saveLayoutSetting(
  BuildContext context,
  Future<void> Function() save,
) async {
  try {
    await save();
  } catch (_) {
    if (context.mounted) message(context, 'Could not save this preference.');
  }
}

class TransactionListSettings extends StatelessWidget {
  const TransactionListSettings(this.s, {super.key});
  final Session s;

  static final DateTime _previewDate = DateTime(2026, 12, 15);
  static final Ledger _previewLedger = Ledger(
    accounts: const [
      Account(id: 'preview-bank', name: 'Bank', kind: 'bank'),
    ],
    categories: const [
      Category(
        id: 'preview-groceries',
        name: 'Groceries',
        kind: 'expense',
        icon: 'shopping_basket',
      ),
      Category(
        id: 'preview-home',
        name: 'Home',
        kind: 'expense',
        icon: 'home',
      ),
    ],
    entries: [
      Entry(
        id: 'preview-entry-1',
        kind: 'purchase',
        date: _previewDate,
        accountId: 'preview-bank',
        amount: 125000,
        merchant: 'Fresh Mart',
        note: 'Weekly produce and pantry',
        lines: const [
          Line('preview-groceries', 85000),
          Line('preview-home', 40000),
        ],
      ),
    ],
  );

  Session _previewSession() {
    final preview = Session()
      ..book = _previewLedger
      ..hidden = s.hidden;
    return preview;
  }

  @override
  Widget build(BuildContext context) {
    final layout = TransactionListLayout.fromPrefs(s.book!.prefs);
    final calendar = CalendarFormatPreferences.fromPrefs(s.book!.prefs);
    final previewSession = _previewSession();
    final previewEntry = _previewLedger.entries.first;

    Widget previewHeader(TransactionListLayout previewLayout) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 8,
        runSpacing: 4,
        children: [
          Text(calendar.dateLabel(_previewDate), style: context.type.labelLarge),
          if (previewLayout.showDailyTotal)
            Text(
              'Spent ${previewSession.show(spending(_previewLedger.entries))}',
              style: context.type.labelLarge,
            ),
        ],
      ),
    );

    Widget previewCard(String title, TransactionListDensity density) {
      final selected = layout.density == density;
      final previewLayout = TransactionListLayout(
        density: density,
        showAccount: layout.showAccount,
        showDailyTotal: layout.showDailyTotal,
        showRowActions: layout.showRowActions,
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Text(
            selected ? '$title · Active' : title,
            style: context.type.labelLarge?.copyWith(
              color: selected ? context.colors.primary : null,
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected
                    ? context.colors.primary
                    : context.colors.outlineVariant.withValues(alpha: 0.4),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  previewHeader(previewLayout),
                  Activity(
                    previewSession,
                    previewEntry,
                    layout: previewLayout,
                    interactive: false,
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return PageBody('Transaction list & layout', [
      Panel([
        Text('Row style', style: context.type.titleLarge),
        choices(
          {
            TransactionListDensity.standard:
                TransactionListDensity.standard.label,
            TransactionListDensity.detailed:
                TransactionListDensity.detailed.label,
          },
          layout.density,
          (v) => _saveLayoutSetting(
            context,
            () => s.preference(historyRowDensityKey, v.value),
          ),
        ),
        const Text(
          'Detailed shows the note when present and the split count for split receipts.',
        ),
      ]),
      Panel([
        Text('Preview', style: context.type.titleLarge),
        const Text('Synthetic sample row. Changes apply to History only.'),
        previewCard('Standard', TransactionListDensity.standard),
        previewCard('Detailed', TransactionListDensity.detailed),
      ]),
      Panel([
        Text('Display options', style: context.type.titleLarge),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Show account label'),
          subtitle: const Text('Still available in transaction details'),
          value: layout.showAccount,
          onChanged: (v) => _saveLayoutSetting(
            context,
            () => s.preference(historyShowAccountKey, '$v'),
          ),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Show daily spending total'),
          subtitle: const Text('Uses the current filtered total'),
          value: layout.showDailyTotal,
          onChanged: (v) => _saveLayoutSetting(
            context,
            () => s.preference(historyShowDailyTotalKey, '$v'),
          ),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Show row actions'),
          subtitle: const Text('Show labelled Edit and Delete buttons'),
          value: layout.showRowActions,
          onChanged: (v) => _saveLayoutSetting(
            context,
            () => s.preference(historyShowRowActionsKey, '$v'),
          ),
        ),
      ]),
    ]);
  }
}

import 'common.dart';

const _defaultKindKey = 'transaction_entry_default_kind';
const _transferShortcutKey = 'transaction_entry_transfer_shortcut';
const _expandMoreKey = 'transaction_entry_expand_more';

class TransactionEntryPreferences {
  TransactionEntryPreferences(Map<String, String> prefs)
    : defaultKind = prefs[_defaultKindKey] == 'income' ? 'income' : 'purchase',
      showTransferShortcut = prefs[_transferShortcutKey] != 'false',
      expandMore = prefs[_expandMoreKey] == 'true';

  static const receiptKinds = {'purchase': 'Expense', 'income': 'Income'};

  final String defaultKind;
  final bool showTransferShortcut;
  final bool expandMore;
}

class TransactionEntrySettings extends StatefulWidget {
  const TransactionEntrySettings(this.session, {super.key});

  final Session session;

  @override
  State<TransactionEntrySettings> createState() =>
      _TransactionEntrySettingsState();
}

class _TransactionEntrySettingsState extends State<TransactionEntrySettings> {
  bool _saving = false;

  Future<void> _save(String key, String value) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await widget.session.preference(key, value);
    } catch (_) {
      if (mounted) message(context, 'Could not save this preference.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = TransactionEntryPreferences(widget.session.book!.prefs);
    return PageBody('Transaction Entry', [
      Panel([
        Text('Default type for new entries', style: context.type.titleLarge),
        choices(TransactionEntryPreferences.receiptKinds, prefs.defaultKind, (
          kind,
        ) {
          if (kind != prefs.defaultKind) _save(_defaultKindKey, kind);
        }),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Show Transfer shortcut'),
          subtitle: const Text(
            'Transfer is also available in Quick Add’s menu when off.',
          ),
          value: prefs.showTransferShortcut,
          onChanged: _saving ? null : (v) => _save(_transferShortcutKey, '$v'),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Expand More for new entries'),
          subtitle: const Text('Open merchant, date, note and payment method.'),
          value: prefs.expandMore,
          onChanged: _saving ? null : (v) => _save(_expandMoreKey, '$v'),
        ),
      ]),
    ]);
  }
}

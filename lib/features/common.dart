import 'package:flutter/material.dart';
import '../theme/sage.dart';
import '../domain/ledger.dart';
import '../application/session.dart';
export 'package:flutter/material.dart';
export 'package:go_router/go_router.dart';
export '../theme/sage.dart';
export '../domain/ledger.dart';
export '../domain/report.dart';
export 'format.dart';
export '../application/session.dart';

Future<bool> revealForEdit(BuildContext context, Session session) async {
  if (!session.hidden) return true;
  if (!await confirm(
    context,
    'Show amounts to edit?',
    'Amounts will remain visible until you hide them again.',
    'Show amounts',
  )) {
    return false;
  }
  if (session.hidden) session.toggle();
  return true;
}

/// Icon-picker catalog and display map.
///
/// Keys are the canonical icon keys stored on `Category.icon` by the seeded
/// defaults (see `ledger_db.dart` / `vault_web.dart`), plus extra choices for
/// user-created categories. Every value is distinct so no two categories
/// share a glyph.
const glyphs = <String, IconData>{
  'shopping_basket': Icons.shopping_basket_rounded,
  'restaurant': Icons.restaurant_rounded,
  'directions_bus': Icons.directions_bus_rounded,
  'home': Icons.home_rounded,
  'receipt_long': Icons.receipt_long_rounded,
  'spa': Icons.spa_rounded,
  'medical_services': Icons.medical_services_rounded,
  'shopping_bag': Icons.shopping_bag_rounded,
  'label_outline': Icons.label_outline,
  'payments': Icons.payments_rounded,
  'work': Icons.work_rounded,
  'card_giftcard': Icons.card_giftcard_rounded,
  'account_balance_wallet': Icons.account_balance_wallet_rounded,
  'local_cafe': Icons.local_cafe_rounded,
  'train': Icons.train_rounded,
  'favorite': Icons.favorite_rounded,
  'celebration': Icons.celebration_rounded,
  'flight': Icons.flight_rounded,
  'pets': Icons.pets_rounded,
  'sports_esports': Icons.sports_esports_rounded,
  'school': Icons.school_rounded,
  'category': Icons.category_rounded,
};

/// Legacy icon keys stored by older builds/backups (the former picker used
/// names such as `groceries` and `health`). Mapped here so existing
/// categories keep a sensible, non-duplicated glyph instead of falling
/// back to the generic category icon.
const _glyphAliases = <String, IconData>{
  'groceries': Icons.shopping_cart_rounded,
  'food': Icons.lunch_dining_rounded,
  'dining': Icons.restaurant_rounded,
  'coffee': Icons.local_cafe_rounded,
  'shopping': Icons.shopping_bag_rounded,
  'transport': Icons.directions_bus_rounded,
  'transit': Icons.train_rounded,
  'bills': Icons.receipt_long_rounded,
  'health': Icons.medical_services_rounded,
  'salary': Icons.payments_rounded,
  'fun': Icons.celebration_rounded,
  'other': Icons.category_rounded,
};

/// Human-readable accessibility labels for [glyphs] keys.
const glyphLabels = <String, String>{
  'shopping_basket': 'Shopping basket',
  'restaurant': 'Restaurant',
  'directions_bus': 'Bus',
  'home': 'Home',
  'receipt_long': 'Receipt',
  'spa': 'Wellness',
  'medical_services': 'Medical',
  'shopping_bag': 'Shopping bag',
  'label_outline': 'Label',
  'payments': 'Payments',
  'work': 'Work',
  'card_giftcard': 'Gift card',
  'account_balance_wallet': 'Wallet',
  'local_cafe': 'Cafe',
  'train': 'Train',
  'favorite': 'Favorite',
  'celebration': 'Celebration',
  'flight': 'Flight',
  'pets': 'Pets',
  'sports_esports': 'Games',
  'school': 'Education',
  'category': 'Category',
};

/// Resolves a stored category icon key (canonical or legacy) to its glyph.
IconData glyphFor(String key) =>
    glyphs[key] ?? _glyphAliases[key] ?? Icons.category_rounded;

/// Returns a human-readable label for a category icon [key].
String glyphLabel(String key) {
  final known = glyphLabels[key];
  if (known != null) return known;
  final words = key.replaceAll('_', ' ').trim();
  if (words.isEmpty) return 'Category';
  return '${words[0].toUpperCase()}${words.substring(1)}';
}
Widget badge(BuildContext context, String key, {bool warm = false}) =>
    CircleAvatar(
      backgroundColor: warm
          ? amber.withValues(alpha: .22)
          : softSage.withValues(alpha: .2),
      foregroundColor: warm ? context.colors.secondary : context.colors.primary,
      child: Icon(glyphFor(key), size: 21),
    );
void message(BuildContext context, String text, {SnackBarAction? action}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text), action: action));
}

Future<bool> confirm(
  BuildContext context,
  String title,
  String details,
  String action,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(details),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

Future<void> sheet(BuildContext context, Widget child) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      useSafeArea: true,
      builder: (c) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
        child: child,
      ),
    );

class FormPage extends StatefulWidget {
  const FormPage(
    this.title,
    this.fields,
    this.action,
    this.submit, {
    super.key,
    this.dirty = true,
    this.close = true,
    this.showInlineSaveError = false,
  });
  final String title, action;
  final List<Widget> fields;
  final Future<void> Function()? submit;
  final bool dirty, close, showInlineSaveError;
  @override
  State<FormPage> createState() => _FormPageState();
}

class _FormPageState extends State<FormPage> {
  bool busy = false;
  String? saveError;
  Future<void> cancel() async {
    if (busy) return;
    if (!widget.dirty ||
        await confirm(
          context,
          'Discard changes?',
          'Your unsaved changes will be lost.',
          'Discard',
        )) {
      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> save() async {
    if (busy || widget.submit == null) return;
    setState(() {
      busy = true;
      saveError = null;
    });
    try {
      await widget.submit!();
      if (mounted && widget.close) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        final error = e is FormatException
            ? e.message
            : 'Could not save. Check the details and try again.';
        if (widget.showInlineSaveError) {
          setState(() => saveError = error);
        } else {
          message(context, error);
        }
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy && !widget.dirty,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) cancel();
    },
    child: SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.all(context.gutter),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.title,
                        style: context.type.headlineSmall,
                      ),
                    ),
                    if (widget.close)
                      IconButton(
                        tooltip: 'Close',
                        onPressed: busy ? null : cancel,
                        icon: const Icon(Icons.close),
                      ),
                  ],
                ),
                ...widget.fields.map(
                  (w) => Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: w,
                  ),
                ),
              ],
            ),
          ),
          if (saveError case final error?)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: context.gutter),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: TextStyle(color: context.colors.error),
                ),
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(context.gutter, 6, context.gutter, 12),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: busy || widget.submit == null ? null : save,
                child: Text(busy ? 'Saving…' : widget.action),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

Widget field(
  String label,
  String value,
  ValueChanged<String> change, {
  bool amount = false,
  bool secret = false,
  bool signed = false,
  Key? key,
  bool focus = false,
}) => TextFormField(
  key: key,
  initialValue: value,
  autofocus: focus,
  obscureText: secret,
  enableSuggestions: !secret,
  autocorrect: !secret,
  onChanged: change,
  keyboardType: amount
      ? TextInputType.numberWithOptions(decimal: true, signed: signed)
      : TextInputType.text,
  decoration: InputDecoration(
    labelText: label,
    prefixText: amount ? '₹ ' : null,
  ),
);
Widget pick<T>(
  String label,
  T? value,
  Map<T, String> choices,
  ValueChanged<T> change,
) => DropdownButtonFormField<T>(
  key: ValueKey((label, value)),
  initialValue: choices.containsKey(value) ? value : null,
  isExpanded: true,
  decoration: InputDecoration(labelText: label),
  items: [
    for (final e in choices.entries)
      DropdownMenuItem(
        value: e.key,
        child: Text(e.value, overflow: TextOverflow.ellipsis),
      ),
  ],
  onChanged: (v) {
    if (v != null) change(v);
  },
);
Widget choices<T>(Map<T, String> values, T current, ValueChanged<T> change) =>
    SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 6,
        children: [
          for (final e in values.entries)
            ChoiceChip(
              showCheckmark: false,
              label: Text(e.value),
              selected: e.key == current,
              onSelected: (_) => change(e.key),
            ),
        ],
      ),
    );
int? optionalAmount(String text) => text.trim().isEmpty ? 0 : parseMoney(text);

class SheetFrame extends StatelessWidget {
  const SheetFrame({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dark = colors.brightness == Brightness.dark;
    final border = BorderSide(
      color: colors.outlineVariant.withValues(alpha: dark ? 0.28 : 0.42),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(cardRadius),
        ),
        border: Border(top: border, left: border, right: border),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(cardRadius),
        ),
        child: child,
      ),
    );
  }
}

class PageBody extends StatelessWidget {
  const PageBody(
    this.title,
    this.children, {
    super.key,
    this.actions = const [],
  });
  final String title;
  final List<Widget> children, actions;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.colors.surfaceContainerLow,
    appBar: AppBar(
      titleSpacing: 4,
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      actions: actions,
    ),
    body: SafeArea(
      bottom: false,
      child: SheetFrame(
        child: RepaintBoundary(
          child: ListView(
            padding: EdgeInsets.all(context.gutter),
            children: children,
          ),
        ),
      ),
    ),
  );
}

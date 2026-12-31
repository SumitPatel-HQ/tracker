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

const glyphs = <String, IconData>{
  'groceries': Icons.shopping_cart_rounded,
  'food': Icons.restaurant_rounded,
  'dining': Icons.restaurant_rounded,
  'coffee': Icons.local_cafe_rounded,
  'shopping': Icons.shopping_bag_rounded,
  'transport': Icons.directions_bus_rounded,
  'transit': Icons.train_rounded,
  'home': Icons.home_rounded,
  'bills': Icons.receipt_long_rounded,
  'health': Icons.favorite_rounded,
  'salary': Icons.payments_rounded,
  'fun': Icons.celebration_rounded,
  'other': Icons.category_rounded,
};
Widget badge(BuildContext context, String key, {bool warm = false}) =>
    CircleAvatar(
      backgroundColor: warm
          ? amber.withValues(alpha: .22)
          : softSage.withValues(alpha: .2),
      foregroundColor: warm ? context.colors.secondary : context.colors.primary,
      child: Icon(glyphs[key] ?? Icons.category_rounded, size: 21),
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
  });
  final String title, action;
  final List<Widget> fields;
  final Future<void> Function()? submit;
  final bool dirty, close;
  @override
  State<FormPage> createState() => _FormPageState();
}

class _FormPageState extends State<FormPage> {
  bool busy = false;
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
    setState(() => busy = true);
    try {
      await widget.submit!();
      if (mounted && widget.close) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        message(
          context,
          e is FormatException
              ? e.message
              : 'Could not save. Check the details and try again.',
        );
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
    appBar: AppBar(title: Text(title), actions: actions),
    body: SafeArea(
      child: RepaintBoundary(
        child: ListView(
          padding: EdgeInsets.all(context.gutter),
          children: children,
        ),
      ),
    ),
  );
}

import 'common.dart';
import 'settings_routes.dart';

class Onboarding extends StatefulWidget {
  const Onboarding(this.s, {super.key});
  final Session s;
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  String name = '', kind = 'bank', opening = '';
  int anchor = 1;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: FormPage(
        'Mindful Spend',
        [
          Align(
            alignment: Alignment.centerLeft,
            child: CircleAvatar(
              radius: 32,
              backgroundColor: softSage.withValues(alpha: .25),
              child: Icon(
                Icons.spa_rounded,
                color: context.colors.primary,
                size: 36,
              ),
            ),
          ),
          Text('Your money, on your device', style: context.type.headlineSmall),
          const Text(
            'No login or cloud sync. Keep an encrypted backup somewhere safe to recover your ledger.',
          ),
          const Text(
            'Preview build · Use fictional amounts only. Device recovery checks are pending.',
          ),
          const Text('Currency · Indian rupee (INR)'),
          anchorPicker(anchor, (v) => setState(() => anchor = v)),
          Text('Your first account', style: context.type.titleLarge),
          choices(
            {'bank': 'Bank', 'cash': 'Cash'},
            kind,
            (v) => setState(() => kind = v),
          ),
          field('Account name', name, (v) => setState(() => name = v)),
          field(
            'Opening balance (optional)',
            opening,
            (v) => setState(() => opening = v),
            amount: true,
            signed: true,
          ),
          TextButton(
            onPressed: () => context.push(SettingsDestination.recoveryPath),
            child: const Text('Restore a backup'),
          ),
        ],
        'Start tracking',
        name.trim().isEmpty || optionalAmount(opening) == null
            ? null
            : () async {
                await widget.s.write(
                  (db) => db.setup(
                    name.trim(),
                    kind,
                    optionalAmount(opening)!,
                    anchor,
                  ),
                );
                if (context.mounted) context.go('/home');
              },
        dirty: false,
        close: false,
      ),
    ),
  );
}

Widget anchorPicker(int value, ValueChanged<int> change) => pick(
  'Monthly cycle starts on day',
  value,
  {for (int i = 1; i <= 31; i++) i: '$i'},
  change,
);

class Tools extends StatelessWidget {
  const Tools(this.s, {super.key});
  final Session s;
  @override
  Widget build(BuildContext context) {
    final b = s.book!;
    return PageBody('Local tools', [
      Panel([
        ListTile(
          leading: const Icon(Icons.settings_outlined),
          title: const Text('Settings'),
          onTap: () => context.push(SettingsDestination.landingPath),
        ),
        ListTile(
          leading: const Icon(Icons.shield_outlined),
          title: const Text('Backup and restore'),
          onTap: () => context.push(SettingsDestination.recoveryPath),
        ),
      ]),
      Panel([
        Text('Accounts', style: context.type.titleLarge),
        for (final a in b.accounts)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(a.name),
            subtitle: Text(
              [
                s.show(b.balance(a.id)),
                a.kind,
                if (a.archived) 'Archived',
                if (a.isDefault) 'Default',
              ].join(' · '),
            ),
            onTap: () => account(context, a),
          ),
        TextButton.icon(
          onPressed: () => account(context, null),
          icon: const Icon(Icons.add),
          label: const Text('Add account'),
        ),
      ]),
      Panel([
        Text('Categories', style: context.type.titleLarge),
        for (final (i, c) in b.categories.indexed)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: badge(context, c.icon),
            title: Text(c.name),
            subtitle: Text(c.archived ? 'Archived' : c.kind),
            onTap: () => category(context, c),
            trailing: i == 0
                ? null
                : IconButton(
                    tooltip: 'Move up',
                    onPressed: () async {
                      final ids = b.categories.map((v) => v.id).toList();
                      ids.insert(i - 1, ids.removeAt(i));
                      await s.write((db) => db.reorder(ids));
                    },
                    icon: const Icon(Icons.arrow_upward),
                  ),
          ),
        TextButton.icon(
          onPressed: () => category(context, null),
          icon: const Icon(Icons.add),
          label: const Text('Add category'),
        ),
      ]),
      const ExpansionTile(
        title: Text('Quick tips'),
        children: [
          Text(
            'Use Transfer to move money between accounts. Split a purchase to track multiple categories. Tap a history item to edit it or delete it. Archived balances still count toward your total.',
          ),
        ],
      ),
    ]);
  }

  void account(BuildContext context, Account? a) {
    String name = a?.name ?? '',
        kind = a?.kind ?? 'bank',
        opening = '',
        correction = '';
    bool archived = a?.archived ?? false,
        defaultAccount = a?.isDefault ?? false;
    final correctionId = newId();
    sheet(
      context,
      StatefulBuilder(
        builder: (c, update) => FormPage(
          a == null ? 'New account' : 'Edit account',
          [
            field('Account name', name, (v) => update(() => name = v)),
            choices(
              {'bank': 'Bank', 'cash': 'Cash'},
              kind,
              (v) => update(() => kind = v),
            ),
            if (a == null)
              field(
                'Opening balance',
                opening,
                (v) => update(() => opening = v),
                amount: true,
                signed: true,
              )
            else ...[
              Text('Balance · ${s.show(s.book!.balance(a.id))}'),
              field(
                'Adjustment (+ or −)',
                correction,
                (v) => update(() => correction = v),
                amount: true,
                signed: true,
              ),
              SwitchListTile(
                title: const Text('Archive'),
                value: archived,
                onChanged:
                    !archived &&
                        s.book!.accounts.where((v) => !v.archived).length == 1
                    ? null
                    : (v) => update(() => archived = v),
              ),
            ],
            if (!archived)
              SwitchListTile(
                title: const Text('Default for Quick Add'),
                value: defaultAccount,
                onChanged: (v) => update(() => defaultAccount = v),
              ),
          ],
          'Save account',
          name.trim().isEmpty ||
                  optionalAmount(opening) == null ||
                  optionalAmount(correction) == null
              ? null
              : () => s.write(
                  (db) => db.transaction(() async {
                    await db.account(
                      a?.id,
                      name,
                      kind,
                      opening: optionalAmount(opening)!,
                      archived: archived,
                      isDefault: defaultAccount && !archived,
                    );
                    final delta = optionalAmount(correction)!;
                    if (a != null && delta != 0) {
                      await db.save(
                        Entry(
                          id: correctionId,
                          kind: 'correction',
                          date: dateOnly(DateTime.now()),
                          accountId: a.id,
                          amount: delta,
                        ),
                      );
                    }
                  }),
                ),
        ),
      ),
    );
  }

  void category(BuildContext context, Category? cat) {
    String name = cat?.name ?? '',
        kind = cat?.kind ?? 'expense',
        icon = cat?.icon ?? 'category';
    bool archived = cat?.archived ?? false;
    sheet(
      context,
      StatefulBuilder(
        builder: (c, update) => FormPage(
          cat == null ? 'New category' : 'Edit category',
          [
            if (cat?.system != true)
              field('Category name', name, (v) => update(() => name = v))
            else
              Text(name),
            if (cat == null)
              choices(
                {'expense': 'Expense', 'income': 'Income'},
                kind,
                (v) => update(() => kind = v),
              ),
            Wrap(
              children: [
                for (final e in glyphs.entries)
                  IconButton(
                    tooltip: e.key,
                    isSelected: glyphFor(e.key) == glyphFor(icon),
                    style: IconButton.styleFrom(
                      backgroundColor: glyphFor(e.key) == glyphFor(icon)
                          ? c.colors.surfaceContainer
                          : null,
                    ),
                    icon: Icon(e.value),
                    onPressed: () => update(() => icon = e.key),
                  ),
              ],
            ),
            if (cat != null && !cat.system)
              SwitchListTile(
                title: const Text('Archive'),
                value: archived,
                onChanged: (v) => update(() => archived = v),
              ),
          ],
          'Save category',
          name.trim().isEmpty
              ? null
              : () async {
                  if (!archived &&
                      s.book!.categories.any(
                        (v) =>
                            v.id != cat?.id &&
                            !v.archived &&
                            v.name.toLowerCase() == name.trim().toLowerCase(),
                      )) {
                    throw const FormatException(
                      'This category name is already in use.',
                    );
                  }
                  await s.write(
                    (db) => db.category(
                      cat?.id,
                      name,
                      kind,
                      icon,
                      archived: archived,
                    ),
                  );
                },
        ),
      ),
    );
  }
}

import 'common.dart';

class AccountManagement extends StatelessWidget {
  const AccountManagement(this.s, {super.key});
  final Session s;

  @override
  Widget build(BuildContext context) {
    final b = s.book!;
    return Panel([
      Text('Accounts', style: context.type.titleLarge),
      if (b.accounts.isEmpty) const Text('No accounts yet.'),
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
          onTap: () => _editAccount(context, a),
        ),
      TextButton.icon(
        onPressed: () => _editAccount(context, null),
        icon: const Icon(Icons.add),
        label: const Text('Add account'),
      ),
    ]);
  }

  void _editAccount(BuildContext context, Account? a) {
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
                contentPadding: EdgeInsets.zero,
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
                contentPadding: EdgeInsets.zero,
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
}

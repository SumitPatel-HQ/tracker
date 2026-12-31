import 'account_management.dart';
import 'common.dart';
import 'settings_routes.dart';

enum _ProfileIcon {
  person('Person', Icons.person_outline),
  leaf('Leaf', Icons.spa_outlined),
  wallet('Wallet', Icons.account_balance_wallet_outlined),
  star('Star', Icons.star_outline);

  const _ProfileIcon(this.label, this.symbol);
  final String label;
  final IconData symbol;
}

class _LocalProfile {
  const _LocalProfile(this.name, this.icon);

  factory _LocalProfile.read(Session session) {
    final prefs = session.book!.prefs;
    final name = prefs[_nameKey]?.trim() ?? '';
    final iconId = prefs[_iconKey];
    return _LocalProfile(
      name.characters.length <= nameLimit ? name : '',
      _ProfileIcon.values.where((icon) => icon.name == iconId).firstOrNull ??
          _ProfileIcon.person,
    );
  }

  static const nameLimit = 40;
  static const _nameKey = 'profile_display_name';
  static const _iconKey = 'profile_icon_id';

  final String name;
  final _ProfileIcon icon;
  String get label => name.isEmpty ? 'Local profile' : name;

  Future<void> save(Session session) =>
      session.preferences({_nameKey: name, _iconKey: icon.name});
}

class ProfileSettingsTile extends StatelessWidget {
  const ProfileSettingsTile(this.session, {super.key});
  final Session session;

  @override
  Widget build(BuildContext context) {
    final profile = _LocalProfile.read(session);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(child: Icon(profile.icon.symbol)),
      title: Text(profile.label),
      subtitle: const Text('Profile & Accounts'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.pushNamed(SettingsDestination.profile.routeName),
    );
  }
}

class ProfileSettings extends StatelessWidget {
  const ProfileSettings(this.session, {super.key});
  final Session session;

  @override
  Widget build(BuildContext context) {
    final profile = _LocalProfile.read(session);
    return PageBody('Profile & Accounts', [
      Panel([
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(child: Icon(profile.icon.symbol)),
          title: Text(profile.label),
        ),
        TextButton(
          onPressed: () => _edit(context, profile),
          child: const Text('Edit profile'),
        ),
      ]),
      AccountManagement(session),
    ]);
  }

  Future<void> _edit(BuildContext context, _LocalProfile saved) {
    var name = saved.name;
    var icon = saved.icon;
    return sheet(
      context,
      StatefulBuilder(
        builder: (context, update) {
          final profile = _LocalProfile(name.trim(), icon);
          final changed = profile.name != saved.name || icon != saved.icon;
          final validName =
              profile.name.characters.length <= _LocalProfile.nameLimit;
          return FormPage(
            'Edit profile',
            [
              TextFormField(
                initialValue: name,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'Display name',
                  errorText: validName
                      ? null
                      : 'Use ${_LocalProfile.nameLimit} characters or fewer.',
                ),
                onChanged: (value) => update(() => name = value),
              ),
              Text('Profile icon', style: context.type.titleMedium),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final option in _ProfileIcon.values)
                    ChoiceChip(
                      label: Text(option.label),
                      avatar: Icon(option.symbol),
                      selected: option == icon,
                      onSelected: (_) => update(() => icon = option),
                    ),
                ],
              ),
            ],
            'Save profile',
            changed && validName ? () => profile.save(session) : null,
            dirty: changed,
            showInlineSaveError: true,
          );
        },
      ),
    );
  }
}

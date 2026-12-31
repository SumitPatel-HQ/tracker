import 'common.dart';
import 'profile_settings.dart';
import 'settings_routes.dart';

class Settings extends StatelessWidget {
  const Settings(this.session, {super.key});
  final Session session;

  @override
  Widget build(BuildContext context) {
    return PageBody('Settings', [
      Panel([ProfileSettingsTile(session)]),
      Panel([
        _destination(
          context,
          SettingsDestination.general,
          'General',
          Icons.tune_outlined,
        ),
        _destination(
          context,
          SettingsDestination.appearance,
          'Appearance',
          Icons.palette_outlined,
        ),
      ]),
      Panel([
        _destination(
          context,
          SettingsDestination.transactionList,
          'Transaction list & layout',
          Icons.view_agenda_outlined,
        ),
      ]),
      Panel([
        _destination(
          context,
          SettingsDestination.transactionEntry,
          'Transaction Entry',
          Icons.playlist_add_outlined,
        ),
      ]),
      Panel([
        _destination(
          context,
          SettingsDestination.calendarFormat,
          'Calendar Format',
          Icons.calendar_month_outlined,
        ),
      ]),
      Panel([
        _destination(
          context,
          SettingsDestination.numberFormat,
          'Number format',
          Icons.pin_outlined,
        ),
      ]),
      Panel([
        _destination(
          context,
          SettingsDestination.data,
          'Data & Backup',
          Icons.shield_outlined,
        ),
        _destination(
          context,
          SettingsDestination.about,
          'About',
          Icons.info_outline,
        ),
      ]),
      Panel([
        Text('Set once', style: context.type.titleLarge),
        const ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('Currency'),
          subtitle: Text(inrCurrencyLabel),
        ),
      ]),
    ]);
  }

  Widget _destination(
    BuildContext context,
    SettingsDestination destination,
    String title,
    IconData icon,
  ) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon, color: context.colors.primary),
    title: Text(title),
    trailing: const Icon(Icons.chevron_right),
    onTap: () => context.pushNamed(destination.routeName),
  );
}

Future<void> saveSetting(
  BuildContext context,
  Future<void> Function() save,
) async {
  try {
    await save();
  } catch (_) {
    if (context.mounted) message(context, 'Could not save this preference.');
  }
}

class AppearanceSettings extends StatelessWidget {
  const AppearanceSettings(this.s, {super.key});
  final Session s;

  @override
  Widget build(BuildContext context) {
    const themes = {'system': 'System', 'light': 'Light', 'dark': 'Dark'};
    final prefs = s.book!.prefs;
    final theme = prefs['theme_mode'];
    return PageBody('Appearance', [
      Panel([
        Text('Theme', style: context.type.titleLarge),
        choices(
          themes,
          themes.containsKey(theme) ? theme! : 'system',
          (v) => saveSetting(context, () => s.preference('theme_mode', v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Compact layout'),
          value: prefs['compact'] == 'true',
          onChanged: (v) =>
              saveSetting(context, () => s.preference('compact', '$v')),
        ),
      ]),
    ]);
  }
}

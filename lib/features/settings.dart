import 'common.dart';
import 'settings_routes.dart';
import 'tools.dart';

class Settings extends StatelessWidget {
  const Settings({super.key});

  @override
  Widget build(BuildContext context) {
    return PageBody('Settings', [
      Panel([
        const ListTile(
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(child: Icon(Icons.person_outline)),
          title: Text('Local profile'),
        ),
      ]),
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
          SettingsDestination.transactionEntry,
          'Transaction Entry',
          Icons.playlist_add_outlined,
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

Future<void> _saveSetting(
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
          (v) => _saveSetting(context, () => s.preference('theme_mode', v)),
        ),
        SwitchListTile(
          title: const Text('Compact layout'),
          value: prefs['compact'] == 'true',
          onChanged: (v) =>
              _saveSetting(context, () => s.preference('compact', '$v')),
        ),
      ]),
    ]);
  }
}

class GeneralSettings extends StatefulWidget {
  const GeneralSettings(this.s, {super.key});
  final Session s;

  @override
  State<GeneralSettings> createState() => _GeneralSettingsState();
}

class _GeneralSettingsState extends State<GeneralSettings> {
  int _pickerRevision = 0;

  // DropdownButtonFormField tracks selections locally. Rebuild it from the
  // saved value while confirmation or persistence is in progress.
  void _restoreSavedPicker() => setState(() => _pickerRevision++);

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final b = s.book!, prefs = b.prefs;
    const lockDelays = {
      AppLockDelay.immediate: 'Immediately',
      AppLockDelay.thirtySeconds: '30 seconds',
      AppLockDelay.oneMinute: '1 minute',
      AppLockDelay.fiveMinutes: '5 minutes',
    };
    return PageBody('General', [
      Panel([
        Text('Preferences', style: context.type.titleLarge),
        const Text('Indian rupee · INR'),
        KeyedSubtree(
          key: ValueKey(('anchor', _pickerRevision)),
          child: anchorPicker(b.anchor, (v) async {
            if (v == b.anchor) return;
            _restoreSavedPicker();
            if (await confirm(
                  context,
                  'Change cycle day?',
                  'Existing budgets will move to the new start day within their original month.',
                  'Change',
                ) &&
                context.mounted) {
              await _saveSetting(
                context,
                () => s.write((db) => db.setAnchor(v)),
              );
            }
          }),
        ),
        SwitchListTile(
          title: const Text('Hide amounts on launch'),
          value: prefs['hide_amounts'] == 'true',
          onChanged: (v) =>
              _saveSetting(context, () => s.preference('hide_amounts', '$v')),
        ),
      ]),
      Panel([
        Text('Security and privacy', style: context.type.titleLarge),
        SwitchListTile(
          title: const Text('App lock'),
          subtitle: const Text('Biometrics or device PIN'),
          value: s.hasLock,
          onChanged: (v) async {
            if (await s.authenticate()) {
              if (context.mounted) {
                await _saveSetting(context, () => s.preference('lock', '$v'));
              }
            } else if (context.mounted) {
              message(
                context,
                'Authentication cancelled or unavailable. Check your device lock.',
              );
            }
          },
        ),
        if (s.hasLock)
          KeyedSubtree(
            key: ValueKey(('timeout', _pickerRevision)),
            child: pick<AppLockDelay>('Lock after', s.lockDelay, lockDelays, (
              v,
            ) {
              _restoreSavedPicker();
              _saveSetting(
                context,
                () => s.preference('lock_timeout_sec', '${v.seconds}'),
              );
            }),
          ),
        const Text('Screenshots and recent app previews are blocked.'),
      ]),
      TextButton(
        onPressed: () async {
          if (!await confirm(
                context,
                'Reset ledger?',
                'This removes all accounts, transactions and settings. Save a backup first.',
                'Continue',
              ) ||
              !context.mounted) {
            return;
          }
          if (s.hasLock && !await s.authenticate()) return;
          if (!context.mounted ||
              !await confirm(
                context,
                'Delete all local data?',
                'This cannot be undone.',
                'Delete everything',
              )) {
            return;
          }
          await s.write((db) => db.reset());
          if (context.mounted) context.go('/onboarding');
        },
        child: Text(
          'Reset ledger',
          style: TextStyle(color: context.colors.error),
        ),
      ),
    ]);
  }
}

class AboutSettings extends StatelessWidget {
  const AboutSettings({super.key});

  @override
  Widget build(BuildContext context) => PageBody('About', [
    Panel([
      const Text(
        'Mindful Spend · 0.1.0 preview\nLocal only. No analytics or cloud sync.',
      ),
      TextButton(
        onPressed: () =>
            showLicensePage(context: context, applicationName: 'Mindful Spend'),
        child: const Text('Open-source licenses'),
      ),
    ]),
  ]);
}

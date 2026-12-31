import 'common.dart';
import 'settings.dart' show saveSetting;
import 'settings_routes.dart';
import 'tools.dart' show anchorPicker;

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
    final b = s.book!;
    const lockDelays = {
      AppLockDelay.immediate: 'Immediately',
      AppLockDelay.thirtySeconds: '30 seconds',
      AppLockDelay.oneMinute: '1 minute',
      AppLockDelay.fiveMinutes: '5 minutes',
    };
    return PageBody('General', [
      Panel([
        const ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('Language'),
          subtitle: Text('English'),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Edit categories'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () =>
              context.pushNamed(SettingsDestination.categories.routeName),
        ),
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
              await saveSetting(
                context,
                () => s.write((db) => db.setAnchor(v)),
              );
            }
          }, label: 'Budget cycle start (day)'),
        ),
      ]),
      Panel([
        Text('Privacy', style: context.type.titleLarge),
        SwitchListTile(
          title: const Text('Hide amounts on launch'),
          value: b.prefs['hide_amounts'] == 'true',
          onChanged: (v) =>
              saveSetting(context, () => s.preference('hide_amounts', '$v')),
        ),
        SwitchListTile(
          title: const Text('App lock'),
          subtitle: const Text('Biometrics or device PIN'),
          value: s.hasLock,
          onChanged: (v) async {
            if (await s.authenticate()) {
              if (context.mounted) {
                await saveSetting(context, () => s.preference('lock', '$v'));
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
              saveSetting(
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

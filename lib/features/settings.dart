import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'common.dart';
import 'tools.dart';

class Settings extends StatelessWidget {
  const Settings(this.s, {super.key});
  final Session s;
  @override
  Widget build(BuildContext context) {
    final b = s.book!, prefs = b.prefs;
    Future<void> change(String k, String v) async {
      try {
        await s.preference(k, v);
      } catch (_) {
        if (context.mounted) {
          message(context, 'Could not save this preference.');
        }
      }
    }

    return PageBody('Settings', [
      Panel([
        Text('Appearance', style: context.type.titleLarge),
        choices(
          {'system': 'System', 'light': 'Light', 'dark': 'Dark'},
          prefs['theme_mode'] ?? 'system',
          (v) => change('theme_mode', v),
        ),
        SwitchListTile(
          title: const Text('Compact layout'),
          value: prefs['compact'] == 'true',
          onChanged: (v) => change('compact', '$v'),
        ),
      ]),
      Panel([
        Text('Preferences', style: context.type.titleLarge),
        const Text('Indian rupee · INR'),
        anchorPicker(b.anchor, (v) async {
          if (await confirm(
            context,
            'Change cycle day?',
            'Existing budgets will move to the new start day within their original month.',
            'Change',
          )) {
            await s.write((db) => db.setAnchor(v));
          }
        }),
        SwitchListTile(
          title: const Text('Hide amounts on launch'),
          value: prefs['hide_amounts'] == 'true',
          onChanged: (v) => change('hide_amounts', '$v'),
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
              await change('lock', '$v');
            } else if (context.mounted) {
              message(
                context,
                'Authentication cancelled or unavailable. Check your device lock.',
              );
            }
          },
        ),
        if (s.hasLock)
          pick(
            'Lock after',
            prefs['lock_timeout_sec'] ?? '0',
            {
              '0': 'Immediately',
              '30': '30 seconds',
              '60': '1 minute',
              '300': '5 minutes',
            },
            (v) => change('lock_timeout_sec', v),
          ),
        const Text('Screenshots and recent app previews are blocked.'),
        ListTile(
          leading: const Icon(Icons.shield_outlined),
          title: const Text('Backup and restore'),
          onTap: () => context.push('/data'),
        ),
      ]),
      Panel([
        Text('About', style: context.type.titleLarge),
        const Text(
          'Mindful Spend · 0.1.0 preview\nLocal only. No analytics or cloud sync.',
        ),
        TextButton(
          onPressed: () => showLicensePage(
            context: context,
            applicationName: 'Mindful Spend',
          ),
          child: const Text('Open-source licenses'),
        ),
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

class DataPage extends StatefulWidget {
  const DataPage(this.s, {super.key});
  final Session s;
  @override
  State<DataPage> createState() => _DataPageState();
}

class _DataPageState extends State<DataPage> {
  final password = TextEditingController(), again = TextEditingController();
  bool busy = false;
  String? status;
  @override
  void dispose() {
    password.dispose();
    again.dispose();
    super.dispose();
  }

  Future<void> run(String action) async {
    if (busy) return;
    final s = widget.s, pass = password.text;
    final restore = action == 'restore';
    if (pass.isEmpty ||
        (!restore && (pass.trim().length < 12 || pass != again.text))) {
      setState(() => status = 'Check your passphrase and confirmation.');
      return;
    }
    setState(() {
      busy = true;
      status = null;
    });
    try {
      if (restore) {
        final files = await FilePicker.pickFiles();
        if (files.isEmpty) return;
        final file = files.single;
        if ((await file.length() ?? 0) > 67108864) {
          throw const FormatException();
        }
        final b = await s.vault.preview(await file.readAsBytes(), pass);
        final range = b.entries.isEmpty
            ? 'No transactions'
            : '${dayLabel(b.entries.last.date)} – ${dayLabel(b.entries.first.date)}';
        if (!mounted ||
            !await confirm(
              context,
              'Replace this ledger?',
              '$range\n${b.accounts.length} accounts · ${b.entries.length} transactions\nOwned balance ${s.show(b.owned)}\n\nYour current ledger will be replaced.',
              'Restore',
            )) {
          await s.vault.cancel();
          return;
        }
        try {
          s.db = await s.vault.replace(s.db);
        } catch (_) {
          s.db = null;
          await s.start();
          rethrow;
        }
        await s.start();
        if (mounted) GoRouter.maybeOf(context)?.go('/home');
      } else {
        final bytes = await s.vault.export(s.db!, pass);
        final name = 'mindful-${DateTime.now().millisecondsSinceEpoch}.msb';
        if (action == 'share') {
          final result = await SharePlus.instance.share(
            ShareParams(
              files: [
                XFile.fromData(bytes, mimeType: 'application/octet-stream'),
              ],
              fileNameOverrides: [name],
            ),
          );
          if (result.status != ShareResultStatus.success) return;
        } else if (await FilePicker.saveFile(fileName: name, bytes: bytes) ==
            null) {
          return;
        }
        await s.preference(
          'last_backup_at_utc',
          DateTime.now().toUtc().toIso8601String(),
        );
        status = 'Encrypted backup created.';
      }
    } catch (_) {
      status = restore
          ? 'Restore failed. Check the file and passphrase.'
          : 'Could not create a backup. Check storage and try again.';
    } finally {
      if (mounted) {
        password.clear();
        again.clear();
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.s.book,
        canExport = b != null && b.accounts.isNotEmpty && !widget.s.failed;
    final last = DateTime.tryParse(
      b?.prefs['last_backup_at_utc'] ?? '',
    )?.toLocal();
    return PopScope(
      canPop: !busy,
      child: PageBody('Backup and restore', [
        Panel([
          const Text(
            'Keep your passphrase safe. A forgotten passphrase cannot be recovered.',
          ),
          if (last != null) Text('Last backup · ${dayLabel(last)}'),
          TextField(
            controller: password,
            enabled: !busy,
            obscureText: true,
            enableSuggestions: false,
            autocorrect: false,
            decoration: const InputDecoration(labelText: 'Passphrase'),
          ),
          if (canExport) ...[
            const Text(
              'For a new backup, use at least 12 characters and confirm below.',
            ),
            TextField(
              controller: again,
              enabled: !busy,
              obscureText: true,
              enableSuggestions: false,
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'Confirm passphrase',
              ),
            ),
            FilledButton(
              onPressed: busy ? null : () => run('save'),
              child: const Text('Save encrypted backup'),
            ),
            OutlinedButton(
              onPressed: busy ? null : () => run('share'),
              child: const Text('Share encrypted backup'),
            ),
          ],
          const Text(
            'To restore, enter the original passphrase and choose a backup to preview.',
          ),
          OutlinedButton(
            onPressed: busy ? null : () => run('restore'),
            child: const Text('Choose backup'),
          ),
          if (busy) const LinearProgressIndicator(),
          if (status != null) Semantics(liveRegion: true, child: Text(status!)),
        ]),
      ]),
    );
  }
}

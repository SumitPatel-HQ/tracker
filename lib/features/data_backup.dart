import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'common.dart';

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

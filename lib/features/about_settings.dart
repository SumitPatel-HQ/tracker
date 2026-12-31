import '../platform/app_info.dart';
import 'common.dart';

class AboutSettings extends StatefulWidget {
  const AboutSettings({
    super.key,
    this.adapter = const MethodChannelAppInfoAdapter(),
    this.updateConfig = const UpdateChannelConfig.fromEnvironment(),
  });

  final AppInfoAdapter adapter;
  final UpdateChannelConfig updateConfig;

  @override
  State<AboutSettings> createState() => _AboutSettingsState();
}

class _AboutSettingsState extends State<AboutSettings> {
  AppVersion? _version;
  bool _opening = false;
  bool _launchFailed = false;

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    AppVersion version;
    try {
      version = await widget.adapter.readVersion();
    } catch (_) {
      version = const AppVersion();
    }
    if (!mounted) return;
    setState(() => _version = version);
  }

  Future<void> _checkForUpdates(Uri uri) async {
    if (_opening) return;
    setState(() {
      _opening = true;
      _launchFailed = false;
    });
    var opened = false;
    try {
      opened = await widget.adapter.openExternalUrl(uri);
    } catch (_) {
      opened = false;
    }
    if (!mounted) return;
    setState(() {
      _opening = false;
      _launchFailed = !opened;
    });
    if (!opened) {
      message(context, 'Could not open the release page.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final uri = widget.updateConfig.approvedUri;
    final updateStatus = uri == null
        ? 'No update channel configured for this build.'
        : _launchFailed
        ? 'Could not open the release page.'
        : 'Open release page in your browser';

    return PageBody('About', [
      Panel([
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Current application version'),
          subtitle: Text(_version?.displayLabel ?? 'Loading…'),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Check for updates'),
          subtitle: Text(updateStatus),
          trailing: uri == null ? null : const Icon(Icons.open_in_new),
          onTap: uri == null || _opening ? null : () => _checkForUpdates(uri),
        ),
      ]),
    ]);
  }
}

import 'package:flutter/services.dart';

/// Installed application version metadata read from the platform.
class AppVersion {
  const AppVersion({this.versionName, this.buildCode});

  final String? versionName;
  final int? buildCode;

  String get displayLabel {
    final name = versionName?.trim();
    final hasName = name != null && name.isNotEmpty;
    if (hasName && buildCode != null) return '$name ($buildCode)';
    if (hasName) return name;
    if (buildCode != null) return 'Build $buildCode';
    return 'Unavailable';
  }
}

/// Build-time update channel configuration.
///
/// The private preview build ships with no configured update destination.
/// Release builds that distribute through an approved HTTPS release page
/// supply it with `--dart-define=MINDFUL_SPEND_UPDATE_URL=https://...`.
class UpdateChannelConfig {
  const UpdateChannelConfig({this.destinationUrl});

  const UpdateChannelConfig.fromEnvironment()
    : destinationUrl = const String.fromEnvironment(
        'MINDFUL_SPEND_UPDATE_URL',
      );

  final String? destinationUrl;

  Uri? get approvedUri {
    final raw = destinationUrl?.trim();
    if (raw == null || raw.isEmpty) return null;
    final uri = Uri.tryParse(raw);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
    return uri;
  }

  bool get isConfigured => approvedUri != null;
}

/// Narrow platform boundary for reading installed package metadata and
/// handing off an approved release URL to Android's browser.
abstract class AppInfoAdapter {
  Future<AppVersion> readVersion();
  Future<bool> openExternalUrl(Uri uri);
}

class MethodChannelAppInfoAdapter implements AppInfoAdapter {
  const MethodChannelAppInfoAdapter();

  static const channel = MethodChannel(
    'com.mindfulspend.mindful_spend/app_info',
  );

  @override
  Future<AppVersion> readVersion() async {
    try {
      final result = await channel.invokeMapMethod<Object?, Object?>(
        'getVersionInfo',
      );
      if (result == null) return const AppVersion();
      final name = result['versionName'];
      final code = result['buildCode'];
      return AppVersion(
        versionName: name is String ? name : null,
        buildCode: code is int ? code : (code is num ? code.toInt() : null),
      );
    } on PlatformException {
      return const AppVersion();
    } on MissingPluginException {
      return const AppVersion();
    }
  }

  @override
  Future<bool> openExternalUrl(Uri uri) async {
    try {
      final opened = await channel.invokeMethod<bool>('openUrl', {
        'url': uri.toString(),
      });
      return opened ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}

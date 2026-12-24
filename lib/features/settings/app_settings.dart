import 'package:flutter/widgets.dart';
import 'package:sutra_ui/sutra_ui.dart';

enum ThemePreference { system, light, dark }

/// User preferences. Contains no secrets, so it is stored as plain JSON next
/// to the vault.
class AppSettings {
  const AppSettings({
    this.themeMode = ThemePreference.system,
    this.accentId = 'cobalt',
    this.customAccentHex,
    this.autoLockMinutes = 5,
    this.lockOnBackground = true,
    this.clipboardClearSeconds = 30,
    this.reminderDays = const [14, 7, 1],
    this.hideNotificationNames = true,
    this.backupFolder,
    this.backupEveryDays = 7,
    this.showSiteIcons = false,
    this.browserExtension = false,
  });

  final ThemePreference themeMode;
  final String accentId;
  final String? customAccentHex;

  /// 0 turns idle auto-lock off.
  final int autoLockMinutes;
  final bool lockOnBackground;

  /// 0 turns clipboard clearing off.
  final int clipboardClearSeconds;
  final List<int> reminderDays;
  final bool hideNotificationNames;

  /// Folder for encrypted backups; null means backups are off.
  final String? backupFolder;

  /// 0 = manual only.
  final int backupEveryDays;

  /// Off by default: showing icons means contacting each website.
  final bool showSiteIcons;

  /// Desktop: let the paired browser extension ask for logins.
  final bool browserExtension;

  static const _defaultSeed = Color(0xFF0F62FE);

  Color get accentSeed {
    if (accentId == 'custom') {
      return SuAccentColor.tryParseHex(customAccentHex ?? '') ?? _defaultSeed;
    }
    return SuAccents.byId(accentId)?.seed ?? _defaultSeed;
  }

  Brightness? get brightness => switch (themeMode) {
    ThemePreference.system => null,
    ThemePreference.light => Brightness.light,
    ThemePreference.dark => Brightness.dark,
  };

  AppSettings copyWith({
    ThemePreference? themeMode,
    String? accentId,
    Object? customAccentHex = _keep,
    int? autoLockMinutes,
    bool? lockOnBackground,
    int? clipboardClearSeconds,
    List<int>? reminderDays,
    bool? hideNotificationNames,
    Object? backupFolder = _keep,
    int? backupEveryDays,
    bool? showSiteIcons,
    bool? browserExtension,
  }) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    accentId: accentId ?? this.accentId,
    customAccentHex: identical(customAccentHex, _keep)
        ? this.customAccentHex
        : customAccentHex as String?,
    autoLockMinutes: autoLockMinutes ?? this.autoLockMinutes,
    lockOnBackground: lockOnBackground ?? this.lockOnBackground,
    clipboardClearSeconds: clipboardClearSeconds ?? this.clipboardClearSeconds,
    reminderDays: reminderDays ?? this.reminderDays,
    hideNotificationNames: hideNotificationNames ?? this.hideNotificationNames,
    backupFolder: identical(backupFolder, _keep)
        ? this.backupFolder
        : backupFolder as String?,
    backupEveryDays: backupEveryDays ?? this.backupEveryDays,
    showSiteIcons: showSiteIcons ?? this.showSiteIcons,
    browserExtension: browserExtension ?? this.browserExtension,
  );

  static const _keep = Object();

  AppSettings sanitised() => copyWith(
    autoLockMinutes: autoLockMinutes.clamp(0, 60),
    clipboardClearSeconds: clipboardClearSeconds == 0
        ? 0
        : clipboardClearSeconds.clamp(5, 300),
    reminderDays: ([...reminderDays.where((d) => d >= 0 && d <= 365)]
      ..sort((a, b) => b.compareTo(a))),
    backupEveryDays: const [0, 1, 7, 30].contains(backupEveryDays)
        ? backupEveryDays
        : 7,
  );

  Map<String, dynamic> toJson() => {
    'themeMode': themeMode.name,
    'accentId': accentId,
    'customAccentHex': customAccentHex,
    'autoLockMinutes': autoLockMinutes,
    'lockOnBackground': lockOnBackground,
    'clipboardClearSeconds': clipboardClearSeconds,
    'reminderDays': reminderDays,
    'hideNotificationNames': hideNotificationNames,
    'backupFolder': backupFolder,
    'backupEveryDays': backupEveryDays,
    'showSiteIcons': showSiteIcons,
    'browserExtension': browserExtension,
  };

  factory AppSettings.fromJson(Map<String, dynamic> j) {
    const d = AppSettings();
    T pick<T>(String k, T fallback) => j[k] is T ? j[k] as T : fallback;
    return AppSettings(
      themeMode: ThemePreference.values.firstWhere(
        (t) => t.name == j['themeMode'],
        orElse: () => d.themeMode,
      ),
      accentId: pick('accentId', d.accentId),
      customAccentHex: pick<String?>('customAccentHex', null),
      autoLockMinutes: pick('autoLockMinutes', d.autoLockMinutes),
      lockOnBackground: pick('lockOnBackground', d.lockOnBackground),
      clipboardClearSeconds: pick(
        'clipboardClearSeconds',
        d.clipboardClearSeconds,
      ),
      reminderDays: j['reminderDays'] is List
          ? [
              for (final x in j['reminderDays'] as List)
                if (x is int) x,
            ]
          : d.reminderDays,
      hideNotificationNames: pick(
        'hideNotificationNames',
        d.hideNotificationNames,
      ),
      backupFolder: pick<String?>('backupFolder', null),
      backupEveryDays: pick('backupEveryDays', d.backupEveryDays),
      showSiteIcons: pick('showSiteIcons', d.showSiteIcons),
      browserExtension: pick('browserExtension', d.browserExtension),
    ).sanitised();
  }

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.themeMode == themeMode &&
      other.accentId == accentId &&
      other.customAccentHex == customAccentHex &&
      other.autoLockMinutes == autoLockMinutes &&
      other.lockOnBackground == lockOnBackground &&
      other.clipboardClearSeconds == clipboardClearSeconds &&
      other.hideNotificationNames == hideNotificationNames &&
      other.backupFolder == backupFolder &&
      other.backupEveryDays == backupEveryDays &&
      other.showSiteIcons == showSiteIcons &&
      other.browserExtension == browserExtension &&
      other.reminderDays.length == reminderDays.length &&
      Iterable<int>.generate(reminderDays.length)
          .every((i) => other.reminderDays[i] == reminderDays[i]);

  @override
  int get hashCode => Object.hash(
    themeMode,
    accentId,
    customAccentHex,
    autoLockMinutes,
    lockOnBackground,
    clipboardClearSeconds,
    hideNotificationNames,
    Object.hashAll(reminderDays),
    showSiteIcons,
    browserExtension,
  );
}

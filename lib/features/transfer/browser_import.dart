/// Guided "import from your browser" presets: the exact steps to export a
/// password file from each browser, and recognition of the file they produce.
///
/// The files themselves are plain CSV and go through [Importer]; the browsers'
/// column names (name/url/username/password, Firefox's and Safari's variants)
/// are already covered by its aliases. This only adds the human guidance and a
/// friendlier source label.
library;

class BrowserGuide {
  const BrowserGuide({
    required this.id,
    required this.label,
    required this.steps,
    this.note,
    this.canReadDirectly = false,
  });

  final String id;
  final String label;

  /// Numbered steps the user follows in that browser to get a CSV.
  final List<String> steps;

  /// An extra caution shown under the steps.
  final String? note;

  /// True for Chromium browsers Kavach can also read without an export
  /// (macOS only). The UI offers the direct path as well.
  final bool canReadDirectly;

  static const all = <BrowserGuide>[
    BrowserGuide(
      id: 'edge',
      label: 'Microsoft Edge',
      canReadDirectly: true,
      steps: [
        'Open Edge and go to edge://password-settings (or Settings → Profiles → Passwords).',
        'Next to "Saved passwords", click the "…" menu and choose "Export passwords".',
        'Confirm with your computer password or fingerprint, and save the CSV file.',
      ],
      note:
          'Edge writes the passwords in plain text. Import it here, then delete '
          'the CSV and empty the Trash.',
    ),
    BrowserGuide(
      id: 'chrome',
      label: 'Google Chrome',
      canReadDirectly: true,
      steps: [
        'Open Chrome and go to chrome://password-manager/passwords.',
        'Click Settings, then "Export passwords" under "Export passwords".',
        'Confirm with your computer password or fingerprint, and save the CSV file.',
      ],
      note:
          'Chrome writes the passwords in plain text. Import it here, then '
          'delete the CSV and empty the Trash.',
    ),
    BrowserGuide(
      id: 'brave',
      label: 'Brave',
      canReadDirectly: true,
      steps: [
        'Open Brave and go to brave://settings/passwords.',
        'Next to "Saved passwords", open the "…" menu and choose "Export passwords".',
        'Confirm with your computer password, and save the CSV file.',
      ],
      note:
          'The exported file is plain text. Import it here, then delete the CSV '
          'and empty the Trash.',
    ),
    BrowserGuide(
      id: 'firefox',
      label: 'Firefox',
      steps: [
        'Open Firefox and go to about:logins (Menu → Passwords).',
        'Open the "…" menu at the top right and choose "Export Logins…".',
        'Confirm with your computer password, and save the CSV file.',
      ],
      note:
          'The exported file is plain text. Import it here, then delete the CSV '
          'and empty the Trash.',
    ),
    BrowserGuide(
      id: 'safari',
      label: 'Safari / macOS Passwords',
      steps: [
        'Open the Passwords app (or Safari → Settings → Passwords).',
        'Click the "…" menu at the bottom left and choose "Export All Passwords…".',
        'Confirm with Touch ID or your Mac password, and save the CSV file.',
      ],
      note:
          'The exported file is plain text. Import it here, then delete the CSV '
          'and empty the Trash.',
    ),
  ];

  static BrowserGuide? byId(String id) {
    for (final g in all) {
      if (g.id == id) return g;
    }
    return null;
  }

  /// Best-effort friendly name for the source of a CSV, from its header row,
  /// so the import summary can say "Chrome or Edge" instead of "a CSV file".
  static String? sourceLabel(List<String> header) {
    final h = header.map((c) => c.trim().toLowerCase()).toList();
    bool has(List<String> cols) => cols.every(h.contains);
    // Chrome/Edge/Brave all export: name,url,username,password,note.
    if (has(['name', 'url', 'username', 'password'])) {
      return 'a Chrome, Edge or Brave export';
    }
    // Firefox: url,username,password,httprealm,formactionorigin,guid,...
    if (has(['url', 'username', 'password', 'guid']) ||
        h.contains('httprealm') ||
        h.contains('formactionorigin')) {
      return 'a Firefox export';
    }
    // Safari / macOS Passwords: Title,URL,Username,Password,Notes,OTPAuth.
    if (has(['title', 'url', 'username', 'password']) &&
        (h.contains('otpauth') || h.contains('notes'))) {
      return 'a Safari export';
    }
    return null;
  }
}

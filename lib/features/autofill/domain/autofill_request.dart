enum AutofillMode { fill, save }

/// What the Android autofill service asks Kavach to do.
class AutofillRequest {
  const AutofillRequest({
    required this.mode,
    required this.packageName,
    required this.certSha256,
    this.webDomain,
    this.appLabel,
    this.username = '',
    this.password = '',
  });

  final AutofillMode mode;

  /// The app being filled (for a browser, the browser itself).
  final String packageName;

  /// SHA-256 of that app's signing certificate(s), as reported by Android.
  final String certSha256;

  /// The website, when the app is a browser.
  final String? webDomain;
  final String? appLabel;

  /// Only for [AutofillMode.save].
  final String username;
  final String password;

  /// What to show the user: the site for browsers, otherwise the app.
  String get displayName => webDomain ?? appLabel ?? packageName;

  static AutofillRequest fromMap(Map<Object?, Object?> m) => AutofillRequest(
    mode: m['mode'] == 'save' ? AutofillMode.save : AutofillMode.fill,
    packageName: (m['packageName'] as String?) ?? '',
    certSha256: (m['certSha256'] as String?) ?? '',
    webDomain: (m['webDomain'] as String?)?.trim().isEmpty ?? true
        ? null
        : (m['webDomain'] as String).trim().toLowerCase(),
    appLabel: m['appLabel'] as String?,
    username: (m['username'] as String?) ?? '',
    password: (m['password'] as String?) ?? '',
  );
}

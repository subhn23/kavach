import '../../vault/domain/vault_entry.dart';
import 'autofill_request.dart';

abstract final class Domains {
  /// Second-level suffixes under which people register names (`bbc.co.uk`).
  /// Not the full Public Suffix List; covers the common country cases.
  static const _multi = {
    'co.uk',
    'org.uk',
    'ac.uk',
    'gov.uk',
    'me.uk',
    'ltd.uk',
    'plc.uk',
    'com.au',
    'net.au',
    'org.au',
    'edu.au',
    'gov.au',
    'co.in',
    'net.in',
    'org.in',
    'gov.in',
    'ac.in',
    'edu.in',
    'firm.in',
    'gen.in',
    'ind.in',
    'co.nz',
    'org.nz',
    'co.jp',
    'ne.jp',
    'or.jp',
    'co.kr',
    'or.kr',
    'com.br',
    'com.mx',
    'com.ar',
    'com.cn',
    'com.hk',
    'com.sg',
    'com.tr',
    'co.za',
    'co.id',
    'co.il',
    'com.my',
    'com.ph',
    'com.pk',
    'com.ng',
  };

  static String? hostOf(String text) {
    var t = text.trim();
    if (t.isEmpty || t.contains(' ')) return null;
    if (!t.contains('://')) t = 'https://$t';
    final u = Uri.tryParse(t);
    final h = u?.host.toLowerCase();
    if (h == null || h.isEmpty) return null;
    return h.endsWith('.') ? h.substring(0, h.length - 1) : h;
  }

  static String registrable(String host) {
    var h = host.toLowerCase();
    if (h.endsWith('.')) h = h.substring(0, h.length - 1);
    if (RegExp(r'^[\d.]+$').hasMatch(h) || !h.contains('.')) return h;
    final parts = h.split('.');
    final last2 = parts.sublist(parts.length - 2).join('.');
    final keep = _multi.contains(last2) ? 3 : 2;
    if (parts.length <= keep) return h;
    return parts.sublist(parts.length - keep).join('.');
  }
}

/// Decides which entries autofill may offer. Apps match only when linked to
/// the exact package *and* signing certificate; websites match by registrable
/// domain, and only when the request comes from a known browser (any app can
/// claim a web domain in its views).
abstract final class AutofillMatcher {
  static const browsers = {
    'com.android.chrome',
    'com.chrome.beta',
    'com.chrome.dev',
    'com.chrome.canary',
    'org.chromium.chrome',
    'org.mozilla.firefox',
    'org.mozilla.firefox_beta',
    'org.mozilla.fenix',
    'org.mozilla.focus',
    'com.brave.browser',
    'com.microsoft.emmx',
    'com.sec.android.app.sbrowser',
    'com.opera.browser',
    'com.vivaldi.browser',
    'com.duckduckgo.mobile.android',
    'com.kiwibrowser.browser',
    'org.bromite.bromite',
    'app.vanadium.browser',
    'com.google.android.webview',
  };

  static bool _fillable(VaultEntry e) =>
      e.type != EntryType.note &&
      e.type != EntryType.totpOnly &&
      (e.password.isNotEmpty || e.username.isNotEmpty);

  static String? _site(AutofillRequest r) =>
      r.webDomain != null && browsers.contains(r.packageName)
      ? r.webDomain
      : null;

  static List<VaultEntry> match(List<VaultEntry> entries, AutofillRequest r) {
    final site = _site(r);
    final appTarget = 'android:${r.packageName}:${r.certSha256}';
    final scored = <(int, VaultEntry)>[];
    for (final e in entries.where(_fillable)) {
      var score = 0;
      if (site == null) {
        if (r.certSha256.isNotEmpty && e.autofillTargets.contains(appTarget)) {
          score = 3;
        }
      } else {
        final host = site;
        final reg = Domains.registrable(host);
        final hosts = [
          ?Domains.hostOf(e.url),
          for (final t in e.autofillTargets)
            if (t.startsWith('web:')) t.substring(4),
        ];
        for (final h in hosts) {
          if (h == host) {
            score = 2 > score ? 2 : score;
          } else if (Domains.registrable(h) == reg) {
            score = 1 > score ? 1 : score;
          }
        }
      }
      if (score > 0) scored.add((score, e));
    }
    scored.sort((a, b) {
      final c = b.$1.compareTo(a.$1);
      return c != 0
          ? c
          : a.$2.title.toLowerCase().compareTo(b.$2.title.toLowerCase());
    });
    return [for (final s in scored) s.$2];
  }

  static String targetFor(AutofillRequest r) {
    final site = _site(r);
    if (site != null) return 'web:${Domains.registrable(site)}';
    return 'android:${r.packageName}:${r.certSha256}';
  }

  static VaultEntry link(VaultEntry e, AutofillRequest r) {
    final t = targetFor(r);
    if (e.autofillTargets.contains(t)) return e;
    return e.copyWith(autofillTargets: [...e.autofillTargets, t]);
  }
}

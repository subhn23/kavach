import 'package:equatable/equatable.dart';

import 'vault_entry.dart';

/// Search and filter over entries. Secrets (password, TOTP, recovery codes,
/// notes) are never searched, so a typed query cannot leak them to the UI.
class VaultQuery extends Equatable {
  const VaultQuery({
    this.text = '',
    this.type,
    this.tag,
    this.onlyFavorites = false,
    this.onlyNeedsRotation = false,
  });

  final String text;
  final EntryType? type;
  final String? tag;
  final bool onlyFavorites;
  final bool onlyNeedsRotation;

  bool get isActive =>
      text.trim().isNotEmpty ||
      type != null ||
      tag != null ||
      onlyFavorites ||
      onlyNeedsRotation;

  VaultQuery copyWith({
    String? text,
    Object? type = _keep,
    Object? tag = _keep,
    bool? onlyFavorites,
    bool? onlyNeedsRotation,
  }) => VaultQuery(
    text: text ?? this.text,
    type: identical(type, _keep) ? this.type : type as EntryType?,
    tag: identical(tag, _keep) ? this.tag : tag as String?,
    onlyFavorites: onlyFavorites ?? this.onlyFavorites,
    onlyNeedsRotation: onlyNeedsRotation ?? this.onlyNeedsRotation,
  );

  static const _keep = Object();

  /// Favourites first, then by title (case-insensitive).
  List<VaultEntry> apply(List<VaultEntry> entries, DateTime now) {
    final q = text.trim().toLowerCase();
    final out = entries.where((e) {
      if (type != null && e.type != type) return false;
      if (tag != null && !e.tags.contains(tag)) return false;
      if (onlyFavorites && !e.favorite) return false;
      if (onlyNeedsRotation) {
        final s = e.expiryStatus(now);
        if (s != ExpiryStatus.expired && s != ExpiryStatus.expiringSoon) {
          return false;
        }
      }
      if (q.isEmpty) return true;
      return e.title.toLowerCase().contains(q) ||
          e.username.toLowerCase().contains(q) ||
          e.url.toLowerCase().contains(q) ||
          e.tags.any((t) => t.toLowerCase().contains(q));
    }).toList();
    out.sort((a, b) {
      if (a.favorite != b.favorite) return a.favorite ? -1 : 1;
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });
    return out;
  }

  static List<String> allTags(List<VaultEntry> entries) =>
      {for (final e in entries) ...e.tags}.toList()..sort();

  @override
  List<Object?> get props => [
    text,
    type,
    tag,
    onlyFavorites,
    onlyNeedsRotation,
  ];
}

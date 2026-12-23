import '../domain/vault_entry.dart';

/// Short human text for an entry's expiry, or null if it has none.
String? expiryText(VaultEntry e, DateTime now) {
  final exp = e.expiresAt;
  if (exp == null) return null;
  final days = DateTime.utc(
    exp.year,
    exp.month,
    exp.day,
  ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
  if (days == 0) return 'Expires today';
  if (days == 1) return 'Expires tomorrow';
  if (days > 1) return 'Expires in $days days';
  if (days == -1) return 'Expired yesterday';
  return 'Expired ${-days} days ago';
}

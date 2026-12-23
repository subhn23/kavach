import '../vault/domain/vault_entry.dart';

enum ReminderKind { warning, expiresToday, overdue }

class Reminder {
  const Reminder({
    required this.id,
    required this.entryId,
    required this.kind,
    required this.fireAt,
    required this.title,
    required this.body,
  });

  final int id;
  final String entryId;
  final ReminderKind kind;
  final DateTime fireAt;
  final String title;
  final String body;

  @override
  bool operator ==(Object other) =>
      other is Reminder &&
      other.id == id &&
      other.fireAt == fireAt &&
      other.title == title &&
      other.body == body;

  @override
  int get hashCode => Object.hash(id, fireAt, title, body);
}

/// Decides which local notifications should exist. Pure, so it can be tested
/// without any platform plugin.
abstract final class ReminderPlanner {
  static const hour = 9;

  static List<Reminder> plan(
    List<VaultEntry> entries, {
    required DateTime now,
    required List<int> days,
    required bool hideNames,
  }) {
    final offsets = {...days.where((d) => d > 0)}.toList()
      ..sort((a, b) => b.compareTo(a));
    final out = <Reminder>[];
    for (final e in entries) {
      final exp = e.expiresAt?.toLocal();
      if (exp == null) continue;
      final day = DateTime(exp.year, exp.month, exp.day);
      Reminder make(
        ReminderKind k,
        int offset,
        DateTime at,
        String title,
        String body,
      ) => Reminder(
        id: _id(e.id, k, offset),
        entryId: e.id,
        kind: k,
        fireAt: at,
        title: title,
        body: body,
      );
      if (exp.isBefore(now)) {
        final at = DateTime(now.year, now.month, now.day + 1, hour);
        out.add(
          make(
            ReminderKind.overdue,
            0,
            at,
            hideNames ? 'A password has expired' : '${e.title} has expired',
            'Rotate it in Kavach.',
          ),
        );
        continue;
      }
      for (final d in offsets) {
        final at = DateTime(day.year, day.month, day.day - d, hour);
        if (!at.isAfter(now)) continue;
        out.add(
          make(
            ReminderKind.warning,
            d,
            at,
            hideNames
                ? 'A password expires in $d ${d == 1 ? 'day' : 'days'}'
                : '${e.title} expires in $d ${d == 1 ? 'day' : 'days'}',
            'Open Kavach to rotate it.',
          ),
        );
      }
      final today = DateTime(day.year, day.month, day.day, hour);
      if (today.isAfter(now)) {
        out.add(
          make(
            ReminderKind.expiresToday,
            0,
            today,
            hideNames ? 'A password expires today' : '${e.title} expires today',
            'Open Kavach to rotate it.',
          ),
        );
      }
    }
    out.sort((a, b) => a.fireAt.compareTo(b.fireAt));
    return out;
  }

  /// Stable 31-bit id so rescheduling replaces rather than duplicates.
  static int _id(String entryId, ReminderKind k, int offset) {
    var h = 0x811c9dc5;
    for (final c in '$entryId|${k.index}|$offset'.codeUnits) {
      h = ((h ^ c) * 0x01000193) & 0x7fffffff;
    }
    return h;
  }
}

/// The platform side: schedule or cancel one notification.
abstract interface class ReminderNotifier {
  Future<void> schedule(Reminder r);
  Future<void> cancel(int id);

  /// Removes every reminder this app scheduled (used once after a restart so
  /// stale ones from deleted entries cannot fire).
  Future<void> cancelAll();
}

/// Applies a new plan by cancelling what disappeared and scheduling what is
/// new or changed. Unchanged reminders cause no platform calls.
class ReminderSync {
  ReminderSync(this._notifier);
  final ReminderNotifier _notifier;
  final Map<int, Reminder> _current = {};
  bool _primed = false;

  Future<void> apply(List<Reminder> plan) async {
    if (!_primed) {
      _primed = true;
      await _notifier.cancelAll();
    }
    final wanted = {for (final r in plan) r.id: r};
    for (final id in _current.keys.toList()) {
      if (!wanted.containsKey(id)) {
        await _notifier.cancel(id);
        _current.remove(id);
      }
    }
    for (final r in plan) {
      if (_current[r.id] == r) continue;
      await _notifier.schedule(r);
      _current[r.id] = r;
    }
  }
}

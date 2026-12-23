import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sutra_ui/sutra_ui.dart';

import '../../../app/services.dart';
import '../../vault/bloc/vault_bloc.dart';
import '../../vault/domain/password_audit.dart';
import '../../vault/domain/vault_entry.dart';
import '../../vault/view/expiry_label.dart';
import '../../vault/view/rotate_dialog.dart';

/// What needs attention: expiring passwords and weak, reused or old ones.
class HealthPage extends StatelessWidget {
  const HealthPage({super.key, this.onOpen});

  /// Open this entry in the vault.
  final ValueChanged<String>? onOpen;

  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    return BlocBuilder<VaultBloc, VaultState>(
      builder: (context, s) {
        final now = context.read<AppServices>().clock();
        final byId = {for (final e in s.entries) e.id: e};
        final withExpiry = s.entries.where((e) => e.expiresAt != null).toList()
          ..sort((a, b) => a.expiresAt!.compareTo(b.expiresAt!));
        List<VaultEntry> of(ExpiryStatus st) =>
            withExpiry.where((e) => e.expiryStatus(now) == st).toList();
        final expired = of(ExpiryStatus.expired);
        final soon = of(ExpiryStatus.expiringSoon);
        final ok = of(ExpiryStatus.ok);
        final audit = s.audit;
        final clean = expired.isEmpty && soon.isEmpty && audit.isClean;

        Widget section(
          String title,
          String keyPrefix,
          List<VaultEntry> list,
          SuStatus status,
        ) {
          if (list.isEmpty) return const SizedBox.shrink();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Heading('$title · ${list.length}'),
              for (final e in list)
                KeyedSubtree(
                  key: Key('health-$keyPrefix-${e.id}'),
                  child: SuListTile(
                    title: e.title,
                    subtitle: expiryText(e, now),
                    onTap: onOpen == null ? null : () => onOpen!(e.id),
                    leading: SuAvatar(name: e.title),
                    trailing: status == SuStatus.success
                        ? null
                        : SuButton(
                            key: Key('health-rotate-${e.id}'),
                            label: 'Rotate',
                            kind: SuButtonKind.tertiary,
                            onPressed: () => rotateEntry(context, e),
                          ),
                  ),
                ),
            ],
          );
        }

        Widget issue(AuditIssue i, String title, String hint) {
          final list = audit.of(i);
          if (list.isEmpty) return const SizedBox.shrink();
          return Column(
            key: Key('audit-${i.name}'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Heading('$title · ${list.length}'),
              Padding(
                padding: const EdgeInsets.only(bottom: SuSpace.s2),
                child: Text(hint, style: SuType.subtle(c)),
              ),
              for (final f in list)
                if (byId[f.entryId] != null)
                  KeyedSubtree(
                    key: Key('audit-${i.name}-${f.entryId}'),
                    child: SuListTile(
                      title: byId[f.entryId]!.title,
                      leading: SuAvatar(name: byId[f.entryId]!.title),
                      onTap: onOpen == null ? null : () => onOpen!(f.entryId),
                    ),
                  ),
            ],
          );
        }

        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(SuSpace.s4),
              children: [
                Text('Health', style: SuType.title(c)),
                const SizedBox(height: SuSpace.s1),
                Text(
                  'Passwords that need your attention.',
                  style: SuType.subtle(c),
                ),
                const SizedBox(height: SuSpace.s4),
                if (clean)
                  const SuNotification(
                    key: Key('health-clean'),
                    status: SuStatus.success,
                    title: 'Everything looks good',
                    message: 'No expiring, weak, reused or old passwords.',
                  ),
                section('Expired', 'expired', expired, SuStatus.error),
                section('Expiring soon', 'soon', soon, SuStatus.warning),
                issue(
                  AuditIssue.weak,
                  'Weak passwords',
                  'Short or predictable. Replace them with generated ones.',
                ),
                issue(
                  AuditIssue.reused,
                  'Reused passwords',
                  'The same password protects more than one entry.',
                ),
                issue(
                  AuditIssue.old,
                  'Not changed in a year',
                  'Consider rotating these.',
                ),
                section('Healthy with an expiry', 'ok', ok, SuStatus.success),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: SuSpace.s4, bottom: SuSpace.s2),
    child: Text(text, style: SuType.heading(SuTheme.of(context))),
  );
}

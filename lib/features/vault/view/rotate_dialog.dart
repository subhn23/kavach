import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sutra_ui/sutra_ui.dart';

import '../../../core/password/password_generator.dart';
import '../bloc/vault_bloc.dart';
import '../domain/vault_entry.dart';
import 'copy_helper.dart';

/// Generates a new password for [e], lets the user copy it, and on
/// confirmation saves it and resets the expiry. Used from the detail view and
/// the Health page.
Future<void> rotateEntry(BuildContext context, VaultEntry e) async {
  final generator = PasswordGenerator();
  var candidate = generator.generate(const PasswordOptions());
  final bloc = context.read<VaultBloc>();
  final chosen = await showSuDialog<String>(
    context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) => SuDialog(
        title: 'Rotate ${e.title}',
        actions: [
          SuButton(
            label: 'Cancel',
            kind: SuButtonKind.secondary,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          SuButton(
            key: const Key('confirm-rotate'),
            label: 'Save new password',
            onPressed: () => Navigator.of(ctx).pop(candidate),
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Change the password on the service first, then save it here. '
              'Saving also resets the expiry date.',
            ),
            const SizedBox(height: SuSpace.s3),
            SuSelectableText(
              candidate,
              key: const Key('rotate-candidate'),
              style: SuType.secret(SuTheme.of(ctx)),
            ),
            const SizedBox(height: SuSpace.s2),
            Wrap(
              children: [
                SuButton(
                  key: const Key('rotate-regenerate'),
                  label: 'Regenerate',
                  kind: SuButtonKind.tertiary,
                  onPressed: () => setLocal(
                    () =>
                        candidate = generator.generate(const PasswordOptions()),
                  ),
                ),
                SuButton(
                  key: const Key('rotate-copy'),
                  label: 'Copy',
                  kind: SuButtonKind.ghost,
                  onPressed: () => copySecret(context, candidate, 'Password'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  if (chosen != null) bloc.add(VaultEvent.rotated(e.id, chosen));
}

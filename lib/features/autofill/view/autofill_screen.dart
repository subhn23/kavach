import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sutra_ui/sutra_ui.dart';

import '../../../app/services.dart';
import '../../vault/bloc/vault_bloc.dart';
import '../../vault/domain/vault_entry.dart';
import '../autofill_cubit.dart';
import '../domain/autofill_matcher.dart';
import '../domain/autofill_request.dart';
import '../../../app/kavach_mark.dart';

/// Shown over everything while Android waits for Kavach to fill a login
/// form or to save one it just saw.
class AutofillScreen extends StatelessWidget {
  const AutofillScreen({super.key, required this.request});
  final AutofillRequest request;

  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    return ColoredBox(
      color: c.background,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: request.mode == AutofillMode.fill
                  ? _Fill(request)
                  : _Save(request),
            ),
          ),
        ),
      ),
    );
  }
}

Future<bool> _saveAndWait(BuildContext context, VaultEntry e) async {
  final bloc = context.read<VaultBloc>();
  bloc.add(VaultEvent.saved(e));
  final s = await bloc.stream
      .firstWhere((s) => s.error != null || s.entries.contains(e))
      .timeout(const Duration(seconds: 20));
  return s.error == null;
}

class _Header extends StatelessWidget {
  const _Header(this.title, this.subtitle);
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            KavachMark(size: 22, color: c.accent),
            const SizedBox(width: SuSpace.s2),
            Text('Kavach', style: SuType.heading(c)),
          ],
        ),
        const SizedBox(height: SuSpace.s4),
        Text(title, style: SuType.title(c)),
        const SizedBox(height: SuSpace.s1),
        Text(subtitle, style: SuType.subtle(c)),
        const SizedBox(height: SuSpace.s4),
      ],
    );
  }
}

class _Fill extends StatefulWidget {
  const _Fill(this.request);
  final AutofillRequest request;

  @override
  State<_Fill> createState() => _FillState();
}

class _FillState extends State<_Fill> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  AutofillRequest get r => widget.request;

  void _fill(VaultEntry e) => context.read<AutofillCubit>().complete(
    username: e.username,
    password: e.password,
  );

  Future<void> _useOther(VaultEntry e) async {
    final isSite = AutofillMatcher.targetFor(r).startsWith('web:');
    final ok = await showSuDialog<bool>(
      context,
      builder: (ctx) => SuDialog(
        title: 'Use ${e.title} here?',
        actions: [
          SuButton(
            label: 'Cancel',
            kind: SuButtonKind.secondary,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          SuButton(
            key: const Key('af-link-confirm'),
            label: 'Fill and remember',
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
        child: Text(
          isSite
              ? 'Kavach will offer this login on ${Domains.registrable(r.webDomain!)} from now on.'
              : 'Kavach will offer this login in the app "${r.appLabel ?? r.packageName}" (${r.packageName}) from now on, '
                    'as long as it is signed by the same publisher. Only do this for an app you trust: '
                    'a fake app can look exactly like the real one.',
        ),
      ),
    );
    if (ok != true || !mounted) return;
    final linked = AutofillMatcher.link(e, r);
    if (await _saveAndWait(context, linked) && mounted) _fill(linked);
  }

  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    return BlocBuilder<VaultBloc, VaultState>(
      builder: (context, s) {
        final matches = AutofillMatcher.match(s.entries, r);
        final q = _search.text.trim().toLowerCase();
        final others = q.isEmpty
            ? const <VaultEntry>[]
            : s.entries
                  .where(
                    (e) =>
                        !matches.contains(e) &&
                        e.type != EntryType.note &&
                        e.type != EntryType.totpOnly &&
                        (e.title.toLowerCase().contains(q) ||
                            e.username.toLowerCase().contains(q) ||
                            e.url.toLowerCase().contains(q)),
                  )
                  .take(20)
                  .toList();
        return ListView(
          padding: const EdgeInsets.all(SuSpace.s4),
          children: [
            _Header(
              'Fill into ${r.displayName}',
              r.webDomain != null
                  ? 'In ${r.appLabel ?? r.packageName}'
                  : r.packageName,
            ),
            if (matches.isEmpty)
              Padding(
                key: const Key('af-no-match'),
                padding: const EdgeInsets.only(bottom: SuSpace.s3),
                child: Text(
                  'No saved login for this ${r.webDomain != null ? 'site' : 'app'} yet. Search for one below.',
                  style: SuType.subtle(c),
                ),
              ),
            for (final e in matches)
              KeyedSubtree(
                key: Key('af-match-${e.id}'),
                child: SuListTile(
                  leading: SuAvatar(name: e.title),
                  title: e.title,
                  subtitle: e.username.isEmpty ? 'No username' : e.username,
                  onTap: () => _fill(e),
                ),
              ),
            const SizedBox(height: SuSpace.s4),
            SuTextField(
              key: const Key('af-search'),
              controller: _search,
              label: 'Use another login',
              hint: 'Search by name, user or website',
              onChanged: (_) => setState(() {}),
            ),
            for (final e in others)
              KeyedSubtree(
                key: Key('af-entry-${e.id}'),
                child: SuListTile(
                  leading: SuAvatar(name: e.title),
                  title: e.title,
                  subtitle: e.username,
                  onTap: () => _useOther(e),
                ),
              ),
            const SizedBox(height: SuSpace.s5),
            SuButton(
              key: const Key('af-cancel'),
              label: 'Cancel',
              kind: SuButtonKind.secondary,
              onPressed: () => context.read<AutofillCubit>().cancel(),
            ),
          ],
        );
      },
    );
  }
}

class _Save extends StatefulWidget {
  const _Save(this.request);
  final AutofillRequest request;

  @override
  State<_Save> createState() => _SaveState();
}

class _SaveState extends State<_Save> {
  late final _title = TextEditingController(text: _defaultTitle());
  late final _user = TextEditingController(text: widget.request.username);
  bool _asNew = false;
  bool _busy = false;

  AutofillRequest get r => widget.request;

  String _defaultTitle() {
    final w = r.webDomain;
    if (w != null && AutofillMatcher.browsers.contains(r.packageName)) {
      return Domains.registrable(w);
    }
    return r.appLabel ?? r.packageName;
  }

  @override
  void dispose() {
    _title.dispose();
    _user.dispose();
    super.dispose();
  }

  Future<void> _done(VaultEntry e) async {
    setState(() => _busy = true);
    final ok = await _saveAndWait(context, e);
    if (!mounted) return;
    if (ok) {
      await context.read<AutofillCubit>().complete();
    } else {
      setState(() => _busy = false);
    }
  }

  void _update(VaultEntry existing) {
    final now = context.read<AppServices>().clock();
    _done(
      AutofillMatcher.link(
        existing.rotated(newPassword: r.password, at: now),
        r,
      ),
    );
  }

  void _saveNew() {
    final s = context.read<AppServices>();
    final site = AutofillMatcher.targetFor(r);
    _done(
      VaultEntry(
        id: s.newId(),
        title: _title.text.trim().isEmpty
            ? _defaultTitle()
            : _title.text.trim(),
        username: _user.text.trim(),
        password: r.password,
        url: site.startsWith('web:') ? 'https://${r.webDomain}' : '',
        autofillTargets: [site],
        updatedAt: s.clock(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    final cancel = SuButton(
      key: const Key('af-cancel'),
      label: 'Not now',
      kind: SuButtonKind.secondary,
      onPressed: _busy ? null : () => context.read<AutofillCubit>().cancel(),
    );
    return BlocBuilder<VaultBloc, VaultState>(
      builder: (context, s) {
        final user = r.username.trim().toLowerCase();
        final same = AutofillMatcher.match(
          s.entries,
          r,
        ).where((e) => e.username.trim().toLowerCase() == user).toList();
        final existing = same.isEmpty ? null : same.first;

        if (existing != null && !_asNew) {
          if (existing.password == r.password) {
            return ListView(
              padding: const EdgeInsets.all(SuSpace.s4),
              children: [
                _Header('Already saved', r.displayName),
                Text(
                  '${existing.title} already has this password.',
                  key: const Key('af-already'),
                  style: SuType.body(c),
                ),
                const SizedBox(height: SuSpace.s4),
                cancel,
              ],
            );
          }
          return ListView(
            padding: const EdgeInsets.all(SuSpace.s4),
            children: [
              _Header(
                'Update password for ${existing.title}?',
                '${r.displayName} · ${existing.username}',
              ),
              Text(
                'You signed in with a different password than the one saved. '
                'Updating also resets the expiry date.',
                style: SuType.subtle(c),
              ),
              const SizedBox(height: SuSpace.s4),
              SuButton(
                key: const Key('af-update'),
                label: 'Update password',
                onPressed: _busy ? null : () => _update(existing),
              ),
              const SizedBox(height: SuSpace.s2),
              SuButton(
                key: const Key('af-save-new'),
                label: 'Save as a new login instead',
                kind: SuButtonKind.tertiary,
                onPressed: _busy ? null : () => setState(() => _asNew = true),
              ),
              const SizedBox(height: SuSpace.s2),
              cancel,
            ],
          );
        }

        return ListView(
          padding: const EdgeInsets.all(SuSpace.s4),
          children: [
            _Header(
              'Save login for ${r.displayName}?',
              'Stored encrypted in your vault.',
            ),
            SuTextField(
              key: const Key('af-title'),
              controller: _title,
              label: 'Name',
            ),
            const SizedBox(height: SuSpace.s3),
            SuTextField(
              key: const Key('af-username'),
              controller: _user,
              label: 'Username',
            ),
            const SizedBox(height: SuSpace.s3),
            Text(
              'Password: ${'•' * r.password.length.clamp(8, 16)}',
              style: SuType.code(c).copyWith(color: c.textSubtle),
            ),
            const SizedBox(height: SuSpace.s4),
            SuButton(
              key: const Key('af-save'),
              label: 'Save',
              icon: LucideIcons.save,
              onPressed: _busy || r.password.isEmpty ? null : _saveNew,
            ),
            const SizedBox(height: SuSpace.s2),
            cancel,
          ],
        );
      },
    );
  }
}

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sutra_ui/sutra_ui.dart';

import '../../icons/site_avatar.dart';
import '../bloc/vault_bloc.dart';
import '../domain/vault_entry.dart';
import '../domain/vault_groups.dart';
import '../domain/vault_query.dart';
import 'entry_detail.dart';
import 'entry_editor.dart';
import 'expiry_label.dart';

/// Search, list and detail for vault entries.
class VaultPage extends StatefulWidget {
  const VaultPage({super.key, this.initialSelectedId, this.startWith});

  final String? initialSelectedId;

  /// Opens the editor straight away with this draft (for example from the
  /// generator's "Use this password").
  final VaultEntry? startWith;

  @override
  State<VaultPage> createState() => _VaultPageState();
}

class _VaultPageState extends State<VaultPage> {
  String? _selected;
  VaultEntry? _draft; // new or being edited
  bool _editing = false;
  final _search = TextEditingController();
  final _open = <String>{};

  @override
  void initState() {
    super.initState();
    _selected = widget.initialSelectedId;
    if (widget.startWith != null) {
      _draft = widget.startWith;
      _editing = true;
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _query(VaultQuery q) =>
      context.read<VaultBloc>().add(VaultEvent.queryChanged(q));

  void _newEntry() => setState(() {
    _draft = null;
    _editing = true;
    _selected = null;
  });

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<VaultBloc, VaultState>(
      listenWhen: (a, b) => a.error != b.error && b.error != null,
      listener: (context, s) {
        showSuToast(
          context,
          'Could not save. Your vault was not changed.',
          status: SuStatus.error,
        );
        context.read<VaultBloc>().add(const VaultEvent.errorDismissed());
      },
      builder: (context, s) {
        final selected = s.entries.where((e) => e.id == _selected).firstOrNull;
        if (_selected != null && selected == null && !_editing) {
          // Selected entry was deleted.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _selected = null);
          });
        }
        final showDetail = _editing || selected != null;
        return SuTwoPane(
          showDetail: showDetail,
          list: _list(context, s),
          emptyDetail: const _NothingSelected(),
          detail: !showDetail
              ? const SizedBox.shrink()
              : _editing
              ? EntryEditor(
                  key: ValueKey(_draft?.id ?? 'new'),
                  initial: _draft ?? selected,
                  existingTags: VaultQuery.allTags(s.entries),
                  onDone: (saved) => setState(() {
                    _editing = false;
                    _draft = null;
                    if (saved != null) _selected = saved.id;
                  }),
                )
              : EntryDetail(
                  key: ValueKey(selected!.id),
                  entry: selected,
                  onBack: () => setState(() => _selected = null),
                  onEdit: () => setState(() {
                    _draft = selected;
                    _editing = true;
                  }),
                ),
        );
      },
    );
  }

  /// Domains are closed until tapped. Searching and the selected entry open
  /// theirs, so a match or selection is never hidden.
  List<Widget> _rows(VaultState s, List<VaultEntry> visible) {
    Widget tile(VaultEntry e, {bool grouped = false}) => _Tile(
      entry: e,
      grouped: grouped,
      appSite: VaultGroups.siteOf(e, visible),
      now: s.now ?? DateTime.now(),
      selected: e.id == _selected && !_editing,
      onTap: () => setState(() {
        _selected = e.id;
        _editing = false;
      }),
    );
    final out = <Widget>[];
    for (final row in VaultGroups.of(visible)) {
      switch (row) {
        case EntryRow(:final entry):
          out.add(tile(entry));
        case DomainRow(:final domain, :final entries):
          final open =
              _open.contains(domain) ||
              s.query.text.isNotEmpty ||
              entries.any((e) => e.id == _selected);
          out.add(
            _DomainTile(
              row: row,
              open: open,
              onTap: () => setState(() {
                if (open) {
                  _open.remove(domain);
                  if (entries.any((e) => e.id == _selected)) _selected = null;
                } else {
                  _open.add(domain);
                }
              }),
            ),
          );
          if (open) {
            out.addAll([for (final e in entries) tile(e, grouped: true)]);
          }
      }
    }
    return out;
  }

  Widget _list(BuildContext context, VaultState s) {
    final c = SuTheme.of(context);
    final q = s.query;
    final tags = VaultQuery.allTags(s.entries);
    final visible = s.visible;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            SuSpace.s4,
            SuSpace.s4,
            SuSpace.s4,
            SuSpace.s2,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SuTextField(
                key: const Key('vault-search'),
                controller: _search,
                hint: 'Search title, user, website or tag',
                onChanged: (v) => _query(q.copyWith(text: v)),
                trailing: q.text.isEmpty
                    ? null
                    : SuIconButton(
                        icon: LucideIcons.x,
                        semanticLabel: 'Clear search',
                        onPressed: () {
                          _search.clear();
                          _query(q.copyWith(text: ''));
                        },
                      ),
              ),
              const SizedBox(height: SuSpace.s2),
              Wrap(
                spacing: SuSpace.s4,
                children: [
                  SuCheckbox(
                    key: const Key('filter-favorites'),
                    label: 'Favourites',
                    value: q.onlyFavorites,
                    onChanged: (v) => _query(q.copyWith(onlyFavorites: v)),
                  ),
                  SuCheckbox(
                    key: const Key('filter-rotation'),
                    label: 'Needs rotation',
                    value: q.onlyNeedsRotation,
                    onChanged: (v) => _query(q.copyWith(onlyNeedsRotation: v)),
                  ),
                ],
              ),
              if (tags.isNotEmpty) ...[
                const SizedBox(height: SuSpace.s2),
                SuDropdown<String>(
                  key: const Key('filter-tag'),
                  hint: 'All tags',
                  options: {'': 'All tags', for (final t in tags) t: t},
                  value: q.tag ?? '',
                  onChanged: (v) =>
                      _query(q.copyWith(tag: v.isEmpty ? null : v)),
                ),
              ],
              const SizedBox(height: SuSpace.s3),
              SuButton(
                key: const Key('new-entry'),
                label: 'New entry',
                icon: LucideIcons.plus,
                onPressed: _newEntry,
              ),
            ],
          ),
        ),
        const SuDivider(),
        Expanded(
          child: !s.loaded
              ? const Center(child: SuSpinner())
              : s.entries.isEmpty
              ? _Empty(onNew: _newEntry)
              : visible.isEmpty
              ? Center(
                  key: const Key('vault-no-results'),
                  child: Padding(
                    padding: const EdgeInsets.all(SuSpace.s5),
                    child: Text(
                      'Nothing matches these filters.',
                      style: SuType.subtle(c),
                    ),
                  ),
                )
              : ListView(children: _rows(s, visible)),
        ),
      ],
    );
  }
}

class _DomainTile extends StatelessWidget {
  const _DomainTile({
    required this.row,
    required this.open,
    required this.onTap,
  });

  final DomainRow row;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    return KeyedSubtree(
      key: Key('domain-${row.domain}'),
      child: SuListTile(
        title: row.domain,
        subtitle: '${row.entries.length} logins',
        leading: SiteAvatar(
          name: row.domain,
          hosts: [
            if (!row.isSubnet) row.domain,
            ...row.entries.map(VaultGroups.hostOf).nonNulls,
          ],
        ),
        onTap: onTap,
        trailing: Icon(
          open ? LucideIcons.chevronDown : LucideIcons.chevronRight,
          size: 20,
          color: c.textSubtle,
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.entry,
    required this.now,
    required this.selected,
    required this.onTap,
    this.grouped = false,
    this.appSite,
  });

  /// For an app login, the website whose icon it borrows.
  final String? appSite;

  /// Listed under a domain: indented, with the host shown.
  final bool grouped;

  final VaultEntry entry;
  final DateTime now;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    final status = entry.expiryStatus(now);
    final text = expiryText(entry, now);
    return KeyedSubtree(
      key: Key('entry-${entry.id}'),
      child: _indent(
        SuListTile(
          title: entry.title,
          subtitle: _subtitle(),
          leading: SiteAvatar(
            name: entry.title,
            hosts: [?VaultGroups.hostOf(entry), ?appSite],
          ),
          selected: selected,
          onTap: onTap,
          trailing: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (entry.favorite)
                Icon(LucideIcons.star, size: 16, color: c.accentText),
              if (text != null && status != ExpiryStatus.ok)
                SuTag(
                  label: text,
                  status: status == ExpiryStatus.expired
                      ? SuStatus.error
                      : SuStatus.warning,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _indent(Widget child) => grouped
      ? Padding(
          padding: const EdgeInsets.only(left: SuSpace.s5),
          child: child,
        )
      : child;

  String? _subtitle() {
    final parts = [
      if (grouped) ?VaultGroups.hostOf(entry),
      if (entry.username.isNotEmpty) entry.username,
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onNew});
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    return Center(
      key: const Key('vault-empty'),
      // Scrolls when a small screen or the keyboard leaves too little room.
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(SuSpace.s5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.vault, size: 40, color: c.textSubtle),
            const SizedBox(height: SuSpace.s3),
            Text('Your vault is empty', style: SuType.heading(c)),
            const SizedBox(height: SuSpace.s2),
            Text(
              'Add a login, API key or note. Everything is encrypted on this device.',
              textAlign: TextAlign.center,
              style: SuType.subtle(c),
            ),
            const SizedBox(height: SuSpace.s4),
            SuButton(label: 'Add your first entry', onPressed: onNew),
          ],
        ),
      ),
    );
  }
}

class _NothingSelected extends StatelessWidget {
  const _NothingSelected();

  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    return Center(child: Text('Select an entry', style: SuType.subtle(c)));
  }
}

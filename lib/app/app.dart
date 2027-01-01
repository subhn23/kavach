import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sutra_ui/sutra_ui.dart';

import '../core/password/password_generator.dart';
import '../core/platform/auto_lock.dart';
import '../features/browser/view/browser_host.dart';
import '../features/authenticator/view/authenticator_page.dart';
import '../features/icons/site_avatar.dart';
import '../features/icons/site_icons.dart';
import '../features/autofill/autofill_cubit.dart';
import '../features/autofill/domain/autofill_request.dart';
import '../features/autofill/view/autofill_screen.dart';
import '../features/backup/backup_service.dart';
import '../features/backup/backup_target.dart';
import '../features/generator/bloc/generator_bloc.dart';
import '../features/generator/view/generator_page.dart';
import '../features/health/view/health_page.dart';
import '../features/reminders/reminder_planner.dart';
import '../features/session/bloc/session_bloc.dart';
import '../features/session/view/session_gate.dart';
import '../features/settings/app_settings.dart';
import '../features/settings/settings_cubit.dart';
import '../features/settings/view/settings_page.dart';
import '../features/sync/sync_cubit.dart';
import '../features/sync/sync_service.dart';
import '../features/sync/view/sync_page.dart';
import '../features/vault/bloc/vault_bloc.dart';
import '../features/vault/data/vault_repository.dart';
import '../features/vault/domain/vault_entry.dart';
import '../features/vault/view/vault_page.dart';
import 'services.dart';
import 'kavach_mark.dart';

class KavachApp extends StatefulWidget {
  /// Pass [services] for a fully wired app, or just a [repository] to use
  /// default (in-memory, no platform plugins) services, as tests do.
  KavachApp({
    super.key,
    AppServices? services,
    VaultRepository? repository,
    this.brightness,
    this.accent,
  }) : assert(services != null || repository != null),
       services = services ?? AppServices(repository: repository!);

  final AppServices services;

  /// Forces light/dark regardless of settings; null follows the settings.
  final Brightness? brightness;

  /// Forces an accent; null follows the settings.
  final Color? accent;

  @override
  State<KavachApp> createState() => _KavachAppState();
}

class _KavachAppState extends State<KavachApp> {
  late final SessionBloc _session = SessionBloc(widget.services.repository)
    ..add(const SessionEvent.started());
  late final SettingsCubit _settings = SettingsCubit(
    widget.services.settingsStore,
  )..load();
  late final AutofillCubit _autofill = AutofillCubit(widget.services.autofill);

  @override
  void dispose() {
    _session.close();
    _settings.close();
    _autofill.close();
    widget.services.clipboard.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepositoryProvider.value(
    value: widget.services,
    child: BlocProvider.value(
      value: _settings,
      child: BlocBuilder<SettingsCubit, AppSettings>(
        builder: (context, s) => SuApp(
          title: 'Kavach',
          brightness: widget.brightness ?? s.brightness,
          accent: widget.accent ?? s.accentSeed,
          home: MultiBlocProvider(
            providers: [
              BlocProvider.value(value: _session),
              BlocProvider.value(value: _autofill),
            ],
            child: BlocBuilder<AutofillCubit, AutofillRequest?>(
              builder: (context, req) => SessionGate(
                biometrics: widget.services.biometrics,
                lockedNotice: req == null ? null : _AutofillNotice(req),
                child: const UnlockedScope(child: _AutofillLayer()),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _AutofillNotice extends StatelessWidget {
  const _AutofillNotice(this.request);
  final AutofillRequest request;

  @override
  Widget build(BuildContext context) => SuNotification(
    key: const Key('autofill-notice'),
    status: SuStatus.info,
    title: request.mode == AutofillMode.fill
        ? 'Unlock to fill into ${request.displayName}'
        : 'Unlock to save the login for ${request.displayName}',
    onClose: () => context.read<AutofillCubit>().cancel(),
  );
}

/// The normal app, with any pending autofill request on top. The app stays
/// built underneath so its state survives.
class _AutofillLayer extends StatelessWidget {
  const _AutofillLayer();

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<AutofillCubit, AutofillRequest?>(
        builder: (context, req) => Stack(
          fit: StackFit.expand,
          children: [
            Offstage(offstage: req != null, child: const HomeShell()),
            if (req != null) AutofillScreen(key: ValueKey(req), request: req),
          ],
        ),
      );
}

/// Exists only while the vault is unlocked. Owns everything that must not
/// outlive an unlock: the in-memory entry list, the idle timer, the screen
/// capture block.
class UnlockedScope extends StatefulWidget {
  const UnlockedScope({super.key, required this.child});
  final Widget child;

  @override
  State<UnlockedScope> createState() => _UnlockedScopeState();
}

class _UnlockedScopeState extends State<UnlockedScope>
    with WidgetsBindingObserver {
  late final AppServices _services = context.read<AppServices>();
  late final SettingsCubit _settings = context.read<SettingsCubit>();
  late final SessionBloc _session = context.read<SessionBloc>();
  late final VaultBloc _vault = VaultBloc(
    _services.repository,
    clock: _services.clock,
  )..add(const VaultEvent.started());
  late final SyncCubit _sync = SyncCubit(_engine());

  SyncEngine? _engine() {
    final engine = _services.syncFactory?.call(
      _services.repository,
      () => _vault.add(const VaultEvent.started()),
    );
    if (engine is SyncService) engine.icons = _icons;
    return engine;
  }

  late final SiteIcons _icons = SiteIcons(
    repo: _services.repository,
    store: _services.iconStore,
    fetcher: _services.iconFetcher,
  );

  late final AutoLock _autoLock = AutoLock(
    onLock: () => _session.add(const SessionEvent.lockRequested()),
  );

  @override
  void initState() {
    super.initState();
    _applySettings(_settings.state);
    _autoLock.start();
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(_onKey);
    _services.screen.setSecure(true);
    _syncReminders();
    _autoBackup();
  }

  /// Backs up in the background when the schedule says so. Never blocks or
  /// interrupts; a failure only shows a short notice.
  Future<void> _autoBackup() async {
    final s = _settings.state;
    final folder = s.backupFolder;
    if (folder == null || s.backupEveryDays <= 0) return;
    final err = await BackupService(
      _services.repository,
      FolderBackupTarget(Directory(folder)),
      clock: _services.clock,
    ).runIfDue(s.backupEveryDays);
    if (err != null && mounted) {
      showSuToast(
        context,
        'Automatic backup failed: ${err.message}',
        status: SuStatus.warning,
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    HardwareKeyboard.instance.removeHandler(_onKey);
    _autoLock.dispose();
    _icons.dispose();
    _services.screen.setSecure(false);
    _sync.close();
    _vault.close();
    super.dispose();
  }

  bool _onKey(KeyEvent _) {
    _autoLock.touch();
    return false;
  }

  void _applySettings(AppSettings s) {
    _autoLock.configure(
      idle: Duration(minutes: s.autoLockMinutes),
      lockOnBackground: s.lockOnBackground,
    );
    _icons.setEnabled(s.showSiteIcons).then((_) => _trackIcons());
    _services.launcherIcon.use(s.accentId);
  }

  void _trackIcons() {
    if (mounted && _vault.state.loaded) _icons.track(_vault.state.entries);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _background();
    }
  }

  bool _waitingForCheck = false;

  /// Locks on leaving the app, except while our own fingerprint or PIN check
  /// covers it. If the app is still away once that ends, lock then.
  void _background() {
    final check = _services.biometrics.activePrompt;
    if (check == null) {
      _autoLock.backgrounded();
      return;
    }
    if (_waitingForCheck) return;
    _waitingForCheck = true;
    check.whenComplete(() async {
      // Give the app a moment to return to the front.
      await Future<void>.delayed(const Duration(seconds: 1));
      _waitingForCheck = false;
      if (!mounted) return;
      final now = WidgetsBinding.instance.lifecycleState;
      if (now != null && now != AppLifecycleState.resumed) {
        _autoLock.backgrounded();
      }
    });
  }

  void _syncReminders() {
    final sync = _services.reminders;
    if (sync == null) return;
    final s = _settings.state;
    final plan = ReminderPlanner.plan(
      _vault.state.entries,
      now: _services.clock(),
      days: s.reminderDays,
      hideNames: s.hideNotificationNames,
    );
    sync.apply(plan).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) => SiteIconsScope(
    icons: _icons,
    child: MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _vault),
        BlocProvider.value(value: _sync),
      ],
      child: MultiBlocListener(
        listeners: [
          BlocListener<VaultBloc, VaultState>(
            listenWhen: (a, b) => a.entries != b.entries,
            listener: (_, _) {
              _syncReminders();
              _trackIcons();
            },
          ),
          BlocListener<SettingsCubit, AppSettings>(
            listener: (_, s) {
              _applySettings(s);
              _syncReminders();
            },
          ),
        ],
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) => _autoLock.touch(),
          onPointerMove: (_) => _autoLock.touch(),
          onPointerSignal: (_) => _autoLock.touch(),
          child: BlocBuilder<SettingsCubit, AppSettings>(
            buildWhen: (a, b) => a.browserExtension != b.browserExtension,
            builder: (context, s) =>
                BrowserHost(enabled: s.browserExtension, child: widget.child),
          ),
        ),
      ),
    ),
  );
}

enum _Tab { vault, authenticator, generator, health, sync, settings }

const _destinations = [
  SuDestination(label: 'Vault', icon: LucideIcons.vault),
  SuDestination(label: 'Authenticator', icon: LucideIcons.timer),
  SuDestination(label: 'Generator', icon: LucideIcons.dices),
  SuDestination(label: 'Health', icon: LucideIcons.heartPulse),
  SuDestination(label: 'Sync', icon: LucideIcons.refreshCw),
];

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  _Tab _tab = _Tab.vault;
  String? _openId;
  VaultEntry? _draft;
  int _nonce = 0;
  late final GeneratorBloc _generator = GeneratorBloc(PasswordGenerator())
    ..add(const GeneratorEvent.generated());

  @override
  void dispose() {
    _generator.close();
    super.dispose();
  }

  void _go(_Tab t, {String? open, VaultEntry? draft}) => setState(() {
    _tab = t;
    _openId = open;
    _draft = draft;
    _nonce++;
  });

  VaultEntry _newWith(String password) {
    final s = context.read<AppServices>();
    return VaultEntry(
      id: s.newId(),
      title: '',
      password: password,
      updatedAt: s.clock(),
    );
  }

  Widget _page() => switch (_tab) {
    _Tab.vault => VaultPage(
      key: ValueKey('vault-$_nonce'),
      initialSelectedId: _openId,
      startWith: _draft,
    ),
    _Tab.authenticator => const AuthenticatorPage(),
    _Tab.generator => BlocProvider.value(
      value: _generator,
      child: GeneratorPage(onUse: (pw) => _go(_Tab.vault, draft: _newWith(pw))),
    ),
    _Tab.health => HealthPage(onOpen: (id) => _go(_Tab.vault, open: id)),
    _Tab.sync => SyncPage(scanner: context.read<AppServices>().qr),
    _Tab.settings => const SettingsPage(),
  };

  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    return SuAdaptiveScaffold(
      destinations: _destinations,
      // Settings lives behind the top-bar gear, so a phone keeps five tabs.
      selectedIndex: _tab == _Tab.settings ? -1 : _tab.index,
      onSelected: (i) => _go(_Tab.values[i]),
      sidebarHeader: Row(
        children: [
          KavachMark(size: 26, color: c.accent),
          const SizedBox(width: SuSpace.s3 - 2),
          Text('Kavach', style: SuType.heading(c)),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TopBar(
            title: _tab == _Tab.settings
                ? 'Settings'
                : _destinations[_tab.index].label,
            onSettings: () => _go(_Tab.settings),
          ),
          Expanded(child: _page()),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title, required this.onSettings});
  final String title;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(
        SuSpace.s5,
        SuSpace.s1,
        SuSpace.s2,
        SuSpace.s1,
      ),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            Expanded(child: Text(title, style: SuType.heading(c))),
            SuIconButton(
              key: const Key('open-settings'),
              icon: LucideIcons.settings,
              semanticLabel: 'Settings',
              onPressed: onSettings,
            ),
            SuIconButton(
              key: const Key('lock'),
              icon: LucideIcons.lock,
              semanticLabel: 'Lock vault',
              onPressed: () => context.read<SessionBloc>().add(
                const SessionEvent.lockRequested(byUser: true),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

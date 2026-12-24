import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sutra_ui/sutra_ui.dart';

import '../../../app/services.dart';
import '../../vault/bloc/vault_bloc.dart';
import '../browser_bridge.dart';

/// Rebuilds its dependents when another browser has been paired.
class BrowserPairings extends InheritedWidget {
  const BrowserPairings({super.key, required this.count, required super.child});
  final int count;

  @override
  bool updateShouldNotify(BrowserPairings old) => old.count != count;
}

/// Keeps the browser connection open while it is wanted and the vault is
/// unlocked, and asks the user before a new browser is paired. The question is
/// part of this widget, so locking takes it away.
class BrowserHost extends StatefulWidget {
  const BrowserHost({super.key, required this.enabled, required this.child});
  final bool enabled;
  final Widget child;

  @override
  State<BrowserHost> createState() => _BrowserHostState();
}

class _BrowserHostState extends State<BrowserHost> {
  late final AppServices _services = context.read<AppServices>();
  late final BrowserBridge _bridge = BrowserBridge(
    repo: _services.repository,
    approve: _approve,
    onChanged: () {
      if (mounted) context.read<VaultBloc>().add(const VaultEvent.started());
    },
    onPaired: () {
      if (mounted) setState(() => _pairings++);
    },
    clock: _services.clock,
    newId: _services.newId,
  );
  ({String name, String code, Completer<bool> answer})? _asking;
  Timer? _expiry;
  var _pairings = 0;

  @override
  void initState() {
    super.initState();
    _apply();
  }

  @override
  void didUpdateWidget(BrowserHost old) {
    super.didUpdateWidget(old);
    if (old.enabled != widget.enabled) _apply();
  }

  void _apply() {
    final connection = _services.browser;
    if (connection == null) return;
    final done = widget.enabled
        ? connection.start(_bridge.handle)
        : connection.stop();
    done.catchError((Object e) => debugPrint('Browser connection: $e'));
    if (!widget.enabled) _answer(false);
  }

  Future<bool> _approve(String name, String code) {
    if (!mounted) return Future.value(false);
    final answer = Completer<bool>();
    setState(() => _asking = (name: name, code: code, answer: answer));
    _expiry = Timer(const Duration(minutes: 2), () => _answer(false));
    return answer.future;
  }

  void _answer(bool yes) {
    final asking = _asking;
    if (asking == null) return;
    _expiry?.cancel();
    _asking = null;
    if (mounted) setState(() {});
    asking.answer.complete(yes);
  }

  @override
  void dispose() {
    _expiry?.cancel();
    _asking?.answer.complete(false);
    _asking = null;
    _services.browser?.stop().catchError((_) {});
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    final asking = _asking;
    return Stack(
      fit: StackFit.expand,
      children: [
        BrowserPairings(count: _pairings, child: widget.child),
        if (asking != null)
          ColoredBox(
            color: c.background.withValues(alpha: 0.9),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: SuCard(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Pair ${asking.name}?', style: SuType.heading(c)),
                      const SizedBox(height: SuSpace.s3),
                      Text(
                        'Allow only if the Kavach extension shows ${asking.code}.',
                        style: SuType.body(c),
                      ),
                      const SizedBox(height: SuSpace.s4),
                      Wrap(
                        children: [
                          SuButton(
                            key: const Key('pair-allow'),
                            label: 'Allow',
                            onPressed: () => _answer(true),
                          ),
                          SuButton(
                            key: const Key('pair-refuse'),
                            label: 'Refuse',
                            kind: SuButtonKind.secondary,
                            onPressed: () => _answer(false),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/password/password_generator.dart';
import '../bloc/generator_bloc.dart';

import 'package:sutra_ui/sutra_ui.dart';

class GeneratorPage extends StatefulWidget {
  const GeneratorPage({super.key, this.onUse});

  /// If set, shows "Use this password" and hands the result over (for
  /// example into a new vault entry).
  final ValueChanged<String>? onUse;

  /// Maps entropy to a label, a 0-4 meter fill and a status colour.
  static ({String label, int filled, Color color}) strength(
    double bits,
    SuColors c,
  ) {
    if (bits < 40) return (label: 'Weak', filled: 1, color: c.negative);
    if (bits < 70) return (label: 'Fair', filled: 2, color: c.notice);
    if (bits < 100) return (label: 'Strong', filled: 3, color: c.positive);
    return (label: 'Excellent', filled: 4, color: c.positive);
  }

  @override
  State<GeneratorPage> createState() => _GeneratorPageState();
}

class _GeneratorPageState extends State<GeneratorPage> {
  bool _copied = false;

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    setState(() => _copied = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _copied = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    final bloc = context.read<GeneratorBloc>();
    return BlocBuilder<GeneratorBloc, GeneratorState>(
      builder: (context, s) {
        final o = s.options;
        final st = GeneratorPage.strength(s.entropyBits, c);
        void set(PasswordOptions n) =>
            bloc.add(GeneratorEvent.optionsChanged(n));
        final isPassword = s.mode == GeneratorMode.password;
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text('Password generator', style: SuType.title(c)),
                const SizedBox(height: 4),
                Text(
                  'Generated on this device. Never sent anywhere.',
                  style: SuType.subtle(c),
                ),
                const SizedBox(height: 20),
                SuCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (s.error != null)
                        Text(
                          s.error!,
                          key: const Key('error'),
                          style: SuType.body(c).copyWith(color: c.negative),
                        )
                      else
                        SuSelectableText(
                          s.password,
                          key: const Key('password'),
                          style: SuType.secret(c),
                        ),
                      if (s.error == null) ...[
                        const SizedBox(height: 18),
                        SuMeter(
                          segments: 4,
                          filled: st.filled,
                          color: st.color,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${st.label} · ${s.entropyBits.round()} bits of entropy',
                          key: const Key('strength'),
                          style: SuType.subtle(c).copyWith(color: st.color),
                        ),
                      ],
                      const SizedBox(height: 22),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          SuButton(
                            key: const Key('regenerate'),
                            label: 'Regenerate',
                            icon: LucideIcons.refreshCw,
                            onPressed: () =>
                                bloc.add(const GeneratorEvent.generated()),
                          ),
                          if (widget.onUse != null)
                            SuButton(
                              key: const Key('use-password'),
                              kind: SuButtonKind.secondary,
                              label: 'Use this password',
                              icon: LucideIcons.arrowRight,
                              onPressed: s.password.isEmpty
                                  ? null
                                  : () => widget.onUse!(s.password),
                            ),
                          SuButton(
                            key: const Key('copy'),
                            kind: SuButtonKind.secondary,
                            label: _copied ? 'Copied' : 'Copy',
                            icon: _copied
                                ? LucideIcons.check
                                : LucideIcons.copy,
                            onPressed: s.password.isEmpty
                                ? null
                                : () => _copy(s.password),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SuSegmented<GeneratorMode>(
                  options: const {
                    GeneratorMode.password: 'Password',
                    GeneratorMode.passphrase: 'Passphrase',
                  },
                  value: s.mode,
                  onChanged: (m) => bloc.add(GeneratorEvent.modeChanged(m)),
                ),
                if (isPassword) ...[
                  const SizedBox(height: 20),
                  SuCard(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text('Length', style: SuType.body(c)),
                            ),
                            Text(
                              '${o.length}',
                              key: const Key('length-value'),
                              style: SuType.heading(c),
                            ),
                          ],
                        ),
                        SuSlider(
                          key: const Key('length'),
                          label: 'Length',
                          min: 8,
                          max: 64,
                          divisions: 56,
                          value: o.length.toDouble().clamp(8, 64),
                          onChanged: (v) => set(o.copyWith(length: v.round())),
                        ),
                        const SizedBox(height: 8),
                        _toggle(
                          'lowercase',
                          'Lowercase  a–z',
                          o.lowercase,
                          (v) => set(o.copyWith(lowercase: v)),
                        ),
                        _toggle(
                          'uppercase',
                          'Uppercase  A–Z',
                          o.uppercase,
                          (v) => set(o.copyWith(uppercase: v)),
                        ),
                        _toggle(
                          'digits',
                          'Digits  0–9',
                          o.digits,
                          (v) => set(o.copyWith(digits: v)),
                        ),
                        _toggle(
                          'symbols',
                          'Symbols  !@#…',
                          o.symbols,
                          (v) => set(o.copyWith(symbols: v)),
                        ),
                        _toggle(
                          'ambiguous',
                          'Avoid look-alikes  Il1O0',
                          o.excludeAmbiguous,
                          (v) => set(o.copyWith(excludeAmbiguous: v)),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 20),
                  _passphraseCard(c, s, bloc),
                ],
                if (s.history.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  _history(c, s, bloc),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _passphraseCard(SuColors c, GeneratorState s, GeneratorBloc bloc) {
    final o = s.passphrase;
    void set(PassphraseOptions n) =>
        bloc.add(GeneratorEvent.passphraseOptionsChanged(n));
    return SuCard(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Words', style: SuType.body(c))),
              Text(
                '${o.words}',
                key: const Key('words-value'),
                style: SuType.heading(c),
              ),
            ],
          ),
          SuSlider(
            key: const Key('words'),
            label: 'Words',
            min: 3,
            max: 12,
            divisions: 9,
            value: o.words.toDouble().clamp(3, 12),
            onChanged: (v) => set(o.copyWith(words: v.round())),
          ),
          const SizedBox(height: 12),
          Text('Separator', style: SuType.caption(c)),
          const SizedBox(height: 8),
          SuSegmented<String>(
            options: const {
              '-': 'Hyphen',
              '.': 'Dot',
              ' ': 'Space',
              '': 'None',
            },
            value: o.separator,
            itemKey: (v) => Key('separator-${v.isEmpty ? 'none' : v}'),
            onChanged: (v) => set(o.copyWith(separator: v)),
          ),
          const SizedBox(height: 8),
          _toggle(
            'capitalize',
            'Capitalise words',
            o.capitalize,
            (v) => set(o.copyWith(capitalize: v)),
          ),
          _toggle(
            'number',
            'Add a number',
            o.includeNumber,
            (v) => set(o.copyWith(includeNumber: v)),
          ),
        ],
      ),
    );
  }

  Widget _history(SuColors c, GeneratorState s, GeneratorBloc bloc) => SuCard(
    child: Column(
      key: const Key('history'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text('This session', style: SuType.heading(c))),
            SuButton(
              key: const Key('clear-history'),
              label: 'Clear',
              kind: SuButtonKind.ghost,
              onPressed: () => bloc.add(const GeneratorEvent.historyCleared()),
            ),
          ],
        ),
        Text(
          'Kept in memory only. Gone when the app closes.',
          style: SuType.subtle(c),
        ),
        const SizedBox(height: 8),
        for (final h in s.history)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    h,
                    style: SuType.code(c),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                SuIconButton(
                  icon: LucideIcons.copy,
                  semanticLabel: 'Copy',
                  onPressed: () => Clipboard.setData(ClipboardData(text: h)),
                ),
              ],
            ),
          ),
      ],
    ),
  );

  Widget _toggle(String key, String label, bool v, ValueChanged<bool> f) =>
      SuSwitchTile(
        key: Key('toggle-$key'),
        label: label,
        value: v,
        onChanged: f,
      );
}

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:sutra_ui/sutra_ui.dart';

import '../../../core/otp/hotp.dart';
import '../../../core/otp/totp.dart';

/// Shows the current code for an `otpauth://` URI, with a countdown for TOTP
/// and a "next code" button for HOTP.
class OtpCodeView extends StatefulWidget {
  const OtpCodeView({
    super.key,
    required this.uri,
    required this.onCopy,
    this.onHotpAdvance,
    this.now,
    this.showNext = false,
  });

  /// Also show the code for the next period (TOTP only).
  final bool showNext;

  final String uri;
  final ValueChanged<String> onCopy;

  /// Called with the updated URI when the user asks for the next HOTP code.
  final ValueChanged<String>? onHotpAdvance;
  final DateTime Function()? now;

  @override
  State<OtpCodeView> createState() => _OtpCodeViewState();
}

class _OtpCodeViewState extends State<OtpCodeView> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  static String _group(String code) {
    if (code.length == 6) return '${code.substring(0, 3)} ${code.substring(3)}';
    if (code.length == 8) return '${code.substring(0, 4)} ${code.substring(4)}';
    return code;
  }

  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    final now = (widget.now ?? DateTime.now)();
    try {
      if (widget.uri.startsWith('otpauth://hotp')) {
        final h = Hotp.fromUri(widget.uri);
        final code = h.generate(h.counter);
        return _row(
          c,
          code,
          SuButton(
            key: const Key('hotp-next'),
            label: 'Next code',
            kind: SuButtonKind.tertiary,
            onPressed: widget.onHotpAdvance == null
                ? null
                : () => widget.onHotpAdvance!(h.next().toUri()),
          ),
          null,
        );
      }
      final t = Totp.fromUri(widget.uri);
      final left = t.secondsRemaining(now);
      final code = t.generate(now);
      final low = left <= 5;
      final steam = t.encoder == TotpEncoder.steam;
      final next = widget.showNext
          ? t.generate(now.add(Duration(seconds: left)))
          : null;
      return _row(
        c,
        code,
        null,
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SuProgressBar(
              key: const Key('otp-countdown'),
              value: left / t.period,
              label: '$left s',
            ),
            if (next != null)
              Padding(
                padding: const EdgeInsets.only(top: SuSpace.s1),
                child: Text(
                  'Next  ${steam ? next : _group(next)}',
                  key: const Key('otp-next'),
                  style: SuType.code(c).copyWith(color: c.textSubtle),
                ),
              ),
          ],
        ),
        low: low,
        steam: steam,
      );
    } on Object {
      return Text(
        'This authenticator secret is invalid.',
        key: const Key('otp-invalid'),
        style: SuType.subtle(c).copyWith(color: c.negative),
      );
    }
  }

  Widget _row(
    SuColors c,
    String code,
    Widget? action,
    Widget? countdown, {
    bool low = false,
    bool steam = false,
  }) {
    final shown = steam ? code : _group(code);
    return Semantics(
      label: 'One-time code',
      value: code.split('').join(' '),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            key: const Key('otp-code'),
            behavior: HitTestBehavior.opaque,
            onTap: () => widget.onCopy(code),
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: Text(
                shown,
                style: SuType.secret(c)
                    .copyWith(fontSize: 32, color: low ? c.negative : c.text),
              ),
            ),
          ),
          if (countdown != null) ...[
            const SizedBox(height: SuSpace.s2),
            countdown,
          ],
          if (action != null) ...[const SizedBox(height: SuSpace.s2), action],
        ],
      ),
    );
  }
}

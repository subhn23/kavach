import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sutra_ui/sutra_ui.dart';

import '../../../app/services.dart';
import '../../settings/settings_cubit.dart';

/// Copies [text] and tells the user when it will be cleared.
Future<void> copySecret(BuildContext context, String text, String what) async {
  final services = context.read<AppServices>();
  final seconds = context.read<SettingsCubit>().state.clipboardClearSeconds;
  await services.clipboard.copy(text, clearAfter: Duration(seconds: seconds));
  if (!context.mounted) return;
  showSuToast(
    context,
    seconds == 0 ? '$what copied' : '$what copied. Clears in $seconds s.',
    status: SuStatus.success,
    duration: const Duration(seconds: 2),
  );
}

import 'package:flutter/services.dart';

/// `flutter test` draws with a placeholder font whose glyphs are much wider
/// than real text. Call this in `setUpAll` to measure real typography.
Future<void> loadKavachFonts() async {
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(rootBundle.load('packages/sutra_ui/assets/fonts/$f'));
    }
    await loader.load();
  }

  await load('packages/sutra_ui/IBMPlexSans', ['IBMPlexSans.ttf']);
  final icons = FontLoader('packages/lucide_icons_flutter/Lucide')
    ..addFont(
      rootBundle.load('packages/lucide_icons_flutter/assets/lucide.ttf'),
    );
  await icons.load();
  await load('packages/sutra_ui/IBMPlexMono', [
    'IBMPlexMono-Regular.ttf',
    'IBMPlexMono-Medium.ttf',
    'IBMPlexMono-SemiBold.ttf',
  ]);
}

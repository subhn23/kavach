import 'package:flutter/widgets.dart';
import 'package:sutra_ui/sutra_ui.dart';

import 'site_icons.dart';

/// Makes [SiteIcons] available to the avatars below it.
class SiteIconsScope extends InheritedNotifier<SiteIcons> {
  const SiteIconsScope({
    super.key,
    required SiteIcons icons,
    required super.child,
  }) : super(notifier: icons);
}

/// The website's icon, or the usual initials when there is none.
class SiteAvatar extends StatelessWidget {
  const SiteAvatar({super.key, required this.name, this.hosts = const []});

  final String name;

  /// The first of these with an icon wins.
  final List<String> hosts;

  @override
  Widget build(BuildContext context) {
    final icons = context
        .dependOnInheritedWidgetOfExactType<SiteIconsScope>()
        ?.notifier;
    final bytes = icons == null
        ? null
        : hosts.map(icons.iconFor).nonNulls.firstOrNull;
    final letters = SuAvatar(name: name);
    if (bytes == null) return letters;
    return Container(
      width: 40,
      height: 40,
      padding: const EdgeInsets.all(6),
      // Many icons are dark on transparent, so they need a light backing.
      color: const Color(0xFFFFFFFF),
      child: Image.memory(
        bytes,
        fit: BoxFit.contain,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => FittedBox(child: letters),
      ),
    );
  }
}

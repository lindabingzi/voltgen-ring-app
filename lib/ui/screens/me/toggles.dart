import 'package:material_ui/material_ui.dart';

import '../../widgets/me_settings.dart';

/// A row with a switch, keyed so the screen can report changes.
class MeToggle {
  const MeToggle(this.key, this.title, this.subtitle, this.on);
  final String key, title;
  final String? subtitle;
  final bool on;
}

/// Keeps the switches of a settings screen and reports each change.
mixin MeToggleState<T extends StatefulWidget> on State<T> {
  final Map<String, bool> toggles = {};

  void seed(Iterable<MeToggle> rows) {
    for (final r in rows) {
      toggles[r.key] = r.on;
    }
  }

  MeItem toggleItem(MeToggle r, void Function(String, bool)? onToggle) =>
      MeItem(
        r.title,
        subtitle: r.subtitle,
        trailing: MeTrailing.toggle,
        on: toggles[r.key] ?? r.on,
        onToggle: (v) {
          setState(() => toggles[r.key] = v);
          onToggle?.call(r.key, v);
        },
      );
}

import 'package:material_ui/material_ui.dart';

import 'search_screen.dart';
import 'select_screen.dart';
import 'setup_services.dart';
import 'setup_widgets.dart';

/// What 名前 needs from the flow it is shown in.
abstract class NameStep {
  /// Shown in the field when the page opens.
  String? get ringName;

  /// False hides あとで: the page was opened only to change the name.
  bool get nameOptional => true;

  /// Title block of a step. [step] is its number in the first-run setup.
  Widget heading(int step, String title, {String? lead});

  /// Shown above the title, such as a back button.
  Widget? top(BuildContext context) => null;

  /// [name] is trimmed and not empty, or null for あとで.
  void named(BuildContext context, String? name);
}

/// What the pairing pages (Bluetooth, 探す, 選ぶ, 名前) need from the flow
/// they are shown in: the first-run setup, or pairing from マイページ.
abstract class RingSteps extends NameStep {
  RingSetup get rings;

  void next(BuildContext context, Widget page) {
    if (!onTop(context)) return;
    Navigator.of(context).push(fadeRoute<void>(page));
  }

  void bluetoothReady(BuildContext context) =>
      next(context, SearchScreen(flow: this));

  void found(BuildContext context, List<FoundRing> list) {
    if (!onTop(context)) return;
    Navigator.of(
      context,
    ).pushReplacement(fadeRoute<void>(SelectScreen(flow: this, rings: list)));
  }

  /// あとで on Bluetooth or 探す: go on without a ring.
  void skipRing(BuildContext context);

  void connected(BuildContext context, FoundRing r);
}

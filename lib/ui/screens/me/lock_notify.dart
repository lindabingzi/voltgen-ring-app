import 'package:material_ui/material_ui.dart';

import '../../../theme/design_tokens.g.dart';
import '../../css.dart';
import '../../text.dart' hide CssText, CssLine, CssRun;
import '../../widgets/me_icons.dart';
import '../../widgets/me_settings.dart';

/// One notification as iOS shows it on the lock screen.
class LockNote {
  const LockNote({required this.when, required this.title, required this.body});

  /// いま, 日 21:00
  final String when;
  final String title, body;
}

/// The lock screen with the app's notifications (design: LockNotify,
/// FLockNotify).
class LockNotifyData {
  const LockNotifyData({
    required this.date,
    required this.time,
    required this.notes,
  });

  /// 12月15日 月曜日, 7:42
  final String date, time;
  final List<LockNote> notes;
}

class LockNotifyView extends StatelessWidget {
  const LockNotifyView({
    super.key,
    required this.data,
    this.female = false,
    this.onTapNote,
  });
  final LockNotifyData data;

  /// Plum wallpaper and app icon (design: FLockNotify).
  final bool female;

  /// Called with the index of the tapped notification.
  final ValueChanged<int>? onTapNote;

  Color get _meta => female ? DFColors.cFFE3D4DD : DColors.cFFD1D1D6;

  Widget _note(int i, LockNote n) => Semantics(
    button: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onTapNote?.call(i),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: DColors.c29FFFFFF,
          borderRadius: BorderRadius.circular(DRadius.r20),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: female ? DFColors.cFFE5788F : DColors.cFF0A0A0C,
                borderRadius: BorderRadius.circular(DRadius.r10),
              ),
              child: const MeIconView(
                MeIcon.ringRow,
                size: 22,
                color: DColors.cFFFFFFFF,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: CssText(
                          'VOLTGEN',
                          style: DText.s12w600.tint(_meta),
                        ),
                      ),
                      CssText(n.when, style: DText.s12w400.tint(_meta)),
                    ],
                  ),
                  const SizedBox(height: 2),
                  CssText(
                    n.title,
                    style: DText.s15w600.tint(DColors.cFFF5F5F7),
                  ),
                  const SizedBox(height: 2),
                  CssText(
                    n.body,
                    style: DText.s14w400h20.tint(
                      female ? DColors.cFFF5F5F7 : DColors.cFFF2F2F7,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => MeTextReset(
    child: Container(
      constraints: const BoxConstraints.expand(),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: female
              ? const [DFColors.cFF4C2C47, DFColors.cFF33203A]
              : const [DColors.cFF1C1C1E, DColors.cFF0B0B18],
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 90, 12, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CssText(
              data.date,
              textAlign: TextAlign.center,
              style: DText.s17w500.tint(
                female ? DFColors.cFFE3D4DD : DColors.cFFEBEBF5,
              ),
            ),
            const SizedBox(height: 2),
            CssText(
              data.time,
              textAlign: TextAlign.center,
              maxLines: 1,
              style: DText.s84w600h90.numeric.css.tint(DColors.cFFF5F5F7),
            ),
            const SizedBox(height: 38),
            for (final (i, n) in data.notes.indexed) ...[
              if (i > 0) const SizedBox(height: 10),
              _note(i, n),
            ],
          ],
        ),
      ),
    ),
  );
}

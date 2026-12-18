import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';
import 'ring_steps.dart';
import 'setup_services.dart';
import 'setup_widgets.dart';

/// 4 / 6 選ぶ: match the 4 characters engraved inside the ring. Every row
/// has the same height and the same 接続 button; the nearest is outlined.
class SelectScreen extends StatefulWidget {
  const SelectScreen({super.key, required this.flow, required this.rings});
  final RingSteps flow;
  final List<FoundRing> rings;

  @override
  State<SelectScreen> createState() => _SelectScreenState();
}

class _SelectScreenState extends State<SelectScreen> {
  String? _connecting;
  bool _failed = false;

  Future<void> _connect(FoundRing r) async {
    // Two taps in one frame both reach here; connect once.
    if (_connecting != null) return;
    setState(() {
      _connecting = r.serial;
      _failed = false;
    });
    try {
      await widget.flow.rings.connect(r);
      if (!mounted) return;
      // Free the rows again: coming back from 名前 must not show a
      // spinner that never ends.
      setState(() => _connecting = null);
      widget.flow.connected(context, r);
    } catch (_) {
      if (mounted) {
        setState(() {
          _connecting = null;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SetupPage(
      top: widget.flow.top(context),
      children: [
        widget.flow.heading(
          4,
          'リングを選ぶ',
          lead: 'リングの内側に刻印された 4 桁と同じものを選んでください。',
        ),
        const Spacer(),
        for (final (i, r) in widget.rings.indexed) ...[
          if (i > 0) const SizedBox(height: 10),
          _RingRow(
            ring: r,
            highlight: i == 0 && r.near,
            busy: _connecting == r.serial,
            onConnect: _connecting == null ? () => _connect(r) : null,
          ),
        ],
        if (_failed)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text(
              'つながりませんでした。もう一度お試しください',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Tk.alert),
            ),
          ),
        const Spacer(),
        const SizedBox(height: 48),
      ],
    );
  }
}

class _RingRow extends StatelessWidget {
  const _RingRow({
    required this.ring,
    required this.highlight,
    required this.busy,
    required this.onConnect,
  });

  final FoundRing ring;
  final bool highlight;
  final bool busy;
  final VoidCallback? onConnect;

  @override
  Widget build(BuildContext context) {
    final where = ring.near ? 'すぐ近く' : '少し離れた場所';
    final sub = ring.battery == null
        ? where
        : '$where ・ バッテリー ${ring.battery}%';
    // One button: 「A1F3 に接続、すぐ近く ・ バッテリー 78%」.
    return Semantics(
      container: true,
      button: true,
      enabled: onConnect != null,
      label: '${ring.serial} に接続、$sub',
      onTap: onConnect,
      excludeSemantics: true,
      child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: onConnect,
      child: Container(
        // 76 high; taller only when large text needs more lines.
        constraints: const BoxConstraints(minHeight: 76),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: Tk.card,
          borderRadius: BorderRadius.circular(Tk.rCard),
          border: Border.all(
            color: highlight ? Tk.ink : Colors.transparent,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            const RingMark(),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ring.serial,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    sub,
                    style: const TextStyle(fontSize: 13, color: Tk.grey1),
                  ),
                ],
              ),
            ),
            Container(
                height: 34,
                width: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: highlight ? Tk.ink : Tk.ground,
                  borderRadius: BorderRadius.circular(17),
                ),
                child: busy
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: highlight ? Colors.white : Tk.ink,
                        ),
                      )
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                        '接続',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: highlight ? Colors.white : Tk.ink,
                        ),
                      ),
                      ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

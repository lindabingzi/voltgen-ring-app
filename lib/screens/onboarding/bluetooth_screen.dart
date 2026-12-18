import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';
import 'ring_steps.dart';
import 'setup_widgets.dart';

/// 2 / 6 Bluetooth. あとで skips pairing; the ring can be added later from
/// マイページ, and ホーム shows 未接続 until then.
class BluetoothScreen extends StatefulWidget {
  const BluetoothScreen({super.key, required this.flow});
  final RingSteps flow;

  @override
  State<BluetoothScreen> createState() => _BluetoothScreenState();
}

class _BluetoothScreenState extends State<BluetoothScreen> {
  bool _asking = false;
  bool _denied = false;

  Future<void> _allow() async {
    if (_asking) return;
    setState(() => _asking = true);
    var ok = false;
    try {
      ok = await widget.flow.rings.requestBluetooth();
    } catch (_) {
      // Treated like a refusal: the hint below says what to do.
    }
    if (!mounted) return;
    setState(() {
      _asking = false;
      _denied = !ok;
    });
    if (ok) widget.flow.bluetoothReady(context);
  }

  @override
  Widget build(BuildContext context) {
    return SetupPage(
      top: widget.flow.top(context),
      actions: [
        if (_denied)
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Text(
              'スマホの設定で Bluetooth を許可してください',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Tk.alert),
            ),
          ),
        Pill('許可する', busy: _asking, onPressed: _allow),
        const SizedBox(height: 4),
        QuietButton('あとで', onPressed: () => widget.flow.skipRing(context)),
      ],
      children: [
        widget.flow.heading(
          2,
          'Bluetooth を\nオンにする',
          lead: 'リングとの接続だけに使います。位置情報や連絡先は使いません。',
        ),
        const Spacer(),
        Center(
          child: Container(
            width: 176,
            height: 176,
            decoration: const BoxDecoration(
              color: Tk.card,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.bluetooth, size: 64, color: Tk.ink),
          ),
        ),
        const Spacer(),
      ],
    );
  }
}

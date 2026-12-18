import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';
import 'setup_flow.dart';
import 'setup_widgets.dart';

/// 6 / 6 健康データの保存と分析. Agreeing starts the first import of the
/// ring's history; declining keeps records on this phone only.
/// Accounts that already agreed go straight to the import.
class ConsentScreen extends StatefulWidget {
  const ConsentScreen({super.key, required this.flow});
  final SetupFlow flow;

  @override
  State<ConsentScreen> createState() => _ConsentScreenState();
}

class _ConsentScreenState extends State<ConsentScreen> {
  late bool _agreed = widget.flow.consent;
  bool _importing = false;
  double _progress = 0;
  StreamSubscription<double>? _sub;

  bool get _hasRing => widget.flow.ring != null;
  bool _importFailed = false;

  /// The setup can go on when the import ended, either way: a failed
  /// import is picked up by the next sync.
  bool get _done => _progress >= 1 || _importFailed;

  @override
  void initState() {
    super.initState();
    if (widget.flow.consent && _hasRing) _import();
  }

  void _import() {
    _importing = true;
    _sub = widget.flow.rings.importHistory().listen(
      (p) => setState(() => _progress = p),
      onDone: () {
        if (!_importFailed) setState(() => _progress = 1);
      },
      onError: (Object _) => setState(() => _importFailed = true),
      cancelOnError: true,
    );
  }

  void _start() {
    if (!_hasRing) {
      widget.flow.consentDecided(context, true);
      return;
    }
    widget.flow.consent = true;
    setState(_import);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _importing ? _buildImport() : _buildAsk();

  Widget _buildAsk() {
    return SetupPage(
      actions: [
        Pill('同意して保存をはじめる', onPressed: _agreed ? _start : null),
        const SizedBox(height: 4),
        QuietButton(
          '同意せずに進む',
          onPressed: () => widget.flow.consentDecided(context, false),
        ),
      ],
      children: [
        const StepHeading(6, '健康データの\n保存と分析'),
        const SizedBox(height: 24),
        const InfoRows([
          ('項目', '心拍・血中酸素・HRV・睡眠・歩数'),
          ('目的', '毎朝のひとこと・運動の目安'),
          ('保存先', 'このスマホ'),
        ]),
        const SizedBox(height: 16),
        Semantics(
          label: '健康データの保存と分析に同意する',
          excludeSemantics: true,
          checked: _agreed,
          enabled: true,
          onTap: () => setState(() => _agreed = !_agreed),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _agreed = !_agreed),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: Tk.motion(context, Tk.tabFade),
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: _agreed ? Tk.ink : Tk.card,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(
                        color: _agreed ? Tk.ink : Tk.grey3,
                        width: 1.5,
                      ),
                    ),
                    child: _agreed
                        ? const Icon(Icons.check, size: 16, color: Colors.white)
                        : null,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      '健康データの保存と分析に同意する',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const Spacer(),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            '数値は目安です。同意はマイページでいつでも取り消せます。\n同意しない場合、記録はこのスマホにだけ残ります。',
            style: TextStyle(fontSize: 12, height: 18 / 12, color: Tk.grey1),
          ),
        ),
      ],
    );
  }

  Widget _buildImport() {
    final name = widget.flow.ringLabel;
    final pct = (_progress * 100).round();
    return SetupPage(
      actions: [
        Pill(
          '次へ',
          onPressed: _done
              ? () => widget.flow.consentDecided(context, true)
              : null,
        ),
      ],
      children: [
        // The sync runs after step 6; it is not a step of its own, so it
        // has no counter (two pages read 6 / 6 before).
        Heading(
          _importFailed
              ? '記録は\nあとで同期します'
              : _done
                  ? '記録を\n同期しました'
                  : '記録を\n同期しています',
          lead: 'アプリを閉じても、次に開いたときに続きから同期します。',
        ),
        const Spacer(),
        Center(
          child: Semantics(
            container: true,
            label: '同期の進み具合',
            value: '$pct%',
            excludeSemantics: true,
            child: SizedBox(
            width: 168,
            height: 168,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: _progress,
                  strokeWidth: 6,
                  color: Tk.ink,
                  backgroundColor: Tk.line,
                ),
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: FittedBox(
                    child: Text(
                    '$pct%',
                    style: const TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w700,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  ),
                ),
              ],
            ),
          ),
          ),
        ),
        const Spacer(),
        _Line('$nameとつながりました', done: true),
        const _Line('時刻を合わせました', done: true),
        _Line(
          _importFailed
              ? '次につながったときに同期します'
              : _done
                  ? '記録を同期しました'
                  : '記録を同期しています',
          done: _done && !_importFailed,
        ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.text, {required this.done});
  final String text;
  final bool done;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 36),
    child: Row(
      children: [
        Icon(
          done ? Icons.check_circle : Icons.radio_button_unchecked,
          size: 20,
          color: done ? Tk.ink : Tk.grey3,
        ),
        const SizedBox(width: 10),
        // A 10-character ring name does not fit one line on a small phone.
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 15, color: done ? Tk.ink : Tk.grey1),
          ),
        ),
      ],
    ),
  );
}

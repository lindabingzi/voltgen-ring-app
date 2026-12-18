import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';
import 'ring_steps.dart';
import 'setup_flow.dart';
import 'setup_widgets.dart';

/// Longest name a ring can have, in characters as she sees them.
const maxRingName = 10;

/// 5 / 6 名前をつける. あとで = 「リング」. Opened from リング to rename
/// ([NameStep.nameOptional] false): 名前を変える, without the setup lead.
class NameScreen extends StatefulWidget {
  const NameScreen({super.key, required this.flow});
  final NameStep flow;

  @override
  State<NameScreen> createState() => _NameScreenState();
}

class _NameScreenState extends State<NameScreen> {
  late final _text = TextEditingController(text: widget.flow.ringName ?? '');

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = _text.text.trim();
    final setup = widget.flow.nameOptional;
    return SetupPage(
      top: widget.flow.top(context),
      actions: [
        Pill(
          'この名前にする',
          onPressed: name.isEmpty
              ? null
              : () => widget.flow.named(context, name),
        ),
        if (setup) ...[
          const SizedBox(height: 4),
          QuietButton(
            'あとで',
            onPressed: () => widget.flow.named(context, null),
          ),
        ],
      ],
      children: [
        setup
            ? widget.flow.heading(5, 'リングに\n名前をつける',
                lead: '呼びやすい名前をつけてください。')
            : widget.flow.heading(5, '名前を変える'),
        const Spacer(),
        const Center(child: RingMark(size: 88, fill: Tk.card)),
        const SizedBox(height: 28),
        Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Tk.card,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _text,
                  textAlign: TextAlign.center,
                  inputFormatters: [LengthLimitingTextInputFormatter(maxRingName)],
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isCollapsed: true,
                    hintText: 'ルナ',
                    hintStyle: TextStyle(color: Tk.grey3),
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 8, right: 4),
          child: Text(
            '${_text.text.characters.length} / $maxRingName',
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 12, color: Tk.grey2),
          ),
        ),
        const Spacer(),
        if (setup)
          const Text(
            '名前はいつでも変更できます',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Tk.grey1),
          ),
      ],
    );
  }
}

/// 5 / 6 for a returning account whose ring already has a name.
class NameConfirmScreen extends StatelessWidget {
  const NameConfirmScreen({super.key, required this.flow, required this.name});
  final SetupFlow flow;
  final String name;

  @override
  Widget build(BuildContext context) {
    return SetupPage(
      actions: [
        Pill('このまま使う', onPressed: () => flow.named(context, name)),
        const SizedBox(height: 4),
        QuietButton(
          '名前を変える',
          color: Tk.ink,
          onPressed: () {
            if (!onTop(context)) return;
            Navigator.of(context).push(fadeRoute<void>(NameScreen(flow: flow)));
          },
        ),
      ],
      children: [
        StepHeading(5, 'このリングの名前は\n「$name」です'),
        const Spacer(),
        const Center(child: RingMark(size: 88, fill: Tk.card)),
        const SizedBox(height: 16),
        Text(
          name,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
          'シリアル ${flow.ring?.serial ?? ''}',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13, color: Tk.grey1),
        ),
        const Spacer(),
      ],
    );
  }
}

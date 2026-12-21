import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../theme/design_tokens.g.dart';
import '../../icons.dart';
import '../../text.dart';
import '../../widgets/mv_charts.dart';
import '../../widgets/mv_parts.dart';
import '../../widgets/sleep_cards.dart' show NumberWithUnits;

/// メリハリウォーク: fast and slow walking in turns.
class IwPlan {
  const IwPlan({
    this.phaseMinutes = 3,
    this.sets = 5,
    required this.fastTarget,
    required this.slowTarget,
    required this.watcher,
  });
  final int phaseMinutes, sets;

  /// Heart rate to reach while walking fast / to fall under while slow.
  final int fastTarget, slowTarget;
  final String watcher;

  int get totalMinutes => phaseMinutes * 2 * sets;
  Duration get total => Duration(minutes: totalMinutes);
}

/// Where in the walk [elapsed] falls.
class IwPhase {
  IwPhase(IwPlan plan, Duration elapsed) {
    final phase = plan.phaseMinutes * 60;
    final s = elapsed.inSeconds.clamp(0, plan.totalMinutes * 60 - 1);
    set = s ~/ (phase * 2) + 1;
    fast = s % (phase * 2) < phase;
    left = Duration(seconds: phase - s % phase);
  }
  late final int set;
  late final bool fast;

  /// Time left in this phase.
  late final Duration left;
}

const _green = DColors.cFF198046;

TextStyle get _setStyle => DText.s15w600.numeric.copyWith(letterSpacing: 0.9);

Widget _setCounter(String text, Color color) => SizedBox(
  height: 24,
  child: Center(child: Text(text, style: _setStyle.tint(color))),
);

/// Bars of the plan: green fast, white slow.
class _PlanBars extends StatelessWidget {
  const _PlanBars({required this.sets});
  final int sets;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      height: 64,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < sets * 2; i++) ...[
            if (i > 0) SizedBox(width: i.isEven ? 10 : 4),
            Expanded(
              child: Container(
                height: i.isEven ? 64 : 28,
                decoration: BoxDecoration(
                  color: i.isEven ? _green : DColors.cFFFFFFFF,
                  borderRadius: BorderRadius.circular(DRadius.r8),
                  border: i.isEven
                      ? null
                      : Border.all(color: DColors.cFFE3E3E8, width: 1),
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

Widget _legend(Widget mark, String text) => Row(
  children: [
    SizedBox(width: 24, child: Center(child: mark)),
    const SizedBox(width: 12),
    Expanded(
      child: Text(text, style: DText.s15w400h22.tint(DColors.cFF0A0A0C)),
    ),
  ],
);

Widget _square(Color c, {Color? border}) => Container(
  width: 16,
  height: 16,
  decoration: BoxDecoration(
    color: c,
    borderRadius: BorderRadius.circular(DRadius.r5),
    border: border == null ? null : Border.all(color: border, width: 1),
  ),
);

const _caution =
    '心臓や肺、関節に不安のある方、通院中の方は、はじめる前に医師にご相談ください。'
    '胸の痛みや強い息切れ、めまいを感じたら、すぐに中止してください。';

Widget _heading(String caption, String title, String body) => Padding(
  padding: const EdgeInsets.only(top: 20),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(caption, style: DText.s13w600h18.tint(DColors.cFF6E6E73)),
      const SizedBox(height: 10),
      Semantics(
        header: true,
        child: Text(title, style: DText.s28w700h36.tint(DColors.cFF0A0A0C)),
      ),
      const SizedBox(height: 10),
      Text(body, style: DText.s15w400h23.tint(DColors.cFF6E6E73)),
    ],
  ),
);

/// The back / close circle, nudged 8 left as in the prototype.
Widget _corner(VoidCallback? onTap, {bool close = false}) =>
    Transform.translate(
      offset: const Offset(-8, 0),
      child: SizedBox(
        height: 44,
        child: Align(
          alignment: Alignment.centerLeft,
          child: MvRoundButton(
            onTap: onTap,
            close: close,
            label: close ? '閉じる' : '戻る',
          ),
        ),
      ),
    );

/// What a メリハリウォーク is (design: IwIntro).
class IwIntroView extends StatelessWidget {
  const IwIntroView({
    super.key,
    required this.plan,
    this.onBack,
    this.onCheck,
    this.onStart,
  });
  final IwPlan plan;
  final VoidCallback? onBack;

  /// 体力チェック (design: IwCheck).
  final VoidCallback? onCheck;

  /// はじめる (design: IwCountdown).
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) => MvPage(
    color: DColors.cFFF5F5F7,
    padding: const EdgeInsets.fromLTRB(24, 56, 24, 34),
    children: [
      _corner(onBack),
      _heading(
        'メリハリウォーク ・ ${plan.totalMinutes} 分',
        '早歩きと、ゆっくり歩きを\n${plan.phaseMinutes} 分ずつ。',
        'これを ${plan.sets} 回繰り返します。',
      ),
      const SizedBox(height: 36),
      _PlanBars(sets: plan.sets),
      const SizedBox(height: 32),
      _legend(_square(_green), '早歩き ・ 緑の画面'),
      const SizedBox(height: 14),
      _legend(
        _square(DColors.cFFFFFFFF, border: DColors.cFFD1D1D6),
        'ゆっくり ・ 白い画面',
      ),
      const SizedBox(height: 14),
      _legend(
        const MvIcon(MvIcons.vibrate, size: 22, color: DColors.cFF0A0A0C),
        '切り替えは、スマホの振動でお知らせ',
      ),
      const Expanded(child: SizedBox(height: 24)),
      MvTap(
        onTap: onCheck,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 18, 16),
          decoration: BoxDecoration(
            color: DColors.cFFFFFFFF,
            borderRadius: BorderRadius.circular(DRadius.r20),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'あなたの心拍数の目安',
                      style: DText.s13w600h18.tint(DColors.cFF6E6E73),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '早歩き ${plan.fastTarget} 以上 ・ ゆっくり ${plan.slowTarget} 以下',
                      style: DText.s15w600h21.tint(DColors.cFF0A0A0C),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '体力チェックで測り直せます',
                      style: DText.s13w400h18.tint(DColors.cFF6E6E73),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              const VIconView(
                VIcon.chevron,
                size: 16,
                color: DColors.cFFC7C7CC,
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 14),
      Text(_caution, style: DText.s12w400h18.tint(DColors.cFF6E6E73)),
      const SizedBox(height: 18),
      MvPrimaryButton('はじめる', onTap: onStart),
    ],
  );
}

/// 3, 2, 1 before the walk (design: IwCountdown).
class IwCountdownView extends StatelessWidget {
  const IwCountdownView({
    super.key,
    required this.count,
    this.onStop,
    this.onSkip,
  });
  final int count;

  /// やめる (design: Sport).
  final VoidCallback? onStop;

  /// Tap on the number: start now.
  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context) => MvPage(
    color: DColors.cFFFFFFFF,
    padding: const EdgeInsets.fromLTRB(24, 62, 24, 34),
    children: [
      const SizedBox(height: 4),
      Expanded(
        child: MvTap(
          onTap: onSkip,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$count',
                style: DText.s168w600h168.numeric.tint(DColors.cFF0A0A0C),
              ),
              const SizedBox(height: 28),
              Text(
                '早歩きから始まります',
                textAlign: TextAlign.center,
                style: DText.s20w600h28.tint(DColors.cFF0A0A0C),
              ),
              const SizedBox(height: 8),
              Text(
                '切り替えは、スマホの振動でお知らせします',
                textAlign: TextAlign.center,
                style: DText.s14w400h21.tint(DColors.cFF6E6E73),
              ),
            ],
          ),
        ),
      ),
      MvTextButton('やめる', height: 56, style: DText.s16w500, onTap: onStop),
    ],
  );
}

/// Walking: green fast screen or white slow screen (design: IwFast, IwSlow).
class IwWalkView extends StatelessWidget {
  const IwWalkView({
    super.key,
    required this.plan,
    required this.elapsed,
    required this.heartRate,
    this.onPause,
  });
  final IwPlan plan;
  final Duration elapsed;
  final int heartRate;
  final VoidCallback? onPause;

  @override
  Widget build(BuildContext context) {
    final p = IwPhase(plan, elapsed);
    final fg = p.fast ? DColors.cFFFFFFFF : DColors.cFF0A0A0C;
    return MvPage(
      color: p.fast ? _green : DColors.cFFFFFFFF,
      padding: const EdgeInsets.fromLTRB(24, 62, 24, 34),
      children: [
        _setCounter(
          '${p.set} / ${plan.sets}',
          p.fast ? DColors.cFFFFFFFF : DColors.cFF6E6E73,
        ),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  p.fast ? '早歩き' : 'ゆっくり',
                  style: mvEm(DText.s64w700h76, 0.02).tint(fg),
                ),
              ),
              const SizedBox(height: 10),
              Text(mvClock(p.left), style: DText.s48w600h56.numeric.tint(fg)),
              const SizedBox(height: 48),
              Semantics(
                label: '心拍 $heartRate',
                excludeSemantics: true,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MvIcon(
                      MvIcons.heartFilled,
                      size: 34,
                      color: p.fast ? DColors.cFFFFFFFF : DColors.cFFE5484D,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$heartRate',
                      style: DText.s44w600h52.numeric.tint(fg),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        MvButton(
          '一時停止',
          height: 56,
          icon: MvIcons.pause,
          foreground: fg,
          border: p.fast ? DColors.cBFFFFFFF : DColors.cFFD1D1D6,
          borderWidth: p.fast ? 1.5 : 1,
          onTap: onPause,
        ),
      ],
    );
  }
}

/// Walk paused (design: IwPause).
class IwPauseView extends StatelessWidget {
  const IwPauseView({
    super.key,
    required this.plan,
    required this.elapsed,
    this.onResume,
    this.onEnd,
  });
  final IwPlan plan;
  final Duration elapsed;
  final VoidCallback? onResume;

  /// 終了する: keeps what was walked (design: IwSummary).
  final VoidCallback? onEnd;

  @override
  Widget build(BuildContext context) => MvPage(
    color: DColors.cFFF5F5F7,
    padding: const EdgeInsets.fromLTRB(24, 62, 24, 34),
    children: [
      _setCounter(
        '${IwPhase(plan, elapsed).set} / ${plan.sets}',
        DColors.cFF6E6E73,
      ),
      Expanded(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '一時停止中',
              style: mvEm(DText.s32w700h44, 0.02).tint(DColors.cFF0A0A0C),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  mvClock(elapsed),
                  style: DText.s17w600.numeric.tint(DColors.cFF0A0A0C),
                ),
                const SizedBox(width: 6),
                Text('経過', style: DText.s17w400h26.tint(DColors.cFF6E6E73)),
              ],
            ),
          ],
        ),
      ),
      MvButton(
        '再開する',
        height: 56,
        background: DColors.cFF0A0A0C,
        foreground: DColors.cFFFFFFFF,
        onTap: onResume,
      ),
      const SizedBox(height: 10),
      MvButton('終了する', height: 56, background: DColors.cFFFFFFFF, onTap: onEnd),
      const SizedBox(height: 12),
      Text(
        '終了すると、ここまでを記録します。',
        textAlign: TextAlign.center,
        style: DText.s12w400h18.tint(DColors.cFF6E6E73),
      ),
    ],
  );
}

/// A finished メリハリウォーク (design: IwSummary).
class IwSummaryData {
  const IwSummaryData({
    required this.plan,
    required this.start,
    required this.line,
    required this.minutes,
    required this.km,
    required this.kcal,
    required this.avgHr,
    required this.heart,
    required this.phaseKcal,
  });
  final IwPlan plan;

  /// 12月12日(土) 17:20
  final String start, line, km;
  final int minutes, kcal, avgHr;

  /// Heart rate every 5 seconds.
  final List<double> heart;

  /// Calories of each 3-minute phase, fast first.
  final List<int> phaseKcal;
}

class IwSummaryView extends StatelessWidget {
  const IwSummaryView({super.key, required this.data, this.onClose});
  final IwSummaryData data;

  /// 戻る and 閉じる (design: Sport).
  final VoidCallback? onClose;

  Widget _stat(String value, String unit, String label, {bool first = false}) =>
      Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 2),
          decoration: first
              ? null
              : const BoxDecoration(
                  border: Border(
                    left: BorderSide(color: DColors.cFFE8E8ED, width: 0.5),
                  ),
                ),
          child: Column(
            children: [
              NumberWithUnits(
                [value, unit],
                style: DText.s22w600h26.tint(DColors.cFF0A0A0C),
                unitStyle: DText.s12w500h22.tint(DColors.cFF8E8E93),
                unitPadding: const EdgeInsets.only(left: 2),
              ),
              const SizedBox(height: 4),
              Text(label, style: DText.s12w400h16.tint(DColors.cFF6E6E73)),
            ],
          ),
        ),
      );

  Widget _card({required Widget head, required Widget chart}) => Container(
    padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
    decoration: BoxDecoration(
      color: DColors.cFFFFFFFF,
      borderRadius: BorderRadius.circular(DRadius.r24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: 18, child: head),
        const SizedBox(height: 14),
        chart,
      ],
    ),
  );

  Widget _key(Color c, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 9,
        height: 9,
        decoration: BoxDecoration(
          color: c,
          borderRadius: BorderRadius.circular(DRadius.r3),
        ),
      ),
      const SizedBox(width: 5),
      Text(label, style: DText.s12w400.tint(DColors.cFF6E6E73)),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final d = data;
    return MvPage(
      color: DColors.cFFF5F5F7,
      padding: const EdgeInsets.fromLTRB(16, 56, 16, 24),
      children: [
        SizedBox(
          height: 44,
          child: Align(
            alignment: Alignment.centerLeft,
            child: MvRoundButton(onTap: onClose),
          ),
        ),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(d.start, style: DText.s13w500h18.tint(DColors.cFF6E6E73)),
              const SizedBox(height: 6),
              Semantics(
                header: true,
                child: Text(
                  'おつかれさまでした',
                  style: mvEm(DText.s28w700h36, 0.01).tint(DColors.cFF0A0A0C),
                ),
              ),
              const SizedBox(height: 6),
              Text(d.line, style: DText.s15w400h23.tint(DColors.cFF6E6E73)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 18),
          decoration: BoxDecoration(
            color: DColors.cFFFFFFFF,
            borderRadius: BorderRadius.circular(DRadius.r24),
          ),
          child: Row(
            children: [
              _stat('${d.minutes}', '分', '時間', first: true),
              _stat(d.km, 'km', '距離'),
              _stat('${d.kcal}', 'kcal', '消費カロリー'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _card(
          head: Row(
            children: [
              Expanded(
                child: Text(
                  '心拍数',
                  style: DText.s13w600h18.tint(DColors.cFF6E6E73),
                ),
              ),
              Text('平均', style: DText.s13w400h18.tint(DColors.cFF6E6E73)),
              const SizedBox(width: 3),
              Text(
                '${d.avgHr}',
                style: mvNum(DText.s15w600).tint(DColors.cFF0A0A0C),
              ),
              const SizedBox(width: 3),
              Text('bpm', style: DText.s13w400h18.tint(DColors.cFF6E6E73)),
            ],
          ),
          chart: MvIntervalHeartChart(
            samples: d.heart,
            sets: d.plan.sets,
            fastTarget: d.plan.fastTarget,
            slowTarget: d.plan.slowTarget,
          ),
        ),
        const SizedBox(height: 12),
        _card(
          head: Row(
            children: [
              Expanded(
                child: Text(
                  '消費カロリー（推定）',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DText.s13w600h18.tint(DColors.cFF6E6E73),
                ),
              ),
              _key(_green, '早歩き'),
              const SizedBox(width: 12),
              _key(DColors.cFFDADAE0, 'ゆっくり'),
            ],
          ),
          chart: MvKcalBars(kcal: d.phaseKcal),
        ),
        const SizedBox(height: 12),
        const Expanded(child: SizedBox(height: 8)),
        const SizedBox(height: 12),
        MvPrimaryButton('閉じる', onTap: onClose),
      ],
    );
  }
}

/// Before the fitness check (design: IwCheck).
class IwCheckView extends StatelessWidget {
  const IwCheckView({
    super.key,
    required this.plan,
    this.onBack,
    this.onStart,
    this.onLater,
  });
  final IwPlan plan;
  final VoidCallback? onBack, onStart, onLater;

  @override
  Widget build(BuildContext context) => MvPage(
    color: DColors.cFFF5F5F7,
    padding: const EdgeInsets.fromLTRB(24, 56, 24, 30),
    children: [
      _corner(onBack),
      _heading(
        'はじめての方へ',
        'まず ${plan.phaseMinutes} 分、\nいちばん速く歩きます',
        '走らずに、できるだけ速く。\nそのときの心拍から、${plan.watcher}が目安を決めます。',
      ),
      Expanded(
        child: Center(
          child: Container(
            width: 176,
            height: 176,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: DColors.cFFFFFFFF,
              borderRadius: BorderRadius.circular(DRadius.r88),
            ),
            child: NumberWithUnits(
              ['${plan.phaseMinutes}', '分'],
              style: DText.s72w600h76.tint(DColors.cFF0A0A0C),
              unitStyle: DText.s20w600h28.tint(DColors.cFF0A0A0C),
              unitPadding: const EdgeInsets.only(left: 4),
            ),
          ),
        ),
      ),
      Text(_caution, style: DText.s12w400h18.tint(DColors.cFF6E6E73)),
      const SizedBox(height: 18),
      MvPrimaryButton('はじめる', onTap: onStart),
      const SizedBox(height: 6),
      MvTextButton('あとで', onTap: onLater),
    ],
  );
}

/// Walking as fast as one can for the check (design: IwCheckRun).
class IwCheckRunView extends StatelessWidget {
  const IwCheckRunView({
    super.key,
    required this.left,
    required this.heartRate,
    this.onStop,
  });

  /// Time left of the check.
  final Duration left;
  final int heartRate;

  /// 中止する (design: IwCheck).
  final VoidCallback? onStop;

  @override
  Widget build(BuildContext context) => MvPage(
    color: _green,
    padding: const EdgeInsets.fromLTRB(24, 62, 24, 34),
    children: [
      SizedBox(
        height: 24,
        child: Semantics(
          label: '心拍 $heartRate',
          excludeSemantics: true,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const MvIcon(MvIcons.heart, size: 18, color: DColors.cFFFFFFFF),
              const SizedBox(width: 5),
              Text(
                '$heartRate',
                style: mvNum(DText.s15w600).tint(DColors.cFFFFFFFF),
              ),
            ],
          ),
        ),
      ),
      Expanded(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'できるだけ速く',
                style: mvEm(DText.s44w700h56, 0.02).tint(DColors.cFFFFFFFF),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              mvClock(left),
              style: DText.s48w600h56.numeric.tint(DColors.cFFFFFFFF),
            ),
          ],
        ),
      ),
      MvButton(
        '中止する',
        height: 56,
        foreground: DColors.cFFFFFFFF,
        border: DColors.cBFFFFFFF,
        borderWidth: 1.5,
        onTap: onStop,
      ),
    ],
  );
}

/// The targets the check found (design: IwCheckDone).
class IwCheckDoneView extends StatelessWidget {
  const IwCheckDoneView({
    super.key,
    required this.plan,
    this.onClose,
    this.onStartWalk,
    this.onLater,
  });
  final IwPlan plan;
  final VoidCallback? onClose, onLater;

  /// メリハリウォークをはじめる (design: IwCountdown).
  final VoidCallback? onStartWalk;

  Widget _target(String label, int bpm, String unit, {bool first = false}) =>
      Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: first
              ? null
              : const BoxDecoration(
                  border: Border(
                    left: BorderSide(color: DColors.cFFE8E8ED, width: 0.5),
                  ),
                ),
          child: Column(
            children: [
              Text(label, style: DText.s13w600h18.tint(DColors.cFF6E6E73)),
              const SizedBox(height: 6),
              Text(
                '$bpm',
                style: DText.s44w600h48.numeric.tint(DColors.cFF0A0A0C),
              ),
              const SizedBox(height: 6),
              Text(unit, style: DText.s13w400h18.tint(DColors.cFF6E6E73)),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => MvPage(
    color: DColors.cFFF5F5F7,
    padding: const EdgeInsets.fromLTRB(24, 56, 24, 30),
    children: [
      _corner(onClose, close: true),
      _heading('体力チェック', 'あなたの目安が\n決まりました', '歩いたあと、記録の画面で\nこの目安に届いたかを確かめられます。'),
      Expanded(
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 24),
            decoration: BoxDecoration(
              color: DColors.cFFFFFFFF,
              borderRadius: BorderRadius.circular(DRadius.r24),
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _target('早歩き', plan.fastTarget, 'bpm 以上', first: true),
                  _target('ゆっくり', plan.slowTarget, 'bpm 以下'),
                ],
              ),
            ),
          ),
        ),
      ),
      MvPrimaryButton('メリハリウォークをはじめる', onTap: onStartWalk),
      const SizedBox(height: 6),
      MvTextButton('あとで', onTap: onLater),
    ],
  );
}

/// Countdown → fast / slow turns → pause / resume → finish.
/// The phone vibrates at each turn.
class IntervalWalkFlow extends StatelessWidget {
  const IntervalWalkFlow({
    super.key,
    required this.plan,
    required this.heartRateAt,
    required this.onFinish,
    this.onStop,
  });
  final IwPlan plan;

  /// Heart rate at a moment of the walk.
  final int Function(Duration elapsed) heartRateAt;

  /// Called with the time walked (then show IwSummary).
  final ValueChanged<Duration> onFinish;

  /// やめる during the countdown.
  final VoidCallback? onStop;

  static const countdown = Duration(seconds: 3);

  @override
  Widget build(BuildContext context) => MvStopwatch(
    builder: (context, w) {
      final t = w.elapsed;
      if (t < countdown) {
        return IwCountdownView(
          count: 3 - t.inSeconds,
          onStop: onStop,
          onSkip: () => w.jumpTo(countdown),
        );
      }
      final walked = t - countdown;
      if (walked >= plan.total) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (w.mounted && w.running) {
            w.pause();
            onFinish(plan.total);
          }
        });
      }
      final phase = IwPhase(plan, walked);
      if (w.marker != (phase.set, phase.fast)) {
        if (w.marker != null) HapticFeedback.vibrate();
        w.marker = (phase.set, phase.fast);
      }
      return w.running
          ? IwWalkView(
              plan: plan,
              elapsed: walked,
              heartRate: heartRateAt(walked),
              onPause: w.pause,
            )
          : IwPauseView(
              plan: plan,
              elapsed: walked,
              onResume: w.start,
              onEnd: () => onFinish(walked),
            );
    },
  );
}

/// The 3-minute fitness check.
class FitnessCheckFlow extends StatelessWidget {
  const FitnessCheckFlow({
    super.key,
    required this.heartRateAt,
    required this.onDone,
    this.onStop,
    this.length = const Duration(minutes: 3),
  });
  final int Function(Duration elapsed) heartRateAt;
  final VoidCallback onDone;
  final VoidCallback? onStop;
  final Duration length;

  @override
  Widget build(BuildContext context) => MvStopwatch(
    builder: (context, w) {
      if (w.elapsed >= length) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (w.mounted && w.running) {
            w.pause();
            onDone();
          }
        });
      }
      return IwCheckRunView(
        left: Duration(seconds: length.inSeconds - w.elapsed.inSeconds),
        heartRate: heartRateAt(w.elapsed),
        onStop: onStop,
      );
    },
  );
}

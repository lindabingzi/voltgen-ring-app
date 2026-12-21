import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../theme/design_tokens.g.dart';
import '../../icons.dart';
import '../../text.dart';
import '../../widgets/mv_charts.dart';
import '../../widgets/mv_parts.dart';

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

TextStyle get _setStyle => DText.s15w600.numeric.copyWith(letterSpacing: 0.9);

Widget _setCounter(String text, Color color) => SizedBox(
  height: 24,
  child: Center(child: CssText(text, style: _setStyle.tint(color))),
);

/// Bars of the plan: green fast, white slow.
class _PlanBars extends StatelessWidget {
  const _PlanBars({required this.sets});
  final int sets;

  @override
  Widget build(BuildContext context) {
    final k = MvLook.of(context);
    return ExcludeSemantics(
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
                    color: i.isEven ? k.fast : k.slowFill,
                    borderRadius: BorderRadius.circular(DRadius.r8),
                    border: i.isEven
                        ? null
                        : k.slowBorder == null
                        ? null
                        : Border.all(color: k.slowBorder!, width: 1),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Widget _legend(MvLook k, Widget mark, String text) => Row(
  children: [
    SizedBox(width: 24, child: Center(child: mark)),
    SizedBox(width: 12),
    Expanded(child: CssText(text, style: DText.s15w400h22.tint(k.ink))),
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

Widget _heading(MvLook k, String caption, String title, String body) => Padding(
  padding: EdgeInsets.only(top: 20),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      CssText(caption, style: DText.s13w600h18.tint(k.dim)),
      SizedBox(height: 10),
      Semantics(
        header: true,
        child: CssText(title, style: DText.s28w700h36.tint(k.ink)),
      ),
      SizedBox(height: 10),
      CssText(body, style: DText.s15w400h23.tint(k.dim)),
    ],
  ),
);

/// The back / close circle, nudged 8 left as in the prototype.
Widget _corner(VoidCallback? onTap, {bool close = false}) =>
    Transform.translate(
      offset: Offset(-8, 0),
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
    this.female = false,
  });

  /// Female look (F* design screens).
  final bool female;
  final IwPlan plan;
  final VoidCallback? onBack;

  /// 体力チェック (design: IwCheck).
  final VoidCallback? onCheck;

  /// はじめる (design: IwCountdown).
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final k = MvLook.pick(female);
    return MvLookScope(
      look: k,
      child: MvPage(
        color: k.bg,
        padding: EdgeInsets.fromLTRB(24, 56, 24, 34),
        children: [
          _corner(onBack),
          _heading(
            k,
            'メリハリウォーク ・ ${plan.totalMinutes} 分',
            '早歩きと、ゆっくり歩きを\n${plan.phaseMinutes} 分ずつ。',
            k.say('これを ${plan.sets} 回繰り返します。', 'これを ${plan.sets} 回くり返すよ。'),
          ),
          SizedBox(height: 36),
          _PlanBars(sets: plan.sets),
          SizedBox(height: 32),
          _legend(k, _square(k.fast), k.say('早歩き ・ 緑の画面', '早歩き ・ 濃いピンクの画面')),
          SizedBox(height: 14),
          _legend(
            k,
            _square(k.slowFill, border: k.slowSwatchBorder),
            k.say('ゆっくり ・ 白い画面', 'ゆっくり ・ うすいピンクの画面'),
          ),
          SizedBox(height: 14),
          _legend(
            k,
            MvIcon(MvIcons.vibrate, size: 22, color: k.ink),
            k.say('切り替えは、スマホの振動でお知らせ', '切り替えは、スマホの振動でお知らせするね'),
          ),
          Expanded(child: SizedBox(height: 24)),
          MvTap(
            onTap: onCheck,
            child: Container(
              padding: EdgeInsets.fromLTRB(20, 16, 18, 16),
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
                        CssText(
                          'あなたの心拍数の目安',
                          style: DText.s13w600h18.tint(k.dim),
                        ),
                        SizedBox(height: 3),
                        CssText(
                          '早歩き ${plan.fastTarget} 以上 ・ ゆっくり ${plan.slowTarget} 以下',
                          style: DText.s15w600h21.tint(k.ink),
                        ),
                        SizedBox(height: 3),
                        CssText(
                          k.say('体力チェックで測り直せます', '体力チェックで決め直せるよ'),
                          style: DText.s13w400h18.tint(k.dim),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 14),
                  VIconView(VIcon.chevron, size: 16, color: k.chevron),
                ],
              ),
            ),
          ),
          SizedBox(height: 14),
          CssText(_caution, style: DText.s12w400h18.tint(k.dim)),
          SizedBox(height: 18),
          MvPrimaryButton('はじめる', onTap: onStart),
        ],
      ),
    );
  }
}

/// 3, 2, 1 before the walk (design: IwCountdown).
class IwCountdownView extends StatelessWidget {
  const IwCountdownView({
    super.key,
    required this.count,
    this.onStop,
    this.onSkip,
    this.female = false,
  });

  /// Female look (F* design screens).
  final bool female;
  final int count;

  /// やめる (design: Sport).
  final VoidCallback? onStop;

  /// Tap on the number: start now.
  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context) {
    final k = MvLook.pick(female);
    return MvLookScope(
      look: k,
      child: MvPage(
        // White, but the female prototype keeps its cream page.
        color: female ? k.bg : DColors.cFFFFFFFF,
        padding: EdgeInsets.fromLTRB(24, 62, 24, 34),
        children: [
          SizedBox(height: 4),
          Expanded(
            child: MvTap(
              onTap: onSkip,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CssText(
                    '$count',
                    style: DText.s168w600h168.numeric.tint(k.ink),
                  ),
                  SizedBox(height: 28),
                  CssText(
                    k.say('早歩きから始まります', '早歩きから始まるよ'),
                    textAlign: TextAlign.center,
                    style: DText.s20w600h28.tint(k.ink),
                  ),
                  SizedBox(height: 8),
                  CssText(
                    k.say('切り替えは、スマホの振動でお知らせします', '切り替えは、スマホの振動でお知らせするね'),
                    textAlign: TextAlign.center,
                    style: DText.s14w400h21.tint(k.dim),
                  ),
                ],
              ),
            ),
          ),
          MvTextButton('やめる', height: 56, style: DText.s16w500, onTap: onStop),
        ],
      ),
    );
  }
}

/// Walking: green fast screen or white slow screen (design: IwFast, IwSlow).
class IwWalkView extends StatelessWidget {
  const IwWalkView({
    super.key,
    required this.plan,
    required this.elapsed,
    this.heartRate,
    this.onPause,
    this.female = false,
  });

  /// Female look (F* design screens).
  final bool female;
  final IwPlan plan;
  final Duration elapsed;
  /// Null while the ring gives no live value (shown as —).
  final int? heartRate;
  final VoidCallback? onPause;

  @override
  Widget build(BuildContext context) {
    final k = MvLook.pick(female);
    final p = IwPhase(plan, elapsed);
    final fg = p.fast ? DColors.cFFFFFFFF : k.ink;
    return MvLookScope(
      look: k,
      child: MvPage(
        color: p.fast ? k.fast : k.slowBg,
        padding: EdgeInsets.fromLTRB(24, 62, 24, 34),
        children: [
          _setCounter(
            '${p.set} / ${plan.sets}',
            p.fast ? DColors.cFFFFFFFF : k.dim,
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: CssText(
                    p.fast ? '早歩き' : 'ゆっくり',
                    style: mvEm(DText.s64w700h76, 0.02).tint(fg),
                  ),
                ),
                SizedBox(height: 10),
                CssText(
                  mvClock(p.left),
                  style: DText.s48w600h56.numeric.tint(fg),
                ),
                SizedBox(height: 48),
                Semantics(
                  label: '心拍 ${heartRate ?? '—'}',
                  excludeSemantics: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      MvIcon(
                        MvIcons.heartFilled,
                        size: 34,
                        color: p.fast ? DColors.cFFFFFFFF : k.slowHeart,
                      ),
                      SizedBox(width: 8),
                      CssText(
                        heartRate?.toString() ?? '—',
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
            border: p.fast ? DColors.cBFFFFFFF : k.slowButtonBorder,
            borderWidth: p.fast ? 1.5 : k.slowButtonWidth,
            onTap: onPause,
          ),
        ],
      ),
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
    this.female = false,
  });

  /// Female look (F* design screens).
  final bool female;
  final IwPlan plan;
  final Duration elapsed;
  final VoidCallback? onResume;

  /// 終了する: keeps what was walked (design: IwSummary).
  final VoidCallback? onEnd;

  @override
  Widget build(BuildContext context) {
    final k = MvLook.pick(female);
    return MvLookScope(
      look: k,
      child: MvPage(
        color: k.bg,
        padding: EdgeInsets.fromLTRB(24, 62, 24, 34),
        children: [
          _setCounter('${IwPhase(plan, elapsed).set} / ${plan.sets}', k.dim),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CssText(
                  '一時停止中',
                  style: mvEm(DText.s32w700h44, 0.02).tint(k.ink),
                ),
                SizedBox(height: 6),
                // One 17px / 26px line with the time as a span in it.
                CssLine([
                  CssRun(
                    mvClock(elapsed),
                    DText.s17w600.numeric.tint(k.ink),
                    padding: EdgeInsets.only(right: 6),
                  ),
                  CssRun('経過', DText.s17w400h26.tint(k.dim)),
                ], lineHeight: 26),
              ],
            ),
          ),
          MvButton(
            '再開する',
            height: 56,
            background: k.primary,
            foreground: DColors.cFFFFFFFF,
            onTap: onResume,
          ),
          SizedBox(height: 10),
          MvButton(
            '終了する',
            height: 56,
            background: DColors.cFFFFFFFF,
            onTap: onEnd,
          ),
          SizedBox(height: 12),
          CssText(
            k.say('終了すると、ここまでを記録します。', '終了すると、ここまでを記録するよ。'),
            textAlign: TextAlign.center,
            style: DText.s12w400h18.tint(k.dim),
          ),
        ],
      ),
    );
  }
}

/// A finished メリハリウォーク (design: IwSummary).
class IwSummaryData {
  const IwSummaryData({
    required this.plan,
    required this.start,
    required this.line,
    required this.minutes,
    required this.km,
    this.kcal,
    this.avgHr,
    required this.heart,
    required this.phaseKcal,
  });
  final IwPlan plan;

  /// 12月12日(土) 17:20
  final String start, line, km;
  final int minutes;

  /// Null when the ring gave no value (shown as —).
  final int? kcal, avgHr;

  /// Heart rate every 5 seconds.
  final List<double> heart;

  /// Calories of each 3-minute phase, fast first.
  final List<int> phaseKcal;
}

class IwSummaryView extends StatelessWidget {
  const IwSummaryView({
    super.key,
    required this.data,
    this.onClose,
    this.female = false,
  });

  /// Female look (F* design screens).
  final bool female;
  final IwSummaryData data;

  /// 戻る and 閉じる (design: Sport).
  final VoidCallback? onClose;

  Widget _stat(MvLook k, String value, String unit, String label) => Expanded(
    child: Padding(
      padding: EdgeInsets.symmetric(vertical: 2),
      child: Column(
        children: [
          CssLine([
            CssRun(value, DText.s22w600h26.tint(k.ink).numeric),
            CssRun(
              unit,
              DText.s12w500h22.tint(k.unit),
              padding: EdgeInsets.only(left: 2),
            ),
          ], lineHeight: 26),
          SizedBox(height: 4),
          CssText(label, style: DText.s12w400h16.tint(k.dim)),
        ],
      ),
    ),
  );

  Widget _card(MvLook k, {required Widget head, required Widget chart}) =>
      Container(
        padding: EdgeInsets.fromLTRB(20, 18, 20, 16),
        decoration: BoxDecoration(
          color: DColors.cFFFFFFFF,
          borderRadius: BorderRadius.circular(DRadius.r24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: 18, child: head),
            SizedBox(height: 14),
            chart,
          ],
        ),
      );

  Widget _key(MvLook k, Color c, String label) => Row(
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
      SizedBox(width: 5),
      // The legend inherits the head's 18px line height.
      CssText(label, style: DText.s12w400h18.tint(k.dim)),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final k = MvLook.pick(female);
    final d = data;
    return MvLookScope(
      look: k,
      child: MvPage(
        color: k.bg,
        padding: EdgeInsets.fromLTRB(16, 56, 16, 24),
        children: [
          SizedBox(
            height: 44,
            child: Align(
              alignment: Alignment.centerLeft,
              child: MvRoundButton(onTap: onClose),
            ),
          ),
          SizedBox(height: 24),
          Padding(
            padding: EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CssText(d.start, style: DText.s13w500h18.tint(k.dim)),
                SizedBox(height: 6),
                Semantics(
                  header: true,
                  child: CssText(
                    k.say('おつかれさまでした', 'おつかれさま'),
                    style: mvEm(DText.s28w700h36, 0.01).tint(k.ink),
                  ),
                ),
                SizedBox(height: 6),
                CssText(d.line, style: DText.s15w400h23.tint(k.dim)),
              ],
            ),
          ),
          SizedBox(height: 12),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 18),
            decoration: BoxDecoration(
              color: DColors.cFFFFFFFF,
              borderRadius: BorderRadius.circular(DRadius.r24),
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: mvDivided(k, [
                  _stat(k, '${d.minutes}', '分', '時間'),
                  _stat(k, d.km, 'km', '距離'),
                  _stat(k, d.kcal?.toString() ?? '—', 'kcal', '消費カロリー'),
                ]),
              ),
            ),
          ),
          SizedBox(height: 12),
          _card(
            k,
            head: Row(
              children: [
                Expanded(
                  child: CssText('心拍数', style: DText.s13w600h18.tint(k.dim)),
                ),
                // One CSS line: the 15px number in the 13px / 18px span.
                CssLine([
                  CssRun('平均', DText.s13w400h18.tint(k.dim)),
                  CssRun(
                    d.avgHr?.toString() ?? '—',
                    mvNum(DText.s15w600).tint(k.ink),
                    padding: EdgeInsets.symmetric(horizontal: 3),
                  ),
                  CssRun('bpm', DText.s13w400h18.tint(k.dim)),
                ], lineHeight: 18),
              ],
            ),
            chart: MvIntervalHeartChart(
              samples: d.heart,
              sets: d.plan.sets,
              fastTarget: d.plan.fastTarget,
              slowTarget: d.plan.slowTarget,
            ),
          ),
          SizedBox(height: 12),
          _card(
            k,
            head: Row(
              children: [
                Expanded(
                  child: CssText(
                    '消費カロリー（推定）',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DText.s13w600h18.tint(k.dim),
                  ),
                ),
                _key(k, k.fast, '早歩き'),
                SizedBox(width: 12),
                _key(k, k.slowBar, 'ゆっくり'),
              ],
            ),
            chart: MvKcalBars(kcal: d.phaseKcal),
          ),
          SizedBox(height: 12),
          Expanded(child: SizedBox(height: 8)),
          SizedBox(height: 12),
          MvPrimaryButton('閉じる', onTap: onClose),
        ],
      ),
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
    this.female = false,
  });

  /// Female look (F* design screens).
  final bool female;
  final IwPlan plan;
  final VoidCallback? onBack, onStart, onLater;

  @override
  Widget build(BuildContext context) {
    final k = MvLook.pick(female);
    return MvLookScope(
      look: k,
      child: MvPage(
        color: k.bg,
        padding: EdgeInsets.fromLTRB(24, 56, 24, 30),
        children: [
          _corner(onBack),
          _heading(
            k,
            'はじめての方へ',
            k.say(
              'まず ${plan.phaseMinutes} 分、\nいちばん速く歩きます',
              'まず ${plan.phaseMinutes} 分、\nいちばん速く歩いてみよう',
            ),
            k.say(
              '走らずに、できるだけ速く。\nそのときの心拍から、${plan.watcher}が目安を決めます。',
              '走らずに、できるだけ速く。\nそのときの心拍から、${plan.watcher}が目安を決めるね。',
            ),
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
                child: CssLine([
                  CssRun(
                    '${plan.phaseMinutes}',
                    DText.s72w600h76.tint(k.ink).numeric,
                  ),
                  CssRun(
                    '分',
                    DText.s20w600h28.tint(k.ink),
                    padding: EdgeInsets.only(left: 4),
                  ),
                ], lineHeight: 76),
              ),
            ),
          ),
          CssText(_caution, style: DText.s12w400h18.tint(k.dim)),
          SizedBox(height: 18),
          MvPrimaryButton('はじめる', onTap: onStart),
          SizedBox(height: 6),
          MvTextButton('あとで', onTap: onLater),
        ],
      ),
    );
  }
}

/// Walking as fast as one can for the check (design: IwCheckRun).
class IwCheckRunView extends StatelessWidget {
  const IwCheckRunView({
    super.key,
    required this.left,
    this.heartRate,
    this.onStop,
    this.female = false,
  });

  /// Female look (F* design screens).
  final bool female;

  /// Time left of the check.
  final Duration left;
  /// Null while the ring gives no live value (shown as —).
  final int? heartRate;

  /// 中止する (design: IwCheck).
  final VoidCallback? onStop;

  @override
  Widget build(BuildContext context) {
    final k = MvLook.pick(female);
    return MvLookScope(
      look: k,
      child: MvPage(
        color: k.fast,
        padding: EdgeInsets.fromLTRB(24, 62, 24, 34),
        children: [
          SizedBox(
            height: 24,
            child: Semantics(
              label: '心拍 ${heartRate ?? '—'}',
              excludeSemantics: true,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  MvIcon(MvIcons.heart, size: 18, color: DColors.cFFFFFFFF),
                  SizedBox(width: 5),
                  CssText(
                    heartRate?.toString() ?? '—',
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
                  child: CssText(
                    'できるだけ速く',
                    style: mvEm(DText.s44w700h56, 0.02).tint(DColors.cFFFFFFFF),
                  ),
                ),
                SizedBox(height: 10),
                CssText(
                  mvClock(left),
                  style: DText.s48w600h56.numeric.tint(DColors.cFFFFFFFF),
                ),
              ],
            ),
          ),
          MvButton(
            k.say('中止する', 'やめる'),
            height: 56,
            foreground: DColors.cFFFFFFFF,
            border: DColors.cBFFFFFFF,
            borderWidth: 1.5,
            onTap: onStop,
          ),
        ],
      ),
    );
  }
}

/// The targets the check found (design: IwCheckDone).
class IwCheckDoneView extends StatelessWidget {
  const IwCheckDoneView({
    super.key,
    required this.plan,
    this.onClose,
    this.onStartWalk,
    this.onLater,
    this.female = false,
  });

  /// Female look (F* design screens).
  final bool female;
  final IwPlan plan;
  final VoidCallback? onClose, onLater;

  /// メリハリウォークをはじめる (design: IwCountdown).
  final VoidCallback? onStartWalk;

  Widget _target(MvLook k, String label, int bpm, String unit) => Expanded(
    child: Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: [
          CssText(label, style: DText.s13w600h18.tint(k.dim)),
          SizedBox(height: 6),
          CssText('$bpm', style: DText.s44w600h48.numeric.tint(k.ink)),
          SizedBox(height: 6),
          CssText(unit, style: DText.s13w400h18.tint(k.dim)),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final k = MvLook.pick(female);
    return MvLookScope(
      look: k,
      child: MvPage(
        color: k.bg,
        padding: EdgeInsets.fromLTRB(24, 56, 24, 30),
        children: [
          _corner(onClose, close: true),
          _heading(
            k,
            '体力チェック',
            k.say('あなたの目安が\n決まりました', 'あなたの目安が\n決まったよ'),
            k.say(
              '歩いたあと、記録の画面で\nこの目安に届いたかを確かめられます。',
              '歩いたあと、記録の画面で\nこの目安に届いたかを確かめられるよ。',
            ),
          ),
          Expanded(
            child: Center(
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 24),
                decoration: BoxDecoration(
                  color: DColors.cFFFFFFFF,
                  borderRadius: BorderRadius.circular(DRadius.r24),
                ),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: mvDivided(k, [
                      _target(k, '早歩き', plan.fastTarget, 'bpm 以上'),
                      _target(k, 'ゆっくり', plan.slowTarget, 'bpm 以下'),
                    ]),
                  ),
                ),
              ),
            ),
          ),
          MvPrimaryButton('メリハリウォークをはじめる', onTap: onStartWalk),
          SizedBox(height: 6),
          MvTextButton('あとで', onTap: onLater),
        ],
      ),
    );
  }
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
    this.female = false,
  });

  /// Female look (F* design screens).
  final bool female;
  final IwPlan plan;

  /// Heart rate at a moment of the walk.
  final int? Function(Duration elapsed) heartRateAt;

  /// Called with the time walked (then show IwSummary).
  final ValueChanged<Duration> onFinish;

  /// やめる during the countdown.
  final VoidCallback? onStop;

  static const countdown = Duration(seconds: 3);

  @override
  Widget build(BuildContext context) {
    return MvStopwatch(
      builder: (context, w) {
        final t = w.elapsed;
        if (t < countdown) {
          return IwCountdownView(
            female: female,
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
                female: female,
                plan: plan,
                elapsed: walked,
                heartRate: heartRateAt(walked),
                onPause: w.pause,
              )
            : IwPauseView(
                female: female,
                plan: plan,
                elapsed: walked,
                onResume: w.start,
                onEnd: () => onFinish(walked),
              );
      },
    );
  }
}

/// The 3-minute fitness check.
class FitnessCheckFlow extends StatelessWidget {
  const FitnessCheckFlow({
    super.key,
    required this.heartRateAt,
    required this.onDone,
    this.onStop,
    this.length = const Duration(minutes: 3),
    this.female = false,
  });

  /// Female look (F* design screens).
  final bool female;
  final int? Function(Duration elapsed) heartRateAt;
  final VoidCallback onDone;
  final VoidCallback? onStop;
  final Duration length;

  @override
  Widget build(BuildContext context) {
    return MvStopwatch(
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
          female: female,
          left: Duration(seconds: length.inSeconds - w.elapsed.inSeconds),
          heartRate: heartRateAt(w.elapsed),
          onStop: onStop,
        );
      },
    );
  }
}

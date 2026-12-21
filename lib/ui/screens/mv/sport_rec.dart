import 'package:material_ui/material_ui.dart';

import '../../../theme/design_tokens.g.dart';
import '../../text.dart';
import '../../widgets/mv_charts.dart';
import '../../widgets/mv_parts.dart';

/// Live values of an exercise being recorded (design: SportRec).
class SportLive {
  const SportLive({
    required this.sport,
    required this.watcher,
    this.heartRate,
    this.kcal,
  });
  final String sport, watcher;
  /// Null while the ring gives no live value (shown as —).
  final int? heartRate, kcal;
}

/// Recording an exercise (design: SportRec). [elapsed] comes from the caller
/// so the screen is the same at the same time.
class SportRecView extends StatelessWidget {
  const SportRecView({
    super.key,
    required this.data,
    required this.elapsed,
    this.onPause,
    this.onFinish,
    this.female = false,
  });

  /// Female look (F* design screens).
  final bool female;
  final SportLive data;
  final Duration elapsed;
  final VoidCallback? onPause;

  /// Long press on 長押しで終了.
  final VoidCallback? onFinish;

  Widget _stat(
    MvLook k,
    String label,
    String value,
    String unit, {
    bool heart = false,
  }) => Expanded(
    child: Container(
      padding: EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: k.bg,
        borderRadius: BorderRadius.circular(DRadius.r20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (heart) ...[
                MvIcon(MvIcons.heart, size: 16, color: DColors.cFFE5484D),
                SizedBox(width: 6),
              ],
              Flexible(
                child: CssText(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DText.s13w600.tint(k.dim),
                ),
              ),
            ],
          ),
          SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: CssLine([
              CssRun(value, DText.s34w600h38.tint(k.ink).numeric),
              CssRun(
                unit,
                DText.s14w500h40.tint(k.dim),
                padding: EdgeInsets.only(left: 4),
              ),
            ], lineHeight: 38),
          ),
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
        color: DColors.cFFFFFFFF,
        padding: EdgeInsets.fromLTRB(20, 56, 20, 34),
        children: [
          SizedBox(
            height: 44,
            child: Row(
              children: [
                Expanded(
                  child: CssText(
                    data.sport,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DText.s15w600.tint(k.ink),
                  ),
                ),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: DColors.cFFE5484D,
                    borderRadius: BorderRadius.circular(DRadius.r4),
                  ),
                ),
                SizedBox(width: 6),
                CssText('記録中', style: DText.s15w400.tint(k.dim)),
              ],
            ),
          ),
          SizedBox(height: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CssText('経過時間', style: DText.s15w500.tint(k.dim)),
                SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: CssText(
                    mvClock(elapsed),
                    maxLines: 1,
                    style: DText.s104w600h108.numeric.css.tint(k.ink),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 12),
          Row(
            children: [
              _stat(k, '心拍数', data.heartRate?.toString() ?? '—', 'bpm', heart: true),
              SizedBox(width: 10),
              _stat(k, '消費カロリー', data.kcal?.toString() ?? '—', 'kcal'),
            ],
          ),
          SizedBox(height: 22),
          CssText(
            k.say(
              '${data.watcher}が心拍を見守っています。\nスマホは、しまっておいて大丈夫です。',
              '${data.watcher}が心拍を見守っているよ。\nスマホは、しまっておいて大丈夫。',
            ),
            textAlign: TextAlign.center,
            style: DText.s15w400h23.tint(k.dim),
          ),
          SizedBox(height: 30),
          Row(
            children: [
              Expanded(
                flex: 125,
                child: MvButton(
                  '一時停止',
                  height: 56,
                  icon: MvIcons.pause,
                  background: k.bg,
                  onTap: onPause,
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                flex: 100,
                child: MvButton(
                  '長押しで終了',
                  height: 56,
                  border: k.outline,
                  onLongPress: onFinish,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Recording paused (design: SportRecPause).
class SportRecPauseView extends StatelessWidget {
  const SportRecPauseView({
    super.key,
    required this.data,
    required this.elapsed,
    this.onResume,
    this.onFinish,
    this.female = false,
  });

  /// Female look (F* design screens).
  final bool female;
  final SportLive data;
  final Duration elapsed;
  final VoidCallback? onResume, onFinish;

  @override
  Widget build(BuildContext context) {
    final k = MvLook.pick(female);
    return MvLookScope(
      look: k,
      child: MvPage(
        color: k.bg,
        padding: EdgeInsets.fromLTRB(20, 56, 20, 34),
        children: [
          SizedBox(
            height: 44,
            child: Row(
              children: [
                Expanded(
                  child: CssText(
                    data.sport,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DText.s15w600.tint(k.ink),
                  ),
                ),
                CssText.rich(
                  TextSpan(
                    text: '経過 ',
                    children: [
                      TextSpan(
                        text: mvClock(elapsed),
                        style: mvNum(DText.s15w600).tint(k.ink),
                      ),
                    ],
                  ),
                  style: DText.s15w400.tint(k.dim),
                ),
              ],
            ),
          ),
          SizedBox(height: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 88,
                  height: 88,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: DColors.cFFFFFFFF,
                    borderRadius: BorderRadius.circular(DRadius.r44),
                  ),
                  child: MvIcon(MvIcons.pause, size: 40, color: k.primary),
                ),
                SizedBox(height: 22),
                CssText(
                  '一時停止中',
                  style: mvEm(DText.s32w700h40, 0.02).tint(k.ink),
                ),
                SizedBox(height: 8),
                CssText(
                  k.say(
                    '${data.watcher}は心拍を見守ったまま、お待ちしています。',
                    '${data.watcher}は心拍を見守ったまま、待っているよ。',
                  ),
                  textAlign: TextAlign.center,
                  style: DText.s15w400h23.tint(k.dim),
                ),
              ],
            ),
          ),
          SizedBox(height: 12),
          MvButton(
            '再開する',
            height: 56,
            icon: MvIcons.play,
            iconSize: 18,
            background: k.primary,
            foreground: DColors.cFFFFFFFF,
            onTap: onResume,
          ),
          SizedBox(height: 12),
          MvButton(
            '終了して記録する',
            height: 56,
            background: DColors.cFFFFFFFF,
            onTap: onFinish,
          ),
          SizedBox(height: 14),
          CssText(
            k.say(
              'ここまでの ${mvClock(elapsed)} が、記録に残ります。',
              'ここまでの ${mvClock(elapsed)} が、記録に残るよ。',
            ),
            textAlign: TextAlign.center,
            style: DText.s12w400h18.tint(k.dim),
          ),
        ],
      ),
    );
  }
}

/// A finished exercise (design: SportRecDone).
class SportDoneData {
  const SportDoneData({
    required this.sport,
    required this.range,
    required this.minutes,
    this.kcal,
    this.avgHr,
    this.maxHr,
    this.saved = true,
    required this.heart,
  });
  final String sport;

  /// 12月12日(土) 7:30 – 7:55
  final String range;
  final int minutes;

  /// Null when the ring gave no value (shown as —).
  final int? kcal, avgHr, maxHr;

  /// False when the session was too short to keep, or could not be saved.
  final bool saved;

  /// Heart rate every 5 seconds.
  final List<double> heart;
}

class SportRecDoneView extends StatelessWidget {
  const SportRecDoneView({
    super.key,
    required this.data,
    this.onBack,
    this.female = false,
  });

  /// Female look (F* design screens).
  final bool female;
  final SportDoneData data;

  /// 戻る and 運動＆休憩に戻る (design: Sport).
  final VoidCallback? onBack;

  Widget _value(MvLook k, String label, String value, String unit) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      CssText(label, style: DText.s12w400h16.tint(k.dim)),
      SizedBox(height: 4),
      CssLine([
        CssRun(value, DText.s22w600h26.tint(k.ink).numeric),
        CssRun(
          unit,
          DText.s12w500h22.tint(k.dim),
          padding: EdgeInsets.only(left: 3),
        ),
      ], lineHeight: 26),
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
          MvNavBar(title: d.sport, onBack: onBack),
          SizedBox(height: 18),
          Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: DColors.cFFFFFFFF,
              borderRadius: BorderRadius.circular(DRadius.r24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MvDotLabel(d.range, color: DColors.cFFF2662F),
                SizedBox(height: 6),
                CssText(
                  k.say('おつかれさまでした', 'おつかれさま'),
                  style: DText.s24w700h33.tint(k.ink),
                ),
                SizedBox(height: 6),
                CssText(
                  k.say(
                    '${d.minutes} 分の${d.sport}を記録しました。',
                    '${d.minutes} 分の${d.sport}を記録したよ。',
                  ),
                  style: DText.s15w400h22.tint(k.dim),
                ),
                SizedBox(height: 16),
                CssBar(height: 0.5, color: k.line),
                SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: _value(k, '時間', '${d.minutes}:00', '')),
                    SizedBox(width: 10),
                    Expanded(
                      child: _value(k, '消費カロリー（推定）', d.kcal?.toString() ?? '—', 'kcal'),
                    ),
                  ],
                ),
                SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: _value(k, '平均心拍数', d.avgHr?.toString() ?? '—', 'bpm')),
                    SizedBox(width: 10),
                    Expanded(child: _value(k, '最高心拍数', d.maxHr?.toString() ?? '—', 'bpm')),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: 12),
          Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: DColors.cFFFFFFFF,
              borderRadius: BorderRadius.circular(DRadius.r20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MvDotLabel('心拍数の変化', color: DColors.cFFE5484D),
                SizedBox(height: 14),
                MvHeartChart(samples: d.heart, minutes: d.minutes),
              ],
            ),
          ),
          SizedBox(height: 12),
          Padding(
            padding: EdgeInsets.fromLTRB(18, 2, 18, 0),
            child: Row(
              children: [
                MvIcon(MvIcons.check, size: 16, color: DColors.cFFF2662F),
                SizedBox(width: 8),
                Expanded(
                  child: CssText(
                    d.saved
                        ? k.say('この記録は「最近の運動」に入りました。', 'この記録は「最近の運動」に入れておいたよ。')
                        : '1 分未満は保存されません。',
                    style: DText.s13w400h18.tint(k.dim),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 12),
          Expanded(child: SizedBox(height: 4)),
          SizedBox(height: 12),
          MvPrimaryButton('運動＆休憩に戻る', onTap: onBack),
        ],
      ),
    );
  }
}

/// Recording → pause → resume / finish.
class SportRecordFlow extends StatelessWidget {
  const SportRecordFlow({
    super.key,
    required this.data,
    required this.onFinish,
    this.female = false,
  });

  /// Female look (F* design screens).
  final bool female;
  final SportLive data;

  /// Called with the recorded time (then show SportRecDone).
  final ValueChanged<Duration> onFinish;

  @override
  Widget build(BuildContext context) {
    return MvStopwatch(
      builder: (context, w) => w.running
          ? SportRecView(
              female: female,
              data: data,
              elapsed: w.elapsed,
              onPause: w.pause,
              onFinish: () {
                w.pause();
                onFinish(w.elapsed);
              },
            )
          : SportRecPauseView(
              female: female,
              data: data,
              elapsed: w.elapsed,
              onResume: w.start,
              onFinish: () => onFinish(w.elapsed),
            ),
    );
  }
}

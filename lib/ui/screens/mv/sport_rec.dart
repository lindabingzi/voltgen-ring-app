import 'package:material_ui/material_ui.dart';

import '../../../theme/design_tokens.g.dart';
import '../../text.dart';
import '../../widgets/mv_charts.dart';
import '../../widgets/mv_parts.dart';
import '../../widgets/sleep_cards.dart' show NumberWithUnits;

/// Live values of an exercise being recorded (design: SportRec).
class SportLive {
  const SportLive({
    required this.sport,
    required this.watcher,
    required this.heartRate,
    required this.kcal,
  });
  final String sport, watcher;
  final int heartRate, kcal;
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
  });
  final SportLive data;
  final Duration elapsed;
  final VoidCallback? onPause;

  /// Long press on 長押しで終了.
  final VoidCallback? onFinish;

  Widget _stat(String label, String value, String unit, {bool heart = false}) =>
      Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: DColors.cFFF5F5F7,
            borderRadius: BorderRadius.circular(DRadius.r20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (heart) ...[
                    const MvIcon(
                      MvIcons.heart,
                      size: 16,
                      color: DColors.cFFE5484D,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DText.s13w600.tint(DColors.cFF6E6E73),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: NumberWithUnits(
                  [value, unit],
                  style: DText.s34w600h38.tint(DColors.cFF0A0A0C),
                  unitStyle: DText.s14w500h40.tint(DColors.cFF6E6E73),
                  unitPadding: const EdgeInsets.only(left: 4),
                ),
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => MvPage(
    color: DColors.cFFFFFFFF,
    padding: const EdgeInsets.fromLTRB(20, 56, 20, 34),
    children: [
      SizedBox(
        height: 44,
        child: Row(
          children: [
            Expanded(
              child: Text(
                data.sport,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DText.s15w600.tint(DColors.cFF0A0A0C),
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
            const SizedBox(width: 6),
            Text('記録中', style: DText.s15w400.tint(DColors.cFF6E6E73)),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Expanded(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('経過時間', style: DText.s15w500.tint(DColors.cFF6E6E73)),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                mvClock(elapsed),
                maxLines: 1,
                style: DText.s104w600h108.numeric.css.tint(DColors.cFF0A0A0C),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          _stat('心拍数', '${data.heartRate}', 'bpm', heart: true),
          const SizedBox(width: 10),
          _stat('消費カロリー', '${data.kcal}', 'kcal'),
        ],
      ),
      const SizedBox(height: 22),
      Text(
        '${data.watcher}が心拍を見守っています。\nスマホは、しまっておいて大丈夫です。',
        textAlign: TextAlign.center,
        style: DText.s15w400h23.tint(DColors.cFF6E6E73),
      ),
      const SizedBox(height: 30),
      Row(
        children: [
          Expanded(
            flex: 125,
            child: MvButton(
              '一時停止',
              height: 56,
              icon: MvIcons.pause,
              background: DColors.cFFF5F5F7,
              onTap: onPause,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 100,
            child: MvButton(
              '長押しで終了',
              height: 56,
              border: DColors.cFFD1D1D6,
              onLongPress: onFinish,
            ),
          ),
        ],
      ),
    ],
  );
}

/// Recording paused (design: SportRecPause).
class SportRecPauseView extends StatelessWidget {
  const SportRecPauseView({
    super.key,
    required this.data,
    required this.elapsed,
    this.onResume,
    this.onFinish,
  });
  final SportLive data;
  final Duration elapsed;
  final VoidCallback? onResume, onFinish;

  @override
  Widget build(BuildContext context) => MvPage(
    color: DColors.cFFF5F5F7,
    padding: const EdgeInsets.fromLTRB(20, 56, 20, 34),
    children: [
      SizedBox(
        height: 44,
        child: Row(
          children: [
            Expanded(
              child: Text(
                data.sport,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DText.s15w600.tint(DColors.cFF0A0A0C),
              ),
            ),
            Text.rich(
              TextSpan(
                text: '経過 ',
                children: [
                  TextSpan(
                    text: mvClock(elapsed),
                    style: mvNum(DText.s15w600).tint(DColors.cFF0A0A0C),
                  ),
                ],
              ),
              style: DText.s15w400.tint(DColors.cFF6E6E73),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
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
              child: const MvIcon(
                MvIcons.pause,
                size: 40,
                color: DColors.cFF0A0A0C,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              '一時停止中',
              style: mvEm(DText.s32w700h40, 0.02).tint(DColors.cFF0A0A0C),
            ),
            const SizedBox(height: 8),
            Text(
              '${data.watcher}は心拍を見守ったまま、お待ちしています。',
              textAlign: TextAlign.center,
              style: DText.s15w400h23.tint(DColors.cFF6E6E73),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      MvButton(
        '再開する',
        height: 56,
        icon: MvIcons.play,
        iconSize: 18,
        background: DColors.cFF0A0A0C,
        foreground: DColors.cFFFFFFFF,
        onTap: onResume,
      ),
      const SizedBox(height: 12),
      MvButton(
        '終了して記録する',
        height: 56,
        background: DColors.cFFFFFFFF,
        onTap: onFinish,
      ),
      const SizedBox(height: 14),
      Text(
        'ここまでの ${mvClock(elapsed)} が、記録に残ります。',
        textAlign: TextAlign.center,
        style: DText.s12w400h18.tint(DColors.cFF6E6E73),
      ),
    ],
  );
}

/// A finished exercise (design: SportRecDone).
class SportDoneData {
  const SportDoneData({
    required this.sport,
    required this.range,
    required this.minutes,
    required this.kcal,
    required this.avgHr,
    required this.maxHr,
    required this.heart,
  });
  final String sport;

  /// 12月12日(土) 7:30 – 7:55
  final String range;
  final int minutes, kcal, avgHr, maxHr;

  /// Heart rate every 5 seconds.
  final List<double> heart;
}

class SportRecDoneView extends StatelessWidget {
  const SportRecDoneView({super.key, required this.data, this.onBack});
  final SportDoneData data;

  /// 戻る and 運動＆休憩に戻る (design: Sport).
  final VoidCallback? onBack;

  Widget _value(String label, String value, String unit) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: DText.s12w400h16.tint(DColors.cFF6E6E73)),
      const SizedBox(height: 4),
      NumberWithUnits(
        unit.isEmpty ? [value] : [value, unit],
        style: DText.s22w600h26.tint(DColors.cFF0A0A0C),
        unitStyle: DText.s12w500h22.tint(DColors.cFF6E6E73),
        unitPadding: const EdgeInsets.only(left: 3),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final d = data;
    return MvPage(
      color: DColors.cFFF5F5F7,
      padding: const EdgeInsets.fromLTRB(16, 56, 16, 24),
      children: [
        MvNavBar(title: d.sport, onBack: onBack),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: DColors.cFFFFFFFF,
            borderRadius: BorderRadius.circular(DRadius.r24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MvDotLabel(d.range, color: DColors.cFFF2662F),
              const SizedBox(height: 6),
              Text(
                'おつかれさまでした',
                style: DText.s24w700h33.tint(DColors.cFF0A0A0C),
              ),
              const SizedBox(height: 6),
              Text(
                '${d.minutes} 分の${d.sport}を記録しました。',
                style: DText.s15w400h22.tint(DColors.cFF6E6E73),
              ),
              const SizedBox(height: 16),
              Container(height: 0.5, color: DColors.cFFE8E8ED),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _value('時間', '${d.minutes}:00', '')),
                  const SizedBox(width: 10),
                  Expanded(child: _value('消費カロリー（推定）', '${d.kcal}', 'kcal')),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _value('平均心拍数', '${d.avgHr}', 'bpm')),
                  const SizedBox(width: 10),
                  Expanded(child: _value('最高心拍数', '${d.maxHr}', 'bpm')),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: DColors.cFFFFFFFF,
            borderRadius: BorderRadius.circular(DRadius.r20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const MvDotLabel('心拍数の変化', color: DColors.cFFE5484D),
              const SizedBox(height: 14),
              MvHeartChart(samples: d.heart, minutes: d.minutes),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 2, 18, 0),
          child: Row(
            children: [
              const MvIcon(MvIcons.check, size: 16, color: DColors.cFFF2662F),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'この記録は「最近の運動」に入りました。',
                  style: DText.s13w400h18.tint(DColors.cFF6E6E73),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Expanded(child: SizedBox(height: 4)),
        const SizedBox(height: 12),
        MvPrimaryButton('運動＆休憩に戻る', onTap: onBack),
      ],
    );
  }
}

/// Recording → pause → resume / finish.
class SportRecordFlow extends StatelessWidget {
  const SportRecordFlow({
    super.key,
    required this.data,
    required this.onFinish,
  });
  final SportLive data;

  /// Called with the recorded time (then show SportRecDone).
  final ValueChanged<Duration> onFinish;

  @override
  Widget build(BuildContext context) => MvStopwatch(
    builder: (context, w) => w.running
        ? SportRecView(
            data: data,
            elapsed: w.elapsed,
            onPause: w.pause,
            onFinish: () {
              w.pause();
              onFinish(w.elapsed);
            },
          )
        : SportRecPauseView(
            data: data,
            elapsed: w.elapsed,
            onResume: w.start,
            onFinish: () => onFinish(w.elapsed),
          ),
  );
}

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:voltgen_ring/notify/notify_policy.dart';
import 'package:voltgen_ring/ring/models.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/data/day_metrics.dart';
import 'package:voltgen_ring/data/days.dart';

/// A ring with fixed data per day. Nothing is made up: a day without an
/// entry has no night and no values.
class _Ring implements RingDevice {
  _Ring();

  /// Minutes asleep of the night that ended on a day.
  final asleep = <DateTime, int>{};
  final steps = <DateTime, int>{};
  final _ctl = StreamController<RingStatus>.broadcast();
  RingStatus _latest = const RingStatus(
    link: RingLink.connected,
    batteryPercent: 80,
  );

  static DateTime _d(DateTime t) => DateTime(t.year, t.month, t.day);

  void emit(RingLink link) {
    _latest = RingStatus(link: link, batteryPercent: 80);
    _ctl.add(_latest);
  }

  @override
  Stream<RingStatus> get status async* {
    yield _latest;
    yield* _ctl.stream;
  }

  @override
  Future<void> sync() async {}

  @override
  Future<DailySummary> summaryFor(DateTime day) async {
    final m = asleep[_d(day)];
    return DailySummary(
      day: day,
      night: m == null
          ? null
          : SleepNight(
              bedtime: DateTime(day.year, day.month, day.day - 1, 23, 30),
              segments: [SleepSegment(SleepStage.light, 0, m)],
            ),
      steps: steps[_d(day)],
    );
  }
}

DateTime _day(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

void main() {
  group('the same night reads the same in 週 and 月', () {
  });

  group('the weekly notice and the page it opens', () {

  });

  group('pages that stay open read a finished sync', () {


  });

  group('year boundary: 12/28 to 1/3', () {
    final today = DateTime(2027, 1, 3);
    _Ring ring() {
      final r = _Ring();
      for (var i = 0; i < 7; i++) {
        r.asleep[_day(today, -i)] = 400 + i;
        r.steps[_day(today, -i)] = 1000 * (i + 1);
      }
      return r;
    }

    test('the weekly notice names the same days and average', () async {
      final r = ring();
      final body = weeklyBody(
        await loadDays(r, _day(today, -6), 7),
        await loadDays(r, _day(today, -13), 7),
      );
      expect(body, startsWith('12/28〜1/3 の平均睡眠は 6 時間 43 分です。'));
    });


    test('the AI summary covers 30 days across the new year', () async {
      final r = ring();
      final text = aiSummary(await loadMetrics(r, today, 30));
      expect(text, startsWith('12/5〜1/3 の記録 (参考値): 平均睡眠 6時間43分'));
      expect(text, contains('1日平均 4,000 歩'));
    });
  });
}

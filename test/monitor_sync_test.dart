import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:voltgen_ring/privacy_cover.dart';
import 'package:voltgen_ring/ring/models.dart';
import 'package:voltgen_ring/ring/monitor_sync.dart';
import 'package:voltgen_ring/ring/qc_ring_device.dart';
import 'package:voltgen_ring/ring/ring_store.dart';
import 'package:voltgen_ring/ring/sleep_codec.dart';
import 'package:voltgen_ring/screens/settings/settings_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  group('monitorPlan', () {
    test('heart rate: every option is exact', () {
      expect(monitorPlan(Monitor.heartRate, 'オフ'),
          const MonitorPlan.exact(enabled: false, intervalMinutes: 30));
      for (final n in [5, 10, 15, 20, 30, 60]) {
        expect(monitorPlan(Monitor.heartRate, '$n 分ごと'),
            MonitorPlan.exact(enabled: true, intervalMinutes: n));
      }
    });

    test('blood pressure: intervals are exact, while asleep is unsupported',
        () {
      expect(monitorPlan(Monitor.bp, 'オフ'),
          const MonitorPlan.exact(enabled: false, intervalMinutes: 60));
      expect(monitorPlan(Monitor.bp, '30 分ごと'),
          const MonitorPlan.exact(enabled: true, intervalMinutes: 30));
      expect(monitorPlan(Monitor.bp, '60 分ごと'),
          const MonitorPlan.exact(enabled: true, intervalMinutes: 60));
      expect(monitorPlan(Monitor.bp, '睡眠中').fit, MonitorFit.unsupported);
    });

    test('SpO2, HRV and stress only switch', () {
      for (final m in [Monitor.spo2, Monitor.hrv, Monitor.stress]) {
        expect(monitorPlan(m, 'オフ'), const MonitorPlan.exact(enabled: false),
            reason: m.name);
        for (final o in m.options.where((o) => o != 'オフ')) {
          final p = monitorPlan(m, o);
          expect(p.fit, MonitorFit.onOffOnly, reason: '${m.name} $o');
          expect(p.enabled, isTrue);
          expect(p.intervalMinutes, isNull,
              reason: 'no interval the ring was not asked for');
        }
      }
    });

    test('skin temperature has no setting, not even off', () {
      for (final o in Monitor.temp.options) {
        final p = monitorPlan(Monitor.temp, o);
        expect(p.fit, MonitorFit.unsupported, reason: o);
        expect(p.supported, isFalse);
      }
    });

    test('an option the monitor does not offer is unsupported', () {
      expect(monitorPlan(Monitor.heartRate, '睡眠中').supported, isFalse);
      expect(monitorPlan(Monitor.heartRate, '7 分ごと').supported, isFalse);
      expect(monitorPlan(Monitor.spo2, '').supported, isFalse);
      expect(monitorPlan(Monitor.stress, '30 分ごと').supported, isFalse);
    });

    test('every option of every monitor has a plan, and the defaults '
        'that can be sent turn the measurement on', () {
      for (final m in Monitor.values) {
        for (final o in m.options) {
          final p = monitorPlan(m, o);
          if (p.fit == MonitorFit.exact && p.enabled && m != Monitor.spo2) {
            expect(p.intervalMinutes, isNotNull, reason: '${m.name} $o');
          }
          if (o == 'オフ' && p.supported) expect(p.enabled, isFalse);
        }
      }
      expect(monitorPlan(Monitor.heartRate, Monitor.heartRate.initial).enabled,
          isTrue);
      expect(monitorPlan(Monitor.bp, Monitor.bp.initial).enabled, isFalse);
    });
  });

  group('MonitorSync', () {
    const methods = MethodChannel('test/monitor');
    const events = EventChannel('test/monitor/events');
    late MockStreamHandlerEventSink sink;
    late RingStore store;
    late List<MethodCall> calls;
    late Future<Object?> Function(MethodCall) answer;
    late AppSettings settings;

    List<Map<Object?, Object?>> sets() => [
          for (final c in calls)
            if (c.method == 'setMonitor') c.arguments as Map<Object?, Object?>,
        ];

    setUp(() async {
      sqfliteFfiInit();
      store = await RingStore.open(
          factory: databaseFactoryFfiNoIsolate, path: inMemoryDatabasePath);
      calls = [];
      settings = AppSettings();
      answer = (call) async {
        switch (call.method) {
          case 'battery':
            return 64;
          case 'sleep':
          case 'steps':
            return <Object>[];
          case 'heartRate':
          case 'hrv':
            return {'values': <int>[]};
        }
        return null;
      };
      messenger.setMockMethodCallHandler(methods, (c) {
        calls.add(c);
        return answer(c);
      });
      messenger.setMockStreamHandler(
          events, MockStreamHandler.inline(onListen: (_, s) => sink = s));
    });

    tearDown(() async {
      messenger.setMockMethodCallHandler(methods, null);
      messenger.setMockStreamHandler(events, null);
      await store.close();
    });

    Future<(QcRingDevice, MonitorSync)> open() async {
      final ring = QcRingDevice(
          store: store,
          platform: RingPlatform.android,
          commandTimeout: const Duration(seconds: 5),
          methods: methods,
          events: events);
      addTearDown(ring.dispose);
      final sync = MonitorSync(ring: ring, settings: settings)..start();
      addTearDown(sync.stop);
      await pumpEventQueue();
      return (ring, sync);
    }

    Future<void> link() async {
      sink.success({'type': 'link', 'link': 'connected', 'name': 'R1'});
      await pumpEventQueue();
      await pumpEventQueue();
    }

    test('setMonitor sends kind, enabled and interval; no interval key '
        'when there is none', () async {
      final (ring, _) = await open();
      await ring.setMonitor('heartRate', enabled: true, intervalMinutes: 10);
      await ring.setMonitor('hrv', enabled: false);
      expect(sets(), [
        {'kind': 'heartRate', 'enabled': true, 'intervalMinutes': 10},
        {'kind': 'hrv', 'enabled': false},
      ]);
    });

    test('nothing is sent before the ring is linked', () async {
      await open();
      settings.setMonitor(Monitor.heartRate, '5 分ごと');
      await pumpEventQueue();
      expect(sets(), isEmpty);
    });

    test('a new link sends every setting the ring has, in order', () async {
      final (_, sync) = await open();
      await link();
      expect(sets(), [
        {'kind': 'heartRate', 'enabled': true, 'intervalMinutes': 30},
        {'kind': 'spo2', 'enabled': true},
        {'kind': 'hrv', 'enabled': true},
        {'kind': 'stress', 'enabled': true},
        {'kind': 'bp', 'enabled': false, 'intervalMinutes': 60},
      ]);
      expect(sync.results, {
        Monitor.heartRate: MonitorPush.sent,
        Monitor.spo2: MonitorPush.sent,
        Monitor.hrv: MonitorPush.sent,
        Monitor.temp: MonitorPush.unsupported,
        Monitor.stress: MonitorPush.sent,
        Monitor.bp: MonitorPush.sent,
      });
    });

    test('a change sends that monitor only; an unsupported one sends nothing',
        () async {
      final (_, sync) = await open();
      await link();
      calls.clear();
      settings.setMonitor(Monitor.heartRate, 'オフ');
      await pumpEventQueue();
      expect(sets(), [
        {'kind': 'heartRate', 'enabled': false, 'intervalMinutes': 30},
      ]);
      calls.clear();
      settings.setMonitor(Monitor.temp, 'オフ');
      settings.setMonitor(Monitor.bp, '睡眠中');
      await pumpEventQueue();
      expect(sets(), isEmpty);
      expect(sync.results[Monitor.bp], MonitorPush.unsupported);
      settings.setNotice(Notice.line, true);
      await pumpEventQueue();
      expect(sets(), isEmpty, reason: 'a notice is not a monitor');
    });

    test('a refused or silent setting does not stop the others, the data '
        'sync or a later sync', () async {
      final silent = Completer<Object?>();
      final base = answer;
      answer = (call) {
        if (call.method == 'setMonitor') {
          final kind = (call.arguments as Map)['kind'];
          if (kind == 'spo2') throw PlatformException(code: 'refused');
          if (kind == 'hrv') return silent.future;
        }
        return base(call);
      };
      final ring = QcRingDevice(
          store: store,
          platform: RingPlatform.android,
          commandTimeout: const Duration(milliseconds: 50),
          methods: methods,
          events: events);
      addTearDown(ring.dispose);
      final sub = ring.syncOnEachLink();
      addTearDown(sub.cancel);
      final sync = MonitorSync(ring: ring, settings: settings)..start();
      addTearDown(sync.stop);
      await pumpEventQueue();
      sink.success({'type': 'link', 'link': 'connected', 'name': 'R1'});
      await pumpEventQueue();
      await Future<void>.delayed(const Duration(milliseconds: 120));
      await pumpEventQueue();

      expect(await store.meta('last_sync'), isNotNull);
      expect(sets().map((m) => m['kind']),
          ['heartRate', 'spo2', 'hrv', 'stress', 'bp']);
      expect(sync.results[Monitor.spo2], MonitorPush.refused);
      expect(sync.results[Monitor.hrv], MonitorPush.refused);
      expect(sync.results[Monitor.stress], MonitorPush.sent);
      expect((await ring.status.first).link, RingLink.connected);

      // Asked again only when the option changes.
      calls.clear();
      settings.setMonitor(Monitor.stress, 'オフ');
      await pumpEventQueue();
      expect(sets(), [
        {'kind': 'stress', 'enabled': false},
      ]);
      await ring.sync();
      silent.complete(null);
    });

    test('settings and reads never overlap', () async {
      var open = 0, most = 0;
      final base = answer;
      answer = (call) async {
        if (call.method == 'boundId') return null;
        open++;
        if (open > most) most = open;
        await Future<void>.delayed(const Duration(milliseconds: 1));
        open--;
        return base(call);
      };
      final ring = QcRingDevice(
          store: store,
          platform: RingPlatform.android,
          methods: methods,
          events: events);
      addTearDown(ring.dispose);
      final sub = ring.syncOnEachLink();
      addTearDown(sub.cancel);
      final sync = MonitorSync(ring: ring, settings: settings)..start();
      addTearDown(sync.stop);
      await pumpEventQueue();
      sink.success({'type': 'link', 'link': 'connected', 'name': 'R1'});
      await pumpEventQueue();
      settings.setMonitor(Monitor.heartRate, '5 分ごと');
      final again = ring.sync();
      await again;
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await sync.idle;
      expect(most, 1);
      expect(sets().where((m) => m['kind'] == 'heartRate').last,
          {'kind': 'heartRate', 'enabled': true, 'intervalMinutes': 5});
    });

    test('a ring that comes back gets everything again; a ring that goes '
        'in the middle ends the round', () async {
      final base = answer;
      var gone = false;
      answer = (call) {
        if (call.method == 'setMonitor' && gone) {
          throw PlatformException(code: 'not_connected');
        }
        return base(call);
      };
      final (_, sync) = await open();
      gone = true;
      await link();
      expect(sets(), hasLength(1), reason: 'the round ends at the first');
      expect(sync.results, isEmpty);

      gone = false;
      calls.clear();
      sink.success({'type': 'link', 'link': 'disconnected'});
      await pumpEventQueue();
      await link();
      expect(sets(), hasLength(5));

      calls.clear();
      sink.success({'type': 'link', 'link': 'disconnected'});
      await pumpEventQueue();
      settings.setMonitor(Monitor.hrv, 'オフ');
      await pumpEventQueue();
      expect(sets(), isEmpty);
      await link();
      expect(sets(), hasLength(5));
      expect(sets()[2], {'kind': 'hrv', 'enabled': false});
    });

    test('a setting still in flight when the ring drops and comes back is '
        'sent again on the new link', () async {
      final first = Completer<Object?>();
      var held = false;
      final base = answer;
      answer = (call) {
        if (call.method == 'setMonitor' &&
            (call.arguments as Map)['kind'] == 'heartRate' &&
            !held) {
          held = true;
          return first.future;
        }
        return base(call);
      };
      final (_, sync) = await open();
      await link();
      expect(sets(), hasLength(1), reason: 'heart rate is in flight');

      sink.success({'type': 'link', 'link': 'disconnected'});
      await pumpEventQueue();
      await link();
      // The old link's command ends with the bridge's timeout.
      first.completeError(PlatformException(code: 'timeout'));
      await pumpEventQueue();
      await sync.idle;
      await pumpEventQueue();

      final hr = sets().where((m) => m['kind'] == 'heartRate').toList();
      expect(hr, hasLength(2), reason: 'sent again on the new link');
      expect(sync.results[Monitor.heartRate], MonitorPush.sent);
    });
  });

  group('setSecureScreen', () {
    const channel = MethodChannel('jp.voltgen/privacy');

    test('does nothing without the native side', () async {
      await setSecureScreen(true);
      await setSecureScreen(false);
    });

    test('sends the flag, and an error from the platform is swallowed',
        () async {
      final seen = <Object?>[];
      messenger.setMockMethodCallHandler(channel, (c) async {
        seen.add([c.method, c.arguments]);
        if ((c.arguments as Map)['on'] == false) {
          throw PlatformException(code: 'boom');
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await setSecureScreen(true);
      await setSecureScreen(false);
      expect(seen, [
        ['setSecure', {'on': true}],
        ['setSecure', {'on': false}],
      ]);
    });
  });
}

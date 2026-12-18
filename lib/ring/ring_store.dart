import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'models.dart';

/// Local copy of ring history. The ring itself keeps only 3 to 7 days, so
/// this store is the source of truth for anything older.
///
/// Schema: v1 sleep_night + meta, v2 adds day_vitals.
class RingStore {
  RingStore._(this._db);
  final Database _db;

  static const _version = 2;

  /// Opens the app database. Pass [factory] and [path] in tests
  /// (sqflite_common_ffi, `inMemoryDatabasePath`).
  static Future<RingStore> open({DatabaseFactory? factory, String? path}) async {
    final f = factory ?? databaseFactory;
    final at = path ?? p.join(await f.getDatabasesPath(), 'ring.db');
    final db = await f.openDatabase(
      at,
      options: OpenDatabaseOptions(
        version: _version,
        onCreate: (db, _) async {
          await db.execute(createSleepNightV1);
          await db.execute(createMetaV1);
          await db.execute(createDayVitalsV2);
        },
        // v1 had sleep_night and meta only. Nights are kept as they are.
        onUpgrade: (db, from, _) async {
          if (from < 2) await db.execute(createDayVitalsV2);
        },
      ),
    );
    return RingStore._(db);
  }

  static const createSleepNightV1 = '''
    CREATE TABLE sleep_night (
      day TEXT PRIMARY KEY,
      bedtime INTEGER NOT NULL,
      segments TEXT NOT NULL,
      synced_at INTEGER NOT NULL
    )''';
  static const createMetaV1 = '''
    CREATE TABLE meta (
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL
    )''';

  /// One row per calendar day. Every value may be unknown.
  static const createDayVitalsV2 = '''
    CREATE TABLE day_vitals (
      day TEXT PRIMARY KEY,
      steps INTEGER,
      resting_hr INTEGER,
      hrv_ms INTEGER,
      calories_raw REAL,
      distance_m INTEGER,
      synced_at INTEGER NOT NULL
    )''';

  static String dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// Saves the night for [day], replacing what was there. A later sync of
  /// the same night carries at least as much data, so last write wins.
  Future<void> putNight(DateTime day, SleepNight night, {DateTime? now}) {
    return _db.insert(
      'sleep_night',
      {
        'day': dayKey(day),
        'bedtime': night.bedtime.millisecondsSinceEpoch,
        'segments': jsonEncode([
          for (final s in night.segments) [s.stage.index, s.startMin, s.minutes]
        ]),
        'synced_at': (now ?? DateTime.now()).millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<SleepNight?> night(DateTime day) async {
    final rows = await _db.query('sleep_night',
        where: 'day = ?', whereArgs: [dayKey(day)], limit: 1);
    if (rows.isEmpty) return null;
    final r = rows.first;
    final segs = (jsonDecode(r['segments'] as String) as List)
        .cast<List<dynamic>>()
        .map((s) => SleepSegment(
            SleepStage.values[s[0] as int], s[1] as int, s[2] as int))
        .toList();
    return SleepNight(
      bedtime: DateTime.fromMillisecondsSinceEpoch(r['bedtime'] as int),
      segments: segs,
    );
  }

  Future<int> nightCount() async =>
      Sqflite.firstIntValue(
          await _db.rawQuery('SELECT COUNT(*) FROM sleep_night')) ??
      0;

  /// Saves what is known for [v.day]. A null field keeps the stored
  /// value: a read that failed or came back empty must not erase a day
  /// the ring has since dropped.
  Future<void> putVitals(DayVitals v, {DateTime? now}) async {
    if (v.isEmpty) return;
    await _db.transaction((txn) async {
      // Read, merge, replace: Android before 11 has no SQLite upsert.
      final rows = await txn.query('day_vitals',
          where: 'day = ?', whereArgs: [dayKey(v.day)], limit: 1);
      final old = rows.isEmpty ? null : _vitalsFromRow(v.day, rows.first);
      await txn.insert(
        'day_vitals',
        {
          'day': dayKey(v.day),
          'steps': v.steps ?? old?.steps,
          'resting_hr': v.restingHeartRate ?? old?.restingHeartRate,
          'hrv_ms': v.hrvMs ?? old?.hrvMs,
          'calories_raw': v.caloriesRaw ?? old?.caloriesRaw,
          'distance_m': v.distanceMeters ?? old?.distanceMeters,
          'synced_at': (now ?? DateTime.now()).millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<DayVitals?> vitals(DateTime day) async {
    final rows = await _db.query('day_vitals',
        where: 'day = ?', whereArgs: [dayKey(day)], limit: 1);
    return rows.isEmpty ? null : _vitalsFromRow(day, rows.first);
  }

  static DayVitals _vitalsFromRow(DateTime day, Map<String, Object?> r) =>
      DayVitals(
        day: DateTime(day.year, day.month, day.day),
        steps: (r['steps'] as num?)?.toInt(),
        restingHeartRate: (r['resting_hr'] as num?)?.toInt(),
        hrvMs: (r['hrv_ms'] as num?)?.toInt(),
        caloriesRaw: (r['calories_raw'] as num?)?.toDouble(),
        distanceMeters: (r['distance_m'] as num?)?.toInt(),
      );

  Future<void> setMeta(String key, String value) => _db.insert(
      'meta', {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace);

  Future<String?> meta(String key) async {
    final rows =
        await _db.query('meta', where: 'key = ?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> close() => _db.close();
}

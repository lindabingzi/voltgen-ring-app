import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'models.dart';

/// Local copy of ring history. The ring itself keeps only 3 to 7 days, so
/// this store is the source of truth for anything older.
class RingStore {
  RingStore._(this._db);
  final Database _db;

  static const _version = 1;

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
          await db.execute('''
            CREATE TABLE sleep_night (
              day TEXT PRIMARY KEY,
              bedtime INTEGER NOT NULL,
              segments TEXT NOT NULL,
              synced_at INTEGER NOT NULL
            )''');
          await db.execute('''
            CREATE TABLE meta (
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )''');
        },
      ),
    );
    return RingStore._(db);
  }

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

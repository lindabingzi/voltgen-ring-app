import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Small values kept on the phone under a name: profile, settings and
/// what she recorded about her cycle.
abstract interface class KeyValues {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

class MemoryKeyValues implements KeyValues {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

class SqfliteKeyValues implements KeyValues {
  SqfliteKeyValues(this._db);
  final Database _db;

  static Future<SqfliteKeyValues> open({String? path}) async {
    final file = path ?? p.join(await getDatabasesPath(), 'app.db');
    final db = await openDatabase(file, version: 1, onCreate: (db, _) {
      return db.execute('CREATE TABLE kv (k TEXT PRIMARY KEY, v TEXT NOT NULL)');
    });
    return SqfliteKeyValues(db);
  }

  @override
  Future<String?> read(String key) async {
    final rows = await _db.query('kv', where: 'k = ?', whereArgs: [key]);
    return rows.isEmpty ? null : rows.first['v'] as String;
  }

  @override
  Future<void> write(String key, String value) => _db.insert(
      'kv', {'k': key, 'v': value},
      conflictAlgorithm: ConflictAlgorithm.replace);
}

/// What the app remembers between launches. Everything is read once at
/// start; each part is written again whenever it changes.
class AppState {
  AppState._(this._kv, this._values);

  final KeyValues _kv;
  final Map<String, Map<String, dynamic>> _values;

  static const profileKey = 'profile',
      cycleKey = 'cycle',
      settingsKey = 'settings';

  /// Nothing remembered and nothing kept: tests and previews.
  factory AppState.empty() => AppState._(MemoryKeyValues(), {});

  static Future<AppState> load(KeyValues kv) async {
    final values = <String, Map<String, dynamic>>{};
    for (final key in const [profileKey, cycleKey, settingsKey]) {
      try {
        final raw = await kv.read(key);
        if (raw == null) continue;
        final v = jsonDecode(raw);
        if (v is Map<String, dynamic>) values[key] = v;
      } catch (e) {
        // An unreadable value is treated as never saved.
        debugPrint('app state: $key unreadable ($e)');
      }
    }
    return AppState._(kv, values);
  }

  /// The phone's own store; in memory when it cannot be opened.
  static Future<AppState> open() async {
    try {
      return await load(await SqfliteKeyValues.open());
    } catch (e) {
      debugPrint('app state: store unavailable ($e)');
      return AppState.empty();
    }
  }

  Map<String, dynamic>? operator [](String key) => _values[key];

  // Writes go one after another, so an older value never lands last.
  Future<void> _writing = Future<void>.value();

  /// Keeps [value] under [key]. A failed write never reaches the page.
  void save(String key, Map<String, dynamic> value) {
    _values[key] = value;
    final raw = jsonEncode(value);
    _writing = _writing.then((_) => _kv.write(key, raw)).catchError((Object e) {
      debugPrint('app state: $key not saved ($e)');
    });
  }

  /// Writes [listenable]'s state now and after every change.
  void follow(
      String key, Listenable listenable, Map<String, dynamic> Function() json) {
    listenable.addListener(() => save(key, json()));
  }
}

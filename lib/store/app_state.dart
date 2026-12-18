import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Small values kept on the phone under a name: profile, settings and
/// what she recorded about her cycle.
abstract interface class KeyValues {
  Future<String?> read(String key);
  Future<void> write(String key, String value);

  /// Removes every value.
  Future<void> clear();
}

class MemoryKeyValues implements KeyValues {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> clear() async => values.clear();
}

/// In memory, standing in for a store that could not be opened.
class _Unopened extends MemoryKeyValues {
  _Unopened(this._remove);
  final Future<void> Function() _remove;

  @override
  Future<void> clear() async {
    await super.clear();
    await _remove();
  }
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

  /// Deletes the file [open] uses.
  static Future<void> remove() async =>
      deleteDatabase(p.join(await getDatabasesPath(), 'app.db'));

  @override
  Future<String?> read(String key) async {
    final rows = await _db.query('kv', where: 'k = ?', whereArgs: [key]);
    return rows.isEmpty ? null : rows.first['v'] as String;
  }

  @override
  Future<void> write(String key, String value) => _db.insert(
      'kv', {'k': key, 'v': value},
      conflictAlgorithm: ConflictAlgorithm.replace);

  /// The rows go, and with VACUUM so does what they left in the file.
  @override
  Future<void> clear() async {
    await _db.delete('kv');
    await _db.execute('VACUUM');
  }
}

/// What the app remembers between launches. Everything is read once at
/// start; each part is written again whenever it changes.
class AppState {
  AppState._(this._kv, this._values);

  final KeyValues _kv;
  final Map<String, Map<String, dynamic>> _values;

  static const profileKey = 'profile',
      cycleKey = 'cycle',
      settingsKey = 'settings',
      notifyKey = 'notify';

  /// Nothing remembered and nothing kept: tests and previews.
  factory AppState.empty() => AppState._(MemoryKeyValues(), {});

  static Future<AppState> load(KeyValues kv) async {
    final values = <String, Map<String, dynamic>>{};
    for (final key in const [profileKey, cycleKey, settingsKey, notifyKey]) {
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

  /// The phone's own store; in memory when it cannot be opened. Then
  /// [erase] removes the file that could not be opened, so a delete
  /// never leaves what was kept there for a later launch.
  static Future<AppState> open({
    Future<KeyValues> Function()? store,
    Future<void> Function()? removeStore,
  }) async {
    try {
      return await load(await (store ?? SqfliteKeyValues.open)());
    } catch (e) {
      debugPrint('app state: store unavailable ($e)');
      return AppState._(
          _Unopened(removeStore ?? SqfliteKeyValues.remove), {});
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

  /// Forgets everything and removes it from the phone. Completes when it
  /// is gone; throws when the store could not remove it. Writes made
  /// before this are removed too, later ones are kept as usual.
  Future<void> erase() {
    _values.clear();
    final gone = _writing.then((_) => _kv.clear());
    _writing = gone.catchError((Object e) {
      debugPrint('app state: not erased ($e)');
    });
    return gone;
  }

  /// Writes [listenable]'s state now and after every change.
  void follow(
      String key, Listenable listenable, Map<String, dynamic> Function() json) {
    listenable.addListener(() => save(key, json()));
  }
}

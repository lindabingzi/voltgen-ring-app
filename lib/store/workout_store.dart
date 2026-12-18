import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../ring/activity.dart';

/// What kind of session a record is. Only [sport] and [intervalWalk] are
/// written today; リラックス is rest and stays out of 最近の運動.
enum SessionKind { sport, intervalWalk, relax }

/// One finished session, as kept on the phone.
class WorkoutRecord {
  const WorkoutRecord({
    this.id,
    required this.kind,
    required this.sport,
    required this.start,
    required this.seconds,
    this.kcal,
    this.avgHeartRate,
    this.distanceM,
    this.auto = false,
  });

  /// A demo row from the fixture list (mock ring only). Never stored.
  factory WorkoutRecord.fixture(Workout w) => WorkoutRecord(
    kind: w.kind == WorkoutKind.intervalWalk
        ? SessionKind.intervalWalk
        : SessionKind.sport,
    sport: w.name,
    start: w.start,
    seconds: w.minutes * 60,
    kcal: w.kcal,
    auto: w.auto,
  );

  /// Row id in the store; null for demo rows.
  final int? id;
  final SessionKind kind;

  /// Name as shown, e.g. ランニング or メリハリウォーク.
  final String sport;
  final DateTime start;
  final int seconds;

  /// The ring does not supply these yet: null means "no value", and the
  /// UI shows 「—」 instead of a number.
  final int? kcal, avgHeartRate, distanceM;

  /// Found by the ring without input. Demo rows only for now.
  final bool auto;

  int get minutes => seconds ~/ 60;
}

/// Finished sessions, newest first. Screens listen to it.
abstract class WorkoutStore extends ChangeNotifier {
  /// Shorter sessions (a mis-tap, a start that was given up) are not kept.
  static const minSeconds = 60;

  static bool keeps(Duration d) => d.inSeconds >= minSeconds;

  final List<WorkoutRecord> _all = [];

  /// Newest first.
  List<WorkoutRecord> get all => List.unmodifiable(_all);

  /// Saves a finished session. Returns null, and keeps nothing, when it
  /// is shorter than [minSeconds].
  Future<WorkoutRecord?> add({
    required SessionKind kind,
    required String sport,
    required DateTime start,
    required Duration duration,
  }) async {
    if (!keeps(duration)) return null;
    final saved = await insert(
      WorkoutRecord(
        kind: kind,
        sport: sport,
        start: start,
        seconds: duration.inSeconds,
      ),
    );
    _put([saved]);
    notifyListeners();
    return saved;
  }

  /// Writes [w] and returns it with its id.
  @protected
  Future<WorkoutRecord> insert(WorkoutRecord w);

  void _put(Iterable<WorkoutRecord> rows) {
    _all
      ..addAll(rows)
      ..sort((a, b) {
        final t = b.start.compareTo(a.start);
        return t != 0 ? t : (b.id ?? 0).compareTo(a.id ?? 0);
      });
  }

  Future<void> close() async {}
}

/// Keeps sessions until the app is closed. For tests, and as the fallback
/// when the database cannot be opened.
class MemoryWorkoutStore extends WorkoutStore {
  int _nextId = 1;

  @override
  Future<WorkoutRecord> insert(WorkoutRecord w) async => WorkoutRecord(
    id: _nextId++,
    kind: w.kind,
    sport: w.sport,
    start: w.start,
    seconds: w.seconds,
    kcal: w.kcal,
    avgHeartRate: w.avgHeartRate,
    distanceM: w.distanceM,
  );
}

/// Sessions in their own database file (`workouts.db`), apart from the
/// ring history in `ring.db`.
class SqfliteWorkoutStore extends WorkoutStore {
  SqfliteWorkoutStore._(this._db);
  final Database _db;

  static const _version = 1;

  /// Pass [factory] and [path] in tests (sqflite_common_ffi).
  static Future<SqfliteWorkoutStore> open({
    DatabaseFactory? factory,
    String? path,
  }) async {
    final f = factory ?? databaseFactory;
    final at = path ?? p.join(await f.getDatabasesPath(), 'workouts.db');
    final db = await f.openDatabase(
      at,
      options: OpenDatabaseOptions(
        version: _version,
        onCreate: (db, _) => db.execute('''
          CREATE TABLE workout (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            kind TEXT NOT NULL,
            sport TEXT NOT NULL,
            start INTEGER NOT NULL,
            seconds INTEGER NOT NULL,
            kcal INTEGER,
            avg_hr INTEGER,
            distance_m INTEGER
          )'''),
      ),
    );
    final store = SqfliteWorkoutStore._(db);
    store._put([
      for (final r in await db.query('workout')) ?_read(r),
    ]);
    return store;
  }

  /// Null for a row that cannot be read, so that one bad row does not
  /// hide all the others.
  static WorkoutRecord? _read(Map<String, Object?> r) {
    try {
      return WorkoutRecord(
        id: r['id'] as int,
        kind: SessionKind.values.asNameMap()[r['kind']] ?? SessionKind.sport,
        sport: r['sport'] as String,
        start: DateTime.fromMillisecondsSinceEpoch(r['start'] as int),
        seconds: r['seconds'] as int,
        kcal: r['kcal'] as int?,
        avgHeartRate: r['avg_hr'] as int?,
        distanceM: r['distance_m'] as int?,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<WorkoutRecord> insert(WorkoutRecord w) async {
    final id = await _db.insert('workout', {
      'kind': w.kind.name,
      'sport': w.sport,
      'start': w.start.millisecondsSinceEpoch,
      'seconds': w.seconds,
      'kcal': w.kcal,
      'avg_hr': w.avgHeartRate,
      'distance_m': w.distanceM,
    });
    return WorkoutRecord(
      id: id,
      kind: w.kind,
      sport: w.sport,
      start: w.start,
      seconds: w.seconds,
      kcal: w.kcal,
      avgHeartRate: w.avgHeartRate,
      distanceM: w.distanceM,
    );
  }

  @override
  Future<void> close() => _db.close();
}

/// The app's store. Falls back to memory where there is no database
/// (widget tests), so the screens still work for the session.
Future<WorkoutStore> openWorkoutStore() async {
  try {
    return await SqfliteWorkoutStore.open();
  } catch (_) {
    return MemoryWorkoutStore();
  }
}

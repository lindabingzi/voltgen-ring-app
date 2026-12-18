import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../ring/qc_ring_device.dart';
import 'app_state.dart';

/// The files that hold records: nights and daily values from the ring
/// (`ring.db`) and finished sessions (`workouts.db`).
const recordFiles = ['ring.db', 'workouts.db'];

/// Deletes [recordFiles]. A store that still has one open is closed by
/// the delete and must be opened again before it is used.
Future<void> deleteRecordFiles({DatabaseFactory? factory}) async {
  final f = factory ?? databaseFactory;
  final dir = await f.getDatabasesPath();
  for (final name in recordFiles) {
    await f.deleteDatabase(p.join(dir, name));
  }
}

/// アカウントを削除. Removes everything the app keeps on this phone: the
/// ring binding, the record files, and profile, cycle records and
/// settings. Sign-in is local for now, so this is the whole account.
///
/// Stops at the first step that fails, with the profile still there, so
/// it can be run again.
Future<void> eraseEverything({
  AppState? saved,
  RingPairing? pairing,
  Future<void> Function()? deleteRecords,
  void Function()? forgetInMemory,
}) async {
  // SERVER: once accounts live on a server, delete the account there
  // first, here. If that fails, stop: nothing local is removed yet and
  // the person can try again.
  await pairing?.forget();
  await deleteRecords?.call();
  // Before the stored values go: what the app holds in memory writes
  // itself back whenever it changes.
  forgetInMemory?.call();
  await saved?.erase();
}

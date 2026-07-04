import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/database.dart';
import 'app_state.dart';

/// Opens (and lazily creates) the SQLite database.
final databaseProvider = FutureProvider<DatabaseService>((ref) async {
  final db = await DatabaseService.open();
  ref.onDispose(db.close);
  return db;
});

/// Main application notifier backed by SQLite.
/// Use [appNotifierProvider] to read the [AppState] and call methods on
/// [AppNotifier] via `ref.read(appNotifierProvider.notifier)`.
final appNotifierProvider =
    StateNotifierProvider<AppNotifier, AppState>((ref) {
  final notifier = AppNotifier();
  // Wire up the database when it becomes ready (initial state is the
  // empty const AppState with hydrated=false).
  ref.listen<AsyncValue<DatabaseService>>(
    databaseProvider,
    (_, next) {
      next.whenData((db) {
        notifier.attachDatabase(db);
        notifier.hydrate();
      });
    },
    fireImmediately: true,
  );
  return notifier;
});
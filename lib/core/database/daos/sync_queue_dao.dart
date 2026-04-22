// ============================================================================
//  core/database/daos/sync_queue_dao.dart  (Lab 11)
//
//  Gestiona la cola de sincronización para modo Offline-First.
//  Las operaciones (add/remove favorito) se encolan aquí cuando no hay red.
// ============================================================================

import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/app_tables.dart';

part 'sync_queue_dao.g.dart';

@DriftAccessor(tables: [SyncQueue])
class SyncQueueDao extends DatabaseAccessor<AppDatabase>
    with _$SyncQueueDaoMixin {
  SyncQueueDao(super.db);

  // ── Escritura ─────────────────────────────────────────────────────────────
  Future<void> addToQueue(SyncQueueCompanion item) =>
      into(syncQueue).insert(item);

  // ── Lectura reactiva ──────────────────────────────────────────────────────
  Stream<List<SyncQueueItem>> watchPendingItems() =>
      (select(syncQueue)..where((t) => t.synced.equals(false))).watch();

  // ── Lectura simple ────────────────────────────────────────────────────────
  Future<List<SyncQueueItem>> getPendingItems() =>
      (select(syncQueue)..where((t) => t.synced.equals(false))).get();

  Future<List<SyncQueueItem>> getAllItems() => select(syncQueue).get();

  // ── Actualización ─────────────────────────────────────────────────────────
  Future<void> markSynced(int id) =>
      (update(syncQueue)..where((t) => t.id.equals(id)))
          .write(const SyncQueueCompanion(synced: Value(true)));

  // ── Eliminación ───────────────────────────────────────────────────────────
  Future<int> clearSynced() =>
      (delete(syncQueue)..where((t) => t.synced.equals(true))).go();

  Future<int> deleteAll() => delete(syncQueue).go();
}

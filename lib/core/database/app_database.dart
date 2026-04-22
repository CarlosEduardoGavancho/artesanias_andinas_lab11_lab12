// ============================================================================
//  core/database/app_database.dart
//
//  Base de datos Drift — historial de esquemas:
//    v1 → tablas iniciales
//    v2 → añade `rating` a products
//    v3 → añade `review_count` a products
//
//  Regenerar código tras cambios:
//    dart run build_runner build --delete-conflicting-outputs
// ============================================================================

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables/app_tables.dart';
import 'daos/products_dao.dart';
import 'daos/artisans_dao.dart';
import 'daos/favorites_dao.dart';
import 'daos/sync_queue_dao.dart';
import 'daos/cached_users_dao.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [Products, Artisans, Favorites, SyncQueue, CachedUsers],
  daos: [
    ProductsDao,
    ArtisansDao,
    FavoritesDao,
    SyncQueueDao,
    CachedUsersDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  // Constructor alternativo para tests (base de datos en memoria)
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_products_category '
            'ON products(category)',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_sync_queue_synced '
            'ON sync_queue(synced)',
          );
        },
        onUpgrade: (Migrator m, int from, int to) async {
          // v1 → v2: calificación de producto
          if (from < 2) {
            await m.addColumn(products, products.rating);
          }
          // v2 → v3: contador de reseñas del producto
          if (from < 3) {
            await m.addColumn(products, products.reviewCount);
          }
        },
      );

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'artesanias_andinas_db');
  }
}

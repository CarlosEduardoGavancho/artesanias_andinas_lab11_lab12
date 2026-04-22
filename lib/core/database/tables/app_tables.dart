// ============================================================================
//  core/database/tables/app_tables.dart
//
//  Definición de tablas Drift para la base de datos local.
//
//  Historial de versiones:
//    v1 → tablas iniciales (Products sin rating, Artisans, Favorites,
//         SyncQueue, CachedUsers)
//    v2 → añade columna `rating` nullable a Products
//    v3 → añade columna `review_count` a Products
// ============================================================================

import 'package:drift/drift.dart';

// ── Tabla: products ──────────────────────────────────────────────────────────
class Products extends Table {
  IntColumn get id => integer()();
  TextColumn get name => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  RealColumn get price => real()();
  TextColumn get category => text().withDefault(const Constant('otro'))();
  TextColumn get imageUrl => text().withDefault(const Constant(''))();
  IntColumn get stock => integer().withDefault(const Constant(0))();
  TextColumn get artisan => text().withDefault(const Constant(''))();
  TextColumn get origin => text().withDefault(const Constant(''))();
  // v2: calificación opcional del producto
  RealColumn get rating => real().nullable()();
  // v3: número de reseñas del producto
  IntColumn get reviewCount => integer().withDefault(const Constant(0))();
  IntColumn get cachedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

// ── Tabla: artisans ──────────────────────────────────────────────────────────
class Artisans extends Table {
  IntColumn get id => integer()();
  TextColumn get name => text()();
  TextColumn get email => text().withDefault(const Constant(''))();
  TextColumn get phone => text().withDefault(const Constant(''))();
  IntColumn get yearsOfExperience =>
      integer().withDefault(const Constant(0))();
  IntColumn get cachedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

// ── Tabla: favorites ─────────────────────────────────────────────────────────
class Favorites extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get productId => integer().unique()();
  TextColumn get productName => text()();
  IntColumn get addedAt => integer()();
}

// ── Tabla: sync_queue ────────────────────────────────────────────────────────
@DataClassName('SyncQueueItem')
class SyncQueue extends Table {
  IntColumn get id => integer().autoIncrement()();
  // 'add' | 'remove'
  TextColumn get action => text()();
  IntColumn get productId => integer()();
  TextColumn get productName => text().nullable()();
  IntColumn get createdAt => integer()();
  BoolColumn get synced => boolean().withDefault(const Constant(false))();
}

// ── Tabla: cached_users ──────────────────────────────────────────────────────
class CachedUsers extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get email => text()();
  TextColumn get role => text().withDefault(const Constant('customer'))();
  IntColumn get cachedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}


// ============================================================================
//  features/favorites/data/repositories/favorite_repository_impl.dart
//
//  Lab 11/12: Lógica Offline-First con SyncQueue.
//  Si no hay red → operación en local + encolar en sync_queue para
//  sincronizar cuando vuelva la conectividad.
// ============================================================================

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dartz/dartz.dart';
import 'package:drift/drift.dart' show Value;

import '../../../../core/database/app_database.dart';
import '../../../../core/database/daos/sync_queue_dao.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/favorite_entity.dart';
import '../../domain/repositories/favorite_repository.dart';
import '../datasources/favorite_local_datasource.dart';

class FavoriteRepositoryImpl implements FavoriteRepository {
  final FavoriteLocalDataSource localDataSource;
  final SyncQueueDao syncQueueDao;
  final Connectivity connectivity;

  const FavoriteRepositoryImpl({
    required this.localDataSource,
    required this.syncQueueDao,
    required this.connectivity,
  });

  // ── Helper de conectividad ────────────────────────────────────────────────

  Future<bool> _isOffline() async {
    final results = await connectivity.checkConnectivity();
    return results.contains(ConnectivityResult.none) || results.isEmpty;
  }

  // ── Lectura ───────────────────────────────────────────────────────────────

  @override
  Future<Either<Failure, List<FavoriteEntity>>> getFavorites() async {
    try {
      final models = await localDataSource.getFavorites();
      return Right(models.map((m) => m.toEntity()).toList());
    } on DatabaseException catch (e) {
      return Left(DatabaseFailure(message: e.message));
    }
  }

  @override
  Future<Either<Failure, bool>> isFavorite(int productId) async {
    try {
      final result = await localDataSource.isFavorite(productId);
      return Right(result);
    } on DatabaseException catch (e) {
      return Left(DatabaseFailure(message: e.message));
    }
  }

  // ── Escritura con lógica Offline-First ───────────────────────────────────

  @override
  Future<Either<Failure, void>> addFavorite(
      int productId, String productName) async {
    try {
      // Offline-first: siempre persiste localmente
      await localDataSource.addFavorite(productId, productName);

      // Sin red → encola para sincronización posterior
      if (await _isOffline()) {
        await syncQueueDao.addToQueue(SyncQueueCompanion(
          action: const Value('add'),
          productId: Value(productId),
          productName: Value(productName),
          createdAt: Value(DateTime.now().millisecondsSinceEpoch),
        ));
      }

      return const Right(null);
    } on DatabaseException catch (e) {
      return Left(DatabaseFailure(message: e.message));
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> removeFavorite(int productId) async {
    try {
      // Offline-first: siempre elimina localmente
      await localDataSource.removeFavorite(productId);

      // Sin red → encola la operación de eliminación
      if (await _isOffline()) {
        await syncQueueDao.addToQueue(SyncQueueCompanion(
          action: const Value('remove'),
          productId: Value(productId),
          createdAt: Value(DateTime.now().millisecondsSinceEpoch),
        ));
      }

      return const Right(null);
    } on DatabaseException catch (e) {
      return Left(DatabaseFailure(message: e.message));
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }
}

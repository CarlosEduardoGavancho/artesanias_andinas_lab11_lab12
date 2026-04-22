// ============================================================================
//  core/di/injection_container.dart
//
//  Contenedor IoC actualizado para Labs 11 y 12:
//    • AppDatabase ahora es Drift (reemplaza sqflite)
//    • DAOs registrados como LazySingleton
//    • SecureStorageService y EncryptionService registrados
//    • FavoriteRepositoryImpl recibe SyncQueueDao y Connectivity
//    • AuthRepositoryImpl recibe SecureStorageService y AppDatabase
// ============================================================================

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get_it/get_it.dart';
import 'package:dio/dio.dart';

import '../network/dio_client.dart';
import '../database/app_database.dart';
import '../database/daos/products_dao.dart';
import '../database/daos/artisans_dao.dart';
import '../database/daos/favorites_dao.dart';
import '../database/daos/sync_queue_dao.dart';
import '../database/daos/cached_users_dao.dart';
import '../security/secure_storage_service.dart';
import '../security/encryption_service.dart';

// Features — Products
import '../../features/products/data/datasources/product_remote_datasource.dart';
import '../../features/products/data/datasources/product_local_datasource.dart';
import '../../features/products/data/repositories/product_repository_mock.dart';
import '../../features/products/domain/repositories/product_repository.dart';
import '../../features/products/domain/usecases/get_products_usecase.dart';
import '../../features/products/domain/usecases/get_product_detail_usecase.dart';
import '../../features/products/domain/usecases/search_products_usecase.dart';

// Features — Favorites
import '../../features/favorites/data/datasources/favorite_local_datasource.dart';
import '../../features/favorites/data/repositories/favorite_repository_impl.dart';
import '../../features/favorites/domain/repositories/favorite_repository.dart';
import '../../features/favorites/domain/usecases/add_favorite_usecase.dart';
import '../../features/favorites/domain/usecases/get_favorites_usecase.dart';

// Features — Auth
import '../../features/auth/data/datasources/auth_remote_datasource.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
// LogoutUseCase y GetCurrentUserUseCase están definidos en login_usecase.dart
import '../../features/auth/domain/usecases/login_usecase.dart';

// Features — Artisans
import '../../features/artisans/domain/repositories/artisan_repository.dart';
import '../../features/artisans/domain/usecases/get_artisans_usecase.dart';
import '../../features/artisans/data/datasources/artisan_remote_data_source.dart';
import '../../features/artisans/data/repositories/artisan_repository_mock.dart';

final sl = GetIt.instance;

Future<void> init() async {
  // ══════════════════════════════════════════════════════════════════════════
  // INFRAESTRUCTURA EXTERNA
  // ══════════════════════════════════════════════════════════════════════════

  // Base de datos Drift — Singleton inmediato
  final database = AppDatabase();
  sl.registerSingleton<AppDatabase>(database);

  // DAOs — LazySingleton (dependen del AppDatabase singleton)
  sl.registerLazySingleton<ProductsDao>(() => sl<AppDatabase>().productsDao);
  sl.registerLazySingleton<ArtisansDao>(() => sl<AppDatabase>().artisansDao);
  sl.registerLazySingleton<FavoritesDao>(() => sl<AppDatabase>().favoritesDao);
  sl.registerLazySingleton<SyncQueueDao>(() => sl<AppDatabase>().syncQueueDao);
  sl.registerLazySingleton<CachedUsersDao>(
      () => sl<AppDatabase>().cachedUsersDao);

  // Seguridad (Lab 12)
  sl.registerLazySingleton<SecureStorageService>(() => SecureStorageService());
  sl.registerLazySingleton<EncryptionService>(() => EncryptionService());

  // Conectividad
  sl.registerLazySingleton<Connectivity>(() => Connectivity());

  // Cliente HTTP
  sl.registerLazySingleton<Dio>(() => DioClient.createDio());

  // ══════════════════════════════════════════════════════════════════════════
  // FEATURE: PRODUCTS
  // ══════════════════════════════════════════════════════════════════════════

  sl.registerLazySingleton<ProductRemoteDataSource>(
    () => ProductRemoteDataSourceImpl(client: sl<Dio>()),
  );
  sl.registerLazySingleton<ProductLocalDataSource>(
    () => ProductLocalDataSourceImpl(productsDao: sl<ProductsDao>()),
  );

  // Modo desarrollo con Mock — cambiar a ProductRepositoryImpl cuando haya API
  sl.registerLazySingleton<ProductRepository>(() => ProductRepositoryMock());

  sl.registerFactory(
      () => GetProductsUseCase(repository: sl<ProductRepository>()));
  sl.registerFactory(
      () => GetProductDetailUseCase(repository: sl<ProductRepository>()));
  sl.registerFactory(
      () => SearchProductsUseCase(repository: sl<ProductRepository>()));

  // ══════════════════════════════════════════════════════════════════════════
  // FEATURE: FAVORITES (con SyncQueue — Lab 11)
  // ══════════════════════════════════════════════════════════════════════════

  sl.registerLazySingleton<FavoriteLocalDataSource>(
    () => FavoriteLocalDataSourceImpl(favoritesDao: sl<FavoritesDao>()),
  );

  sl.registerLazySingleton<FavoriteRepository>(
    () => FavoriteRepositoryImpl(
      localDataSource: sl<FavoriteLocalDataSource>(),
      syncQueueDao: sl<SyncQueueDao>(),
      connectivity: sl<Connectivity>(),
    ),
  );

  sl.registerFactory(
      () => AddFavoriteUseCase(repository: sl<FavoriteRepository>()));
  sl.registerFactory(
      () => RemoveFavoriteUseCase(repository: sl<FavoriteRepository>()));
  sl.registerFactory(
      () => GetFavoritesUseCase(repository: sl<FavoriteRepository>()));

  // ══════════════════════════════════════════════════════════════════════════
  // FEATURE: AUTH (con SecureStorage — Lab 12)
  // ══════════════════════════════════════════════════════════════════════════

  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(client: sl<Dio>()),
  );

  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      remoteDataSource: sl<AuthRemoteDataSource>(),
      secureStorage: sl<SecureStorageService>(),
      database: sl<AppDatabase>(),
    ),
  );

  sl.registerFactory(() => LoginUseCase(repository: sl<AuthRepository>()));
  sl.registerFactory(() => LogoutUseCase(repository: sl<AuthRepository>()));
  sl.registerFactory(
      () => GetCurrentUserUseCase(repository: sl<AuthRepository>()));

  // ══════════════════════════════════════════════════════════════════════════
  // FEATURE: ARTISANS
  // ══════════════════════════════════════════════════════════════════════════

  sl.registerLazySingleton<ArtisanRemoteDataSource>(
    () => ArtisanRemoteDataSourceImpl(dio: sl()),
  );

  sl.registerLazySingleton<ArtisanRepository>(() => ArtisanRepositoryMock());

  sl.registerLazySingleton(() => GetArtisansUseCase(sl()));
}

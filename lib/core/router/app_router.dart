// ============================================================================
//  core/router/app_router.dart
//
//  Enrutamiento con GoRouter + guarda de autenticación.
//
//  Lógica de redirect:
//    • Rutas públicas (/login, /products y sub-rutas): acceso libre.
//    • Rutas protegidas (/favorites, etc.): requieren token → redirigen a /login.
//    • Usuario autenticado en /login → redirige a /products.
//
//  El modo invitado ("Explorar sin cuenta") no necesita token:
//  /products es accesible sin autenticación.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../di/injection_container.dart';
import '../security/secure_storage_service.dart';
import '../../features/products/presentation/pages/product_list_page.dart';
import '../../features/products/presentation/pages/product_detail_page.dart';
import '../../features/favorites/presentation/pages/favorites_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';

final appRouter = GoRouter(
  initialLocation: '/login',

  redirect: (BuildContext context, GoRouterState state) async {
    final hasToken = await sl<SecureStorageService>().hasToken();
    final location = state.matchedLocation;

    // /products y cualquier sub-ruta son públicas (modo invitado permitido)
    final isProductsRoute = location.startsWith('/products');
    final isLoginRoute = location == '/login';

    // Sin sesión y ruta protegida → ir a login
    if (!hasToken && !isLoginRoute && !isProductsRoute) return '/login';

    // Usuario autenticado en login → ir al catálogo
    if (hasToken && isLoginRoute) return '/products';

    // Sin cambio de ruta
    return null;
  },

  routes: [
    GoRoute(
      path: '/login',
      name: 'login',
      builder: (context, state) => const LoginPage(),
    ),
    GoRoute(
      path: '/products',
      name: 'products',
      builder: (context, state) => const ProductListPage(),
      routes: [
        GoRoute(
          path: ':id',
          name: 'product-detail',
          builder: (context, state) {
            final id = int.parse(state.pathParameters['id'] ?? '0');
            return ProductDetailPage(productId: id);
          },
        ),
      ],
    ),
    GoRoute(
      path: '/favorites',
      name: 'favorites',
      builder: (context, state) => const FavoritesPage(),
    ),
  ],

  errorBuilder: (context, state) => Scaffold(
    appBar: AppBar(title: const Text('Página no encontrada')),
    body: Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 64, color: Colors.red),
          const SizedBox(height: 16),
          Text('Ruta no encontrada: ${state.uri}'),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => context.go('/products'),
            child: const Text('Ir al inicio'),
          ),
        ],
      ),
    ),
  ),
);

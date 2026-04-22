// ============================================================================
//  features/products/presentation/pages/product_list_page.dart
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../features/auth/presentation/controllers/auth_controller.dart';
import '../controllers/product_controller.dart';
import '../widgets/product_card.dart';
import '../widgets/category_filter_bar.dart';

class ProductListPage extends ConsumerWidget {
  const ProductListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsState = ref.watch(productListProvider);
    final authState = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Artesanías Andinas'),
        actions: [
          // ── Favoritos ────────────────────────────────────────────────────
          IconButton(
            icon: const Icon(Icons.favorite_border),
            tooltip: 'Mis favoritos',
            onPressed: () => context.go('/favorites'),
          ),
          // ── Búsqueda ─────────────────────────────────────────────────────
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: 'Buscar',
            onPressed: () => _showSearch(context, ref),
          ),
          // ── Sesión ───────────────────────────────────────────────────────
          authState.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
            error: (_, __) => const SizedBox.shrink(),
            data: (user) => user != null
                ? _LogoutButton(userName: user.name)
                : IconButton(
                    icon: const Icon(Icons.login),
                    tooltip: 'Iniciar sesión',
                    onPressed: () => context.go('/login'),
                  ),
          ),
        ],
      ),
      body: Column(
        children: [
          const CategoryFilterBar(),
          Expanded(
            child: productsState.when(
              loading: () => const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Cargando artesanías...'),
                  ],
                ),
              ),
              error: (error, _) => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.wifi_off, size: 64, color: Colors.grey),
                    const SizedBox(height: 16),
                    Text(
                      'Error: $error',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () =>
                          ref.read(productListProvider.notifier).refresh(),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
              data: (products) => products.isEmpty
                  ? const Center(child: Text('No se encontraron productos'))
                  : RefreshIndicator(
                      onRefresh: () =>
                          ref.read(productListProvider.notifier).refresh(),
                      child: GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.72,
                        ),
                        itemCount: products.length,
                        itemBuilder: (ctx, i) => ProductCard(
                          product: products[i],
                          onTap: () =>
                              context.go('/products/${products[i].id}'),
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  void _showSearch(BuildContext context, WidgetRef ref) {
    final products = ref.read(productListProvider).valueOrNull ?? [];
    showSearch(
      context: context,
      delegate: _ProductSearchDelegate(products),
    );
  }
}

// ── Widget de logout ──────────────────────────────────────────────────────────

class _LogoutButton extends ConsumerWidget {
  final String userName;
  const _LogoutButton({required this.userName});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.account_circle_outlined),
      tooltip: userName,
      onSelected: (value) async {
        if (value == 'logout') {
          await ref.read(authProvider.notifier).logout();
          if (context.mounted) context.go('/login');
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          enabled: false,
          child: Text(userName,
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: 'logout',
          child: Row(
            children: [
              Icon(Icons.logout, size: 18),
              SizedBox(width: 8),
              Text('Cerrar sesión'),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Search delegate ───────────────────────────────────────────────────────────

class _ProductSearchDelegate extends SearchDelegate<String> {
  final List<dynamic> products;
  _ProductSearchDelegate(this.products);

  @override
  String get searchFieldLabel => 'Buscar artesanías...';

  @override
  List<Widget> buildActions(BuildContext context) => [
        IconButton(
          icon: const Icon(Icons.clear),
          onPressed: () => query = '',
        )
      ];

  @override
  Widget buildLeading(BuildContext context) => IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () => close(context, ''));

  @override
  Widget buildResults(BuildContext context) {
    final filtered = products.where((p) {
      return p.name.toLowerCase().contains(query.toLowerCase());
    }).toList();

    if (filtered.isEmpty) {
      return const Center(
        child: Text('No se encontraron artesanías con ese nombre.'),
      );
    }

    return ListView.builder(
      itemCount: filtered.length,
      itemBuilder: (ctx, i) {
        final product = filtered[i];
        return ListTile(
          leading: const Icon(Icons.shopping_bag),
          title: Text(product.name),
          subtitle: Text(product.formattedPrice),
          onTap: () {
            close(context, '');
            context.go('/products/${product.id}');
          },
        );
      },
    );
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    if (query.isEmpty) {
      return const Center(child: Text('Escribe el nombre de un producto...'));
    }
    return buildResults(context);
  }
}

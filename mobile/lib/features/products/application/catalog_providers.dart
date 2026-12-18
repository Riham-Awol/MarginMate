import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../business/application/business_context.dart';
import '../data/models.dart';

/// Filters chosen on the Products tab.
class ProductQueryController extends Notifier<ProductQuery> {
  @override
  ProductQuery build() => const ProductQuery();

  void set(ProductQuery q) => state = q;
}

final productQueryProvider = NotifierProvider<ProductQueryController, ProductQuery>(ProductQueryController.new);

/// Products matching the current filters, from this phone's cache.
final productsProvider = StreamProvider.autoDispose<List<Product>>((ref) {
  final business = ref.watch(activeBusinessProvider);
  if (business == null) return Stream.value(const []);
  return ref.watch(catalogRepositoryProvider).watchProducts(business.id, ref.watch(productQueryProvider));
});

/// Active products that are low or out of stock (for the Home tab).
final lowStockProductsProvider = StreamProvider.autoDispose<List<Product>>((ref) {
  final business = ref.watch(activeBusinessProvider);
  if (business == null) return Stream.value(const []);
  return ref
      .watch(catalogRepositoryProvider)
      .watchProducts(business.id, const ProductQuery())
      .map(
        (all) => [
          for (final p in all)
            if (p.stock.status != StockStatus.inStock) p,
        ],
      );
});

/// Whether the business has any cached product (active or archived), to choose between the
/// "add your first product" and "no matches" messages.
final hasAnyProductProvider = StreamProvider.autoDispose<bool>((ref) {
  final business = ref.watch(activeBusinessProvider);
  if (business == null) return Stream.value(false);
  final repo = ref.watch(catalogRepositoryProvider);
  return repo.watchProducts(business.id, const ProductQuery()).asyncMap((active) async {
    if (active.isNotEmpty) return true;
    final archived = await repo.watchProducts(business.id, const ProductQuery(archived: true)).first;
    return archived.isNotEmpty;
  });
});

final productProvider = StreamProvider.autoDispose.family<Product?, String>((ref, id) => ref.watch(catalogRepositoryProvider).watchProduct(id));

final categoriesProvider = StreamProvider.autoDispose<List<Category>>((ref) {
  final business = ref.watch(activeBusinessProvider);
  if (business == null) return Stream.value(const []);
  return ref.watch(catalogRepositoryProvider).watchCategories(business.id);
});

final suppliersProvider = StreamProvider.autoDispose<List<Supplier>>((ref) {
  final business = ref.watch(activeBusinessProvider);
  if (business == null) return Stream.value(const []);
  return ref.watch(catalogRepositoryProvider).watchSuppliers(business.id);
});

/// Downloads products, categories and suppliers into the cache. Runs once per business when the
/// catalogue is first opened; pull-to-refresh calls [CatalogSync.refresh] again.
/// When offline it fails quietly and the cached catalogue is shown.
class CatalogSync extends AsyncNotifier<void> {
  @override
  Future<void> build() async {
    final business = ref.watch(activeBusinessProvider);
    if (business == null) return;
    await _download(business.id);
  }

  Future<void> _download(String businessId) async {
    final repo = ref.read(catalogRepositoryProvider);
    await Future.wait([repo.refreshCategories(businessId), repo.refreshSuppliers(businessId)]);
    await repo.refreshProducts(businessId);
    ref.invalidate(entitlementsProvider);
  }

  /// Throws on failure so the caller can show a message.
  Future<void> refresh() async {
    final business = ref.read(activeBusinessProvider);
    if (business == null) return;
    state = await AsyncValue.guard(() => _download(business.id));
    if (state case AsyncError(:final error)) throw error;
  }
}

/// No automatic retry: when offline the cached catalogue is shown, and pull-to-refresh tries again.
final catalogSyncProvider = AsyncNotifierProvider<CatalogSync, void>(CatalogSync.new, retry: (_, _) => null);

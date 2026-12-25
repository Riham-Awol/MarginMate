import 'dart:convert';
import 'dart:typed_data';

import '../../../core/db/app_database.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import 'models.dart';

/// Products, variants, categories, suppliers, stock and purchases.
///
/// Reads come from this phone's cache ([AppDatabase]) so the catalogue works offline; `refresh*`
/// downloads from the server. Writes go to the server and need a connection until offline sync
/// arrives (Phase 7); every create carries an id chosen by the caller, used as the idempotency key,
/// so retrying after a timeout never creates a duplicate.
class CatalogRepository {
  CatalogRepository(this._api, this._db);

  final ApiClient _api;
  final AppDatabase _db;

  String _b(String businessId) => '/businesses/$businessId';

  // ── Products: cache ──

  /// Downloads the whole catalogue (active and archived) and replaces the cache.
  Future<void> refreshProducts(String businessId) async {
    final all = <Map<String, dynamic>>[];
    for (final archived in ['false', 'true']) {
      String? cursor;
      do {
        final (items, next) = await _api.getPage('${_b(businessId)}/products', query: {'archived': archived, 'limit': 100, 'cursor': ?cursor});
        all.addAll(items.cast<Map<String, dynamic>>());
        cursor = next;
      } while (cursor != null);
    }
    await _db.replaceProducts(businessId, all);
  }

  Stream<List<Product>> watchProducts(String businessId, ProductQuery q) => _db
      .watchProducts(businessId, search: q.search, status: q.status?.code, categoryId: q.categoryId, archived: q.archived)
      .map((rows) => [for (final r in rows) _decode(r.json)]);

  Stream<Product?> watchProduct(String productId) => _db.watchProduct(productId).map((r) => r == null ? null : _decode(r.json));

  Product _decode(String json) => Product.fromJson(jsonDecode(json) as Map<String, dynamic>);

  Future<Product> _store(String businessId, Map<String, dynamic> json) async {
    await _db.upsertProduct(businessId, json);
    return Product.fromJson(json);
  }

  /// Fetches one product from the server and updates the cache.
  Future<Product> fetchProduct(String businessId, String productId) async =>
      _store(businessId, await _api.get<Map<String, dynamic>>('${_b(businessId)}/products/$productId'));

  // ── Products: writes ──

  Future<Product> createProduct(String businessId, Map<String, dynamic> body) async {
    final json = await _api.post<Map<String, dynamic>>('${_b(businessId)}/products', body: body, idempotencyKey: body['id'] as String);
    return _store(businessId, json);
  }

  Future<Product> updateProduct(String businessId, String productId, Map<String, dynamic> body) async =>
      _store(businessId, await _api.patch<Map<String, dynamic>>('${_b(businessId)}/products/$productId', body: body));

  Future<Product> setArchived(String businessId, String productId, {required bool archived}) async =>
      _store(businessId, await _api.post<Map<String, dynamic>>('${_b(businessId)}/products/$productId/${archived ? 'archive' : 'unarchive'}'));

  Future<void> deleteProduct(String businessId, String productId) async {
    await _api.delete<dynamic>('${_b(businessId)}/products/$productId');
    await _db.removeProduct(productId);
  }

  Future<Product> addVariant(String businessId, String productId, Map<String, dynamic> body) async {
    await _api.post<Map<String, dynamic>>('${_b(businessId)}/products/$productId/variants', body: body, idempotencyKey: body['id'] as String);
    return fetchProduct(businessId, productId);
  }

  Future<Product> updateVariant(String businessId, String productId, String variantId, Map<String, dynamic> body) async {
    await _api.patch<Map<String, dynamic>>('${_b(businessId)}/variants/$variantId', body: body);
    return fetchProduct(businessId, productId);
  }

  Future<Product> deleteVariant(String businessId, String productId, String variantId) async {
    await _api.delete<dynamic>('${_b(businessId)}/variants/$variantId');
    return fetchProduct(businessId, productId);
  }

  /// Finds the product with this barcode or SKU (exact). Returns null when nothing matches.
  /// Tries the cache first so scanning works offline.
  Future<(Product, String)?> lookup(String businessId, String code) async {
    final wanted = code.trim();
    final cached = await _db.watchProducts(businessId, search: wanted.toLowerCase()).first;
    for (final row in cached) {
      final p = _decode(row.json);
      for (final v in p.variants) {
        if (v.barcode == wanted || v.sku?.toLowerCase() == wanted.toLowerCase()) return (p, v.id);
      }
    }
    try {
      final r = await _api.get<Map<String, dynamic>>('${_b(businessId)}/variants/lookup', query: {'code': wanted});
      final product = await _store(businessId, r['product'] as Map<String, dynamic>);
      return (product, r['variantId'] as String);
    } on ApiException catch (e) {
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }

  // ── Categories ──

  Future<void> refreshCategories(String businessId) async {
    final list = await _api.get<List<dynamic>>('${_b(businessId)}/categories');
    await _db.replaceCategories(businessId, list.cast<Map<String, dynamic>>());
  }

  Stream<List<Category>> watchCategories(String businessId) =>
      _db.watchCategories(businessId).map((rows) => [for (final r in rows) Category.fromJson(jsonDecode(r.json) as Map<String, dynamic>)]);

  Future<void> createCategory(String businessId, {required String id, required String name}) async {
    await _api.post<dynamic>('${_b(businessId)}/categories', body: {'id': id, 'name': name}, idempotencyKey: id);
    await refreshCategories(businessId);
  }

  Future<void> renameCategory(String businessId, Category c, String name) async {
    await _api.patch<dynamic>('${_b(businessId)}/categories/${c.id}', body: {'version': c.version, 'name': name});
    await refreshCategories(businessId);
    await refreshProducts(businessId); // cached products carry the category name
  }

  /// Products in the category become uncategorised.
  Future<void> deleteCategory(String businessId, Category c) async {
    await _api.delete<dynamic>('${_b(businessId)}/categories/${c.id}');
    await refreshCategories(businessId);
    await refreshProducts(businessId);
  }

  // ── Suppliers ──

  Future<void> refreshSuppliers(String businessId) async {
    final list = await _api.get<List<dynamic>>('${_b(businessId)}/suppliers');
    await _db.replaceSuppliers(businessId, list.cast<Map<String, dynamic>>());
  }

  Stream<List<Supplier>> watchSuppliers(String businessId) =>
      _db.watchSuppliers(businessId).map((rows) => [for (final r in rows) Supplier.fromJson(jsonDecode(r.json) as Map<String, dynamic>)]);

  Future<void> saveSupplier(String businessId, {Supplier? existing, required String id, required Map<String, dynamic> fields}) async {
    if (existing == null) {
      await _api.post<dynamic>('${_b(businessId)}/suppliers', body: {'id': id, ...fields}, idempotencyKey: id);
    } else {
      await _api.patch<dynamic>('${_b(businessId)}/suppliers/${existing.id}', body: {'version': existing.version, ...fields});
    }
    await refreshSuppliers(businessId);
    if (existing != null && fields['name'] != existing.name) await refreshProducts(businessId); // cached products carry the name
  }

  /// Its products lose the link and get a new version, so download them again.
  Future<void> deleteSupplier(String businessId, Supplier s) async {
    await _api.delete<dynamic>('${_b(businessId)}/suppliers/${s.id}');
    await refreshSuppliers(businessId);
    await refreshProducts(businessId);
  }

  // ── Stock ──

  /// Records a stock adjustment. [opId] makes retries safe. Refreshes the product afterwards.
  Future<Product> adjustStock(String businessId, String productId, {required String opId, required Map<String, dynamic> body}) async {
    await _api.post<dynamic>('${_b(businessId)}/inventory/adjustments', body: body, idempotencyKey: opId);
    return fetchProduct(businessId, productId);
  }

  Future<ResultPage<StockMovement>> movements(String businessId, String variantId, {String? cursor}) async {
    final (items, next) = await _api.getPage('${_b(businessId)}/variants/$variantId/movements', query: {'limit': 30, 'cursor': ?cursor});
    return ResultPage([for (final m in items) StockMovement.fromJson(m as Map<String, dynamic>)], next);
  }

  Future<Valuation> valuation(String businessId) async => Valuation.fromJson(await _api.get<Map<String, dynamic>>('${_b(businessId)}/inventory/valuation'));

  // ── Purchases ──

  /// Records goods received from a supplier. `body['id']` is the idempotency key.
  /// Refreshes the products whose stock changed.
  Future<Purchase> createPurchase(String businessId, Map<String, dynamic> body, {required Set<String> productIds}) async {
    final json = await _api.post<Map<String, dynamic>>('${_b(businessId)}/purchases', body: body, idempotencyKey: body['id'] as String);
    for (final id in productIds) {
      await fetchProduct(businessId, id);
    }
    return Purchase.fromJson(json);
  }

  Future<ResultPage<Purchase>> purchases(String businessId, {String? cursor}) async {
    final (items, next) = await _api.getPage('${_b(businessId)}/purchases', query: {'limit': 30, 'cursor': ?cursor});
    return ResultPage([for (final p in items) Purchase.fromJson(p as Map<String, dynamic>)], next);
  }

  // ── Images ──

  /// Uploads a product photo (JPEG, PNG or WebP) and returns its file id.
  Future<String> uploadImage(String businessId, Uint8List bytes, {required String contentType}) async {
    final r = await _api.postBytes<Map<String, dynamic>>('${_b(businessId)}/files/product-images', bytes, contentType: contentType);
    return r['id'] as String;
  }

  Future<Uint8List> imageBytes(String businessId, String fileId) async => Uint8List.fromList(await _api.getBytes('${_b(businessId)}/files/$fileId'));
}

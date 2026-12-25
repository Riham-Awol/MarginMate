import 'package:marginmate/core/utils/money.dart';

import 'fake_api.dart';

const bizId = '00000000-0000-4000-8000-0000000000b1';

/// A variant as the API returns it.
Map<String, dynamic> variantJson({
  required String id,
  required String productId,
  String name = 'Default',
  String price = '500.00',
  String? cost = '300.0000',
  int onHand = 10,
  int threshold = 0,
  bool isDefault = true,
  String? sku,
  String? barcode,
  bool withCosts = true,
}) {
  final status = onHand <= 0 ? 'OUT' : (threshold > 0 && onHand <= threshold ? 'LOW' : 'IN');
  return {
    'id': id,
    'productId': productId,
    'name': name,
    'attributes': <String, String>{},
    'sku': sku,
    'barcode': barcode,
    'sellingPrice': price,
    'currency': 'ETB',
    if (withCosts) 'purchaseCost': cost,
    if (withCosts) 'avgUnitCost': cost,
    'lowStockThreshold': threshold,
    'isDefault': isDefault,
    'isArchived': false,
    'stock': {'onHand': onHand, 'reserved': 0, 'available': onHand, 'quarantine': 0, 'status': status},
    'version': 1,
    'updatedAt': '2026-12-17T10:00:00.000Z',
  };
}

/// A product as the API returns it, with stock and price range derived from its variants.
Map<String, dynamic> productJson({
  required String id,
  required String name,
  required List<Map<String, dynamic>> variants,
  String? categoryId,
  String? categoryName,
  bool archived = false,
  String? imageFileId,
}) {
  final active = variants.where((v) => v['isArchived'] != true).toList();
  final statuses = active.map((v) => (v['stock'] as Map)['status'] as String).toList();
  final status = active.isEmpty || statuses.every((s) => s == 'OUT') ? 'OUT' : (statuses.any((s) => s != 'IN') ? 'LOW' : 'IN');
  int total(String k) => active.fold(0, (a, v) => a + ((v['stock'] as Map)[k] as int));
  final prices = active.map((v) => Fixed.parse(v['sellingPrice'] as String)).toList()..sort();
  return {
    'id': id,
    'name': name,
    'description': null,
    'categoryId': categoryId,
    'categoryName': categoryName,
    'supplierId': null,
    'supplierName': null,
    'imageFileId': imageFileId,
    'hasVariants': variants.length > 1,
    'isArchived': archived,
    'variants': variants,
    'stock': {'onHand': total('onHand'), 'reserved': 0, 'available': total('available'), 'quarantine': 0, 'status': status},
    'priceRange': prices.isEmpty ? null : {'min': prices.first.toFixed(2), 'max': prices.last.toFixed(2)},
    'version': 1,
    'createdAt': '2026-12-17T10:00:00.000Z',
    'updatedAt': '2026-12-17T10:00:00.000Z',
  };
}

Map<String, dynamic> entitlementsJson({String plan = 'FREE', int? maxProducts = 30, int used = 0, bool variants = false}) => {
  'planCode': plan,
  'planName': plan == 'FREE' ? 'Free' : 'Pro',
  'subscriptionStatus': 'ACTIVE',
  'maxActiveProducts': maxProducts,
  'maxStaff': 0,
  'maxLocations': 1,
  'maxDevices': 1,
  'historyDays': 30,
  'features': {'variants': variants},
  'usage': {'activeProducts': used, 'staff': 0, 'locations': 1},
};

/// An in-memory catalogue behind [FakeApi]: list, get, create, adjust, purchase, lookup, upload.
/// Records requests so tests can check what the app sent.
class FakeCatalog {
  FakeCatalog(this.api, {this.withCosts = true, this.variantsFeature = false}) {
    final b = '/businesses/$bizId';
    api.on(
      'GET',
      '$b/products',
      (r) async => FakeResponse(200, {
        'data': products.values.where((p) => p['isArchived'] == (r.query['archived'] == 'true')).toList(),
        'meta': {'nextCursor': null},
      }),
    );
    api.reply('GET', '$b/categories', FakeResponse.ok(categories));
    api.reply('GET', '$b/suppliers', FakeResponse.ok(suppliers));
    const stamp = {'version': 1, 'updatedAt': '2026-12-17T10:00:00.000Z'};
    api.on('POST', '$b/categories', (r) async {
      if (categories.any((c) => c['name'] == r.body!['name'])) return FakeResponse.error(409, 'DUPLICATE_NAME');
      categories.add({...r.body!, 'sortOrder': categories.length, 'productCount': 0, ...stamp});
      return FakeResponse.ok(categories.last, status: 201);
    });
    api.on('POST', '$b/suppliers', (r) async {
      suppliers.add({...r.body!, ...stamp});
      return FakeResponse.ok(suppliers.last, status: 201);
    });
    api.on(
      'GET',
      '$b/entitlements',
      (_) async => FakeResponse.ok(
        entitlementsJson(used: products.length, variants: variantsFeature, plan: variantsFeature ? 'PRO' : 'FREE', maxProducts: variantsFeature ? null : 30),
      ),
    );
    api.on(
      'GET',
      '$b/payment-methods',
      (_) async => FakeResponse.ok([
        {'id': 'pm-cash', 'name': 'Cash', 'type': 'CASH', 'isActive': true, 'sortOrder': 0, 'version': 1, 'updatedAt': '2026-12-17T10:00:00.000Z'},
      ]),
    );
    api.on('GET', '$b/inventory/movement-summary', (_) async => FakeResponse.ok({'timezone': 'Africa/Addis_Ababa', 'days': movementDays}));
    api.on('POST', '$b/products', (r) async {
      final body = r.body!;
      final id = body['id'] as String;
      final variants = [
        for (final (i, v) in (body['variants'] as List).cast<Map<String, dynamic>>().indexed)
          variantJson(
            id: v['id'] as String? ?? '$id-v$i',
            productId: id,
            name: v['name'] as String,
            price: Fixed.parse(v['sellingPrice'] as String).toFixed(2),
            cost: v['purchaseCost'] == null ? '0.0000' : Fixed.parse(v['purchaseCost'] as String).toFixed(4),
            onHand: v['initialStock'] as int? ?? 0,
            threshold: v['lowStockThreshold'] as int? ?? 0,
            isDefault: i == 0,
            sku: v['sku'] as String?,
            barcode: v['barcode'] as String?,
            withCosts: withCosts,
          ),
      ];
      products[id] = productJson(id: id, name: body['name'] as String, variants: variants, imageFileId: body['imageFileId'] as String?);
      return FakeResponse.ok(products[id], status: 201);
    });
    api.on('POST', '$b/inventory/adjustments', (r) async {
      final body = r.body!;
      final (pid, v) = _findVariant(body['variantId'] as String);
      final stock = v['stock'] as Map<String, dynamic>;
      final before = stock['onHand'] as int;
      final delta = body['countedQuantity'] != null ? (body['countedQuantity'] as int) - before : body['quantityDelta'] as int;
      if (before + delta < 0) return FakeResponse.error(422, 'INSUFFICIENT_STOCK');
      _setOnHand(pid, v, before + delta);
      return FakeResponse.ok({'movement': null, 'stock': <String, dynamic>{}}, status: 201);
    });
    api.on('POST', '$b/purchases', (r) async {
      final body = r.body!;
      var total = Fixed.zero;
      for (final item in (body['items'] as List).cast<Map<String, dynamic>>()) {
        final (pid, v) = _findVariant(item['variantId'] as String);
        _setOnHand(pid, v, ((v['stock'] as Map)['onHand'] as int) + (item['quantity'] as int));
        total += Fixed.parse(item['unitCost'] as String).timesInt(item['quantity'] as int).round(2);
      }
      final paid = (body['payment'] as Map?)?['amount'] as String? ?? '0';
      return FakeResponse.ok({
        'id': body['id'],
        'poNumber': 'PO-0001',
        'status': 'RECEIVED',
        'supplierId': null,
        'supplierName': null,
        'currency': 'ETB',
        'totalCost': total.toFixed(2),
        'amountPaid': Fixed.parse(paid).toFixed(2),
        'balanceDue': (total - Fixed.parse(paid)).toFixed(2),
        'receivedAt': '2026-12-17T10:00:00.000Z',
        'notes': null,
        'items': <Object>[],
        'createdAt': '2026-12-17T10:00:00.000Z',
      }, status: 201);
    });
    api.on('POST', '$b/files/product-images', (r) async {
      uploads.add(r.headers['content-type'] as String? ?? '');
      return FakeResponse.ok({'id': '00000000-0000-4000-8000-00000000f11e', 'purpose': 'PRODUCT_IMAGE', 'mimeType': 'image/png', 'sizeBytes': 8}, status: 201);
    });
    api.fallback = (r) async {
      final m = RegExp('^$b/products/([^/]+)\$').firstMatch(r.path);
      if (r.method == 'GET' && m != null) {
        final p = products[m.group(1)];
        return p == null ? FakeResponse.error(404, 'NOT_FOUND') : FakeResponse.ok(p);
      }
      if (r.method == 'GET' && r.path == '$b/variants/lookup') return FakeResponse.error(404, 'NOT_FOUND');
      if (r.method == 'GET' && r.path.startsWith('$b/files/')) return const FakeResponse(404);
      if (r.method == 'GET' && r.path == b) return FakeResponse.ok({...businessJson(), 'myRole': role, 'myPermissions': permissions});
      return FakeResponse.error(404, 'NOT_FOUND');
    };
  }

  final FakeApi api;
  final bool withCosts;
  final bool variantsFeature;
  final products = <String, Map<String, dynamic>>{};
  final categories = <Map<String, dynamic>>[];
  final suppliers = <Map<String, dynamic>>[];
  final uploads = <String>[];

  /// 30 days ending 2026-12-25; tests fill in the days they need.
  final movementDays = <Map<String, dynamic>>[
    for (var i = 29; i >= 0; i--) {'date': DateTime.utc(2026, 12, 25 - i).toIso8601String().substring(0, 10), 'added': 0, 'removed': 0},
  ];
  String role = 'OWNER';
  List<String>? permissions;

  void add(Map<String, dynamic> product) => products[product['id'] as String] = product;

  (String, Map<String, dynamic>) _findVariant(String variantId) {
    for (final p in products.values) {
      for (final v in (p['variants'] as List).cast<Map<String, dynamic>>()) {
        if (v['id'] == variantId) return (p['id'] as String, v);
      }
    }
    throw StateError('unknown variant $variantId');
  }

  void _setOnHand(String productId, Map<String, dynamic> v, int onHand) {
    final threshold = v['lowStockThreshold'] as int;
    v['stock'] = {
      'onHand': onHand,
      'reserved': 0,
      'available': onHand,
      'quarantine': 0,
      'status': onHand <= 0 ? 'OUT' : (threshold > 0 && onHand <= threshold ? 'LOW' : 'IN'),
    };
    final p = products[productId]!;
    products[productId] = productJson(
      id: productId,
      name: p['name'] as String,
      variants: (p['variants'] as List).cast<Map<String, dynamic>>(),
      imageFileId: p['imageFileId'] as String?,
    )..['version'] = (p['version'] as int) + 1;
  }
}

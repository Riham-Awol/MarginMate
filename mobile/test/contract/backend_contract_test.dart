@Tags(['contract'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marginmate/core/auth/token_store.dart';
import 'package:marginmate/core/db/app_database.dart';
import 'package:marginmate/core/network/api_client.dart';
import 'package:marginmate/core/network/api_exception.dart';
import 'package:marginmate/features/auth/data/auth_repository.dart';
import 'package:marginmate/features/business/data/business_repository.dart';
import 'package:marginmate/features/products/data/catalog_repository.dart';
import 'package:marginmate/features/products/data/models.dart';
import 'package:uuid/uuid.dart';

/// Runs the app's real repositories against a running backend to prove both sides agree.
///
/// Skipped unless MARGINMATE_API_URL is set, e.g. (PowerShell):
///   $env:MARGINMATE_API_URL = "http://localhost:4000/api/v1"; flutter test --tags contract
/// Use a development database: it creates a throwaway account.
void main() {
  final baseUrl = Platform.environment['MARGINMATE_API_URL'];
  final skip = baseUrl == null ? 'Set MARGINMATE_API_URL to run against a real backend' : null;

  late AppDatabase db;
  late MemoryTokenStore tokens;
  late ApiClient api;
  late AuthRepository auth;
  late BusinessRepository businesses;

  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase(NativeDatabase.memory());
    tokens = MemoryTokenStore(deviceId: 'android-contract-${DateTime.now().microsecondsSinceEpoch}');
    api = ApiClient(baseUrl: baseUrl ?? '', tokens: tokens);
    auth = AuthRepository(api, db);
    businesses = BusinessRepository(api, db);
  });
  tearDown(() => db.close());

  test('account and onboarding flow', skip: skip, () async {
    final email = 'contract-${DateTime.now().microsecondsSinceEpoch}@example.com';

    final registered = await auth.register(fullName: 'Contract Tester', email: email, password: 'contract-pass-1', locale: 'am');
    expect(registered.user.email, email);
    expect(registered.user.preferredLocale, 'am');
    expect(registered.user.emailVerified, isFalse);
    expect(registered.businesses, isEmpty);

    final business = await businesses.create(
      const BusinessDraft(name: 'Contract Shop', businessType: 'COSMETICS', countryCode: 'ET', currency: 'ETB', locale: 'am'),
    );
    expect(business.role, 'OWNER');
    expect(business.baseCurrency, 'ETB');
    final methods = await db.watchPaymentMethods(business.id).first;
    expect(methods, isNotEmpty, reason: 'default payment methods are created with the business');

    await businesses.refresh(business.id);
    final me = await auth.me();
    expect(me.businesses.map((b) => b.id), [business.id]);

    expect(await auth.invitations(), isEmpty);
    await expectLater(auth.verifyEmail('000000'), throwsA(isA<ApiException>().having((e) => e.code, 'code', 'INVALID_CODE')));

    final updated = await auth.updateProfile(fullName: 'Contract Tester 2', phone: '+251 911 000 000');
    expect(updated.fullName, 'Contract Tester 2');

    // Session restore uses the rotated refresh token.
    final restored = await auth.restore();
    expect(restored!.offline, isFalse);
    expect(restored.user.fullName, 'Contract Tester 2');

    await auth.changePassword(currentPassword: 'contract-pass-1', newPassword: 'contract-pass-2');
    await auth.logout();
    expect(await tokens.readRefreshToken(), isNull);

    await expectLater(auth.login(email: email, password: 'contract-pass-1'), throwsA(isA<ApiException>().having((e) => e.code, 'code', 'INVALID_CREDENTIALS')));
    final again = await auth.login(email: email, password: 'contract-pass-2');
    expect(again.businesses.single.name, 'Contract Shop');
    await auth.logoutAll();
  });

  test('catalogue, stock, purchase and image flow', skip: skip, () async {
    const uuid = Uuid();
    final email = 'contract-cat-${DateTime.now().microsecondsSinceEpoch}@example.com';
    await auth.register(fullName: 'Catalogue Tester', email: email, password: 'contract-pass-1', locale: 'en');
    final business = await businesses.create(
      const BusinessDraft(name: 'Catalogue Shop', businessType: 'CLOTHING', countryCode: 'ET', currency: 'ETB', locale: 'en'),
    );
    final repo = CatalogRepository(api, db);
    final b = business.id;

    // Image upload (1×1 PNG) and category.
    final png = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');
    final imageId = await repo.uploadImage(b, png, contentType: 'image/png');
    expect(await repo.imageBytes(b, imageId), png);
    final categoryId = uuid.v4();
    await repo.createCategory(b, id: categoryId, name: 'Dresses');

    // Create: 10 in stock at 300; same id twice is one product (idempotent).
    final productId = uuid.v4();
    final body = {
      'id': productId,
      'name': 'Contract dress',
      'categoryId': categoryId,
      'imageFileId': imageId,
      'variants': [
        {
          'id': uuid.v4(),
          'name': 'Contract dress',
          'sellingPrice': '500.00',
          'purchaseCost': '300.0000',
          'initialStock': 10,
          'lowStockThreshold': 3,
          'barcode': '4006381333931',
        },
      ],
    };
    final created = await repo.createProduct(b, body);
    final again = await repo.createProduct(b, body);
    expect(again.id, created.id);
    expect(created.categoryName, 'Dresses');
    expect(created.stock.onHand, 10);
    expect(created.defaultVariant.avgUnitCost, '300.0000');
    final variantId = created.defaultVariant.id;

    // The cache and the barcode lookup.
    await repo.refreshProducts(b);
    expect((await repo.watchProducts(b, const ProductQuery(search: 'contract')).first).single.id, productId);
    final found = await repo.lookup(b, '4006381333931');
    expect(found!.$2, variantId);

    // Purchase 10 more at 360 → average 330, stock value 20 × 330 = 6600.00.
    final purchase = await repo.createPurchase(
      b,
      {
        'id': uuid.v4(),
        'items': [
          {'variantId': variantId, 'quantity': 10, 'unitCost': '360.0000'},
        ],
      },
      productIds: {productId},
    );
    expect(purchase.totalCost, '3600.00');
    var product = await repo.fetchProduct(b, productId);
    expect(product.defaultVariant.avgUnitCost, '330.0000');
    expect((await repo.valuation(b)).stockValue, '6600.00');

    // Adjust: remove 3 damaged; too much is refused with INSUFFICIENT_STOCK.
    product = await repo.adjustStock(b, productId, opId: uuid.v4(), body: {'variantId': variantId, 'quantityDelta': -3, 'reason': 'DAMAGED'});
    expect(product.stock.onHand, 17);
    await expectLater(
      repo.adjustStock(b, productId, opId: uuid.v4(), body: {'variantId': variantId, 'quantityDelta': -100, 'reason': 'LOST'}),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'INSUFFICIENT_STOCK')),
    );

    final history = await repo.movements(b, variantId);
    expect(history.items.map((m) => m.type), ['DAMAGED', 'PURCHASE', 'INITIAL'], reason: 'damage has its own movement type');
    expect((await repo.purchases(b)).items.single.poNumber, purchase.poNumber);

    // Renaming or deleting a category or vendor reaches the cached product, which stays editable.
    final vendorId = uuid.v4();
    await repo.saveSupplier(b, id: vendorId, fields: {'name': 'Merkato Textiles', 'phone': null});
    await repo.updateProduct(b, productId, {'version': product.version, 'supplierId': vendorId});
    await repo.renameCategory(b, (await repo.watchCategories(b).first).single, 'Gowns');
    await repo.saveSupplier(b, existing: (await repo.watchSuppliers(b).first).single, id: vendorId, fields: {'name': 'Addis Textiles'});
    var cached = (await repo.watchProduct(productId).first)!;
    expect((cached.categoryName, cached.supplierName), ('Gowns', 'Addis Textiles'));
    await repo.deleteSupplier(b, (await repo.watchSuppliers(b).first).single);
    cached = (await repo.watchProduct(productId).first)!;
    expect(cached.supplierId, isNull);
    await repo.updateProduct(b, productId, {'version': cached.version, 'name': 'Contract gown'});

    // History blocks deletion; archive instead.
    await expectLater(repo.deleteProduct(b, productId), throwsA(isA<ApiException>().having((e) => e.code, 'code', 'HAS_HISTORY')));
    expect((await repo.setArchived(b, productId, archived: true)).isArchived, isTrue);
    await auth.logoutAll();
  });
}

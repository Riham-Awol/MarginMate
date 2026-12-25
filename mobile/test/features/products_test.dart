import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:marginmate/features/products/data/photo_picker.dart';
import 'package:marginmate/features/products/presentation/scan_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_api.dart';
import '../helpers/fake_catalog.dart';
import '../helpers/test_app.dart';

/// Signed in as the owner of [bizId] with a fake catalogue server.
(TestApp, FakeCatalog) signedIn({bool withCosts = true, bool variants = false, String role = 'OWNER', List<String>? permissions, TestApp? app}) {
  final a = app ?? TestApp(refreshToken: 'refresh-1');
  a.api.reply('POST', '/auth/refresh', FakeResponse.ok({'accessToken': 'access-2', 'refreshToken': 'refresh-2'}));
  a.api.reply(
    'GET',
    '/me',
    FakeResponse.ok({
      'user': userJson(verified: true),
      'businesses': [
        {...businessJson(), 'role': role},
      ],
    }),
  );
  final catalog = FakeCatalog(a.api, withCosts: withCosts, variantsFeature: variants)
    ..role = role
    ..permissions = permissions;
  return (a, catalog);
}

Future<void> openProducts(WidgetTester tester) async {
  await TestApp.tap(tester, find.text('Products').last);
}

/// Taps a filter chip, scrolling the horizontal chip row to it first.
Future<void> tapChip(WidgetTester tester, String key) async {
  final any = find.byKey(Key(key), skipOffstage: false);
  if (any.evaluate().isEmpty) {
    // The chip row is the horizontal list that holds the "All" chip.
    final row = find.ancestor(of: find.byKey(const Key('products.filter.all'), skipOffstage: false), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.byKey(Key(key)), 100, scrollable: row);
  }
  await tester.ensureVisible(any);
  await tester.pumpAndSettle();
  await TestApp.tap(tester, find.byKey(Key(key)));
}

Future<void> enter(WidgetTester tester, String key, String text) async {
  final f = find.byKey(Key(key));
  await TestApp.reveal(tester, f);
  await tester.enterText(f, text);
  await tester.pump();
}

/// A valid 1×1 PNG.
const _onePixelPng = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

/// Taps the app bar's back arrow (works in any language).
Future<void> back(WidgetTester tester) async {
  await tester.tap(find.byType(BackButton).last);
  await TestApp.settle(tester);
}

void main() {
  testWidgets('first product: empty state, create with photo, opening stock and cost, then margin and low-stock on the detail', (tester) async {
    final app = TestApp(
      refreshToken: 'refresh-1',
      overrides: [pickPhotoProvider.overrideWithValue((_) async => PickedPhoto(base64Decode(_onePixelPng), 'image/png'))],
    );
    final (_, catalog) = signedIn(app: app);
    await app.pump(tester);

    // Home: honest empty state with a way to start.
    expect(find.byKey(const Key('dashboard.addFirstProduct')), findsOneWidget);

    await openProducts(tester);
    expect(find.byKey(const Key('products.empty')), findsOneWidget);
    expect(find.text('0 of 30 products on your plan'), findsOneWidget);

    await TestApp.tap(tester, find.byKey(const Key('products.add')));
    expect(find.text('New product'), findsOneWidget);

    // Photo: picked, uploaded as PNG.
    await TestApp.tap(tester, find.byKey(const Key('productForm.photo')));
    await TestApp.tap(tester, find.text('Choose from gallery'));
    expect(catalog.uploads, ['image/png']);

    // Validation runs before anything is sent.
    await TestApp.tap(tester, find.byKey(const Key('productForm.save')));
    expect(find.text('This field is required.'), findsWidgets);
    expect(app.api.calls('POST', '/businesses/$bizId/products'), isEmpty);

    await enter(tester, 'productForm.name', 'Habesha dress');
    await enter(tester, 'productForm.price', '1,500');
    await enter(tester, 'productForm.cost', '975.5');
    await enter(tester, 'productForm.stock', '4');
    await enter(tester, 'productForm.threshold', '5');
    await enter(tester, 'productForm.barcode', '6291041500213');
    await TestApp.tap(tester, find.byKey(const Key('productForm.save')));

    final sent = app.api.calls('POST', '/businesses/$bizId/products').single;
    expect(sent.headers['Idempotency-Key'], sent.body!['id'], reason: 'the product id doubles as the idempotency key');
    expect(sent.body!['imageFileId'], '00000000-0000-4000-8000-00000000f11e');
    final variant = (sent.body!['variants'] as List).single as Map<String, dynamic>;
    expect(variant, containsPair('sellingPrice', '1500.00'));
    expect(variant, containsPair('purchaseCost', '975.5000'));
    expect(variant, containsPair('initialStock', 4));
    expect(variant, containsPair('lowStockThreshold', 5));
    expect(variant, containsPair('barcode', '6291041500213'));

    // Detail page: exact money, margin (1500 − 975.50) / 1500 = 35.0 %, low stock (4 ≤ 5).
    expect(find.text('Habesha dress'), findsWidgets);
    expect(find.text('ETB 1,500.00'), findsOneWidget);
    expect(find.text('ETB 975.50'), findsOneWidget);
    expect(find.text('35.0%'), findsOneWidget);
    expect(find.text('Low stock'), findsWidgets);

    // Back on the list (from the cache).
    await tester.pageBack();
    await TestApp.settle(tester);
    expect(find.text('Habesha dress'), findsOneWidget);
    expect(find.text('1 of 30 products on your plan'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('search, stock filters and categories work offline from the cached catalogue', (tester) async {
    final (app, catalog) = signedIn();
    catalog.categories.add({'id': 'c-dress', 'name': 'Dresses', 'sortOrder': 0, 'productCount': 1, 'version': 1, 'updatedAt': '2026-12-17T10:00:00.000Z'});
    catalog
      ..add(
        productJson(
          id: 'p1',
          name: 'Red dress',
          categoryId: 'c-dress',
          categoryName: 'Dresses',
          variants: [variantJson(id: 'v1', productId: 'p1', onHand: 12, sku: 'RD-01')],
        ),
      )
      ..add(
        productJson(
          id: 'p2',
          name: 'Leather bag',
          variants: [variantJson(id: 'v2', productId: 'p2', onHand: 2, threshold: 3, barcode: '111222333')],
        ),
      )
      ..add(
        productJson(
          id: 'p3',
          name: 'Perfume',
          variants: [variantJson(id: 'v3', productId: 'p3', onHand: 0)],
        ),
      );
    await app.pump(tester);
    await openProducts(tester);
    expect(find.byKey(const Key('product.p1')), findsOneWidget);
    expect(find.byKey(const Key('product.p2')), findsOneWidget);
    expect(find.byKey(const Key('product.p3')), findsOneWidget);

    app.api.offline = true; // everything below comes from the phone

    await tester.enterText(find.byKey(const Key('products.search')), 'DRESS');
    await TestApp.settle(tester);
    expect(find.byKey(const Key('product.p1')), findsOneWidget);
    expect(find.byKey(const Key('product.p2')), findsNothing);

    await tester.enterText(find.byKey(const Key('products.search')), '111222333');
    await TestApp.settle(tester);
    expect(find.byKey(const Key('product.p2')), findsOneWidget, reason: 'search matches barcodes');
    expect(find.byKey(const Key('product.p1')), findsNothing);

    await tester.enterText(find.byKey(const Key('products.search')), 'rd-01');
    await TestApp.settle(tester);
    expect(find.byKey(const Key('product.p1')), findsOneWidget, reason: 'search matches SKUs');

    await tester.enterText(find.byKey(const Key('products.search')), '');
    await tapChip(tester, 'products.filter.out');
    expect(find.byKey(const Key('product.p3')), findsOneWidget);
    expect(find.byKey(const Key('product.p1')), findsNothing);

    await tapChip(tester, 'products.filter.low');
    expect(find.byKey(const Key('product.p2')), findsOneWidget);
    expect(find.byKey(const Key('product.p3')), findsNothing);

    await tapChip(tester, 'products.filter.all');
    await tapChip(tester, 'products.filter.category');
    await TestApp.tap(tester, find.text('Dresses').last);
    expect(find.byKey(const Key('product.p1')), findsOneWidget);
    expect(find.byKey(const Key('product.p2')), findsNothing);

    await tester.enterText(find.byKey(const Key('products.search')), 'zzz');
    await TestApp.settle(tester);
    expect(find.byKey(const Key('products.noMatch')), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('adjust stock: reasons follow the direction, the preview is exact, and too much removal is refused', (tester) async {
    final (app, catalog) = signedIn();
    catalog.add(
      productJson(
        id: 'p1',
        name: 'Red dress',
        variants: [variantJson(id: 'v1', productId: 'p1', onHand: 10)],
      ),
    );
    await app.pump(tester);
    await openProducts(tester);
    await TestApp.tap(tester, find.byKey(const Key('product.p1')));
    await TestApp.tap(tester, find.byKey(const Key('product.adjust')));

    expect(find.text('Now on hand: 10'), findsOneWidget);
    // Adding offers "Found" but not "Damaged".
    expect(find.byKey(const Key('adjust.reason.FOUND')), findsOneWidget);
    expect(find.byKey(const Key('adjust.reason.DAMAGED')), findsNothing);

    await TestApp.tap(tester, find.text('Remove'));
    expect(find.byKey(const Key('adjust.reason.DAMAGED')), findsOneWidget);
    expect(find.byKey(const Key('adjust.reason.FOUND')), findsNothing);

    await enter(tester, 'adjust.quantity', '20');
    expect(find.text('On hand after: -10'), findsOneWidget);
    await TestApp.tap(tester, find.byKey(const Key('adjust.reason.DAMAGED')));
    await TestApp.tap(tester, find.byKey(const Key('adjust.save')));
    expect(find.text('There is not enough stock for that.'), findsOneWidget);

    await enter(tester, 'adjust.quantity', '3');
    expect(find.text('On hand after: 7'), findsOneWidget);
    await TestApp.tap(tester, find.byKey(const Key('adjust.save')));

    final calls = app.api.calls('POST', '/businesses/$bizId/inventory/adjustments');
    expect(calls, hasLength(2));
    expect(calls.last.body, {'variantId': 'v1', 'quantityDelta': -3, 'reason': 'DAMAGED'});
    expect(calls.last.headers['Idempotency-Key'], isNotNull);
    expect(find.text('Stock updated.'), findsOneWidget);
    expect(find.byKey(const Key('variant.v1.onHand')), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('variant.v1.onHand'))).data, '7');

    // A physical count sends the counted number, not a difference.
    await TestApp.tap(tester, find.byKey(const Key('product.adjust')));
    await TestApp.tap(tester, find.text('Set count'));
    await enter(tester, 'adjust.quantity', '9');
    await TestApp.tap(tester, find.byKey(const Key('adjust.save')));
    expect(app.api.calls('POST', '/businesses/$bizId/inventory/adjustments').last.body, {
      'variantId': 'v1',
      'countedQuantity': 9,
      'reason': 'COUNT_CORRECTION',
    });
    expect(tester.widget<Text>(find.byKey(const Key('variant.v1.onHand'))).data, '9');
    await app.dispose(tester);
  });

  testWidgets('record purchase: exact line totals, payment checks, and stock goes up', (tester) async {
    final (app, catalog) = signedIn();
    catalog.add(
      productJson(
        id: 'p1',
        name: 'Red dress',
        variants: [variantJson(id: 'v1', productId: 'p1', onHand: 10, cost: '300.0000')],
      ),
    );
    await app.pump(tester);
    await openProducts(tester);
    await TestApp.tap(tester, find.byKey(const Key('product.p1')));
    await TestApp.tap(tester, find.byKey(const Key('product.purchase')));

    // The product's variant is pre-added with its last cost.
    expect(find.byKey(const Key('purchase.line.v1')), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '300'), findsOneWidget);

    await enter(tester, 'purchase.qty.0', '3');
    await enter(tester, 'purchase.cost.0', '330.3333');
    expect(tester.widget<Text>(find.byKey(const Key('purchase.total'))).data, 'ETB 991.00');

    await enter(tester, 'purchase.paid', '1000');
    await TestApp.tap(tester, find.byKey(const Key('purchase.save')));
    expect(find.text('The amount paid is more than the total cost.'), findsOneWidget);
    expect(app.api.calls('POST', '/businesses/$bizId/purchases'), isEmpty);

    await enter(tester, 'purchase.paid', '500');
    await TestApp.tap(tester, find.byKey(const Key('purchase.save')));
    expect(find.text('This field is required.'), findsOneWidget, reason: 'a payment needs a method');

    await TestApp.tap(tester, find.byKey(const Key('purchase.method')));
    await TestApp.tap(tester, find.text('Cash').last);
    await TestApp.tap(tester, find.byKey(const Key('purchase.save')));

    final sent = app.api.calls('POST', '/businesses/$bizId/purchases').single;
    expect(sent.headers['Idempotency-Key'], sent.body!['id']);
    expect(sent.body!['items'], [
      {'variantId': 'v1', 'quantity': 3, 'unitCost': '330.3333'},
    ]);
    expect(sent.body!['payment'], {'amount': '500.00', 'paymentMethodId': 'pm-cash'});
    expect(find.text('Purchase PO-0001 saved. Stock updated.'), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('variant.v1.onHand'))).data, '13');
    await app.dispose(tester);
  });

  testWidgets('a product without a cost shows no margin until a cost is known', (tester) async {
    final (app, catalog) = signedIn();
    catalog
      ..add(
        productJson(
          id: 'p1',
          name: 'No cost yet',
          variants: [variantJson(id: 'v1', productId: 'p1', cost: '0.0000')],
        ),
      )
      ..add(
        productJson(
          id: 'p2',
          name: 'With cost',
          variants: [variantJson(id: 'v2', productId: 'p2')],
        ),
      );
    await app.pump(tester);
    await openProducts(tester);

    await TestApp.tap(tester, find.text('No cost yet'));
    expect(find.byKey(const Key('variant.v1.price')), findsOneWidget);
    expect(find.byKey(const Key('variant.v1.margin')), findsNothing);
    await back(tester);

    await TestApp.tap(tester, find.text('With cost'));
    expect(tester.widget<Text>(find.byKey(const Key('variant.v2.margin'))).data, '40.0%');
    await app.dispose(tester);
  });

  testWidgets('staff see stock and prices but no costs, no margins and no edit or stock actions', (tester) async {
    final (app, catalog) = signedIn(
      role: 'STAFF',
      withCosts: false,
      permissions: ['business.read', 'products.read', 'orders.read', 'orders.write', 'payments.write', 'customers.read', 'customers.write'],
    );
    catalog.add(
      productJson(
        id: 'p1',
        name: 'Red dress',
        variants: [variantJson(id: 'v1', productId: 'p1', onHand: 10, withCosts: false)],
      ),
    );
    await app.pump(tester);
    await openProducts(tester);
    expect(find.byKey(const Key('products.add')), findsNothing);
    expect(find.byKey(const Key('products.categories')), findsOneWidget);
    expect(find.byKey(const Key('products.suppliers')), findsNothing);
    expect(find.byKey(const Key('products.menu')), findsNothing);

    await TestApp.tap(tester, find.byKey(const Key('product.p1')));
    expect(find.text('ETB 500.00'), findsOneWidget);
    expect(find.text('Average cost'), findsNothing);
    expect(find.text('Margin'), findsNothing);
    expect(find.byKey(const Key('product.edit')), findsNothing);
    expect(find.byKey(const Key('product.adjust')), findsNothing);
    expect(find.byKey(const Key('product.purchase')), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('categories and vendors can be registered from the Products tab and from More', (tester) async {
    final (app, catalog) = signedIn();
    await app.pump(tester);
    await openProducts(tester);

    await TestApp.tap(tester, find.byKey(const Key('products.categories')));
    await TestApp.tap(tester, find.byKey(const Key('categories.add')));
    await tester.enterText(find.byKey(const Key('nameDialog.field')), 'Dresses');
    await TestApp.tap(tester, find.byKey(const Key('nameDialog.save')));
    expect(find.text('Dresses'), findsOneWidget);
    await back(tester);

    await TestApp.tap(tester, find.byKey(const Key('products.suppliers')));
    await TestApp.tap(tester, find.byKey(const Key('suppliers.add')));
    await enter(tester, 'supplierForm.name', 'Merkato Textiles');
    await TestApp.tap(tester, find.byKey(const Key('supplierForm.save')));
    expect(find.text('Merkato Textiles'), findsOneWidget);
    expect(catalog.suppliers.single['name'], 'Merkato Textiles');
    await back(tester);

    await TestApp.tap(tester, find.text('More').last);
    await TestApp.tap(tester, find.byKey(const Key('more.categories')));
    expect(find.text('Dresses'), findsOneWidget);
    await back(tester);
    await TestApp.tap(tester, find.byKey(const Key('more.suppliers')));
    expect(find.text('Merkato Textiles'), findsOneWidget);
    await back(tester);
    expect(find.byKey(const Key('more.suppliers')), findsOneWidget, reason: 'back returns to More, not Products');
    await app.dispose(tester);
  });

  testWidgets('a category and a vendor added inside the product form are selected and saved with the product', (tester) async {
    final (app, catalog) = signedIn();
    catalog.categories.add({'id': 'c-shoes', 'name': 'Shoes', 'sortOrder': 0, 'productCount': 0, 'version': 1, 'updatedAt': '2026-12-17T10:00:00.000Z'});
    await app.pump(tester);
    await openProducts(tester);
    await TestApp.tap(tester, find.byKey(const Key('products.add')));
    await enter(tester, 'productForm.name', 'Red dress');

    // A name that is taken is explained and changes nothing.
    await TestApp.tap(tester, find.text('Add category'));
    await tester.enterText(find.byKey(const Key('nameDialog.field')), 'Shoes');
    await TestApp.tap(tester, find.byKey(const Key('nameDialog.save')), settleAfter: false);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(SnackBar), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    await TestApp.settle(tester);
    expect(find.text('No category'), findsOneWidget);

    await TestApp.tap(tester, find.text('Add category'));
    await tester.enterText(find.byKey(const Key('nameDialog.field')), 'Dresses');
    await TestApp.tap(tester, find.byKey(const Key('nameDialog.save')));
    expect(find.text('Dresses'), findsOneWidget);

    await TestApp.tap(tester, find.text('Add vendor'));
    await enter(tester, 'supplierForm.name', 'Merkato Textiles');
    await TestApp.tap(tester, find.byKey(const Key('supplierForm.save')));
    expect(find.text('Merkato Textiles'), findsOneWidget);
    expect(find.text('Red dress'), findsOneWidget, reason: 'what was typed is kept');

    await enter(tester, 'productForm.price', '500');
    await TestApp.tap(tester, find.byKey(const Key('productForm.save')));
    final sent = app.api.calls('POST', '/businesses/$bizId/products').single.body!;
    expect(sent['categoryId'], catalog.categories.last['id']);
    expect(sent['supplierId'], catalog.suppliers.single['id']);
    await app.dispose(tester);
  });

  testWidgets('variants are offered on Pro and explained on Free', (tester) async {
    final (app, _) = signedIn();
    await app.pump(tester);
    await openProducts(tester);
    await TestApp.tap(tester, find.byKey(const Key('products.add')));
    expect(find.text('Variants are included in the Pro plan.'), findsOneWidget);
    final toggle = tester.widget<SwitchListTile>(find.byKey(const Key('productForm.hasVariants')));
    expect(toggle.onChanged, isNull);
    await app.dispose(tester);
  });

  testWidgets('Pro: a product with two variants sends both, each with its own id', (tester) async {
    final (app, _) = signedIn(variants: true);
    await app.pump(tester);
    await openProducts(tester);
    await TestApp.tap(tester, find.byKey(const Key('products.add')));
    await TestApp.tap(tester, find.byKey(const Key('productForm.hasVariants')));
    await enter(tester, 'productForm.name', 'T-shirt');
    await enter(tester, 'productForm.v0.name', 'Small');
    await enter(tester, 'productForm.v0.price', '400');
    await enter(tester, 'productForm.v1.name', 'Large');
    await enter(tester, 'productForm.v1.price', '450');
    await enter(tester, 'productForm.v1.stock', '6');
    await TestApp.tap(tester, find.byKey(const Key('productForm.save')));

    final variants = (app.api.calls('POST', '/businesses/$bizId/products').single.body!['variants'] as List).cast<Map<String, dynamic>>();
    expect(variants.map((v) => v['name']), ['Small', 'Large']);
    expect(variants.map((v) => v['sellingPrice']), ['400.00', '450.00']);
    expect(variants[0].containsKey('initialStock'), isFalse);
    expect(variants[1]['initialStock'], 6);
    expect(variants[0]['id'], isNot(variants[1]['id']));
    expect(find.text('Variants'), findsOneWidget);
    expect(find.text('ETB 400.00'), findsOneWidget);
    expect(find.text('ETB 450.00'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('scanning into the product form: a code reported twice keeps the form and what was typed', (tester) async {
    late void Function(String) scan;
    final app = TestApp(
      refreshToken: 'refresh-1',
      overrides: [
        scannerViewProvider.overrideWithValue((context, onCode) {
          scan = onCode;
          return const ColoredBox(color: Colors.black);
        }),
      ],
    );
    signedIn(app: app);
    await app.pump(tester);
    await openProducts(tester);
    await TestApp.tap(tester, find.byKey(const Key('products.add')));
    await tester.enterText(find.byKey(const Key('productForm.name')), 'Vanilla perfume');
    await TestApp.reveal(tester, find.byKey(const Key('productForm.barcode')));
    await TestApp.settle(tester);
    await TestApp.tap(tester, find.byIcon(Icons.qr_code_scanner));
    scan('6291041500213');
    scan('6291041500213');
    await TestApp.settle(tester);

    expect(find.text('New product'), findsOneWidget);
    final barcode = tester.widget<TextFormField>(find.byKey(const Key('productForm.barcode')));
    expect(barcode.controller!.text, '6291041500213');
    await tester.drag(find.byKey(const Key('productForm.barcode')), const Offset(0, 2000)); // back to the top
    await TestApp.settle(tester);
    expect(find.text('Vanilla perfume'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('scanning: a known code opens the product; an unknown one offers to add it with the code filled in', (tester) async {
    late void Function(String) scan;
    final app = TestApp(
      refreshToken: 'refresh-1',
      overrides: [
        scannerViewProvider.overrideWithValue((context, onCode) {
          scan = onCode;
          return const ColoredBox(color: Colors.black);
        }),
      ],
    );
    final (_, catalog) = signedIn(app: app);
    catalog.add(
      productJson(
        id: 'p1',
        name: 'Red dress',
        variants: [variantJson(id: 'v1', productId: 'p1', barcode: '4006381333931')],
      ),
    );
    await app.pump(tester);
    await openProducts(tester);

    await TestApp.tap(tester, find.byKey(const Key('products.scan')));
    scan('4006381333931');
    await TestApp.settle(tester);
    expect(find.byKey(const Key('variant.v1')), findsOneWidget, reason: 'opened the matching product from the cache');

    await tester.pageBack();
    await TestApp.settle(tester);
    await TestApp.tap(tester, find.byKey(const Key('products.scan')));
    // Manual entry works when the camera can't read the code.
    await tester.enterText(find.byKey(const Key('scan.code')), '999000111');
    await TestApp.tap(tester, find.byKey(const Key('scan.find')));
    expect(find.text('No product has the code 999000111.'), findsOneWidget);

    await TestApp.tap(tester, find.byKey(const Key('scan.addNew')));
    expect(find.text('New product'), findsOneWidget);
    final barcode = tester.widget<TextFormField>(find.byKey(const Key('productForm.barcode')));
    expect(barcode.controller!.text, '999000111');
    await app.dispose(tester);
  });

  testWidgets('every product screen fits a 360 dp phone in Amharic (no overflow)', (tester) async {
    final (app, catalog) = signedIn(
      variants: true,
      app: TestApp(
        refreshToken: 'refresh-1',
        overrides: [scannerViewProvider.overrideWithValue((_, _) => const ColoredBox(color: Colors.black))],
      ),
    );
    await tester.runAsync(() => app.db.writeValue('app.locale', 'am'));
    catalog.add(
      productJson(
        id: 'p1',
        name: 'የሀበሻ ቀሚስ ከጥልፍ ጋር ረጅም ስም',
        variants: [
          variantJson(id: 'v1', productId: 'p1', name: 'ቀይ / ትልቅ', onHand: 2, threshold: 5, sku: 'HB-RED-L', barcode: '6291041500213'),
          variantJson(id: 'v2', productId: 'p1', name: 'ሰማያዊ / ትንሽ', onHand: 0, isDefault: false, price: '12500.00'),
        ],
      ),
    );
    await app.pump(tester);
    await TestApp.tap(tester, find.byIcon(Icons.inventory_2_outlined).last);
    expect(find.byKey(const Key('product.p1')), findsOneWidget);
    await TestApp.tap(tester, find.byKey(const Key('product.p1')));
    expect(find.byKey(const Key('variant.v2')), findsOneWidget);
    for (final (open, save) in [('product.adjust', 'adjust.save'), ('product.purchase', 'purchase.save'), ('product.edit', 'productForm.save')]) {
      await TestApp.tap(tester, find.byKey(Key(open)));
      await TestApp.reveal(tester, find.byKey(Key(save)));
      await back(tester);
      await TestApp.settle(tester);
    }
    await TestApp.tap(tester, find.byKey(const Key('variant.v1.history')));
    await back(tester);
    await TestApp.settle(tester);
    await back(tester);
    await TestApp.settle(tester);
    await TestApp.tap(tester, find.byKey(const Key('products.add')));
    await TestApp.tap(tester, find.byKey(const Key('productForm.hasVariants')));
    await TestApp.reveal(tester, find.byKey(const Key('productForm.save')));
    await back(tester);
    await TestApp.settle(tester);
    await TestApp.tap(tester, find.byKey(const Key('products.scan')));
    expect(find.byKey(const Key('scan.code')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await app.dispose(tester);
  });
}

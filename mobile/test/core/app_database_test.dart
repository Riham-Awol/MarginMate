import 'package:drift/drift.dart' show driftRuntimeOptions;

import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marginmate/core/db/app_database.dart';

import '../helpers/fake_api.dart';
import '../helpers/fake_catalog.dart';

void main() {
  late AppDatabase db;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('key-value JSON round trip', () async {
    await db.writeJson('account.user', userJson());
    expect((await db.readJson('account.user'))!['email'], 'hana@example.com');
    expect(await db.readJson('missing'), isNull);
  });

  test('replaceBusinesses removes businesses the user no longer belongs to', () async {
    await db.replaceBusinesses([businessJson(id: 'b1', name: 'Zed'), businessJson(id: 'b2', name: 'Abel')]);
    expect((await db.allBusinesses()).map((b) => b.name), ['Abel', 'Zed']);

    await db.replaceBusinesses([businessJson(id: 'b2', name: 'Abel Shop')]);
    final list = await db.allBusinesses();
    expect(list.map((b) => b.id), ['b2']);
    expect(list.single.name, 'Abel Shop');
  });

  test('payment methods are replaced per business and ordered', () async {
    await db.upsertBusiness(businessJson(id: 'b1'), role: 'OWNER');
    Map<String, dynamic> m(String id, String name, int order, {bool active = true}) => {
      'id': id,
      'name': name,
      'type': 'CASH',
      'isActive': active,
      'sortOrder': order,
      'version': 1,
    };
    await db.replacePaymentMethods('b1', [m('p2', 'Telebirr', 2), m('p1', 'Cash', 1)]);
    expect((await db.watchPaymentMethods('b1').first).map((p) => p.name), ['Cash', 'Telebirr']);

    await db.replacePaymentMethods('b1', [m('p1', 'Cash', 1, active: false)]);
    final list = await db.watchPaymentMethods('b1').first;
    expect(list, hasLength(1));
    expect(list.single.isActive, isFalse);
  });

  test('outbox enqueue is idempotent by operation id', () async {
    await db.enqueue(opId: 'op-1', businessId: 'b1', type: 'product.create', payload: {'a': 1});
    await db.enqueue(opId: 'op-1', businessId: 'b1', type: 'product.create', payload: {'a': 2});
    final ops = await db.pendingOperations('b1');
    expect(ops, hasLength(1));
    expect(await db.watchPendingCount().first, 1);
  });

  test('clearAccountData removes cached account data but keeps unsent operations and phone settings', () async {
    await db.writeJson('account.user', userJson());
    await db.upsertBusiness(businessJson(id: 'b1'), role: 'OWNER');
    await db.enqueue(opId: 'op-1', businessId: 'b1', type: 't', payload: {});

    await db.writeValue('app.locale', 'am');

    await db.clearAccountData();

    expect(await db.readJson('account.user'), isNull);
    expect(await db.readValue('app.locale'), 'am');
    expect(await db.allBusinesses(), isEmpty);
    expect(await db.pendingOperations('b1'), hasLength(1));
  });

  group('catalogue cache', () {
    setUp(() => db.upsertBusiness(businessJson(id: bizId), role: 'OWNER'));

    Map<String, dynamic> p(String id, String name, {int onHand = 5, String? sku, String? barcode, bool archived = false, String? categoryId}) => productJson(
      id: id,
      name: name,
      archived: archived,
      categoryId: categoryId,
      variants: [variantJson(id: '$id-v', productId: id, onHand: onHand, sku: sku, barcode: barcode)],
    );

    test('search matches name, SKU or barcode; filters by status, category and archived', () async {
      await db.replaceProducts(bizId, [
        p('a', 'Red dress', sku: 'RD-1', categoryId: 'c1'),
        p('b', 'Blue dress', onHand: 0),
        p('c', 'Bag', barcode: '4006381333931'),
        p('d', 'Old scarf', archived: true),
      ]);
      Future<List<String>> names({String search = '', String? status, String? categoryId, bool archived = false}) async =>
          (await db.watchProducts(bizId, search: search, status: status, categoryId: categoryId, archived: archived).first).map((r) => r.name).toList();

      expect(await names(), ['Bag', 'Blue dress', 'Red dress'], reason: 'sorted by name, archived hidden');
      expect(await names(search: 'DRESS red'), ['Red dress'], reason: 'every word must match');
      expect(await names(search: 'rd-1'), ['Red dress']);
      expect(await names(search: '4006381333931'), ['Bag']);
      expect(await names(status: 'OUT'), ['Blue dress']);
      expect(await names(categoryId: 'c1'), ['Red dress']);
      expect(await names(archived: true), ['Old scarf']);
    });

    test('a product listed twice in one download (archived between pages) is stored once', () async {
      await db.replaceProducts(bizId, [p('a', 'Dress'), p('a', 'Dress', archived: true)]);
      final rows = await db.watchProducts(bizId, archived: true).first;
      expect(rows.single.id, 'a');
      expect(await db.watchProducts(bizId).first, isEmpty);
    });

    test('replace removes products deleted on the server; sign-out clears the catalogue', () async {
      await db.replaceProducts(bizId, [p('a', 'A'), p('b', 'B')]);
      await db.replaceProducts(bizId, [p('b', 'B')]);
      expect((await db.watchProducts(bizId).first).map((r) => r.id), ['b']);

      await db.replaceCategories(bizId, [
        {'id': 'c1', 'name': 'Shoes', 'sortOrder': 0, 'productCount': 0, 'version': 1},
      ]);
      await db.replaceSuppliers(bizId, [
        {'id': 's1', 'name': 'Merkato wholesale', 'version': 1},
      ]);
      await db.clearAccountData();
      expect(await db.watchProducts(bizId).first, isEmpty);
      expect(await db.watchCategories(bizId).first, isEmpty);
      expect(await db.watchSuppliers(bizId).first, isEmpty);
    });
  });

  test('upgrading a Phase 3 (schema v1) database adds the catalogue tables and keeps existing data', () async {
    final dir = await Directory.systemTemp.createTemp('mm-db');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    // Build a database, then turn it back into what Phase 3 shipped: no catalogue tables, version 1.
    final old = AppDatabase(NativeDatabase(file));
    await old.writeValue('app.locale', 'am');
    await old.upsertBusiness(businessJson(id: bizId), role: 'OWNER');
    for (final t in ['cached_products', 'cached_categories', 'cached_suppliers']) {
      await old.customStatement('DROP TABLE $t');
    }
    await old.customStatement('PRAGMA user_version = 1');
    await old.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    addTearDown(upgraded.close);
    expect(await upgraded.readValue('app.locale'), 'am');
    expect((await upgraded.allBusinesses()).single.id, bizId);
    await upgraded.replaceProducts(bizId, [
      productJson(
        id: 'p1',
        name: 'Dress',
        variants: [variantJson(id: 'v1', productId: 'p1')],
      ),
    ]);
    expect((await upgraded.watchProducts(bizId).first).single.name, 'Dress');
    expect(await upgraded.watchCategories(bizId).first, isEmpty);
  });
}

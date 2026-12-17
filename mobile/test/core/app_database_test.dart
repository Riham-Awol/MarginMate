import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marginmate/core/db/app_database.dart';

import '../helpers/fake_api.dart';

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
}

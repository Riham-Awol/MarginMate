import 'package:flutter_test/flutter_test.dart';
import 'package:marginmate/features/dashboard/application/dashboard_stats.dart';
import 'package:marginmate/features/products/data/models.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_api.dart';
import '../helpers/fake_catalog.dart';
import '../helpers/test_app.dart';

Map<String, dynamic> item(
  String id, {
  String price = '100.00',
  String cost = '60.0000',
  int onHand = 10,
  int threshold = 0,
  String? category,
  bool archived = false,
  bool withCosts = true,
}) => productJson(
  id: id,
  name: 'Product $id',
  categoryId: category == null ? null : 'cat-$category',
  categoryName: category,
  archived: archived,
  variants: [variantJson(id: '$id-v', productId: id, price: price, cost: cost, onHand: onHand, threshold: threshold, withCosts: withCosts)],
);

DashboardStats statsOf(List<Map<String, dynamic>> active, [List<Map<String, dynamic>> archived = const []]) =>
    DashboardStats.from(active: [for (final j in active) Product.fromJson(j)], archived: [for (final j in archived) Product.fromJson(j)]);

(TestApp, FakeCatalog) signedIn({bool withCosts = true, String role = 'OWNER'}) {
  final app = TestApp(refreshToken: 'refresh-1');
  app.api.reply('POST', '/auth/refresh', FakeResponse.ok({'accessToken': 'access-2', 'refreshToken': 'refresh-2'}));
  app.api.reply(
    'GET',
    '/me',
    FakeResponse.ok({
      'user': userJson(verified: true),
      'businesses': [
        {...businessJson(), 'role': role},
      ],
    }),
  );
  return (app, FakeCatalog(app.api, withCosts: withCosts)..role = role);
}

String textOf(WidgetTester tester, String key) => tester.widget<Text>(find.byKey(Key(key))).data!;

Finder inside(String key, String text) => find.descendant(of: find.byKey(Key(key)), matching: find.text(text));

void main() {
  group('numbers', () {
    test('stock value counts archived stock and ignores negative stock, like the server', () {
      final s = statsOf([item('a', onHand: 3, cost: '10.3333'), item('b', onHand: -4)], [item('c', onHand: 2, cost: '5.0000', archived: true)]);
      expect(s.stockValue.toFixed(2), '41.00'); // 30.9999 + 10
      expect(s.unitsOnHand, 5);
      expect(s.activeProducts, 2);
    });

    test('possible profit and margin use only active stock with a cost', () {
      final s = statsOf(
        [
          item('a', price: '100.00', cost: '60.0000', onHand: 10),
          item('b', price: '50.00', cost: '45.0000', onHand: 20),
          item('free', cost: '0.0000', onHand: 7),
        ],
        [item('old', onHand: 100, archived: true)],
      );
      expect(s.possibleProfit!.toFixed(2), '500.00'); // 10×40 + 20×5
      expect(s.averageMargin, '25.0'); // 500 / 2000
      expect(s.itemsWithoutCost, 1);
      expect(s.margins.map((m) => (m.product.id, m.percent)), [('a', '40.0'), ('b', '10.0')]);
    });

    test('selling below cost is a negative margin, listed last', () {
      final s = statsOf([item('loss', price: '80.00', cost: '100.0000'), item('ok')]);
      expect(s.margins.last.percent, '-25.0');
      expect(s.possibleProfit!.toFixed(2), '200.00'); // -200 + 400
    });

    test('without costs there is no profit or margin', () {
      final s = statsOf([item('a', withCosts: false)]);
      expect(s.possibleProfit, isNull);
      expect(s.averageMargin, isNull);
      expect(s.margins, isEmpty);
      expect(s.stockValue.isZero, isTrue);
    });

    test('categories are sorted by value; products of a deleted category count as uncategorised', () {
      final deleted = item('d', onHand: 1)..['categoryId'] = 'cat-gone';
      final s = statsOf([
        item('a', category: 'Shoes', onHand: 1),
        item('b', category: 'Bags', onHand: 5),
        item('c', onHand: 1),
        deleted,
        item('e', category: 'Empty', onHand: 0),
      ]);
      expect(s.categories.map((c) => (c.name, c.units, c.value.toFixed(2))), [('Bags', 5, '300.00'), (null, 2, '120.00'), ('Shoes', 1, '60.00')]);
    });

    test('stock status counts', () {
      final s = statsOf([item('a'), item('b', onHand: 2, threshold: 5), item('c', onHand: 0), item('d', onHand: 0)]);
      expect((s.inStock, s.low, s.out), (1, 1, 2));
    });
  });

  testWidgets('home shows key numbers and graphs from what was recorded', (tester) async {
    final (app, catalog) = signedIn();
    catalog
      ..add(item('a', category: 'Dresses', onHand: 10))
      ..add(item('b', category: 'Shoes', price: '1000.00', cost: '750.0000', onHand: 4, threshold: 5))
      ..add(item('c', onHand: 0));
    catalog.movementDays.last.addAll({'added': 14, 'removed': 0});
    catalog.movementDays[27].addAll({'added': 0, 'removed': 3});
    catalog.movementDays[2].addAll({'added': 100, 'removed': 0});
    await app.pump(tester);

    expect(inside('dashboard.stockValue', 'ETB 3,600'), findsOneWidget);
    expect(inside('dashboard.possibleProfit', 'ETB 1,400'), findsOneWidget);
    expect(inside('dashboard.averageMargin', '28.0%'), findsOneWidget);
    expect(inside('dashboard.products', '3'), findsOneWidget);
    expect(inside('dashboard.status.IN', '1'), findsOneWidget);
    expect(inside('dashboard.status.LOW', '1'), findsOneWidget);
    expect(inside('dashboard.status.OUT', '1'), findsOneWidget);

    // Movements: 7 days, then 30 days, then a single day.
    await TestApp.reveal(tester, find.byKey(const Key('dashboard.movementChart')));
    expect((textOf(tester, 'dashboard.added'), textOf(tester, 'dashboard.removed')), ('14', '3'));
    await TestApp.tap(tester, find.text('30 days'));
    expect(textOf(tester, 'dashboard.added'), '114');
    final chart = tester.getRect(find.byKey(const Key('dashboard.movementChart')));
    await tester.tapAt(Offset(chart.right - 2, chart.center.dy));
    await tester.pump();
    expect(textOf(tester, 'dashboard.movementPeriod'), 'Dec 25');
    expect(textOf(tester, 'dashboard.added'), '14');

    await TestApp.reveal(tester, find.byKey(const Key('dashboard.categories')));
    expect(inside('dashboard.categories', 'ETB 3,000'), findsOneWidget);
    await TestApp.reveal(tester, find.byKey(const Key('dashboard.margins')));
    expect(inside('dashboard.margins', '40.0%'), findsNWidgets(2)); // a and c
    expect(inside('dashboard.margins', '25.0%'), findsOneWidget);

    // A status opens the matching products.
    await TestApp.tap(tester, find.byKey(const Key('dashboard.status.OUT')));
    expect(find.text('Product c'), findsWidgets);
    expect(find.text('Product a'), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('staff who cannot see costs get units, never money', (tester) async {
    final (app, catalog) = signedIn(withCosts: false, role: 'STAFF');
    catalog
      ..add(item('a', category: 'Dresses', onHand: 10, withCosts: false))
      ..add(item('b', category: 'Shoes', onHand: 4, withCosts: false));
    await app.pump(tester);
    expect(inside('dashboard.units', '14'), findsOneWidget);
    expect(find.byKey(const Key('dashboard.stockValue')), findsNothing);
    await TestApp.reveal(tester, find.byKey(const Key('dashboard.categories')));
    expect(find.text('Units by category'), findsOneWidget);
    expect(find.byKey(const Key('dashboard.margins')), findsNothing);
    expect(find.textContaining('ETB'), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('movements that cannot be loaded show an error with retry; the rest still works', (tester) async {
    final (app, catalog) = signedIn();
    catalog.add(item('a'));
    app.api.reply('GET', '/businesses/$bizId/inventory/movement-summary', FakeResponse.error(500, 'INTERNAL'));
    await app.pump(tester);
    expect(inside('dashboard.stockValue', 'ETB 600'), findsOneWidget);
    await TestApp.reveal(tester, find.byKey(const Key('dashboard.movement')));
    expect(find.byKey(const Key('dashboard.movementChart')), findsNothing);
    app.api.reply('GET', '/businesses/$bizId/inventory/movement-summary', FakeResponse.ok({'timezone': 'UTC', 'days': catalog.movementDays}));
    await TestApp.tap(tester, inside('dashboard.movement', 'Try again'));
    expect(find.textContaining('Nothing came in or went out'), findsOneWidget);
    await app.dispose(tester);
  });
}

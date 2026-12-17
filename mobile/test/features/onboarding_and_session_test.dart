import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_api.dart';
import '../helpers/test_app.dart';

void main() {
  void signedInServer(TestApp app, {List<Map<String, dynamic>> businesses = const [], bool verified = false}) {
    app.api.reply('POST', '/auth/refresh', FakeResponse.ok({'accessToken': 'access-2', 'refreshToken': 'refresh-2'}));
    app.api.reply('GET', '/me', FakeResponse.ok({'user': userJson(verified: verified), 'businesses': businesses}));
  }

  testWidgets('onboarding creates the business (retry-safe id, chosen currency) and opens an honest empty dashboard', (tester) async {
    final app = TestApp(refreshToken: 'refresh-1');
    signedInServer(app);
    final created = <Map<String, dynamic>>[];
    app.api.on('POST', '/businesses', (r) async {
      created.add(r.body!);
      // First attempt: the connection drops. Second attempt must reuse the same id.
      if (created.length == 1) return FakeResponse.error(503, 'SERVICE_UNAVAILABLE');
      return FakeResponse.ok({...businessJson(id: r.body!['id'] as String, name: 'Hana Boutique'), 'baseCurrency': 'USD'}, status: 201);
    });
    app.api.fallback = (r) async => r.path.endsWith('/payment-methods') ? FakeResponse.ok(<Object>[]) : FakeResponse.error(404, 'NOT_FOUND');
    await app.pump(tester);

    expect(find.text('Tell us about your business'), findsOneWidget);
    await TestApp.tap(tester, find.byKey(const Key('onboarding.next')), settleAfter: false);
    expect(find.text('This field is required.'), findsOneWidget);

    await TestApp.reveal(tester, find.byKey(const Key('onboarding.name')));
    await tester.enterText(find.byKey(const Key('onboarding.name')), 'Hana Boutique');
    await TestApp.tap(tester, find.byKey(const Key('onboarding.next')));
    expect(find.text('Which currency do you use?'), findsOneWidget);
    await TestApp.tap(tester, find.byKey(const Key('currency.USD')), settleAfter: false);
    await TestApp.tap(tester, find.byKey(const Key('onboarding.next')));
    expect(find.text('Choose your language'), findsOneWidget);

    await TestApp.tap(tester, find.byKey(const Key('onboarding.next')));
    expect(find.text('Something went wrong. Please try again.'), findsOneWidget);

    await TestApp.tap(tester, find.byKey(const Key('onboarding.next')));

    expect(created, hasLength(2));
    expect(created[0]['id'], created[1]['id']);
    expect(created[1], containsPair('baseCurrency', 'USD'));
    expect(created[1], containsPair('countryCode', 'ET'));
    expect(created[1], containsPair('businessType', 'CLOTHING'));

    // Dashboard: greeting, verify banner, empty state — no invented numbers.
    expect(find.text('Hello, Hana'), findsOneWidget);
    expect(find.byKey(const Key('dashboard.verifyBanner')), findsOneWidget);
    expect(find.text('Your business at a glance'), findsOneWidget);
    expect(find.textContaining(RegExp(r'\d+[.,]\d{2}')), findsNothing);
    expect((await tester.runAsync(app.db.allBusinesses))!.single.name, 'Hana Boutique');
    await app.dispose(tester);
  });

  testWidgets('restores a saved session offline from the phone cache', (tester) async {
    final app = TestApp(refreshToken: 'refresh-1');
    await tester.runAsync(() async {
      await app.db.writeJson('account.user', userJson(verified: true));
      await app.db.upsertBusiness(businessJson(), role: 'OWNER');
    });
    app.api.offline = true;
    await app.pump(tester);

    expect(find.text('Hello, Hana'), findsOneWidget);
    expect(find.byKey(const Key('shell.offline')), findsOneWidget);
    expect(app.tokens.refreshToken, 'refresh-1', reason: 'an outage must not sign the user out');
    await app.dispose(tester);
  });

  testWidgets('a revoked session goes back to welcome with an explanation', (tester) async {
    final app = TestApp(refreshToken: 'refresh-revoked');
    app.api.reply('POST', '/auth/refresh', FakeResponse.error(401, 'UNAUTHENTICATED'));
    await app.pump(tester);
    expect(find.text('Know your real profit'), findsOneWidget);
    expect(app.tokens.refreshToken, isNull);
    await app.dispose(tester);
  });

  testWidgets('More → payment methods from cache, then sign out', (tester) async {
    final app = TestApp(refreshToken: 'refresh-1');
    final business = businessJson();
    signedInServer(app, businesses: [business], verified: true);
    app.api.reply('GET', '/businesses/${business['id']}', FakeResponse.ok({...business, 'myRole': 'OWNER', 'myPermissions': <String>[]}));
    app.api.reply(
      'GET',
      '/businesses/${business['id']}/payment-methods',
      FakeResponse.ok([
        {'id': 'p1', 'name': 'Cash', 'type': 'CASH', 'isActive': true, 'sortOrder': 1, 'version': 1},
        {'id': 'p2', 'name': 'Telebirr', 'type': 'MOBILE_MONEY', 'isActive': false, 'sortOrder': 2, 'version': 1},
      ]),
    );
    app.api.reply('POST', '/auth/logout', FakeResponse.ok(null));
    await app.pump(tester);

    expect(find.text('Hello, Hana'), findsOneWidget);
    expect(find.byKey(const Key('dashboard.verifyBanner')), findsNothing);

    await TestApp.tap(tester, find.text('More'));
    await TestApp.tap(tester, find.byKey(const Key('more.paymentMethods')));
    expect(find.text('Cash'), findsOneWidget);
    expect(find.text('Telebirr'), findsOneWidget);
    expect(find.text('Inactive'), findsOneWidget);

    await tester.pageBack();
    await TestApp.settle(tester);
    await TestApp.tap(tester, find.byKey(const Key('more.signOut')));
    await TestApp.tap(tester, find.widgetWithText(TextButton, 'Sign out'));

    expect(find.text('Know your real profit'), findsOneWidget);
    expect(app.api.calls('POST', '/auth/logout'), hasLength(1));
    expect(app.tokens.refreshToken, isNull);
    expect(await tester.runAsync(app.db.allBusinesses), isEmpty);
    await app.dispose(tester);
  });
}

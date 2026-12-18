import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:marginmate/app/app.dart';
import 'package:marginmate/app/providers.dart';
import 'package:marginmate/core/auth/token_store.dart';
import 'package:marginmate/core/connectivity/connectivity_provider.dart';
import 'package:marginmate/core/db/app_database.dart';
import 'package:marginmate/core/network/api_client.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_api.dart';

/// The real app (router, screens, repositories, database) wired to a fake backend,
/// an in-memory database and an in-memory token store.
class TestApp {
  TestApp({String? refreshToken, this.overrides = const []}) : tokens = MemoryTokenStore(refreshToken: refreshToken, deviceId: 'android-widget-test') {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase(NativeDatabase.memory());
    client = ApiClient(baseUrl: testBaseUrl, tokens: tokens, adapter: api);
    // Defaults that most flows need.
    api.reply('POST', '/me/devices', FakeResponse.ok(null, status: 201));
    api.reply('GET', '/me/invitations', FakeResponse.ok(<Object>[]));
  }

  final FakeApi api = FakeApi();

  /// Extra provider overrides (e.g. a fake camera or photo picker).
  final List<Override> overrides;
  final MemoryTokenStore tokens;
  late final AppDatabase db;
  late final ApiClient client;
  bool online = true;

  Future<void> pump(WidgetTester tester) async {
    // A typical Android phone: 360 × 800 dp.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          tokenStoreProvider.overrideWithValue(tokens),
          apiClientProvider.overrideWithValue(client),
          connectivityProvider.overrideWith((ref) => Stream.value(online)),
          ...overrides,
        ],
        child: const MarginMateApp(),
      ),
    );
    await settle(tester);
  }

  /// Lets in-memory requests and database work finish, then settles animations.
  static Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  /// Scrolls [finder] into view, taps it and waits for the result.
  static Future<void> tap(WidgetTester tester, Finder finder, {bool settleAfter = true}) async {
    await reveal(tester, finder);
    await tester.tap(finder);
    if (settleAfter) {
      await settle(tester);
    } else {
      await tester.pump();
    }
  }

  /// Builds and scrolls to [finder] inside lazy lists.
  static Future<void> reveal(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isEmpty) {
      // Lazy lists only build what is near the screen: start from the top, then scroll down.
      final scrollable = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).first;
      tester.state<ScrollableState>(scrollable).position.jumpTo(0);
      await tester.pump();
      if (finder.evaluate().isEmpty) await tester.scrollUntilVisible(finder, 150, scrollable: scrollable);
    }
    await tester.ensureVisible(finder);
    // Let any scroll finish: a list that is still moving ignores taps.
    await tester.pumpAndSettle();
  }

  Future<void> dispose(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    // Let cancelled database watchers finish their clean-up (they use timers, which only run
    // when fake time moves) before closing the database; otherwise close() waits forever.
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    await tester.runAsync(db.close);
  }
}

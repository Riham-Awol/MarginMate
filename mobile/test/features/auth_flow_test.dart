import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_api.dart';
import '../helpers/test_app.dart';

void main() {
  testWidgets('signed out: welcome → sign in validates, shows server errors, then opens onboarding', (tester) async {
    final app = TestApp();
    await app.pump(tester);

    expect(find.text('Know your real profit'), findsOneWidget);
    await TestApp.tap(tester, find.byKey(const Key('welcome.login')));

    // Client-side validation: nothing is sent.
    await TestApp.tap(tester, find.byKey(const Key('login.submit')), settleAfter: false);
    expect(find.text('This field is required.'), findsNWidgets(2));
    expect(app.api.calls('POST', '/auth/login'), isEmpty);

    // Wrong password → translated server error.
    app.api.reply('POST', '/auth/login', FakeResponse.error(401, 'INVALID_CREDENTIALS'));
    await TestApp.reveal(tester, find.byKey(const Key('login.email')));
    await tester.enterText(find.byKey(const Key('login.email')), 'hana@example.com');
    await TestApp.reveal(tester, find.byKey(const Key('login.password')));
    await tester.enterText(find.byKey(const Key('login.password')), 'wrong-password');
    await TestApp.tap(tester, find.byKey(const Key('login.submit')));
    expect(find.text('Email or password is incorrect.'), findsOneWidget);

    // Correct password, no business yet → onboarding.
    app.api.reply('POST', '/auth/login', FakeResponse.ok(authJson()));
    await TestApp.tap(tester, find.byKey(const Key('login.submit')));

    expect(find.text('Tell us about your business'), findsOneWidget);
    expect(app.tokens.refreshToken, 'refresh-1');
    final login = app.api.calls('POST', '/auth/login').last;
    expect(login.body, {'email': 'hana@example.com', 'password': 'wrong-password', 'deviceId': 'android-widget-test'});
    await app.dispose(tester);
  });

  testWidgets('register shows "email in use" and server field errors', (tester) async {
    final app = TestApp();
    await app.pump(tester);
    await TestApp.tap(tester, find.byKey(const Key('welcome.register')));

    await TestApp.reveal(tester, find.byKey(const Key('register.name')));
    await tester.enterText(find.byKey(const Key('register.name')), 'Hana Tesfaye');
    await TestApp.reveal(tester, find.byKey(const Key('register.email')));
    await tester.enterText(find.byKey(const Key('register.email')), 'hana@example.com');
    await TestApp.reveal(tester, find.byKey(const Key('register.password')));
    await tester.enterText(find.byKey(const Key('register.password')), 'password');

    app.api.reply(
      'POST',
      '/auth/register',
      FakeResponse.error(
        422,
        'VALIDATION_ERROR',
        details: [
          {'location': 'body', 'path': 'password', 'message': 'This password is too common'},
        ],
      ),
    );
    await TestApp.tap(tester, find.byKey(const Key('register.submit')));
    expect(find.text('This password is too common'), findsOneWidget);

    app.api.reply('POST', '/auth/register', FakeResponse.error(409, 'EMAIL_IN_USE'));
    await TestApp.tap(tester, find.byKey(const Key('register.submit')));
    expect(find.text('An account with this email already exists. Try signing in.'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('forgot password → reset with code → back to sign in', (tester) async {
    final app = TestApp();
    app.api.reply('POST', '/auth/forgot-password', FakeResponse.ok(null, status: 202));
    await app.pump(tester);
    await TestApp.tap(tester, find.byKey(const Key('welcome.login')));
    await TestApp.reveal(tester, find.byKey(const Key('login.email')));
    await tester.enterText(find.byKey(const Key('login.email')), 'hana@example.com');
    await TestApp.tap(tester, find.text('Forgot password?'));

    await TestApp.tap(tester, find.byKey(const Key('forgot.submit')));
    expect(app.api.calls('POST', '/auth/forgot-password').single.body, {'email': 'hana@example.com'});
    expect(find.textContaining('hana@example.com'), findsOneWidget);

    app.api.reply('POST', '/auth/reset-password', FakeResponse.error(400, 'INVALID_CODE', details: {'attemptsRemaining': 4}));
    await TestApp.reveal(tester, find.byKey(const Key('reset.code')));
    await tester.enterText(find.byKey(const Key('reset.code')), '123456');
    await TestApp.reveal(tester, find.byKey(const Key('reset.password')));
    await tester.enterText(find.byKey(const Key('reset.password')), 'new-password-1');
    await TestApp.reveal(tester, find.byKey(const Key('reset.confirm')));
    await tester.enterText(find.byKey(const Key('reset.confirm')), 'new-password-1');
    await TestApp.tap(tester, find.byKey(const Key('reset.submit')));
    expect(find.text('The code is incorrect. 4 attempts left.'), findsOneWidget);

    app.api.reply('POST', '/auth/reset-password', FakeResponse.ok(null));
    await TestApp.tap(tester, find.byKey(const Key('reset.submit')));
    expect(find.text('Password changed. Sign in with your new password.'), findsOneWidget);
    expect(app.api.calls('POST', '/auth/reset-password').last.body, {'email': 'hana@example.com', 'code': '123456', 'newPassword': 'new-password-1'});
    await app.dispose(tester);
  });

  testWidgets('the welcome screen switches to Amharic', (tester) async {
    final app = TestApp();
    await app.pump(tester);
    await TestApp.tap(tester, find.byKey(const Key('welcome.language')));
    expect(find.text('Know your real profit'), findsNothing);
    expect(find.text('English'), findsOneWidget);
    expect(await tester.runAsync(() => app.db.readValue('app.locale')), 'am');
    await app.dispose(tester);
  });
}

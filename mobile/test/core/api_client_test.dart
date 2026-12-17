import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:marginmate/core/auth/token_store.dart';
import 'package:marginmate/core/network/api_client.dart';
import 'package:marginmate/core/network/api_exception.dart';

import '../helpers/fake_api.dart';

void main() {
  late FakeApi api;
  late MemoryTokenStore tokens;
  late ApiClient client;

  setUp(() {
    api = FakeApi();
    tokens = MemoryTokenStore(refreshToken: 'refresh-old', deviceId: 'android-test-device');
    client = ApiClient(baseUrl: testBaseUrl, tokens: tokens, adapter: api);
  });

  test('unwraps the data envelope and sends device id + bearer token', () async {
    await client.setSession(accessToken: 'access-1', refreshToken: 'refresh-1');
    api.reply('GET', '/me', FakeResponse.ok({'hello': 'world'}));

    final data = await client.get<Map<String, dynamic>>('/me');

    expect(data, {'hello': 'world'});
    expect(api.requests.single.headers['Authorization'], 'Bearer access-1');
    expect(api.requests.single.headers['X-Device-Id'], 'android-test-device');
  });

  test('converts error envelopes to ApiException with code and field errors', () async {
    api.reply(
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

    final error = await client.post<void>('/auth/register', auth: false, body: {}).then<Object?>((_) => null, onError: (Object e) => e);

    expect(error, isA<ApiException>());
    final e = error! as ApiException;
    expect(e.code, 'VALIDATION_ERROR');
    expect(e.statusCode, 422);
    expect(e.fieldErrors, {'password': 'This password is too common'});
  });

  test('no connection becomes NETWORK_ERROR (isConnectivity)', () async {
    api.offline = true;
    await expectLater(
      client.get<void>('/me'),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', ApiException.network).having((e) => e.isConnectivity, 'isConnectivity', true)),
    );
  });

  test('on 401 refreshes once, stores the rotated token and retries', () async {
    var meCalls = 0;
    api.on('GET', '/me', (r) async {
      meCalls++;
      return r.headers['Authorization'] == 'Bearer access-new' ? FakeResponse.ok({'ok': true}) : FakeResponse.error(401, 'UNAUTHENTICATED');
    });
    api.reply('POST', '/auth/refresh', FakeResponse.ok({'accessToken': 'access-new', 'refreshToken': 'refresh-new'}));

    final data = await client.get<Map<String, dynamic>>('/me');

    expect(data, {'ok': true});
    expect(meCalls, 2);
    expect(tokens.refreshToken, 'refresh-new');
    final refresh = api.calls('POST', '/auth/refresh').single;
    expect(refresh.body, {'refreshToken': 'refresh-old', 'deviceId': 'android-test-device'});
    expect(refresh.headers.containsKey('Authorization'), isFalse);
  });

  test('concurrent 401s share a single refresh call', () async {
    api.on('GET', '/a', (r) async => r.headers['Authorization'] == 'Bearer access-new' ? FakeResponse.ok(1) : FakeResponse.error(401, 'UNAUTHENTICATED'));
    api.on('GET', '/b', (r) async => r.headers['Authorization'] == 'Bearer access-new' ? FakeResponse.ok(2) : FakeResponse.error(401, 'UNAUTHENTICATED'));
    final gate = Completer<void>();
    api.on('POST', '/auth/refresh', (_) async {
      await gate.future;
      return FakeResponse.ok({'accessToken': 'access-new', 'refreshToken': 'refresh-new'});
    });

    final results = Future.wait([client.get<int>('/a'), client.get<int>('/b')]);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    gate.complete();

    expect(await results, [1, 2]);
    expect(api.calls('POST', '/auth/refresh'), hasLength(1));
  });

  test('rejected refresh clears the session and reports expiry', () async {
    var expired = false;
    client.onSessionExpired = () => expired = true;
    api.reply('GET', '/me', FakeResponse.error(401, 'UNAUTHENTICATED'));
    api.reply('POST', '/auth/refresh', FakeResponse.error(401, 'UNAUTHENTICATED'));

    await expectLater(client.get<void>('/me'), throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 401)));
    expect(expired, isTrue);
    expect(tokens.refreshToken, isNull);
    expect(client.hasAccessToken, isFalse);
  });

  test('refresh during an outage keeps the session (user stays signed in offline)', () async {
    api.offline = true;
    await expectLater(client.refreshSession(), throwsA(isA<ApiException>().having((e) => e.isConnectivity, 'isConnectivity', true)));
    expect(tokens.refreshToken, 'refresh-old');
  });

  test('a request is retried at most once', () async {
    api.reply('GET', '/me', FakeResponse.error(401, 'UNAUTHENTICATED'));
    api.reply('POST', '/auth/refresh', FakeResponse.ok({'accessToken': 'access-new', 'refreshToken': 'refresh-new'}));

    await expectLater(client.get<void>('/me'), throwsA(isA<ApiException>()));
    expect(api.calls('GET', '/me'), hasLength(2));
    expect(api.calls('POST', '/auth/refresh'), hasLength(1));
  });

  test('sends the Idempotency-Key header only when given', () async {
    api.reply('POST', '/x', FakeResponse.ok(null));
    await client.post<void>('/x', idempotencyKey: 'op-1');
    await client.post<void>('/x');
    expect(api.requests[0].headers['Idempotency-Key'], 'op-1');
    expect(api.requests[1].headers.containsKey('Idempotency-Key'), isFalse);
  });
}

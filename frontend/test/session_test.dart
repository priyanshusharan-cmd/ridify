import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ridify/main.dart';
import 'package:ridify/screens/login_screen.dart';
import 'package:ridify/services/api_client.dart';
import 'package:ridify/services/auth_service.dart';
import 'package:ridify/services/token_service.dart';

String jwt(Duration life) {
  String part(Object o) => base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  final exp = DateTime.now().add(life).millisecondsSinceEpoch ~/ 1000;
  return '${part({'alg': 'HS256'})}.${part({'exp': exp, 'name': 'Zoë'})}.sig';
}

http.Response reply(int status, Object body) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json; charset=utf-8'});

void main() {
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    await TokenService.saveTokens(accessToken: 'old', refreshToken: 'refresh');
  });

  test('an expired access token keeps you signed in while the refresh token is good', () async {
    await TokenService.saveTokens(accessToken: jwt(const Duration(hours: -1)), refreshToken: jwt(const Duration(days: 3)));
    expect(await TokenService.hasSession(), isTrue);
    await TokenService.saveTokens(accessToken: jwt(const Duration(hours: -1)), refreshToken: jwt(const Duration(days: -1)));
    expect(await TokenService.hasSession(), isFalse);
    await TokenService.clearTokens();
    expect(await TokenService.hasSession(), isFalse);
  });

  test('requests that expire together share one refresh and are all retried', () async {
    var refreshes = 0;
    final client = MockClient((req) async {
      if (req.url.path == '/api/auth/refresh') {
        refreshes++;
        await Future.delayed(const Duration(milliseconds: 20));
        return reply(200, {'accessToken': 'new', 'refreshToken': 'refresh2'});
      }
      return req.headers['Authorization'] == 'Bearer new' ? reply(200, {'ok': true}) : reply(401, {'error': 'Token expired'});
    });
    final results = await http.runWithClient(
      () => Future.wait([ApiClient.get('/a'), ApiClient.get('/b'), ApiClient.patch('/c', {})]), () => client);
    expect(results.map((r) => r.statusCode), everyElement(200));
    expect(refreshes, 1);
    expect(await TokenService.getRefreshToken(), 'refresh2');
  });

  test('a bad connection during refresh does not sign you out', () async {
    for (final refresh in <Future<http.Response> Function()>[
      () async => throw http.ClientException('offline'),
      () async => http.Response('<html>Bad gateway</html>', 502),
    ]) {
      final response = await http.runWithClient(() => ApiClient.get('/a'), () => MockClient((req) async =>
          req.url.path == '/api/auth/refresh' ? await refresh() : reply(401, {'error': 'Token expired'})));
      expect(response.statusCode, 401);
      expect(await TokenService.getRefreshToken(), 'refresh');
    }
  });

  testWidgets('a revoked session goes to login; a wrong sign-up code does not', (tester) async {
    await tester.pumpWidget(MaterialApp(navigatorKey: navigatorKey, home: const Text('form')));
    final client = MockClient((req) async => reply(401, {'error': 'Invalid OTP.'}));

    await tester.runAsync(() => http.runWithClient(() async {
      await expectLater(AuthService.register('A', '20', 'a@b.in', 'password', '1'), throwsA(predicate((e) => '$e'.contains('Invalid OTP.'))));
    }, () => client));
    await tester.pumpAndSettle();
    expect(find.text('form'), findsOneWidget);

    await tester.runAsync(() => http.runWithClient(() => ApiClient.get('/api/rides'), () => client));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(await tester.runAsync(TokenService.getAccessToken), isNull);
  });

  test('error pages from the host become a readable message', () {
    expect(ApiClient.errorOf(http.Response('<html>', 502), 'Could not load'), 'Could not load');
    expect(ApiClient.errorOf(reply(400, {'error': 'Car is full'}), 'x'), 'Car is full');
    expect(ApiClient.errorOf(reply(400, []), 'fallback'), 'fallback');
  });
}

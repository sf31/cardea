import 'dart:convert';
import 'dart:io';

import 'package:cardea/data/sync/live_connection.dart';
import 'package:cardea/data/sync/server_info.dart';
import 'package:cardea/data/sync/sync_api.dart';
import 'package:flutter_test/flutter_test.dart';

// No testWidgets here: the widget test binding replaces HttpClient with a
// fake, and these tests need a real one talking to a loopback server.

const infoJson = {
  'protocolVersion': 1,
  'serverVersion': '0.2.0',
  'features': {
    'registration': true,
    'emailVerification': true,
    'passwordReset': false,
  },
  'limits': {
    'maxEntities': 5000,
    'maxDevices': 20,
    'maxEditsPerRequest': 500,
    'maxRequestBytes': 1048576,
  },
};

const session = {
  'token': 'tok',
  'deviceId': 'c7087669-e385-494a-b1d3-68defcf054a4',
};

void main() {
  group('parseServerUrl', () {
    test('adds https and removes a trailing slash or /v1', () {
      expect(
        parseServerUrl('  sync.example.com/ ').toString(),
        'https://sync.example.com',
      );
      expect(
        parseServerUrl('https://Sync.Example.com/v1/').toString(),
        'https://sync.example.com',
      );
      expect(
        parseServerUrl('https://example.com:8443/cardea').toString(),
        'https://example.com:8443/cardea',
      );
    });

    test('rejects plain HTTP unless allowed', () {
      expect(
        () => parseServerUrl('http://localhost:3000', allowHttp: false),
        throwsFormatException,
      );
      expect(
        parseServerUrl('http://localhost:3000', allowHttp: true).toString(),
        'http://localhost:3000',
      );
    });

    test('rejects empty, malformed and unsupported addresses', () {
      for (final input in [
        '',
        '   ',
        'ftp://example.com',
        'https://',
        'https://user:pw@example.com',
        'https://example.com/?a=1',
        'https://example.com/#top',
      ]) {
        expect(
          () => parseServerUrl(input, allowHttp: false),
          throwsFormatException,
          reason: input,
        );
      }
    });
  });

  group('ServerInfo.fromJson', () {
    test('reads every field and ignores unknown ones', () {
      final info = ServerInfo.fromJson({...infoJson, 'extra': 'ignored'});
      expect(info.protocolVersion, 1);
      expect(info.serverVersion, '0.2.0');
      expect(info.registration, isTrue);
      expect(info.emailVerification, isTrue);
      expect(info.passwordReset, isFalse);
      expect(info.maxEntities, 5000);
      expect(info.maxDevices, 20);
      expect(info.maxEditsPerRequest, 500);
      expect(info.maxRequestBytes, 1048576);
      expect(info.isCompatible, isTrue);
    });

    test('flags other protocol versions as incompatible', () {
      final info = ServerInfo.fromJson({...infoJson, 'protocolVersion': 2});
      expect(info.isCompatible, isFalse);
    });

    test('rejects missing or mistyped fields', () {
      expect(() => ServerInfo.fromJson('nope'), throwsFormatException);
      expect(
        () => ServerInfo.fromJson({...infoJson, 'features': null}),
        throwsFormatException,
      );
      expect(
        () => ServerInfo.fromJson({
          ...infoJson,
          'limits': {...(infoJson['limits'] as Map), 'maxDevices': '20'},
        }),
        throwsFormatException,
      );
      expect(
        () => ServerInfo.fromJson({
          ...infoJson,
          'limits': {...(infoJson['limits'] as Map), 'maxEditsPerRequest': 0},
        }),
        throwsFormatException,
      );
    });
  });

  group('SyncApi', () {
    late HttpServer server;
    late SyncApi api;
    late void Function(HttpRequest request) handler;

    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) => handler(request));
      api = SyncApi(Uri.parse('http://127.0.0.1:${server.port}/base'));
    });

    tearDown(() async {
      api.close();
      await server.close(force: true);
    });

    void reply(
      HttpRequest request,
      int status,
      String body, {
      Map<String, String> headers = const {},
    }) {
      request.response.statusCode = status;
      headers.forEach(request.response.headers.set);
      request.response.write(body);
      request.response.close();
    }

    test('fetches info from /v1/info under the base path', () async {
      String? path;
      String? accept;
      handler = (request) {
        path = request.uri.path;
        accept = request.headers.value(HttpHeaders.acceptHeader);
        reply(request, 200, jsonEncode(infoJson));
      };

      final info = await api.getInfo();
      expect(path, '/base/v1/info');
      expect(accept, 'application/json');
      expect(info.serverVersion, '0.2.0');
    });

    test(
      'an email change answers with a code expiry or applies at once',
      () async {
        final requests = <String>[];
        var status = 202;
        handler = (request) async {
          final body = await utf8.decoder.bind(request).join();
          requests.add('${request.method} ${request.uri.path} $body');
          reply(
            request,
            status,
            status == 202 ? jsonEncode({'expiresAt': 1765480000000}) : '',
          );
        };

        expect(
          await api.changeEmail(
            'tok',
            email: 'new@example.com',
            password: 'pw',
          ),
          1765480000000,
        );
        status = 204;
        expect(
          await api.changeEmail(
            'tok',
            email: 'new@example.com',
            password: 'pw',
          ),
          isNull,
        );
        expect(
          requests.first,
          'PUT /base/v1/account/email {"email":"new@example.com","password":"pw"}',
        );
      },
    );

    test('account and password requests use the contract paths', () async {
      final requests = <String>[];
      handler = (request) async {
        final body = await utf8.decoder.bind(request).join();
        requests.add('${request.method} ${request.uri.path} $body');
        reply(
          request,
          request.uri.path.endsWith('password-reset') ? 202 : 204,
          '',
        );
      };

      await api.changePassword(
        'tok',
        currentPassword: 'old',
        newPassword: 'new',
        disconnectOthers: false,
      );
      await api.confirmEmail('tok', email: 'new@example.com', code: 'K7QM4PZX');
      await api.deleteAccount('tok', password: 'pw');
      await api.requestPasswordReset('family@example.com');
      await api.confirmPasswordReset(
        email: 'family@example.com',
        code: 'K7QM4PZX',
        newPassword: 'new',
      );

      expect(requests, [
        'PUT /base/v1/account/password '
            '{"currentPassword":"old","newPassword":"new","disconnectOthers":false}',
        'POST /base/v1/account/email/confirm '
            '{"email":"new@example.com","code":"K7QM4PZX"}',
        'DELETE /base/v1/account {"password":"pw"}',
        'POST /base/v1/password-reset {"email":"family@example.com"}',
        'POST /base/v1/password-reset/confirm '
            '{"email":"family@example.com","code":"K7QM4PZX","newPassword":"new"}',
      ]);
    });

    test('reads the error code and Retry-After of a 429', () async {
      handler =
          (request) => reply(
            request,
            429,
            jsonEncode({
              'error': {'code': 'rate_limited', 'message': 'Slow down.'},
            }),
            headers: {'Retry-After': '42'},
          );

      await expectLater(
        api.getInfo(),
        throwsA(
          isA<SyncApiException>()
              .having((e) => e.code, 'code', 'rate_limited')
              .having((e) => e.statusCode, 'statusCode', 429)
              .having((e) => e.retryAfter, 'retryAfter', 42),
        ),
      );
    });

    test('reads the error code of a 503', () async {
      handler =
          (request) => reply(
            request,
            503,
            jsonEncode({
              'error': {'code': 'service_unavailable', 'message': 'Down.'},
            }),
          );

      await expectLater(
        api.getInfo(),
        throwsA(
          isA<SyncApiException>().having(
            (e) => e.code,
            'code',
            'service_unavailable',
          ),
        ),
      );
    });

    test(
      'treats a non-JSON page or wrong JSON as an invalid response',
      () async {
        handler = (request) => reply(request, 200, '<html>hello</html>');
        await expectLater(
          api.getInfo(),
          throwsA(
            isA<SyncApiException>().having(
              (e) => e.code,
              'code',
              SyncApiException.invalidResponse,
            ),
          ),
        );

        handler = (request) => reply(request, 200, '{"hello":"world"}');
        await expectLater(
          api.getInfo(),
          throwsA(
            isA<SyncApiException>().having(
              (e) => e.code,
              'code',
              SyncApiException.invalidResponse,
            ),
          ),
        );

        handler = (request) => reply(request, 404, 'Not found');
        await expectLater(
          api.getInfo(),
          throwsA(
            isA<SyncApiException>()
                .having((e) => e.code, 'code', SyncApiException.invalidResponse)
                .having((e) => e.statusCode, 'statusCode', 404),
          ),
        );
      },
    );

    test('sends account and session requests to the contract routes', () async {
      final seen = <String>[];
      handler = (request) async {
        final body = await utf8.decoder.bind(request).join();
        seen.add(
          '${request.method} ${request.uri.path} '
          '${request.headers.value(HttpHeaders.authorizationHeader)} $body',
        );
        switch (request.uri.path) {
          case '/base/v1/accounts' when body.contains('password'):
          case '/base/v1/accounts/confirm':
            reply(request, 201, jsonEncode(session));
          case '/base/v1/accounts':
            reply(request, 202, '{"expiresAt":1765480000000}');
          case '/base/v1/sessions':
            reply(request, 200, jsonEncode(session));
          default:
            request.response.statusCode = 204;
            request.response.close();
        }
      };

      expect(await api.requestAccount('a@b.c'), 1765480000000);
      final created = await api.createAccount(
        email: 'a@b.c',
        password: 'secret123',
        deviceName: 'Phone',
      );
      expect(created.token, 'tok');
      expect(created.deviceId, session['deviceId']);
      await api.confirmAccount(
        email: 'a@b.c',
        code: 'K7QM4PZX',
        password: 'secret123',
        deviceName: 'Phone',
      );
      await api.signIn(
        email: 'a@b.c',
        password: 'secret123',
        deviceName: 'Phone',
      );
      await api.signOut('tok');

      expect(seen, [
        'POST /base/v1/accounts null {"email":"a@b.c"}',
        'POST /base/v1/accounts null '
            '{"email":"a@b.c","password":"secret123","deviceName":"Phone"}',
        'POST /base/v1/accounts/confirm null {"email":"a@b.c",'
            '"code":"K7QM4PZX","password":"secret123","deviceName":"Phone"}',
        'POST /base/v1/sessions null '
            '{"email":"a@b.c","password":"secret123","deviceName":"Phone"}',
        'DELETE /base/v1/sessions/current Bearer tok ',
      ]);
    });

    test(
      'reads a 409 device limit and rejects a session without a token',
      () async {
        handler =
            (request) => reply(
              request,
              409,
              jsonEncode({
                'error': {'code': 'device_limit_reached', 'message': 'Full.'},
              }),
            );
        await expectLater(
          api.signIn(email: 'a@b.c', password: 'secret123', deviceName: 'P'),
          throwsA(
            isA<SyncApiException>()
                .having((e) => e.code, 'code', 'device_limit_reached')
                .having((e) => e.statusCode, 'statusCode', 409),
          ),
        );

        handler = (request) => reply(request, 200, '{"deviceId":"x"}');
        await expectLater(
          api.signIn(email: 'a@b.c', password: 'secret123', deviceName: 'P'),
          throwsA(
            isA<SyncApiException>().having(
              (e) => e.code,
              'code',
              SyncApiException.invalidResponse,
            ),
          ),
        );
      },
    );

    test('reports an unreachable server', () async {
      final closed = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final port = closed.port;
      await closed.close(force: true);
      final unreachable = SyncApi(Uri.parse('http://127.0.0.1:$port'));
      addTearDown(unreachable.close);

      await expectLater(
        unreachable.getInfo(),
        throwsA(
          isA<SyncApiException>().having(
            (e) => e.code,
            'code',
            SyncApiException.unreachable,
          ),
        ),
      );
    });
  });

  test(
    'connectLive opens /v1/live with the token and reads close codes',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      String? path;
      String? auth;
      server.listen((request) async {
        path = request.uri.path;
        auth = request.headers.value(HttpHeaders.authorizationHeader);
        final socket = await WebSocketTransformer.upgrade(request);
        socket.add(jsonEncode({'type': 'ready', 'revision': 7}));
        await socket.close(4401);
      });

      final live = await connectLive(
        Uri.parse('http://127.0.0.1:${server.port}/base'),
        'tok',
      );
      final messages = await live.messages.toList();

      expect(path, '/base/v1/live');
      expect(auth, 'Bearer tok');
      expect(messages, [
        {'type': 'ready', 'revision': 7},
      ]);
      expect(live.closeCode, LiveCloseCode.unauthenticated);
    },
  );
}

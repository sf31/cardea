import 'package:cardea/data/sync/server_info.dart';
import 'package:cardea/data/sync/sync_api.dart';
import 'package:cardea/l10n/app_localizations.dart';
import 'package:cardea/ui/sync/sync_server_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

ServerInfo info({int protocolVersion = 1}) => ServerInfo(
  protocolVersion: protocolVersion,
  serverVersion: '0.2.0',
  registration: true,
  emailVerification: true,
  passwordReset: true,
  maxEntities: 5000,
  maxDevices: 20,
  maxEditsPerRequest: 500,
  maxRequestBytes: 1048576,
);

Future<void> showPage(WidgetTester tester, FetchServerInfo fetchInfo) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: SyncServerPage(fetchInfo: fetchInfo),
    ),
  );
}

Future<void> checkAddress(WidgetTester tester, String address) async {
  await tester.enterText(find.byType(TextField), address);
  await tester.tap(find.text('Check server'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('explains that the operator can read synced data', (
    tester,
  ) async {
    await showPage(tester, (_) async => info());
    expect(find.textContaining('Whoever runs that server'), findsOneWidget);
  });

  testWidgets('checks the normalized address and shows the server', (
    tester,
  ) async {
    Uri? requested;
    await showPage(tester, (baseUrl) async {
      requested = baseUrl;
      return info();
    });

    await checkAddress(tester, 'sync.example.com/v1');

    expect(requested.toString(), 'https://sync.example.com');
    expect(find.text('Compatible server'), findsOneWidget);
    expect(find.text('0.2.0'), findsOneWidget);
    expect(find.text('20'), findsOneWidget);
  });

  testWidgets('rejects an invalid address without a request', (tester) async {
    var calls = 0;
    await showPage(tester, (_) async {
      calls++;
      return info();
    });

    await checkAddress(tester, 'ftp://example.com');

    expect(calls, 0);
    expect(find.textContaining('valid HTTPS address'), findsOneWidget);
  });

  testWidgets('reports an incompatible protocol', (tester) async {
    await showPage(tester, (_) async => info(protocolVersion: 2));
    await checkAddress(tester, 'sync.example.com');
    expect(find.textContaining('different sync version'), findsOneWidget);
    expect(find.text('Compatible server'), findsNothing);
  });

  testWidgets('maps server errors to messages', (tester) async {
    final errors = {
      const SyncApiException(SyncApiException.unreachable):
          "Can't reach the server",
      const SyncApiException(SyncApiException.invalidResponse):
          "doesn't look like a Cardea sync server",
      const SyncApiException('rate_limited', statusCode: 429, retryAfter: 30):
          'Try again in 30 seconds',
      const SyncApiException('service_unavailable', statusCode: 503):
          'temporarily unavailable',
    };

    for (final entry in errors.entries) {
      await showPage(tester, (_) async => throw entry.key);
      await checkAddress(tester, 'sync.example.com');
      expect(find.textContaining(entry.value), findsOneWidget);
    }
  });
}

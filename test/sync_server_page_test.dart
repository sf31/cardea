import 'dart:async';

import 'package:cardea/data/sync/server_info.dart';
import 'package:cardea/data/sync/sync_api.dart';
import 'package:cardea/l10n/app_localizations.dart';
import 'package:cardea/ui/sync/sync_server_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

ServerInfo info({int protocolVersion = 1, bool registration = true}) =>
    ServerInfo(
      protocolVersion: protocolVersion,
      serverVersion: '0.2.0',
      registration: registration,
      emailVerification: true,
      passwordReset: true,
      maxEntities: 5000,
      maxDevices: 20,
      maxEditsPerRequest: 500,
      maxRequestBytes: 1048576,
    );

Future<void> showPage(
  WidgetTester tester,
  FetchServerInfo fetchInfo, {
  Locale? locale,
}) async {
  // A new key each time also drops routes pushed by an earlier call.
  await tester.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: SyncServerPage(fetchInfo: fetchInfo),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.pumpAndSettle();
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

Future<void> connect(
  WidgetTester tester,
  String address, {
  String button = 'Connect',
}) async {
  await tester.enterText(find.byType(TextField), address);
  await tester.tap(find.text(button));
  await tester.pumpAndSettle();
}

bool choiceEnabled(WidgetTester tester, String title) =>
    tester.widget<ListTile>(find.widgetWithText(ListTile, title)).enabled;

void main() {
  testWidgets('starts with one button and no server details', (tester) async {
    var calls = 0;
    await showPage(tester, (_) async {
      calls++;
      return info();
    });

    expect(find.text('Turn on sync'), findsOneWidget);
    expect(find.text('Use my own server'), findsOneWidget);
    expect(find.textContaining('cardea-api.fede.im'), findsNothing);
    expect(find.text('Cardea'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(calls, 0);

    expect(find.textContaining('Whoever runs the sync service'), findsNothing);
    await tapText(tester, 'Learn more');
    expect(find.text('How sync works'), findsOneWidget);
    expect(
      find.textContaining('Whoever runs the sync service'),
      findsOneWidget,
    );
  });

  testWidgets('Turn on sync checks Cardea and offers three choices', (
    tester,
  ) async {
    final requested = <Uri>[];
    await showPage(tester, (url) async {
      requested.add(url);
      return info();
    });
    await tapText(tester, 'Turn on sync');

    expect(requested, [cardeaServer]);
    expect(find.text('How do you want to start?'), findsOneWidget);
    expect(find.textContaining('Server'), findsNothing);
    expect(choiceEnabled(tester, 'Create a household'), isTrue);
    expect(choiceEnabled(tester, 'Join a household'), isTrue);
    expect(choiceEnabled(tester, 'Sign in'), isTrue);
  });

  testWidgets('closed registration only disables Create', (tester) async {
    await showPage(tester, (_) async => info(registration: false));
    await tapText(tester, 'Turn on sync');

    expect(choiceEnabled(tester, 'Create a household'), isFalse);
    expect(find.textContaining("can't be created right now"), findsOneWidget);
    expect(choiceEnabled(tester, 'Sign in'), isTrue);
    expect(choiceEnabled(tester, 'Join a household'), isTrue);
  });

  testWidgets('a Cardea outage shows a plain message and can be retried', (
    tester,
  ) async {
    var fail = true;
    await showPage(tester, (_) async {
      if (fail) throw const SyncApiException(SyncApiException.unreachable);
      return info();
    });
    await tapText(tester, 'Turn on sync');

    expect(
      find.textContaining("Sync isn't available right now"),
      findsOneWidget,
    );
    expect(find.textContaining('server'), findsNothing);
    expect(choiceEnabled(tester, 'Create a household'), isFalse);
    expect(choiceEnabled(tester, 'Sign in'), isFalse);
    expect(choiceEnabled(tester, 'Join a household'), isTrue);

    fail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.textContaining("Sync isn't available"), findsNothing);
    expect(choiceEnabled(tester, 'Sign in'), isTrue);
  });

  testWidgets('an incompatible Cardea asks to update the app', (tester) async {
    await showPage(tester, (_) async => info(protocolVersion: 2));
    await tapText(tester, 'Turn on sync');

    expect(find.text('Update Cardea to use sync.'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
    expect(choiceEnabled(tester, 'Sign in'), isFalse);
  });

  testWidgets('own server shows its address, versions, features and limits', (
    tester,
  ) async {
    final requested = <Uri>[];
    await showPage(tester, (url) async {
      requested.add(url);
      return info();
    });
    await tapText(tester, 'Use my own server');
    await connect(tester, 'sync.example.com/v1');

    expect(requested.map((url) => url.toString()), [
      'https://sync.example.com',
    ]);
    expect(find.text('https://sync.example.com'), findsOneWidget);
    expect(find.text('Compatible server'), findsOneWidget);
    expect(find.text('0.2.0'), findsOneWidget);
    expect(find.text('1 (app: 1)'), findsOneWidget);
    expect(find.text('20'), findsOneWidget);
    expect(find.text('5000'), findsOneWidget);
    expect(find.text('500'), findsOneWidget);
    expect(find.text('1 MB'), findsOneWidget);

    await tapText(tester, 'Continue with this server');
    expect(requested, hasLength(1)); // Reuses the result it just showed.
    expect(find.text('Server: https://sync.example.com'), findsOneWidget);
    expect(choiceEnabled(tester, 'Sign in'), isTrue);
  });

  testWidgets('own server with another protocol cannot be used', (
    tester,
  ) async {
    await showPage(tester, (_) async => info(protocolVersion: 2));
    await tapText(tester, 'Use my own server');
    await connect(tester, 'sync.example.com');

    expect(find.textContaining('different sync version'), findsOneWidget);
    expect(find.text('2 (app: 1)'), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Continue with this server'),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('rejects an invalid address without a request', (tester) async {
    var calls = 0;
    await showPage(tester, (_) async {
      calls++;
      return info();
    });
    await tapText(tester, 'Use my own server');
    await connect(tester, 'ftp://example.com');

    expect(calls, 0);
    expect(find.textContaining('valid HTTPS address'), findsOneWidget);
  });

  testWidgets('own server errors keep their detail', (tester) async {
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
      await tapText(tester, 'Use my own server');
      await connect(tester, 'sync.example.com');
      expect(find.textContaining(entry.value), findsOneWidget);
      expect(find.text('Continue with this server'), findsNothing);
    }
  });

  testWidgets('a slow answer for an earlier address cannot replace the new '
      'one', (tester) async {
    final slow = Completer<ServerInfo>();
    await showPage(
      tester,
      (url) =>
          url.host == 'slow.example.com'
              ? slow.future
              : Future.value(info(registration: false)),
    );
    await tapText(tester, 'Use my own server');
    await tester.enterText(find.byType(TextField), 'slow.example.com');
    await tester.tap(find.text('Connect'));
    await tester.pump();
    await connect(tester, 'fast.example.com');
    slow.complete(info());
    await tester.pumpAndSettle();

    expect(find.text('https://fast.example.com'), findsOneWidget);
    expect(find.text('https://slow.example.com'), findsNothing);
    expect(find.text('Closed'), findsOneWidget);
  });

  testWidgets('Italian controls fit a narrow phone', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await showPage(tester, (_) async => info(), locale: const Locale('it'));

    expect(find.text('Attiva la sincronizzazione'), findsOneWidget);
    await tapText(tester, 'Scopri di più');
    expect(find.text('Come funziona la sincronizzazione'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tapText(tester, 'Attiva la sincronizzazione');
    await tester.scrollUntilVisible(
      find.text('Accedi'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    expect(choiceEnabled(tester, 'Accedi'), isTrue);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tapText(tester, 'Usa il mio server');
    await connect(tester, 'sync.example.com', button: 'Connetti');
    await tester.ensureVisible(find.text('1 MB'));
    expect(find.text('1 MB'), findsOneWidget);
  });
}

import 'package:cardea/data/sync/sync_api.dart';
import 'package:cardea/data/sync/sync_session.dart';
import 'package:cardea/l10n/app_localizations.dart';
import 'package:cardea/ui/sync/sync_forms.dart';
import 'package:cardea/ui/sync/sync_page.dart';
import 'package:cardea/ui/sync/sync_register_page.dart';
import 'package:cardea/ui/sync/sync_sign_in_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/sync_fakes.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(resetStorage);

  group('SyncSessionStore', () {
    test('saves, loads and clears a session', () async {
      final store = SyncSessionStore();
      expect(await store.load(), isNull);

      await store.save(
        SyncSession(
          serverUrl: serverUrl,
          token: 'tok',
          deviceId: grant.deviceId,
          deviceName: 'Phone',
          email: 'a@b.c',
        ),
      );
      final loaded = await store.load();
      expect(loaded?.serverUrl, serverUrl);
      expect(loaded?.token, 'tok');
      expect(loaded?.deviceName, 'Phone');
      expect(loaded?.email, 'a@b.c');

      await store.clear();
      expect(await store.load(), isNull);
    });

    test('drops a session left in the keychain after a reinstall', () async {
      final store = SyncSessionStore();
      await store.save(
        SyncSession(
          serverUrl: serverUrl,
          token: 'tok',
          deviceId: grant.deviceId,
          deviceName: 'Phone',
        ),
      );
      // A reinstall wipes shared preferences but not the iOS Keychain.
      SharedPreferences.setMockInitialValues({});

      expect(await store.load(), isNull);
      SharedPreferences.setMockInitialValues({'syncSessionStored': true});
      expect(await store.load(), isNull);
    });
  });

  group('SyncAccountViewModel', () {
    test('signs out locally even when the server cannot be reached', () async {
      final api = FakeSyncApi();
      final account = await loadedAccount(api);
      await account.signedIn(
        serverUrl: serverUrl,
        grant: grant,
        deviceName: 'Phone',
      );
      expect(account.session?.token, 'tok');

      api.fail = const SyncApiException(SyncApiException.unreachable);
      await account.signOut();

      expect(api.calls, ['signOut tok']);
      expect(account.session, isNull);
      expect(await SyncSessionStore().load(), isNull);
    });
  });

  group('forms', () {
    test('normalizes codes and validates fields', () async {
      expect(normalizeCode(' 482913 '), '482913');
      expect(normalizeCode('048291'), '048291');
      expect(normalizeCode('48291'), isNull);
      expect(normalizeCode('4829130'), isNull);
      // Codes from servers before six-digit codes.
      expect(normalizeCode(' k7qm4pzx '), 'K7QM4PZX');
      expect(normalizeCode('K7QM4PZ1'), isNull, reason: '1 is not allowed');

      final l10n = await AppLocalizations.delegate.load(const Locale('en'));
      expect(validateEmail(l10n, ' family@example.com '), isNull);
      expect(validateEmail(l10n, 'family'), isNotNull);
      expect(validatePassword(l10n, '1234567'), isNotNull);
      expect(validatePassword(l10n, '12345678'), isNull);
      expect(validateDeviceName(l10n, '   '), isNotNull);
      expect(validateDeviceName(l10n, 'x' * 81), isNotNull);
    });
  });

  testWidgets('registers with an emailed code and shows the account', (
    tester,
  ) async {
    final api = FakeSyncApi();
    final account = await loadedAccount(api);
    await pumpApp(tester, account, const SyncPage());
    await tester.tap(find.text('Turn on sync'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create a household'));
    await tester.pumpAndSettle();
    expect(find.textContaining('cardea-api.fede.im'), findsNothing);

    // Only the email is asked first.
    expect(find.widgetWithText(TextFormField, 'Password'), findsNothing);
    await enter(tester, 'Email', ' Family@Example.com ');
    await tester.tap(find.text('Send code'));
    await tester.pumpAndSettle();
    expect(api.calls, ['getInfo', 'requestAccount family@example.com']);
    expect(find.textContaining('family@example.com'), findsOneWidget);

    await enter(tester, 'Code from the email', '482913');
    await enter(tester, 'Password', 'household1');
    await enter(tester, 'Repeat password', 'household2');
    await tester.tap(
      find.widgetWithText(FilledButton, 'Create household account'),
    );
    await tester.pumpAndSettle();
    expect(find.text("The passwords don't match."), findsOneWidget);

    await enter(tester, 'Repeat password', 'household1');
    await enter(tester, 'Device name', ' Kitchen tablet ');
    await tester.tap(
      find.widgetWithText(FilledButton, 'Create household account'),
    );
    await tester.pumpAndSettle();

    expect(
      api.calls,
      contains(
        'confirmAccount family@example.com 482913 household1 Kitchen tablet',
      ),
    );
    expect(account.session?.serverUrl, cardeaServer);
    expect(account.session?.email, 'family@example.com');
    expect(account.takeRegistration(), isTrue);
    expect(account.takeRegistration(), isFalse);
    expect(find.text('Sign out'), findsOneWidget);
    expect(find.text('Kitchen tablet'), findsOneWidget);
  });

  testWidgets('registers directly when the server does not verify email', (
    tester,
  ) async {
    final api = FakeSyncApi();
    final account = await loadedAccount(api);
    await pumpApp(
      tester,
      account,
      SyncRegisterPage(
        serverUrl: serverUrl,
        info: info(emailVerification: false),
      ),
    );

    await enter(tester, 'Email', 'family@example.com');
    await enter(tester, 'Password', 'household1');
    await enter(tester, 'Repeat password', 'household1');
    await tester.tap(
      find.widgetWithText(FilledButton, 'Create household account'),
    );
    await tester.pumpAndSettle();

    expect(api.calls, [
      'createAccount family@example.com household1 Android phone',
    ]);
    expect(account.session?.serverUrl, serverUrl);
    expect(account.takeRegistration(), isTrue);
  });

  testWidgets('signing in cannot seed an empty household', (tester) async {
    final account = await loadedAccount(FakeSyncApi());
    await pumpApp(tester, account, const SyncPage());
    await tester.tap(find.text('Turn on sync'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.textContaining('cardea-api.fede.im'), findsNothing);
    await enter(tester, 'Email', 'family@example.com');
    await enter(tester, 'Password', 'household1');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(account.session?.serverUrl, cardeaServer);
    // Back on the Sync page, which shows the account without a server row.
    expect(find.text('Sign out'), findsOneWidget);
    expect(find.text('Server'), findsNothing);
    expect(find.textContaining('cardea-api.fede.im'), findsNothing);
    expect(account.takeRegistration(), isFalse);
  });

  testWidgets('shows and hides the typed password', (tester) async {
    final account = await loadedAccount(FakeSyncApi());
    await pumpApp(
      tester,
      account,
      SyncSignInPage(serverUrl: serverUrl, info: info()),
    );
    bool obscured() =>
        tester
            .widget<EditableText>(
              find.descendant(
                of: find.widgetWithText(TextFormField, 'Password'),
                matching: find.byType(EditableText),
              ),
            )
            .obscureText;

    expect(obscured(), isTrue);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(obscured(), isFalse);
    await tester.tap(find.byTooltip('Hide password'));
    await tester.pump();
    expect(obscured(), isTrue);
  });

  testWidgets('shows sign-in errors and keeps the device signed out', (
    tester,
  ) async {
    final api =
        FakeSyncApi()
          ..fail = const SyncApiException(
            'device_limit_reached',
            statusCode: 409,
          );
    final account = await loadedAccount(api);
    await pumpApp(
      tester,
      account,
      SyncSignInPage(serverUrl: serverUrl, info: info()),
    );

    await enter(tester, 'Email', 'family@example.com');
    await enter(tester, 'Password', 'household1');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(find.textContaining('device limit'), findsOneWidget);
    expect(account.session, isNull);

    api.fail = const SyncApiException('invalid_credentials', statusCode: 401);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Email or password is incorrect.'), findsOneWidget);
  });

  testWidgets('only a self-hosted account shows its server', (tester) async {
    final api = FakeSyncApi();
    final account = await loadedAccount(api);
    await account.signedIn(
      serverUrl: cardeaServer,
      grant: grant,
      deviceName: 'Phone',
    );
    await pumpApp(tester, account, const SyncPage());
    expect(find.text('Server'), findsNothing);
    expect(find.textContaining('cardea-api.fede.im'), findsNothing);

    await account.signedIn(
      serverUrl: serverUrl,
      grant: grant,
      deviceName: 'Phone',
    );
    await tester.pumpAndSettle();
    expect(find.text('Server'), findsOneWidget);
    await tester.tap(find.text('https://sync.example.com'));
    await tester.pumpAndSettle();
    expect(api.calls, contains('getInfo'));
    expect(find.text('Compatible server'), findsOneWidget);
    expect(find.text('0.2.0'), findsOneWidget);
  });

  testWidgets('signs out after confirmation', (tester) async {
    final api = FakeSyncApi();
    final account = await loadedAccount(api);
    await account.signedIn(
      serverUrl: serverUrl,
      grant: grant,
      deviceName: 'Phone',
    );
    await pumpApp(tester, account, const SyncPage());

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Sign out of sync?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
    await tester.pumpAndSettle();

    expect(api.calls, contains('signOut tok'));
    expect(account.session, isNull);
    expect(find.text('Turn on sync'), findsOneWidget);
  });
}

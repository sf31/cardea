import 'package:cardea/data/sync/sync_api.dart';
import 'package:cardea/data/sync/sync_session.dart';
import 'package:cardea/ui/sync/sync_account.viewmodel.dart';
import 'package:cardea/ui/sync/sync_page.dart';
import 'package:cardea/ui/sync/sync_sign_in_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/sync_fakes.dart';

Future<SyncAccountViewModel> signedInAccount(FakeSyncApi api) async {
  final account = await loadedAccount(api);
  await account.signedIn(
    serverUrl: serverUrl,
    grant: grant,
    deviceName: 'Phone',
    email: 'family@example.com',
  );
  return account;
}

Future<void> tapButton(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(FilledButton, label));
  await tester.pumpAndSettle();
}

void main() {
  setUp(resetStorage);

  testWidgets('changes the password and signs out other devices', (
    tester,
  ) async {
    final api = FakeSyncApi();
    final account = await signedInAccount(api);
    await pumpApp(tester, account, const SyncPage());

    await tester.tap(find.widgetWithText(ListTile, 'Change password'));
    await tester.pumpAndSettle();
    await enter(tester, 'Current password', 'household1');
    await enter(tester, 'New password', 'household2');
    await enter(tester, 'Repeat password', 'household2');
    await tapButton(tester, 'Change password');

    expect(
      api.calls,
      contains('changePassword tok household1 household2 true'),
    );
    expect(find.text('Password changed'), findsOneWidget);
    // Back on the account page, with the device list loaded again.
    expect(api.calls.where((c) => c.startsWith('listDevices')), hasLength(2));
  });

  testWidgets('a wrong current password keeps the device signed in', (
    tester,
  ) async {
    final api = FakeSyncApi();
    final account = await signedInAccount(api);
    await pumpApp(tester, account, const SyncPage());

    await tester.tap(find.widgetWithText(ListTile, 'Change password'));
    await tester.pumpAndSettle();
    await enter(tester, 'Current password', 'wrong-pass');
    await enter(tester, 'New password', 'household2');
    await enter(tester, 'Repeat password', 'household2');
    await tester.tap(find.text('Sign out other devices'));
    api.fail = const SyncApiException('invalid_credentials', statusCode: 401);
    await tapButton(tester, 'Change password');

    expect(api.calls.last, 'changePassword tok wrong-pass household2 false');
    expect(find.text('The password is incorrect.'), findsOneWidget);
    expect(account.session, isNotNull);
  });

  testWidgets('changes the email after confirming the emailed code', (
    tester,
  ) async {
    final api = FakeSyncApi();
    final account = await signedInAccount(api);
    await pumpApp(tester, account, const SyncPage());

    await tester.tap(find.widgetWithText(ListTile, 'Change email'));
    await tester.pumpAndSettle();
    await enter(tester, 'New email', ' New@Example.com ');
    await enter(tester, 'Password', 'household1');
    await tapButton(tester, 'Continue');

    expect(api.calls.last, 'changeEmail tok new@example.com household1');
    expect(find.textContaining('sent a code to new@example.com'), findsOne);
    expect(account.session!.email, 'family@example.com');

    await tester.tap(find.text('Send a new code'));
    await tester.pumpAndSettle();
    expect(api.calls.last, 'changeEmail tok new@example.com household1');

    await enter(tester, 'Code from the email', ' k7qm4pzx ');
    await tapButton(tester, 'Confirm email');

    expect(api.calls.last, 'confirmEmail tok new@example.com K7QM4PZX');
    expect(account.session!.email, 'new@example.com');
    expect((await SyncSessionStore().load())!.email, 'new@example.com');
    expect(find.text('Email changed'), findsOneWidget);
    expect(find.text('new@example.com'), findsOneWidget);
  });

  testWidgets('a server without verification changes the email at once', (
    tester,
  ) async {
    final api = FakeSyncApi()..emailCodeExpiresAt = null;
    final account = await signedInAccount(api);
    await pumpApp(tester, account, const SyncPage());

    await tester.tap(find.widgetWithText(ListTile, 'Change email'));
    await tester.pumpAndSettle();
    await enter(tester, 'New email', 'new@example.com');
    await enter(tester, 'Password', 'household1');
    await tapButton(tester, 'Continue');

    expect(account.session!.email, 'new@example.com');
    expect(find.text('Email changed'), findsOneWidget);
  });

  testWidgets('deletes the account with the password and unlinks', (
    tester,
  ) async {
    final api = FakeSyncApi();
    final account = await signedInAccount(api);
    await pumpApp(tester, account, const SyncPage());

    await tester.tap(find.widgetWithText(ListTile, 'Delete household account'));
    await tester.pumpAndSettle();
    expect(find.textContaining("can't be undone"), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'household1');
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();

    expect(api.calls, contains('deleteAccount tok household1'));
    expect(account.session, isNull);
    expect(account.sessionEnd, SyncSessionEnd.accountDeleted);
    expect(await SyncSessionStore().load(), isNull);
    expect(find.textContaining('account was deleted'), findsOneWidget);
  });

  testWidgets('resets a forgotten password and signs in', (tester) async {
    final api = FakeSyncApi();
    final account = await loadedAccount(api);
    await pumpApp(
      tester,
      account,
      SyncSignInPage(serverUrl: serverUrl, info: info()),
    );

    await enter(tester, 'Email', 'family@example.com');
    await tester.tap(find.text('Forgot your password?'));
    await tester.pumpAndSettle();
    // The address typed on the sign-in screen carries over.
    await tapButton(tester, 'Send code');
    expect(api.calls.last, 'requestPasswordReset family@example.com');

    await enter(tester, 'Code from the email', 'K7QM4PZX');
    await enter(tester, 'New password', 'household2');
    await enter(tester, 'Repeat password', 'household2');
    await tapButton(tester, 'Set new password');

    expect(api.calls.sublist(api.calls.length - 2), [
      'confirmPasswordReset family@example.com K7QM4PZX household2',
      'signIn family@example.com household2 Android phone',
    ]);
    expect(account.session?.email, 'family@example.com');
    expect(find.text('Password changed. This device is signed in.'), findsOne);
  });

  testWidgets('a failed sign-in after a reset retries without the code', (
    tester,
  ) async {
    final api = FakeSyncApi();
    final account = await loadedAccount(api);
    await pumpApp(
      tester,
      account,
      SyncSignInPage(serverUrl: serverUrl, info: info()),
    );
    await tester.tap(find.text('Forgot your password?'));
    await tester.pumpAndSettle();
    await enter(tester, 'Email', 'family@example.com');
    await tapButton(tester, 'Send code');
    await enter(tester, 'Code from the email', 'K7QM4PZX');
    await enter(tester, 'New password', 'household2');
    await enter(tester, 'Repeat password', 'household2');

    api.signInFailure = const SyncApiException(
      'device_limit_reached',
      statusCode: 409,
    );
    await tapButton(tester, 'Set new password');
    expect(account.session, isNull);
    expect(find.widgetWithText(FilledButton, 'Sign in'), findsOneWidget);
    expect(find.text('Code from the email'), findsNothing);

    api.signInFailure = null;
    await tapButton(tester, 'Sign in');
    expect(
      api.calls.where((c) => c.startsWith('confirmPasswordReset')),
      hasLength(1),
    );
    expect(account.session, isNotNull);
  });

  testWidgets('hides the reset link when the server has none', (tester) async {
    final account = await loadedAccount(FakeSyncApi());
    await pumpApp(
      tester,
      account,
      SyncSignInPage(serverUrl: serverUrl, info: info(passwordReset: false)),
    );
    expect(find.text('Forgot your password?'), findsNothing);
  });
}

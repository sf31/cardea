import 'dart:convert';

import 'package:barcode_widget/barcode_widget.dart';
import 'package:cardea/data/sync/invitation.dart';
import 'package:cardea/data/sync/sync_api.dart';
import 'package:cardea/data/sync/sync_session.dart';
import 'package:cardea/ui/sync/sync_account.viewmodel.dart';
import 'package:cardea/ui/sync/sync_join_page.dart';
import 'package:cardea/ui/sync/sync_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/sync_fakes.dart';

const otherId = '0d6f1c0e-2c1b-4b6f-8f0a-0d2a7b9b1c33';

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

void main() {
  setUp(resetStorage);

  group('Invitation', () {
    test('round-trips through its link', () {
      final invitation = Invitation(serverUrl: serverUrl, code: 'M4X7KQ2P');
      final link = invitation.toUri().toString();
      expect(
        link,
        'cardea-sync://link?server=https%3A%2F%2Fsync.example.com'
        '&code=M4X7KQ2P',
      );

      final parsed = Invitation.tryParse(' $link ', allowHttp: false)!;
      expect(parsed.serverUrl, serverUrl);
      expect(parsed.code, 'M4X7KQ2P');
    });

    test('accepts the path-and-query form some platforms deliver', () {
      final parsed =
          Invitation.tryParse(
            '/?server=https%3A%2F%2Fsync.example.com&code=m4x7kq2p',
            allowHttp: false,
          )!;
      expect(parsed.serverUrl, serverUrl);
      expect(parsed.code, 'M4X7KQ2P');
    });

    test('rejects other links and unsafe servers', () {
      for (final text in [
        '',
        '/',
        'https://sync.example.com/?server=x&code=y',
        'cardea-sync://other?server=https%3A%2F%2Fa.b&code=M4X7KQ2P',
        'cardea-sync://link?code=M4X7KQ2P',
        'cardea-sync://link?server=https%3A%2F%2Fa.b',
        'cardea-sync://link?server=http%3A%2F%2Fa.b&code=M4X7KQ2P',
      ]) {
        expect(
          Invitation.tryParse(text, allowHttp: false),
          isNull,
          reason: text,
        );
      }
    });
  });

  group('authenticated requests', () {
    test('a revoked session unlinks the device', () async {
      final api = FakeSyncApi();
      final account = await signedInAccount(api);
      api.fail = const SyncApiException('unauthenticated', statusCode: 401);

      await expectLater(
        account.authenticated((api, token) => api.listDevices(token)),
        throwsA(isA<SyncApiException>()),
      );
      expect(account.session, isNull);
      expect(account.sessionEnd, SyncSessionEnd.revoked);
      expect(await SyncSessionStore().load(), isNull);
    });

    test('a deleted account unlinks the device', () async {
      final api = FakeSyncApi();
      final account = await signedInAccount(api);
      api.fail = const SyncApiException('account_deleted', statusCode: 410);

      await expectLater(
        account.authenticated((api, token) => api.listDevices(token)),
        throwsA(isA<SyncApiException>()),
      );
      expect(account.sessionEnd, SyncSessionEnd.accountDeleted);
    });

    test('a wrong password confirmation keeps the session', () async {
      final api = FakeSyncApi();
      final account = await signedInAccount(api);
      api.fail = const SyncApiException('invalid_credentials', statusCode: 401);

      await expectLater(
        account.authenticated(
          (api, token) => api.disconnectOtherDevices(token, password: 'x'),
        ),
        throwsA(isA<SyncApiException>()),
      );
      expect(account.session, isNotNull);
      expect(account.sessionEnd, isNull);
    });

    test('renaming updates the stored device name', () async {
      final api = FakeSyncApi();
      final account = await signedInAccount(api);
      await account.renameDevice('Kitchen tablet');

      expect(api.calls.last, 'renameCurrentDevice tok Kitchen tablet');
      expect(account.session?.deviceName, 'Kitchen tablet');
      expect((await SyncSessionStore().load())?.deviceName, 'Kitchen tablet');
    });
  });

  testWidgets('lists devices and disconnects another with the password', (
    tester,
  ) async {
    final api =
        FakeSyncApi()
          ..devices.add(
            const SyncDevice(
              id: otherId,
              name: 'Kitchen tablet',
              createdAt: 1765400000000,
              lastActiveAt: 1765480000000,
            ),
          );
    final account = await signedInAccount(api);
    await pumpApp(tester, account, const SyncPage());

    expect(find.text('This device'), findsOneWidget);
    expect(find.text('Kitchen tablet'), findsOneWidget);
    expect(find.text('Disconnect all other devices'), findsOneWidget);

    await tester.tap(find.byTooltip('Disconnect'));
    await tester.pumpAndSettle();
    expect(find.text('Disconnect Kitchen tablet?'), findsOneWidget);
    await enter(tester, 'Password', 'household1');
    await tester.tap(find.widgetWithText(FilledButton, 'Disconnect'));
    await tester.pumpAndSettle();

    expect(api.calls, contains('disconnectDevice tok $otherId household1'));
    expect(api.calls.last, 'listDevices tok');
  });

  testWidgets('reports a wrong password without signing out', (tester) async {
    final api = FakeSyncApi();
    final account = await signedInAccount(api);
    await pumpApp(tester, account, const SyncPage());

    api.fail = const SyncApiException('invalid_credentials', statusCode: 401);
    await tester.tap(find.text('Add a device'));
    await tester.pumpAndSettle();
    await enter(tester, 'Password', 'household1');
    await tester.tap(find.text('Create invitation'));
    await tester.pumpAndSettle();

    expect(find.text('The password is incorrect.'), findsOneWidget);
    expect(account.session, isNotNull);
  });

  testWidgets('shows an invitation as a QR code and a copyable link', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    final api = FakeSyncApi();
    final account = await signedInAccount(api);
    await pumpApp(tester, account, const SyncPage());

    await tester.tap(find.text('Add a device'));
    await tester.pumpAndSettle();
    await enter(tester, 'Password', 'household1');
    await tester.tap(find.text('Create invitation'));
    await tester.pumpAndSettle();

    expect(api.calls, contains('createDeviceLink tok household1'));
    const link =
        'cardea-sync://link?server=https%3A%2F%2Fsync.example.com'
        '&code=M4X7KQ2P';
    final qr = tester.widget<BarcodeWidget>(find.byType(BarcodeWidget));
    expect(utf8.decode(qr.data), link);

    await tester.tap(find.text('Copy link'));
    await tester.pumpAndSettle();
    expect(copied, link);
  });

  testWidgets('confirms the server, then joins with the invitation', (
    tester,
  ) async {
    final api = FakeSyncApi();
    final account = await loadedAccount(api);
    await pumpApp(tester, account, const SyncPage());
    await tester.tap(find.text('Turn on sync'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Join a household'));
    await tester.pumpAndSettle();
    expect(find.text('Scan QR code'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text('Paste invitation link'));
    await tester.pumpAndSettle();
    final link = Invitation(serverUrl: serverUrl, code: 'M4X7KQ2P').toUri();
    await tester.enterText(find.byType(TextField), link.toString());
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(
      find.text('Join the household on https://sync.example.com?'),
      findsOne,
    );
    expect(
      find.textContaining('Whoever runs the sync service'),
      findsOneWidget,
    );
    expect(api.calls, ['getInfo', 'getInfo']);

    await enter(tester, 'Device name', 'Kitchen tablet');
    await tester.tap(find.widgetWithText(FilledButton, 'Join'));
    await tester.pumpAndSettle();

    expect(api.calls, contains('claimDeviceLink M4X7KQ2P Kitchen tablet'));
    expect(account.session?.deviceName, 'Kitchen tablet');
    expect(account.session?.email, isNull);
    expect(account.takeRegistration(), isFalse);
    expect(find.text('This device is now connected.'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
  });

  testWidgets('only the official invitation uses the Cardea name', (
    tester,
  ) async {
    final account = await loadedAccount(FakeSyncApi());
    final destination = parseServerUrl('cardea-api.fede.im/v1');
    await pumpApp(
      tester,
      account,
      SyncJoinConfirmPage(
        invitation: Invitation(serverUrl: destination, code: 'M4X7KQ2P'),
      ),
    );
    expect(find.text('Join the household on Cardea?'), findsOneWidget);
    expect(find.textContaining('cardea-api.fede.im'), findsNothing);
    await pumpApp(
      tester,
      account,
      SyncJoinConfirmPage(
        key: UniqueKey(),
        invitation: Invitation(
          serverUrl: destination.resolve('/other'),
          code: 'M4X7KQ2P',
        ),
      ),
    );
    expect(
      find.textContaining('https://cardea-api.fede.im/other'),
      findsOneWidget,
    );
  });

  testWidgets('does not join a second household', (tester) async {
    final api = FakeSyncApi();
    final account = await signedInAccount(api);
    await pumpApp(
      tester,
      account,
      SyncJoinConfirmPage(
        invitation: Invitation(serverUrl: serverUrl, code: 'M4X7KQ2P'),
      ),
    );

    expect(find.textContaining('already connected'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Join'), findsNothing);
  });

  testWidgets('tells the user when the server ended the session', (
    tester,
  ) async {
    final api = FakeSyncApi();
    final account = await signedInAccount(api);
    api.fail = const SyncApiException('account_deleted', statusCode: 410);
    await pumpApp(tester, account, const SyncPage());

    expect(find.textContaining('account was deleted'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.textContaining('account was deleted'), findsNothing);
  });
}

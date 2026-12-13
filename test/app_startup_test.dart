import 'package:cardea/data/models/loyalty_card.model.dart';
import 'package:cardea/data/models/sort_option.model.dart';
import 'package:cardea/data/repositories/loyalty_card.repository.dart';
import 'package:cardea/data/sync/invitation.dart';
import 'package:cardea/main.dart';
import 'package:cardea/ui/home/home_page.dart';
import 'package:cardea/ui/loyalty-card/loyalty_card.viewmodel.dart';
import 'package:cardea/ui/sync/sync_engine.dart';
import 'package:cardea/ui/sync/sync_join_page.dart';
import 'package:cardea/utils/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'helpers/sync_fakes.dart';

class _EmptyWallet extends Fake implements LoyaltyCardRepository {
  @override
  Future<List<LoyaltyCard>> getAll() async => [];

  @override
  Future<SortOption> getSortBy() async => SortOption.alphabetical;
}

void main() {
  final link = Invitation(serverUrl: serverUrl, code: 'TEST').toUri();

  Future<void> start(WidgetTester tester, {String route = '/'}) async {
    resetStorage(prefs: {'earlyAccessAlertShown': true});
    tester.platformDispatcher.defaultRouteNameTestValue = route;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    final account = await loadedAccount(FakeSyncApi());
    addTearDown(account.dispose);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(
            create: (_) => LoyaltyCardViewModel(repository: _EmptyWallet()),
          ),
          ChangeNotifierProvider.value(value: account),
          ChangeNotifierProvider<SyncEngine>(create: (_) => FakeSyncEngine()),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  void expectHome(WidgetTester tester) {
    expect(find.byType(MyHomePage), findsOneWidget);
    expect(find.byType(SyncJoinConfirmPage), findsNothing);
    expect(Navigator.canPop(tester.element(find.byType(MyHomePage))), isFalse);
  }

  Future<void> checkInvitation(WidgetTester tester) async {
    final page = tester.widget<SyncJoinConfirmPage>(
      find.byType(SyncJoinConfirmPage),
    );
    expect(page.invitation.toUri(), link);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expectHome(tester);
  }

  testWidgets('normal startup opens only home', (tester) async {
    await start(tester);
    expectHome(tester);
  });

  for (final route in [link.toString(), '/?${link.query}']) {
    testWidgets('cold start opens one invitation over home for $route', (
      tester,
    ) async {
      await start(tester, route: route);
      await checkInvitation(tester);
    });
  }

  testWidgets('an invitation delivered while running opens once', (
    tester,
  ) async {
    await start(tester);
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.navigation.name,
      SystemChannels.navigation.codec.encodeMethodCall(
        MethodCall('pushRouteInformation', {'location': link.toString()}),
      ),
      null,
    );
    await tester.pumpAndSettle();
    await checkInvitation(tester);
  });
}

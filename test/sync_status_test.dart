import 'package:cardea/data/models/shopping_item.model.dart';
import 'package:cardea/data/repositories/loyalty_card.repository.dart';
import 'package:cardea/data/repositories/shopping_item.repository.dart';
import 'package:cardea/data/sync/sync_models.dart';
import 'package:cardea/l10n/app_localizations.dart';
import 'package:cardea/ui/loyalty-card/loyalty_card.viewmodel.dart';
import 'package:cardea/ui/shopping-list/shopping_item.viewmodel.dart';
import 'package:cardea/ui/sync/sync_account.viewmodel.dart';
import 'package:cardea/ui/sync/sync_engine.dart';
import 'package:cardea/ui/sync/sync_status.dart';
import 'package:cardea/data/models/sort_option.model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'helpers/sync_fakes.dart';

const breadId = 'bc13730f-905f-4547-bf5d-13eceab660fe';

class MemoryItems implements ShoppingItemRepository {
  @override
  Future<List<ShoppingItem>> getAll() async => [
    ShoppingItem(id: breadId, name: 'Bread'),
  ];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MemoryCards implements LoyaltyCardRepository {
  @override
  Future<List<Never>> getAll() async => [];
  @override
  Future<SortOption> getSortBy() async => SortOption.alphabetical;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(resetStorage);

  Future<FakeSyncEngine> show(WidgetTester tester, {bool linked = true}) async {
    final account = await loadedAccount(FakeSyncApi());
    if (linked) {
      await account.signedIn(
        serverUrl: serverUrl,
        grant: grant,
        deviceName: 'Phone',
      );
    }
    final engine = FakeSyncEngine();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<SyncAccountViewModel>.value(value: account),
          ChangeNotifierProvider<SyncEngine>.value(value: engine),
          ChangeNotifierProvider(
            create: (_) => LoyaltyCardViewModel(repository: MemoryCards()),
          ),
          ChangeNotifierProvider(
            create: (_) => ShoppingItemViewModel(repository: MemoryItems()),
          ),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(child: SyncRefusedList()),
            bottomNavigationBar: SyncStatusStrip(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return engine;
  }

  testWidgets('the strip stays hidden when sync is fine or off', (
    tester,
  ) async {
    await show(tester);
    expect(find.byType(InkWell), findsNothing);

    await show(tester, linked: false);
    expect(find.byType(InkWell), findsNothing);
  });

  testWidgets('the strip reports offline and refused changes', (tester) async {
    final engine = await show(tester);

    engine
      ..status = SyncStatus.offline
      ..notifyListeners();
    await tester.pump();
    expect(find.text('Offline: changes will sync later'), findsOneWidget);

    engine
      ..status = SyncStatus.upToDate
      ..refused = const [(SyncEntity.item, breadId, 'storage_limit_reached')]
      ..notifyListeners();
    // The item list loads when the refused list first needs it.
    await tester.pumpAndSettle();
    expect(find.text("Some changes weren't synced"), findsOneWidget);
    expect(find.text('Bread'), findsOneWidget);
    expect(
      find.text('The household has reached its limit of cards and items.'),
      findsOneWidget,
    );
    expect(find.text('Use household version'), findsOneWidget);
  });
}

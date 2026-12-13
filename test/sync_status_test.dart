import 'package:cardea/data/sync/sync_models.dart';
import 'package:cardea/l10n/app_localizations.dart';
import 'package:cardea/ui/sync/sync_account.viewmodel.dart';
import 'package:cardea/ui/sync/sync_engine.dart';
import 'package:cardea/ui/sync/sync_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'helpers/sync_fakes.dart';

const breadId = 'bc13730f-905f-4547-bf5d-13eceab660fe';

const creation = RefusedChange(
  entity: SyncEntity.item,
  id: breadId,
  editId: '1',
  fields: {'name': 'Bread', 'completedAt': null},
  household: null,
  code: 'storage_limit_reached',
);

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
      ..refused = const [creation]
      ..notifyListeners();
    await tester.pumpAndSettle();
    expect(find.text("Some changes weren't synced"), findsOneWidget);
    expect(find.text('Bread'), findsOneWidget);
    expect(find.textContaining('The household is full.'), findsOneWidget);
    expect(find.text('Delete local copy'), findsOneWidget);
    expect(find.text('Restore household version'), findsNothing);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(engine.resolutions, [(creation, true)]);
  });

  testWidgets('deleting the only copy requires explicit confirmation', (
    tester,
  ) async {
    final engine = await show(tester);
    engine
      ..refused = const [creation]
      ..notifyListeners();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete local copy'));
    await tester.pumpAndSettle();
    expect(find.textContaining('the only copy'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(engine.resolutions, isEmpty);
    await tester.tap(find.text('Delete local copy'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete local copy'));
    await tester.pumpAndSettle();
    expect(engine.resolutions, [(creation, false)]);
  });

  testWidgets(
    'a long name cannot hide the warning or confirmation on a small phone',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 550));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final engine = await show(tester);
      engine
        ..refused = [
          RefusedChange(
            entity: SyncEntity.card,
            id: breadId,
            editId: '3',
            fields: {'name': 'Long name ' * 35},
            household: null,
            code: 'payload_too_large',
          ),
        ]
        ..notifyListeners();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Delete local copy'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete local copy'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('the only copy').hitTestable(at: Alignment.topLeft),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(FilledButton, 'Delete local copy').hitTestable(),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(engine.resolutions, isEmpty);
    },
  );

  for (final deletion in [false, true]) {
    testWidgets(
      'confirm restoring a refused ${deletion ? 'deletion' : 'edit'}',
      (tester) async {
        final change = RefusedChange(
          entity: SyncEntity.item,
          id: breadId,
          editId: '2',
          fields: deletion ? null : {'name': 'Rye'},
          household: const {'name': 'Bread', 'completedAt': null},
          code: 'invalid_request',
        );
        final engine = await show(tester);
        engine
          ..refused = [change]
          ..notifyListeners();
        await tester.pumpAndSettle();
        expect(find.text(deletion ? 'Bread' : 'Rye'), findsOneWidget);
        expect(find.text('Delete local copy'), findsNothing);
        await tester.tap(find.text(deletion ? 'Retry deletion' : 'Retry'));
        await tester.pumpAndSettle();
        expect(engine.resolutions, [(change, true)]);
        await tester.tap(find.text('Restore household version'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining(
            deletion ? 'Cancel the deletion' : 'lose your unsynced changes',
          ),
          findsOneWidget,
        );
        expect(engine.resolutions, hasLength(1));
        engine.resolutionSucceeds = false;
        await tester.tap(
          find.widgetWithText(FilledButton, 'Restore household version'),
        );
        await tester.pumpAndSettle();
        expect(engine.resolutions.last, (change, false));
        expect(
          find.text('This entry changed. Review it again.'),
          findsOneWidget,
        );
      },
    );
  }
}

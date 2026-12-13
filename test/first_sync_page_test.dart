import 'package:cardea/data/sync/sync_models.dart';
import 'package:cardea/l10n/app_localizations.dart';
import 'package:cardea/ui/sync/first_sync_page.dart';
import 'package:cardea/ui/sync/sync_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'helpers/sync_fakes.dart';

EntityFields item(String name, {int? completedAt}) => {
  'name': name,
  'completedAt': completedAt,
};

EntityFields card(String name, String barcode) => {
  'name': name,
  'barcode': barcode,
  'barcodeFormat': 'ean13',
  'color': 0xFF000000,
};

Future<FakeSyncEngine> showPage(
  WidgetTester tester, {
  Set<SyncEntity> imports = const {},
  bool emptyList = false,
}) async {
  // Tall enough that the whole choice list is built.
  await tester.binding.setSurfaceSize(const Size(800, 2400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final engine =
      FakeSyncEngine()
        ..imports = imports
        ..household = SyncSnapshot(
          revision: 3,
          cards: {'hCoop': card('Coop', '1'), 'hConad': card('Conad', '2')},
          items: emptyList ? {} : {'hMilk': item('Milk', completedAt: 5)},
        )
        ..local = {
          SyncEntity.card: {
            'lCoop': card('Coop', '1'),
            'lConad': card('Conad', '9'),
          },
          SyncEntity.item: {'lMilk': item('milk'), 'lBread': item('Bread')},
        };
  await tester.pumpWidget(
    ChangeNotifierProvider<SyncEngine>.value(
      value: engine,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder:
              (context) => Scaffold(
                body: TextButton(
                  onPressed:
                      () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const FirstSyncPage(),
                        ),
                      ),
                  child: const Text('open'),
                ),
              ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return engine;
}

Future<void> tapContinue(WidgetTester tester) async {
  final button = find.widgetWithText(FilledButton, 'Continue');
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'an empty household list requires a choice and confirms removal',
    (tester) async {
      final engine = await showPage(tester, emptyList: true);
      expect(find.textContaining('previously deleted'), findsOneWidget);
      expect(
        find.text('On this device: 2 · In the household: 0'),
        findsOneWidget,
      );
      await tester.tap(find.text('Add mine too'));
      await tester.pumpAndSettle();
      final button = find.widgetWithText(FilledButton, 'Continue');
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      await tester.tap(find.text('Use household data').last);
      await tester.pumpAndSettle();
      await tapContinue(tester);
      expect(find.textContaining('0 cards and 2 items'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(engine.completedPlans, isNull);
      await tester.tap(find.text('Merge').last);
      await tester.pumpAndSettle();
      await tapContinue(tester);
      expect(engine.completedPlans![SyncEntity.item]!.import, {
        'lMilk',
        'lBread',
      });
    },
  );

  testWidgets('partial import offers only the selected collection', (
    tester,
  ) async {
    final engine = await showPage(tester, imports: {SyncEntity.item});
    expect(find.text('Loyalty Cards'), findsNothing);
    expect(find.text('Shopping List'), findsOneWidget);
    await tapContinue(tester);
    expect(engine.completedPlans!.keys, [SyncEntity.item]);
  });

  testWidgets('merges after every similar card is decided', (tester) async {
    final engine = await showPage(tester);

    expect(find.text('On this device: 2 · In the household: 2'), findsOne);
    expect(find.text('On this device: 2 · In the household: 1'), findsOne);
    expect(find.textContaining('Looks like this household card'), findsOne);
    final continueButton = find.widgetWithText(FilledButton, 'Continue');
    expect(tester.widget<FilledButton>(continueButton).onPressed, isNull);

    await tester.tap(find.text('Discard mine'));
    await tester.pumpAndSettle();
    await tapContinue(tester);

    // Discarding a card removes it from this device: confirm first.
    expect(find.text('Remove data from this device?'), findsOne);
    expect(find.textContaining('1 cards and 0 items'), findsOne);
    await tester.tap(find.text('Remove and continue'));
    await tester.pumpAndSettle();

    final plans = engine.completedPlans!;
    expect(plans[SyncEntity.card]!.keep, {'lCoop': 'hCoop'});
    expect(plans[SyncEntity.card]!.import, isEmpty);
    expect(plans[SyncEntity.item]!.keep, {'lMilk': 'hMilk'});
    expect(plans[SyncEntity.item]!.import, {'lBread'});
    expect(plans[SyncEntity.item]!.edits, {
      'hMilk': {'completedAt': null},
    });
    expect(find.byType(FirstSyncPage), findsNothing);
  });

  testWidgets('using household data confirms local removal', (tester) async {
    final engine = await showPage(tester);

    await tester.tap(find.text('Use household data').first);
    await tester.tap(find.text('Use household data').last);
    await tester.pumpAndSettle();
    await tapContinue(tester);

    expect(find.textContaining('1 cards and 1 items'), findsOne);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(engine.completedPlans, isNull);
    expect(find.byType(FirstSyncPage), findsOne);

    await tapContinue(tester);
    await tester.tap(find.text('Remove and continue'));
    await tester.pumpAndSettle();
    final plans = engine.completedPlans!;
    expect(plans[SyncEntity.card]!.import, isEmpty);
    expect(plans[SyncEntity.item]!.import, isEmpty);
    expect(plans[SyncEntity.item]!.edits, isEmpty);
  });

  testWidgets('adding a similar card needs no removal confirmation', (
    tester,
  ) async {
    final engine = await showPage(tester);

    await tester.tap(find.text('Add mine too'));
    await tester.pumpAndSettle();
    await tapContinue(tester);

    expect(find.text('Remove data from this device?'), findsNothing);
    expect(engine.completedPlans![SyncEntity.card]!.import, {'lConad'});
    expect(
      engine.completedPlans![SyncEntity.card]!.removed(['lCoop', 'lConad']),
      isEmpty,
    );
  });
}

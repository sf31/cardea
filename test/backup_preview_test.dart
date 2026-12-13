import 'package:cardea/data/models/backup_data.model.dart';
import 'package:cardea/data/models/shopping_item.model.dart';
import 'package:cardea/data/sync/sync_models.dart';
import 'package:cardea/l10n/app_localizations.dart';
import 'package:cardea/ui/settings/widgets/import_export_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('empty sections require opt-in and warnings follow selection', (
    tester,
  ) async {
    BackupData? selection;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder:
              (context) => Scaffold(
                body: TextButton(
                  onPressed: () async {
                    selection = await showDialog<BackupData>(
                      context: context,
                      builder:
                          (_) => BackupPreview(
                            backup: BackupData(
                              loyaltyCards: [],
                              shoppingItems: [
                                ShoppingItem(id: '1', name: 'Milk'),
                              ],
                            ),
                            linked: true,
                            unsent: const {SyncEntity.card},
                          ),
                    );
                  },
                  child: const Text('Preview'),
                ),
              ),
        ),
      ),
    );
    Future<void> tap(String label) async {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    await tap('Preview');
    expect(find.text('Loyalty Cards: 0'), findsOneWidget);
    expect(find.text('Shopping List: 1'), findsOneWidget);
    expect(find.textContaining('Unsynced changes'), findsNothing);
    await tap('Shopping List: 1');
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    await tap('Loyalty Cards: 0');
    expect(find.textContaining('Unsynced changes'), findsOneWidget);
    await tap('Cancel');
    expect(selection, isNull);
    await tap('Preview');
    await tap('Import');
    expect(selection!.loyaltyCards, isNull);
    expect(selection!.shoppingItems!.single.name, 'Milk');
  });
}

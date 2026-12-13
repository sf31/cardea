import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/models/backup_data.model.dart';
import '../../../data/sync/sync_models.dart';
import '../../../l10n/app_localizations.dart';
import '../../loyalty-card/loyalty_card.viewmodel.dart';
import '../../shopping-list/shopping_item.viewmodel.dart';
import '../../sync/sync_engine.dart';

class ImportExportData extends StatefulWidget {
  const ImportExportData({super.key});

  @override
  State<ImportExportData> createState() => _ImportExportDataState();
}

class _ImportExportDataState extends State<ImportExportData> {
  bool exportCardList = true;
  bool exportShoppingList = true;
  bool isExporting = false;
  bool exportSuccess = false;
  bool exportFailed = false;

  bool isImporting = false;
  String? importSuccess;
  bool importFailed = false;

  bool get _isBusy => isExporting || isImporting;

  Future<void> saveJsonToFile() async {
    final loyaltyCardVm = Provider.of<LoyaltyCardViewModel>(
      context,
      listen: false,
    );
    final shoppingItemVm = Provider.of<ShoppingItemViewModel>(
      context,
      listen: false,
    );
    if (_isBusy || !loyaltyCardVm.isReady || !shoppingItemVm.isReady) return;

    try {
      setState(() {
        exportFailed = false;
        exportSuccess = false;
        isExporting = true;
      });

      final loyaltyCardList = loyaltyCardVm.cardList;
      final shoppingList = shoppingItemVm.allItems;

      final json =
          BackupData(
            loyaltyCards: exportCardList ? loyaltyCardList.toList() : null,
            shoppingItems: exportShoppingList ? shoppingList.toList() : null,
          ).toJson();
      final timestamp = DateTime.now().toIso8601String();
      final filename = 'cardea_export_$timestamp.json';
      final jsonBytes = utf8.encode(json);
      final savePath = await FilePicker.platform.saveFile(
        dialogTitle: 'Save export file',
        fileName: filename,
        type: FileType.custom,
        allowedExtensions: ['json'],
        bytes: jsonBytes,
      );
      if (!mounted) return;

      // A null path means the user cancelled the save dialog.
      setState(() {
        isExporting = false;
        exportSuccess = savePath != null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        exportFailed = true;
        isExporting = false;
        exportSuccess = false;
      });
    }
  }

  Future<void> importFromJson() async {
    final l10n = AppLocalizations.of(context)!;
    final cardVm = Provider.of<LoyaltyCardViewModel>(context, listen: false);
    final shoppingVm = Provider.of<ShoppingItemViewModel>(
      context,
      listen: false,
    );
    if (_isBusy || !cardVm.isReady || !shoppingVm.isReady) return;

    try {
      setState(() {
        isImporting = true;
        importFailed = false;
        importSuccess = null;
      });

      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (!mounted) return;

      if (result == null || result.files.single.path == null) {
        setState(() => isImporting = false);
        return;
      }

      final backup = BackupData.fromJson(
        await File(result.files.single.path!).readAsString(),
      );
      if (!mounted) return;
      final engine = context.read<SyncEngine>();
      final imported = await engine.importBackup((linked, unsent) async {
        if (!mounted) return null;
        return showDialog<BackupData>(
          context: context,
          builder:
              (_) =>
                  BackupPreview(backup: backup, linked: linked, unsent: unsent),
        );
      });
      if (!mounted) return;
      setState(() {
        isImporting = false;
        if (imported) {
          importSuccess =
              engine.account.session == null
                  ? l10n.settingsImportSuccess
                  : l10n.settingsImportPending;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        isImporting = false;
        importSuccess = null;
        importFailed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cardVm = context.watch<LoyaltyCardViewModel>();
    final shoppingVm = context.watch<ShoppingItemViewModel>();
    final dataReady = cardVm.isReady && shoppingVm.isReady;
    final loadFailed = cardVm.loadFailed || shoppingVm.loadFailed;
    final canOperate = dataReady && !_isBusy;
    final colorScheme = Theme.of(context).colorScheme;

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          TabBar(
            tabs: [
              Tab(text: l10n?.settingsExportLabel ?? ''),
              Tab(text: l10n?.settingsImportLabel ?? ''),
            ],
          ),
          if (!dataReady)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Text(
                loadFailed
                    ? l10n?.dataLoadError ?? ''
                    : l10n?.dataLoadingLabel ?? '',
                textAlign: TextAlign.center,
              ),
            ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: TabBarView(
                children: [
                  Column(
                    children: [
                      CheckboxListTile(
                        value: exportCardList,
                        title: Text(l10n?.loyaltyCardsLabel ?? ''),
                        onChanged:
                            canOperate
                                ? (value) {
                                  setState(() {
                                    exportCardList = value ?? false;
                                  });
                                }
                                : null,
                      ),
                      CheckboxListTile(
                        value: exportShoppingList,
                        title: Text(l10n?.shoppingListLabel ?? ''),
                        onChanged:
                            canOperate
                                ? (value) {
                                  setState(() {
                                    exportShoppingList = value ?? false;
                                  });
                                }
                                : null,
                      ),
                      Column(
                        spacing: 20,
                        children: [
                          FilledButton(
                            onPressed:
                                canOperate &&
                                        (exportCardList || exportShoppingList)
                                    ? saveJsonToFile
                                    : null,
                            child:
                                isExporting
                                    ? Text(l10n?.settingsExportInProgress ?? '')
                                    : Text(l10n?.settingsExportBtn ?? ''),
                          ),
                          if (exportSuccess)
                            Text(
                              textAlign: TextAlign.center,
                              l10n?.settingsExportSuccess ?? '',
                              style: TextStyle(color: colorScheme.primary),
                            ),
                          if (exportFailed)
                            Text(
                              l10n?.settingsExportError ?? '',
                              style: TextStyle(color: colorScheme.error),
                            ),
                        ],
                      ),
                    ],
                  ),
                  ListView(
                    children: [
                      FilledButton(
                        onPressed: canOperate ? importFromJson : null,
                        child:
                            isImporting
                                ? Text(l10n?.settingsImportInProgress ?? '')
                                : Text(l10n?.settingsImportBtn ?? ''),
                      ),
                      if (importFailed)
                        Text(
                          l10n?.settingsImportError ?? '',
                          style: TextStyle(color: colorScheme.error),
                        ),
                      if (importSuccess != null)
                        Text(
                          importSuccess!,
                          style: TextStyle(color: colorScheme.primary),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Legacy exports used an empty list for an omitted collection. Clearing
/// a collection therefore always requires an explicit selection.
class BackupPreview extends StatefulWidget {
  const BackupPreview({
    super.key,
    required this.backup,
    required this.linked,
    required this.unsent,
  });

  final BackupData backup;
  final bool linked;
  final Set<SyncEntity> unsent;

  @override
  State<BackupPreview> createState() => _BackupPreviewState();
}

class _BackupPreviewState extends State<BackupPreview> {
  late final selected = {
    if (widget.backup.loyaltyCards?.isNotEmpty == true) SyncEntity.card,
    if (widget.backup.shoppingItems?.isNotEmpty == true) SyncEntity.item,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final backup = widget.backup;
    final colors = Theme.of(context).colorScheme;
    Widget option(SyncEntity entity, String label, int count) =>
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('$label: $count'),
          value: selected.contains(entity),
          onChanged:
              (value) => setState(() {
                if (value == true) {
                  selected.add(entity);
                } else {
                  selected.remove(entity);
                }
              }),
        );

    return AlertDialog(
      scrollable: true,
      title: Text(l10n.settingsImportConfirmTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.settingsImportConfirmBody),
          if (backup.loyaltyCards case final cards?)
            option(SyncEntity.card, l10n.loyaltyCardsLabel, cards.length),
          if (backup.shoppingItems case final items?)
            option(SyncEntity.item, l10n.shoppingListLabel, items.length),
          if (selected.any(widget.unsent.contains))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                l10n.settingsImportUnsent,
                style: TextStyle(color: colors.error),
              ),
            ),
          if (widget.linked) Text(l10n.settingsImportConfirmSyncedBody),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancelBtnLabel),
        ),
        FilledButton(
          onPressed:
              selected.isEmpty
                  ? null
                  : () => Navigator.pop(
                    context,
                    BackupData(
                      loyaltyCards:
                          selected.contains(SyncEntity.card)
                              ? backup.loyaltyCards
                              : null,
                      shoppingItems:
                          selected.contains(SyncEntity.item)
                              ? backup.shoppingItems
                              : null,
                    ),
                  ),
          child: Text(l10n.settingsImportConfirmAction),
        ),
      ],
    );
  }
}

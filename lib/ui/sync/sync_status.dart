import 'package:cardea/data/sync/sync_models.dart';
import 'package:cardea/l10n/app_localizations.dart';
import 'package:cardea/ui/loyalty-card/loyalty_card.viewmodel.dart';
import 'package:cardea/ui/shopping-list/shopping_item.viewmodel.dart';
import 'package:cardea/ui/sync/sync_account.viewmodel.dart';
import 'package:cardea/ui/sync/sync_engine.dart';
import 'package:cardea/ui/sync/sync_page.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

String syncStatusText(AppLocalizations l10n, SyncStatus status) =>
    switch (status) {
      SyncStatus.off => l10n.syncStatusPaused,
      SyncStatus.connecting => l10n.syncStatusConnecting,
      SyncStatus.upToDate => l10n.syncStatusUpToDate,
      SyncStatus.offline => l10n.syncStatusOffline,
      SyncStatus.needsChoice => l10n.syncStatusNeedsChoice,
      SyncStatus.incompatible => l10n.syncServerIncompatible,
    };

IconData syncStatusIcon(SyncStatus status) => switch (status) {
  SyncStatus.upToDate => Icons.cloud_done_outlined,
  SyncStatus.connecting || SyncStatus.off => Icons.cloud_sync_outlined,
  SyncStatus.offline => Icons.cloud_off_outlined,
  SyncStatus.needsChoice || SyncStatus.incompatible => Icons.error_outline,
};

/// A line above the navigation bar when sync needs attention.
class SyncStatusStrip extends StatelessWidget {
  const SyncStatusStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final linked = context.watch<SyncAccountViewModel>().session != null;
    final engine = context.watch<SyncEngine>();
    if (!linked) return const SizedBox.shrink();

    final String? message;
    if (engine.status == SyncStatus.needsChoice ||
        engine.status == SyncStatus.incompatible) {
      message = l10n.syncStripAttention;
    } else if (engine.refused.isNotEmpty) {
      message = l10n.syncStripRefused;
    } else if (engine.status == SyncStatus.offline) {
      message = l10n.syncStripOffline;
    } else {
      message = null;
    }
    if (message == null) return const SizedBox.shrink();

    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.secondaryContainer,
      child: InkWell(
        onTap: () => Navigator.of(context).push(SyncPage.route()),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Icon(
                engine.refused.isNotEmpty &&
                        engine.status == SyncStatus.upToDate
                    ? Icons.sync_problem
                    : syncStatusIcon(engine.status),
                size: 18,
                color: colors.onSecondaryContainer,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(color: colors.onSecondaryContainer),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Changes the household refused, with retry and discard.
class SyncRefusedList extends StatelessWidget {
  const SyncRefusedList({super.key});

  String _reason(AppLocalizations l10n, String? code) => switch (code) {
    'storage_limit_reached' => l10n.syncRefusedLimit,
    'payload_too_large' => l10n.syncRefusedTooLarge,
    _ => l10n.syncRefusedInvalid,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final engine = context.watch<SyncEngine>();
    if (engine.refused.isEmpty) return const SizedBox.shrink();
    final cards = context.watch<LoyaltyCardViewModel>().cardList;
    final items = context.watch<ShoppingItemViewModel>().allItems;

    String nameOf(SyncEntity entity, String id) {
      final names = switch (entity) {
        SyncEntity.card => {
          for (final card in cards) card.id.toLowerCase(): card.name,
        },
        SyncEntity.item => {
          for (final item in items) item.id.toLowerCase(): item.name,
        },
      };
      return names[id] ?? l10n.syncDeletedEntry;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          leading: Icon(
            Icons.sync_problem,
            color: Theme.of(context).colorScheme.error,
          ),
          title: Text(l10n.syncRefusedTitle),
          subtitle: Text(l10n.syncRefusedBody),
        ),
        for (final (entity, id, code) in engine.refused)
          ListTile(
            title: Text(nameOf(entity, id)),
            subtitle: Text(_reason(l10n, code)),
            trailing: Wrap(
              children: [
                TextButton(
                  onPressed: () => engine.retryRefused(entity, id),
                  child: Text(l10n.retryBtnLabel),
                ),
                TextButton(
                  onPressed: () => engine.discardRefused(entity, id),
                  child: Text(l10n.syncDiscardBtn),
                ),
              ],
            ),
          ),
        const Divider(),
      ],
    );
  }
}

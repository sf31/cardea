import 'package:cardea/data/sync/sync_models.dart';
import 'package:cardea/l10n/app_localizations.dart';
import 'package:cardea/ui/shared/feedback.dart';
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
      SyncStatus.syncing => l10n.syncStatusSyncing,
      SyncStatus.refused => l10n.syncStripRefused,
      SyncStatus.offline => l10n.syncStatusOffline,
      SyncStatus.needsChoice => l10n.syncStatusNeedsChoice,
      SyncStatus.incompatible => l10n.syncServerIncompatible,
    };

IconData syncStatusIcon(SyncStatus status) => switch (status) {
  SyncStatus.upToDate => Icons.cloud_done_outlined,
  SyncStatus.refused => Icons.sync_problem,
  SyncStatus.connecting ||
  SyncStatus.syncing ||
  SyncStatus.off => Icons.cloud_sync_outlined,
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
                syncStatusIcon(engine.status),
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
    RefusedChange.householdDeleted => l10n.syncRefusedRemoved,
    'storage_limit_reached' => l10n.syncRefusedLimit,
    'payload_too_large' => l10n.syncRefusedTooLarge,
    _ => l10n.syncRefusedInvalid,
  };

  Future<void> _resolve(
    BuildContext context,
    RefusedChange change, {
    required bool retry,
  }) async {
    final engine = context.read<SyncEngine>();
    final l10n = AppLocalizations.of(context)!;
    if (!retry) {
      final confirmed = await confirmAction(
        context,
        title: _discardLabel(l10n, change),
        body: [
          if (change.household != null)
            change.isDeletion ? l10n.syncUndoDeletionBody : l10n.syncRestoreBody
          else
            change.isDeletion ? l10n.syncDismissBody : l10n.syncDeleteLocalBody,
          change.name ?? l10n.syncDeletedEntry,
        ].join('\n\n'),
        confirmLabel: _discardLabel(l10n, change),
      );
      if (!confirmed || !context.mounted) return;
    }
    try {
      final resolved = await engine.resolveRefused(change, retry: retry);
      if (!resolved && context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.syncRefusedChanged)));
      }
    } catch (_) {
      if (context.mounted) showPersistenceError(context);
    }
  }

  String _discardLabel(AppLocalizations l10n, RefusedChange change) {
    if (change.household != null) return l10n.syncDiscardBtn;
    return change.isDeletion ? l10n.syncDismissBtn : l10n.syncDeleteLocalBtn;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final changes = context.watch<SyncEngine>().refused;
    if (changes.isEmpty) return const SizedBox.shrink();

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
        for (final change in changes)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  change.name ?? l10n.syncDeletedEntry,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  change.isDeletion
                      ? change.household == null
                          ? l10n.syncDismissBody
                          : l10n.syncRefusedDeletion
                      : _reason(l10n, change.code),
                ),
                Wrap(
                  children: [
                    if (change.canRetry)
                      TextButton(
                        onPressed: () => _resolve(context, change, retry: true),
                        child: Text(
                          change.isDeletion
                              ? l10n.syncRetryDeletion
                              : l10n.retryBtnLabel,
                        ),
                      ),
                    TextButton(
                      onPressed: () => _resolve(context, change, retry: false),
                      child: Text(_discardLabel(l10n, change)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        const Divider(),
      ],
    );
  }
}

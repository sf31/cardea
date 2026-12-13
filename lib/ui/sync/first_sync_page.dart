import 'package:cardea/data/sync/first_sync.dart';
import 'package:cardea/data/sync/sync_api.dart';
import 'package:cardea/data/sync/sync_models.dart';
import 'package:cardea/l10n/app_localizations.dart';
import 'package:cardea/ui/loyalty-card/loyalty_card.viewmodel.dart';
import 'package:cardea/ui/loyalty-card/widgets/loyalty-card-manager/loyalty_card_manager.dart';
import 'package:cardea/ui/shared/feedback.dart';
import 'package:cardea/ui/sync/sync_engine.dart';
import 'package:cardea/ui/sync/sync_forms.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Asks how to combine this device's data with the household's when both
/// have some. Nothing changes until the user confirms.
class FirstSyncPage extends StatefulWidget {
  const FirstSyncPage({super.key});

  @override
  State<FirstSyncPage> createState() => _FirstSyncPageState();
}

class _FirstSyncPageState extends State<FirstSyncPage> {
  SyncSnapshot? _household;
  Map<SyncEntity, Map<String, EntityFields>> _local = const {};
  CardAnalysis? _cards;
  final _choices = <SyncEntity, FirstSyncChoice>{};
  final _decisions = <String, ConflictDecision>{};
  String? _error;
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final engine = context.read<SyncEngine>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final household = await engine.householdData();
      await _readLocal(household);
      if (mounted) setState(() => _household = household);
    } on SyncApiException catch (error) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      setState(() => _error = syncErrorMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _readLocal(SyncSnapshot household) async {
    final store = context.read<SyncEngine>().store;
    final local = {
      for (final entity in SyncEntity.values)
        entity: await store.localEntities(entity),
    };
    final cards = analyzeCards(local[SyncEntity.card]!, household.cards);
    if (!mounted) return;
    setState(() {
      _local = local;
      _cards = cards;
      for (final entity in _needingChoice(household)) {
        _choices.putIfAbsent(entity, () => FirstSyncChoice.merge);
      }
      _decisions.removeWhere(
        (id, _) => !cards.conflicts.any((c) => c.localId == id),
      );
    });
  }

  /// Collections where both sides have data.
  List<SyncEntity> _needingChoice(SyncSnapshot household) => [
    for (final entity in SyncEntity.values)
      if ((_local[entity]?.isNotEmpty ?? false) &&
          household.of(entity).isNotEmpty)
        entity,
  ];

  Map<SyncEntity, FirstSyncPlan> _plans(SyncSnapshot household) {
    final plans = <SyncEntity, FirstSyncPlan>{};
    for (final entity in SyncEntity.values) {
      final local = _local[entity]!;
      final choice = _choices[entity];
      if (household.of(entity).isEmpty) {
        plans[entity] = FirstSyncPlan.uploadAll(local.keys);
      } else if (choice != null) {
        plans[entity] = switch (entity) {
          SyncEntity.item => planItems(local, household.items, choice),
          SyncEntity.card => planCards(_cards!, choice, _decisions),
        };
      }
    }
    return plans;
  }

  bool get _undecided =>
      _choices[SyncEntity.card] == FirstSyncChoice.merge &&
      _cards!.conflicts.any((c) => !_decisions.containsKey(c.localId));

  Future<void> _editCard(String id) async {
    final household = _household!;
    final cardVm = context.read<LoyaltyCardViewModel>();
    final card = cardVm.cardList.where((card) => card.id == id).firstOrNull;
    if (card == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => LoyaltyCardManager(card: card)),
    );
    if (!mounted) return;
    _decisions[id] = ConflictDecision.add;
    await _readLocal(household);
  }

  Future<void> _confirm() async {
    final household = _household!;
    final l10n = AppLocalizations.of(context)!;
    final engine = context.read<SyncEngine>();
    final navigator = Navigator.of(context);
    final plans = _plans(household);

    int removed(SyncEntity entity) =>
        (plans[entity] ?? const FirstSyncPlan())
            .removed(_local[entity]!.keys)
            .length;
    final cards = removed(SyncEntity.card);
    final items = removed(SyncEntity.item);
    if (cards + items > 0) {
      final confirmed = await confirmAction(
        context,
        title: l10n.firstSyncRemoveTitle,
        body: l10n.firstSyncRemoveBody(cards, items),
        confirmLabel: l10n.firstSyncRemoveBtn,
      );
      if (!confirmed || !mounted) return;
    }

    setState(() => _busy = true);
    await engine.completeFirstSync(household, plans);
    if (mounted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final household = _household;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.firstSyncTitle)),
      body:
          household == null
              ? Center(
                child:
                    _busy
                        ? const CircularProgressIndicator()
                        : Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SyncErrorText(_error),
                              const SizedBox(height: 16),
                              OutlinedButton(
                                onPressed: _load,
                                child: Text(l10n.retryBtnLabel),
                              ),
                            ],
                          ),
                        ),
              )
              : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(l10n.firstSyncBody),
                  for (final entity in _needingChoice(household))
                    _collection(context, entity, household),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _busy || _undecided ? null : _confirm,
                    child: Text(l10n.syncContinueBtn),
                  ),
                  if (_undecided)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        l10n.firstSyncDecideCards,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                ],
              ),
    );
  }

  Widget _collection(
    BuildContext context,
    SyncEntity entity,
    SyncSnapshot household,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final isCards = entity == SyncEntity.card;
    final choice = _choices[entity];
    void choose(FirstSyncChoice? value) {
      if (value != null) setState(() => _choices[entity] = value);
    }

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isCards ? l10n.loyaltyCardsLabel : l10n.shoppingListLabel,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(
            l10n.firstSyncCounts(
              _local[entity]!.length,
              household.of(entity).length,
            ),
          ),
          RadioGroup<FirstSyncChoice>(
            groupValue: choice,
            onChanged: choose,
            child: Column(
              children: [
                RadioListTile<FirstSyncChoice>(
                  value: FirstSyncChoice.merge,
                  title: Text(l10n.firstSyncMerge),
                  subtitle: Text(
                    isCards
                        ? l10n.firstSyncMergeCards
                        : l10n.firstSyncMergeItems,
                  ),
                ),
                RadioListTile<FirstSyncChoice>(
                  value: FirstSyncChoice.household,
                  title: Text(l10n.firstSyncUseHousehold),
                  subtitle: Text(l10n.firstSyncUseHouseholdBody),
                ),
              ],
            ),
          ),
          if (isCards && choice == FirstSyncChoice.merge)
            for (final conflict in _cards!.conflicts)
              _conflictTile(context, conflict),
        ],
      ),
    );
  }

  Widget _conflictTile(BuildContext context, CardConflict conflict) {
    final l10n = AppLocalizations.of(context)!;
    final decision = _decisions[conflict.localId];
    final similar = conflict.household.values
        .map((card) => '${card['name']} · ${card['barcode']}')
        .join('\n');

    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${conflict.local['name']} · ${conflict.local['barcode']}',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Text(l10n.firstSyncSimilarCards(similar)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: Text(l10n.firstSyncAddCard),
                  selected: decision == ConflictDecision.add,
                  onSelected:
                      (_) => setState(
                        () =>
                            _decisions[conflict.localId] = ConflictDecision.add,
                      ),
                ),
                ActionChip(
                  label: Text(l10n.firstSyncEditCard),
                  onPressed: () => _editCard(conflict.localId),
                ),
                ChoiceChip(
                  label: Text(l10n.firstSyncDiscardCard),
                  selected: decision == ConflictDecision.discard,
                  onSelected:
                      (_) => setState(
                        () =>
                            _decisions[conflict.localId] =
                                ConflictDecision.discard,
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

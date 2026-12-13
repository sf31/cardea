import 'package:cardea/data/repositories/generic.repository.dart';
import 'package:cardea/data/models/sort_option.model.dart';
import 'package:sqflite/sqflite.dart';

import '../models/loyalty_card.model.dart';
import '../services/shared_prefs.service.dart';
import '../sync/barcode_format_codec.dart';
import '../sync/sync_models.dart';

class LoyaltyCardRepository extends GenericRepository<LoyaltyCard> {
  final SharedPreferencesService _sharedPrefs;

  LoyaltyCardRepository(this._sharedPrefs, Database db, {super.sync})
    : super(db, 'loyalty_cards');

  @override
  SyncEntity get syncEntity => SyncEntity.card;

  @override
  EntityFields syncFields(LoyaltyCard card) => {
    'name': card.name,
    'barcode': card.barcode,
    'barcodeFormat': barcodeFormatToId(card.barcodeFormat),
    'color': card.color.toARGB32(),
  };

  @override
  LoyaltyCard fromMap(Map<String, dynamic> map) {
    return LoyaltyCard.fromMap(map);
  }

  @override
  Map<String, Object?> toMap(LoyaltyCard card) {
    return card.toMap();
  }

  Future<void> setSortBy(SortOption sortBy) async {
    await _sharedPrefs.setLoyaltyCardSortBy(sortBy);
  }

  Future<SortOption> getSortBy() async {
    return await _sharedPrefs.getLoyaltyCardSortBy();
  }
}

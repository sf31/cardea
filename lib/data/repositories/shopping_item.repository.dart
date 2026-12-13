import 'package:cardea/data/repositories/generic.repository.dart';
import 'package:sqflite/sqflite.dart';

import '../models/shopping_item.model.dart';
import '../sync/sync_models.dart';

class ShoppingItemRepository extends GenericRepository<ShoppingItem> {
  ShoppingItemRepository({required Database db, super.sync})
    : super(db, 'shopping_items');

  @override
  SyncEntity get syncEntity => SyncEntity.item;

  @override
  EntityFields syncFields(ShoppingItem item) => {
    'name': item.name,
    'completedAt': item.completedAt?.millisecondsSinceEpoch,
  };

  @override
  ShoppingItem fromMap(Map<String, dynamic> map) {
    return ShoppingItem.fromMap(map);
  }

  @override
  Map<String, Object?> toMap(ShoppingItem item) {
    return item.toMap();
  }
}

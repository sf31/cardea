import 'dart:convert';

import 'loyalty_card.model.dart';
import 'shopping_item.model.dart';

class BackupData {
  static const formatVersion = 1;
  static const loyaltyCardsSection = 'loyaltyCards';
  static const shoppingItemsSection = 'shoppingItems';

  final List<LoyaltyCard>? loyaltyCards;
  final List<ShoppingItem>? shoppingItems;

  const BackupData({this.loyaltyCards, this.shoppingItems});

  String toJson() => jsonEncode(toMap());

  Map<String, Object?> toMap() {
    final includedSections = <String>[];
    final data = <String, Object?>{
      'formatVersion': formatVersion,
      'includedSections': includedSections,
    };

    if (loyaltyCards != null) {
      includedSections.add(loyaltyCardsSection);
      data[loyaltyCardsSection] =
          loyaltyCards!.map((card) => card.toMap()).toList();
    }

    if (shoppingItems != null) {
      includedSections.add(shoppingItemsSection);
      data[shoppingItemsSection] =
          shoppingItems!.map((item) => item.toMap()).toList();
    }

    return data;
  }

  factory BackupData.fromJson(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Backup must contain a JSON object.');
    }
    return BackupData.fromMap(decoded);
  }

  factory BackupData.fromMap(Map<String, dynamic> data) {
    final includedSections = _readIncludedSections(data);
    if (includedSections.isEmpty) {
      throw const FormatException('No collections to restore.');
    }

    return BackupData(
      loyaltyCards:
          includedSections.contains(loyaltyCardsSection)
              ? _readLoyaltyCards(data)
              : null,
      shoppingItems:
          includedSections.contains(shoppingItemsSection)
              ? _readShoppingItems(data)
              : null,
    );
  }

  static Set<String> _readIncludedSections(Map<String, dynamic> data) {
    if (!data.containsKey('formatVersion')) {
      return {
        if (data.containsKey(loyaltyCardsSection)) loyaltyCardsSection,
        if (data.containsKey(shoppingItemsSection)) shoppingItemsSection,
      };
    }

    if (data['formatVersion'] is! int ||
        data['formatVersion'] != formatVersion) {
      throw const FormatException('Unsupported backup format version.');
    }

    final rawSections = data['includedSections'];
    if (rawSections is! List) {
      throw const FormatException('Backup sections are missing or invalid.');
    }

    final sections = <String>{};
    for (final section in rawSections) {
      if (section is! String ||
          (section != loyaltyCardsSection && section != shoppingItemsSection)) {
        throw const FormatException('Backup contains an unknown section.');
      }
      if (!sections.add(section)) {
        throw const FormatException('Duplicate backup section.');
      }
    }

    for (final section in [loyaltyCardsSection, shoppingItemsSection]) {
      if (data.containsKey(section) != sections.contains(section)) {
        throw const FormatException('Backup sections do not match its data.');
      }
    }

    return sections;
  }

  static void _validateEntry(Map row, Set<String> ids) {
    final id = row['id'];
    final name = row['name'];
    if (id is! String ||
        id.trim().isEmpty ||
        !ids.add(id.toLowerCase()) ||
        name is! String ||
        name.trim().isEmpty) {
      throw const FormatException('Invalid or duplicate backup entry.');
    }
  }

  static List<LoyaltyCard> _readLoyaltyCards(Map<String, dynamic> data) {
    final rawCards = data[loyaltyCardsSection];
    if (rawCards is! List) {
      throw const FormatException('Loyalty card data is invalid.');
    }

    final ids = <String>{};
    return rawCards.map((rawCard) {
      if (rawCard is! Map) {
        throw const FormatException('Loyalty card data is invalid.');
      }
      _validateEntry(rawCard, ids);
      final color = rawCard['color'];
      final format = rawCard['barcode_format'];
      if (color is! int ||
          color < 0 ||
          color > 0xffffffff ||
          (format != null && format is! int)) {
        throw const FormatException('Invalid card color or barcode format.');
      }
      try {
        final card = LoyaltyCard.fromMap(Map<String, dynamic>.from(rawCard));
        if (card.barcode.isEmpty || card.usageCount < 0) {
          throw const FormatException();
        }
        return card;
      } catch (_) {
        throw const FormatException('Loyalty card data is invalid.');
      }
    }).toList();
  }

  static List<ShoppingItem> _readShoppingItems(Map<String, dynamic> data) {
    final rawItems = data[shoppingItemsSection];
    if (rawItems is! List) {
      throw const FormatException('Shopping item data is invalid.');
    }

    final ids = <String>{};
    return rawItems.map((rawItem) {
      if (rawItem is! Map) {
        throw const FormatException('Shopping item data is invalid.');
      }
      _validateEntry(rawItem, ids);
      try {
        return ShoppingItem.fromMap(Map<String, dynamic>.from(rawItem));
      } catch (_) {
        throw const FormatException('Shopping item data is invalid.');
      }
    }).toList();
  }
}

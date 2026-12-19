import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/data/skill_data.dart';

/// A named group of equipment that pays a bonus when all of it is worn.
///
/// A set lists its own [pieces]: an item never names its set, because
/// item and set definitions are both `const` enums, and a cycle between two
/// constants is a compile error. Ask `ItemSetId.of` which set an item is in.
///
/// Not to be confused with a `GearSet`, which is a saved loadout.
class ItemSetDefinition {
  final String name;

  /// Every piece of the set, in the order the UI lists them. Any number of
  /// pieces, each in at most one set (catalog_integrity_test checks this).
  final List<ItemId> pieces;

  /// Flat stat points added to the player's gear stats while every one of
  /// [pieces] is worn. Nothing at all for a partial set.
  final Map<SkillId, int> bonus;

  const ItemSetDefinition({
    required this.name,
    required this.pieces,
    required this.bonus,
  });
}

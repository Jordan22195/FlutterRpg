import 'package:rpg/catalogs/item_sets/definition/item_set_definition.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/data/skill_data.dart';

// ignore_for_file: constant_identifier_names

/// Every equipment set in the game, and its definition.
///
/// A set pays its [ItemSetDefinition.bonus] only once every piece is worn.
/// The enum *value names* may end up in saves or analytics, so they must
/// never be renamed.
enum ItemSetId {
  // the example set: the basic Fisher's outfit, all six pieces. The bonus
  // is a placeholder until sets are tuned
  BASIC_FISHERS(
    ItemSetDefinition(
      name: "Basic Fisher's Set",
      pieces: [
        ItemId.BASIC_FISHERS_HAT,
        ItemId.BASIC_FISHERS_TUNIC,
        ItemId.BASIC_FISHERS_PANTS,
        ItemId.BASIC_FISHERS_GLOVES,
        ItemId.BASIC_FISHERS_BOOTS,
        ItemId.BASIC_FISHERS_CLOAK,
      ],
      bonus: {SkillId.FISHING: 2},
    ),
  );

  const ItemSetId(this.definition);

  final ItemSetDefinition definition;

  static final Map<ItemId, ItemSetId> _byPiece = {
    for (final set in values)
      for (final piece in set.definition.pieces) piece: set,
  };

  /// The set [item] belongs to, or null when it is in none.
  static ItemSetId? of(ItemId item) => _byPiece[item];
}

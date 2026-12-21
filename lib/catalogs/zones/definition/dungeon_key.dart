import 'package:rpg/catalogs/entities/entity_id.dart';
import 'package:rpg/catalogs/items/item_id.dart';

/// How a zone's dungeon is opened: a one-time key that only [holder] drops,
/// and only when killed in this zone (design/EXPLORATION_NODES.md §6,
/// "Dungeon key"). Its first drop opens the dungeon for good, and it never
/// drops again. There is no pity and no exploration fallback: a flat
/// 1 in [oneIn] per kill.
///
/// The key belongs to the zone, not to the monster. Several holders live in
/// a second zone too (Fire Elemental, Ogre, Giant Scorpion), and a kill
/// there rolls nothing.
class DungeonKey {
  /// The monster that drops it: the zone's highest-level monster, ties
  /// broken by the highest kill rate once the zone is fully explored.
  final EntityId holder;

  /// The drop chance per kill, as 1 in this many.
  final int oneIn;

  /// The key itself, paid into the bag as a keepsake when it drops.
  final ItemId item;

  const DungeonKey({
    required this.holder,
    required this.oneIn,
    required this.item,
  });

  /// The drop chance per kill.
  double get chance => 1 / oneIn;
}

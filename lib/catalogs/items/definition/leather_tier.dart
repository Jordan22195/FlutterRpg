import 'package:rpg/catalogs/items/definition/equipment_material.dart';
import 'package:rpg/catalogs/items/item_id.dart';

/// One rung of the leather ladder: the generic hide a beast drops, the
/// leather the Tannery tans it into, and the material that leather's gear is
/// cut from. Hides are generic by tier, not by beast — a high enough beast of
/// any kind drops the same hide — so the tier is the whole of what a hide is.
///
/// Listed in ascending order, so a tier's index is its material's fib rung.
enum LeatherTier {
  ROUGH(
    ItemId.THIN_HIDE,
    ItemId.ROUGH_LEATHER,
    EquipmentMaterialId.ROUGH_LEATHER,
  ),
  TANNED(
    ItemId.COARSE_HIDE,
    ItemId.TANNED_LEATHER,
    EquipmentMaterialId.TANNED_LEATHER,
  ),
  THICK(
    ItemId.THICK_HIDE,
    ItemId.THICK_LEATHER,
    EquipmentMaterialId.THICK_LEATHER,
  ),
  RUGGED(
    ItemId.RUGGED_PELT,
    ItemId.RUGGED_LEATHER,
    EquipmentMaterialId.RUGGED_LEATHER,
  ),
  HARDENED(
    ItemId.TOUGH_PELT,
    ItemId.HARDENED_LEATHER,
    EquipmentMaterialId.HARDENED_LEATHER,
  ),
  WILD(ItemId.WILD_PELT, ItemId.WILDHIDE, EquipmentMaterialId.WILDHIDE),
  ANCIENT(
    ItemId.ANCIENT_PELT,
    ItemId.ANCIENT_HIDE,
    EquipmentMaterialId.ANCIENT_HIDE,
  ),
  PRIMAL(
    ItemId.PRIMAL_PELT,
    ItemId.PRIMAL_HIDE,
    EquipmentMaterialId.PRIMAL_HIDE,
  ),
  MYTHIC(
    ItemId.MYTHIC_PELT,
    ItemId.MYTHIC_HIDE,
    EquipmentMaterialId.MYTHIC_HIDE,
  );

  final ItemId hide;
  final ItemId leather;
  final EquipmentMaterialId material;

  const LeatherTier(this.hide, this.leather, this.material);

  /// How many rungs under a monster the hide it drops sits: a regular beast
  /// drops tier `rung − 6`, the loot guide's rule for trash materials, so
  /// an L55 crocodile (rung 8) drops a Thick Hide.
  static const int regularRungGap = 6;

  /// A dungeon boss drops a tier higher than a regular of its rung — the
  /// loot guide's `rung − 5` — which is also the only way to the top tier,
  /// since rung 13 is the top of the monster ladder.
  static const int bossRungGap = 5;

  /// The tier a monster on [rung] drops. A regular stops a tier short of
  /// the top, which only a boss reaches.
  static LeatherTier forRung(int rung, {required bool boss}) {
    final top = values.length - 1;
    final tier = boss
        ? (rung - bossRungGap).clamp(0, top)
        : (rung - regularRungGap).clamp(0, top - 1);
    return values[tier];
  }
}

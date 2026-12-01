import 'package:rpg/catalogs/items/item_id.dart';

// ignore_for_file: constant_identifier_names

/// The generic meat a beast drops (`LootClass.BEAST`), by the monster's rung.
/// See design/MONSTER_LOOT_CLASSES.md §6.
///
/// Its own ladder, not the hide's: the early game has more steps of meat
/// than of leather, so a level-5 beast and a level-21 one drop different
/// meat while both drop a Thin Hide.
///
/// Listed in ascending order.
enum MeatTier {
  /// Levels 1–3.
  SCRAWNY(ItemId.SCRAWNY_MEAT, ItemId.COOKED_SCRAWNY_MEAT),

  /// Levels 5–13.
  GAMEY(ItemId.GAMEY_MEAT, ItemId.COOKED_GAMEY_MEAT),

  /// Levels 21–34.
  LEAN(ItemId.LEAN_MEAT, ItemId.COOKED_LEAN_MEAT),
  MARBLED(ItemId.MARBLED_MEAT, ItemId.COOKED_MARBLED_MEAT),
  HEARTY(ItemId.HEARTY_MEAT, ItemId.COOKED_HEARTY_MEAT),
  PRIME(ItemId.PRIME_MEAT, ItemId.COOKED_PRIME_MEAT),
  WILD(ItemId.WILD_MEAT, ItemId.COOKED_WILD_MEAT),
  ANCIENT(ItemId.ANCIENT_MEAT, ItemId.COOKED_ANCIENT_MEAT),
  PRIMAL(ItemId.PRIMAL_MEAT, ItemId.COOKED_PRIMAL_MEAT),

  /// Only a boss on the top rung drops it.
  MYTHIC(ItemId.MYTHIC_MEAT, ItemId.COOKED_MYTHIC_MEAT);

  final ItemId meat;
  final ItemId cooked;

  const MeatTier(this.meat, this.cooked);

  /// The tier a regular monster on [rung] drops:
  ///
  /// | rung (level) | 0–2 (1–3) | 3–5 (5–13) | 6–7 (21–34) | 8 (55) | … | 13 (610) |
  /// |---|---|---|---|---|---|---|
  /// | tier | Scrawny | Gamey | Lean | Marbled | one a rung | Primal |
  ///
  /// A dungeon boss drops a tier higher, which is the only way to Mythic.
  static MeatTier forRung(int rung, {required bool boss}) {
    final regular = switch (rung) {
      <= 2 => 0,
      <= 5 => 1,
      <= 7 => 2,
      _ => rung - 5,
    };
    final top = values.length - 1;
    return values[boss
        ? (regular + 1).clamp(0, top)
        : regular.clamp(0, top - 1)];
  }
}

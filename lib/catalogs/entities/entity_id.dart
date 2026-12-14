import 'package:rpg/catalogs/drop_tables.dart';
import 'package:rpg/catalogs/items/attack_speed.dart';
import 'package:rpg/utilities/image_resolver.dart';
import 'package:rpg/services/weighted_drop_table_service.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/catalogs/dungeons/dungeon_id.dart';
import 'package:rpg/catalogs/items/item_id.dart';
import 'package:rpg/catalogs/items/definition/skilling_gear_definition.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:flutter/widgets.dart';
import 'package:rpg/catalogs/rarity.dart';
import 'package:rpg/data/item_drop_type.dart';

// ignore_for_file: constant_identifier_names

/// Every entity in the game, and its definition.
///
/// The definition rides on the enum constant, so an entity is one entry in
/// one place and the compiler will not let an id exist without a definition.
///
/// **Where does a new entity go?** Entities are grouped into sections by
/// kind, and each section maps to exactly one definition class — the section
/// banner tells you which constructor to write. Within a section, entries
/// ascend by that kind's natural progression (tier, then level, then
/// difficulty).
///
/// Definitions are `const`. Call [build] for a mutable runtime [Entity], or
/// `definition.copyWith(...)` for a variant template.
///
/// [Rarity] is cosmetic — it colors the border around the entity's
/// portrait — and defaults to common, so only an entity that stands out
/// from its neighbours spells one out. Monsters never do: a
/// CombatEntityDefinition takes no rarity. Within a section, rarity climbs
/// with the same progression the section is already ordered by.
///
/// The enum *value names* are the save format, so they must never be renamed.
enum EntityId {
  // ── SENTINEL ────────────────────────────────────────────────────
  NULL(EntityDefinition(name: "Nothing", iconAsset: "")),

  /// The stand-in the encounter ui falls back to when nothing is selected.
  /// Separate from [NULL] because it has to *be* an EncounterEntity for the
  /// screen to render at all, while [NULL] must stay a plain Entity or the
  /// entity screen router would send a not-found lookup to the encounter
  /// screen. Zeroed on every stat, so it reads as an empty bar.
  NULL_ENCOUNTER(
    EncounterEntityDefinition(
      name: "Nothing",
      iconAsset: "",
      entityType: SkillId.NULL,
      defence: 0,
      hitpoints: 0,
      itemDrops: [],
    ),
  ),

  // ── CRAFTING STATIONS ───────────────────────────────────────────
  // CraftingEntityDefinition, by craftingSkill in SkillId order
  ANVIL(
    CraftingEntityDefinition(
      name: "Anvil",
      craftingSkill: SkillId.BLACKSMITHING,
      iconAsset: "assets/icons/anvil.png",
    ),
  ),
  // where hides are tanned into leather and leather stitched into armour
  TANNERY(
    CraftingEntityDefinition(
      name: "Tannery",
      craftingSkill: SkillId.LEATHERWORKING,
      iconAsset: "assets/icons/tannery.png",
    ),
  ),
  ENCHANTING_BENCH(
    CraftingEntityDefinition(
      name: "Enchanting Bench",
      craftingSkill: SkillId.ENCHANTING,
      iconAsset: "assets/icons/enchanting_bench.png",
    ),
  ),
  JEWELCRAFTING_BENCH(
    CraftingEntityDefinition(
      name: "Jewelcrafting Bench",
      craftingSkill: SkillId.JEWELCRAFTING,
      iconAsset: "assets/icons/jewelcrafting_bench.png",
    ),
  ),

  // ── FIREPIT ─────────────────────────────────────────────────────
  // FirePitEntityDefinition
  FIREPIT(
    FirePitEntityDefinition(
      name: "Firepit",
      iconAsset: "assets/images/entities/firepit.png",
    ),
  ),
  // the other fire slots a zone opens as firemaking rises (see FireSlots).
  // FIREPIT stays slot 1 so fires saved before slots existed keep burning
  FIREPIT_2(
    FirePitEntityDefinition(
      name: "Firepit",
      iconAsset: "assets/images/entities/firepit.png",
    ),
  ),
  FIREPIT_3(
    FirePitEntityDefinition(
      name: "Firepit",
      iconAsset: "assets/images/entities/firepit.png",
    ),
  ),
  FIREPIT_4(
    FirePitEntityDefinition(
      name: "Firepit",
      iconAsset: "assets/images/entities/firepit.png",
    ),
  ),
  FIREPIT_5(
    FirePitEntityDefinition(
      name: "Firepit",
      iconAsset: "assets/images/entities/firepit.png",
    ),
  ),

  // ── WOODCUTTING ─────────────────────────────────────────────────
  // EncounterEntityDefinition, tier ascending — pairs with the LOGS items
  TREE(
    EncounterEntityDefinition(
      name: "Tree",
      iconAsset: "assets/images/entities/tree.png",

      entityType: SkillId.WOODCUTTING,
      defence: 1,
      hitpoints: 5,
      itemDrops: [ItemDropType(id: ItemId.LOGS, weight: 1)],
      // fire reagents and the odd bird's nest, besides the logs
      bonusDrops: [
        DropRoll(chance: treeReagentChance, entries: treeReagentDropTable),
        DropRoll(
          chance: 0.02,
          entries: [ItemDropType(id: ItemId.SMALL_BIRDS_NEST)],
        ),
      ],
    ),
  ),
  OAK_TREE(
    EncounterEntityDefinition(
      name: "Oak Tree",
      iconAsset: "assets/images/entities/oak_tree.png",

      entityType: SkillId.WOODCUTTING,
      defence: 10,
      hitpoints: 15,
      // a harder tree is chopped slower; it pays more a point to stay ahead
      xpPerDamage: 1.6,
      itemDrops: [ItemDropType(id: ItemId.OAK_LOGS, weight: 1)],
      // fire reagents and the odd bird's nest, besides the logs
      bonusDrops: [
        DropRoll(chance: treeReagentChance, entries: oakReagentDropTable),
        DropRoll(
          chance: 0.02,
          entries: [ItemDropType(id: ItemId.SMALL_BIRDS_NEST)],
        ),
      ],
    ),
  ),
  // Tier 3 woodcutting, sat at the same level as the coal vein so the two
  // gathering ladders stay in step. Grows in Darkwood Forest.
  WILLOW_TREE(
    EncounterEntityDefinition(
      name: "Willow Tree",
      iconAsset: "assets/images/entities/willow_tree.png",

      entityType: SkillId.WOODCUTTING,
      defence: 20,
      hitpoints: 25,
      // a harder tree is chopped slower; it pays more a point to stay ahead
      xpPerDamage: 2.6,
      itemDrops: [ItemDropType(id: ItemId.WILLOW_LOGS, weight: 1)],
      // fire reagents and the odd bird's nest, besides the logs
      bonusDrops: [
        DropRoll(chance: treeReagentChance, entries: willowReagentDropTable),
        DropRoll(
          chance: 0.02,
          entries: [ItemDropType(id: ItemId.WOVEN_BIRDS_NEST)],
        ),
      ],
    ),
  ),
  // Willow's side-grade, the same tier. Grows in Blackmire Swamp.
  BOG_TREE(
    EncounterEntityDefinition(
      name: "Bog Tree",
      iconAsset: "assets/images/entities/bog_tree.png",

      entityType: SkillId.WOODCUTTING,
      defence: 20,
      hitpoints: 25,
      // a harder tree is chopped slower; it pays more a point to stay ahead
      xpPerDamage: 2.6,
      itemDrops: [ItemDropType(id: ItemId.BOG_LOGS, weight: 1)],
      // fire reagents and the odd bird's nest, besides the logs
      bonusDrops: [
        DropRoll(chance: treeReagentChance, entries: willowReagentDropTable),
        DropRoll(
          chance: 0.02,
          entries: [ItemDropType(id: ItemId.WOVEN_BIRDS_NEST)],
        ),
      ],
    ),
  ),
  // Willow's step up: the first tree to give maple logs. Grows by
  // Maplewater Lake.
  MAPLE_TREE(
    EncounterEntityDefinition(
      name: "Maple Tree",
      iconAsset: "assets/images/entities/maple_tree.png",

      entityType: SkillId.WOODCUTTING,
      defence: 30,
      hitpoints: 35,
      // a harder tree is chopped slower; it pays more a point to stay ahead
      xpPerDamage: 3.6,
      itemDrops: [ItemDropType(id: ItemId.MAPLE_LOGS, weight: 1)],
      // fire reagents and the odd bird's nest, besides the logs
      bonusDrops: [
        DropRoll(chance: treeReagentChance, entries: mapleReagentDropTable),
        DropRoll(
          chance: 0.02,
          entries: [ItemDropType(id: ItemId.STURDY_BIRDS_NEST)],
        ),
      ],
    ),
  ),
  // Tier 5, past the maple. Grows in the Old Yew Grove.
  YEW_TREE(
    EncounterEntityDefinition(
      name: "Yew Tree",
      iconAsset: "assets/images/entities/yew_tree.png",

      entityType: SkillId.WOODCUTTING,
      defence: 45,
      hitpoints: 45,
      // a harder tree is chopped slower; it pays more a point to stay ahead
      xpPerDamage: 5.5,
      itemDrops: [ItemDropType(id: ItemId.YEW_LOGS, weight: 1)],
      // fire reagents and the odd bird's nest, besides the logs
      bonusDrops: [
        DropRoll(chance: treeReagentChance, entries: yewReagentDropTable),
        DropRoll(
          chance: 0.02,
          entries: [ItemDropType(id: ItemId.GILDED_BIRDS_NEST)],
        ),
      ],
    ),
  ),
  // Tier 6, the top of the woodcutting ladder. Grows in Witchlight Grove.
  MAGIC_TREE(
    EncounterEntityDefinition(
      name: "Magic Tree",
      iconAsset: "assets/images/entities/magic_tree.png",

      entityType: SkillId.WOODCUTTING,
      defence: 60,
      hitpoints: 55,
      // a harder tree is chopped slower; it pays more a point to stay ahead
      xpPerDamage: 8,
      itemDrops: [ItemDropType(id: ItemId.MAGIC_LOGS, weight: 1)],
      // fire reagents and the odd bird's nest, besides the logs
      bonusDrops: [
        DropRoll(chance: treeReagentChance, entries: magicReagentDropTable),
        DropRoll(
          chance: 0.02,
          entries: [ItemDropType(id: ItemId.ENCHANTED_BIRDS_NEST)],
        ),
      ],
    ),
  ),

  // ── MINING ──────────────────────────────────────────────────────
  // EncounterEntityDefinition, tier ascending — pairs with the ORES items
  COPPER(
    EncounterEntityDefinition(
      name: "Copper Vein",
      iconAsset: "assets/images/entities/copper.png",

      discoveryLevel: 1,
      entityType: SkillId.MINING,
      defence: 1,
      hitpoints: 5,
      itemDrops: [
        ItemDropType(id: ItemId.COPPER_ORE, weight: 1),

        // rare gem finds (lower tiers only in the starter vein)
      ],
      bonusDrops: [
        DropRoll(entries: gemDropTable, chance: 0.05),
        DropRoll(chance: 0.02, entries: [ItemDropType(id: ItemId.DULL_GEODE)]),
      ],
    ),
  ),
  IRON(
    EncounterEntityDefinition(
      name: "Iron Vein",
      iconAsset: "assets/images/entities/iron.png",

      discoveryLevel: 20,
      entityType: SkillId.MINING,
      defence: 10,
      hitpoints: 15,
      // a harder vein is mined slower; it pays more a point to stay ahead
      xpPerDamage: 1.6,
      itemDrops: [
        ItemDropType(id: ItemId.IRON_ORE, weight: 1),

        // rare gem finds, all tiers
      ],
      bonusDrops: [
        DropRoll(entries: gemDropTable, chance: 0.1),
        DropRoll(
          chance: 0.02,
          entries: [ItemDropType(id: ItemId.BANDED_GEODE)],
        ),
      ],
    ),
  ),
  // Tier 3 mining alongside the coal vein, and the first node anywhere that
  // yields GOLD_ORE — the ore existed as an item with no way to obtain it.
  GOLD_VEIN(
    EncounterEntityDefinition(
      name: "Gold Vein",
      iconAsset: "assets/images/entities/gold_vein.png",

      discoveryLevel: 25,
      entityType: SkillId.MINING,
      defence: 20,
      hitpoints: 30,
      // a harder vein is mined slower; it pays more a point to stay ahead
      xpPerDamage: 2.6,
      itemDrops: [
        ItemDropType(id: ItemId.GOLD_ORE, weight: 1, lowCount: 1, highCount: 2),
      ],
      bonusDrops: [
        DropRoll(
          chance: 0.02,
          entries: [ItemDropType(id: ItemId.CRYSTAL_GEODE)],
        ),
      ],
    ),
  ),
  COAL_VEIN(
    EncounterEntityDefinition(
      name: "Coal Vein",
      iconAsset: "assets/images/entities/coal_vein.png",

      discoveryLevel: 40,
      entityType: SkillId.MINING,
      defence: 20,
      hitpoints: 25,
      // a harder vein is mined slower; it pays more a point to stay ahead
      xpPerDamage: 2.6,
      itemDrops: [
        ItemDropType(id: ItemId.COAL, weight: 1, lowCount: 1, highCount: 3),
      ],
      bonusDrops: [
        DropRoll(entries: gemDropTable, chance: 0.5),
        DropRoll(
          chance: 0.02,
          entries: [ItemDropType(id: ItemId.BANDED_GEODE)],
        ),
      ],
    ),
  ),
  GEM_VEIN(
    EncounterEntityDefinition(
      name: "Gem Vein",
      iconAsset: "assets/images/entities/gem_vein.png",
      rarity: Rarity.RARE,

      entityType: SkillId.MINING,
      defence: 40,
      hitpoints: 30,
      // a harder vein is mined slower; it pays more a point to stay ahead
      xpPerDamage: 4.2,
      itemDrops: gemDropTable,
      bonusDrops: [
        DropRoll(
          chance: 0.02,
          entries: [ItemDropType(id: ItemId.CRYSTAL_GEODE)],
        ),
      ],
    ),
  ),
  // Tier 4 mining, the rung above the coal and gold veins, and the first
  // node anywhere that yields MITHRIL_ORE — the ore and the whole mithril
  // gear tier existed as items with no way to obtain either. Mining has no
  // per-node level gate, so its difficulty is the defence a swing is rolled
  // against, plus Stormgrass Prairie's own exploration gate.
  MITHRIL_VEIN(
    EncounterEntityDefinition(
      name: "Mithril Vein",
      iconAsset: "assets/images/entities/mithril_vein.png",

      discoveryLevel: 60,
      entityType: SkillId.MINING,
      defence: 40,
      hitpoints: 40,
      // a harder vein is mined slower; it pays more a point to stay ahead
      xpPerDamage: 4.2,
      itemDrops: [ItemDropType(id: ItemId.MITHRIL_ORE, weight: 1)],
      bonusDrops: [
        DropRoll(entries: gemDropTable, chance: 0.15),
        DropRoll(
          chance: 0.02,
          entries: [ItemDropType(id: ItemId.PRISMATIC_GEODE)],
        ),
      ],
    ),
  ),
  // Tier 5 mining, the prairie's rare find past its mithril, and the first
  // node anywhere that yields ADAMANTITE_ORE
  ADAMANTITE_VEIN(
    EncounterEntityDefinition(
      name: "Adamantite Vein",
      iconAsset: "assets/images/entities/adamantite_vein.png",
      rarity: Rarity.RARE,

      discoveryLevel: 70,
      entityType: SkillId.MINING,
      defence: 55,
      hitpoints: 50,
      // a harder vein is mined slower; it pays more a point to stay ahead
      xpPerDamage: 5.8,
      itemDrops: [ItemDropType(id: ItemId.ADAMANTITE_ORE, weight: 1)],
      bonusDrops: [
        DropRoll(entries: gemDropTable, chance: 0.2),
        DropRoll(
          chance: 0.02,
          entries: [ItemDropType(id: ItemId.PRISMATIC_GEODE)],
        ),
      ],
    ),
  ),

  // Tier 6 mining, past the adamantite. Rare, in the Ironroot Mine.
  RUNITE_VEIN(
    EncounterEntityDefinition(
      name: "Runite Vein",
      iconAsset: "assets/images/entities/runite_vein.png",
      rarity: Rarity.EPIC,

      discoveryLevel: 80,
      entityType: SkillId.MINING,
      defence: 70,
      hitpoints: 60,
      // a harder vein is mined slower; it pays more a point to stay ahead
      xpPerDamage: 8.5,
      itemDrops: [ItemDropType(id: ItemId.RUNEITE_ORE, weight: 1)],
      bonusDrops: [
        DropRoll(entries: gemDropTable, chance: 0.25),
        DropRoll(
          chance: 0.02,
          entries: [ItemDropType(id: ItemId.RADIANT_GEODE)],
        ),
      ],
    ),
  ),
  // Tier 7 mining, the deepest vein. Not placed in any zone yet.
  DRAGONITE_VEIN(
    EncounterEntityDefinition(
      name: "Dragonite Vein",
      iconAsset: "assets/images/entities/dragonite_vein.png",
      rarity: Rarity.LEGENDARY,

      discoveryLevel: 90,
      entityType: SkillId.MINING,
      defence: 85,
      hitpoints: 70,
      // a harder vein is mined slower; it pays more a point to stay ahead
      xpPerDamage: 12,
      itemDrops: [ItemDropType(id: ItemId.DRAGON_ORE, weight: 1)],
      bonusDrops: [
        DropRoll(entries: gemDropTable, chance: 0.3),
        DropRoll(
          chance: 0.02,
          entries: [ItemDropType(id: ItemId.RADIANT_GEODE)],
        ),
      ],
    ),
  ),

  // ── FISHING ─────────────────────────────────────────────────────
  // FishingEntityDefinition, by Fishing level. Each spot is gated at its
  // first fish's level, its defence climbs past that gate (2 at the pond to
  // 176 at the ocean, so a fresh level lands about 60% of casts at the pond
  // and 11% at the ocean), and its other fish spread from there toward the
  // next spot's level
  // A spot's hitpoints are a catch's worth of damage - each further pool's
  // worth of overkill rolls the table again - and climb with the spot: 5 at
  // the pond and creek, up by 5 a spot to the ocean's 25.
  // Every spot also brings up junk in place of a catch, now and then one of
  // its own two reagents, and rarely its sunken cache (see drop_tables.dart)
  TRANQUIL_POND(
    FishingEntityDefinition(
      name: "Pond",
      iconAsset: "assets/images/entities/tranquil_pond.png",

      entityType: SkillId.FISHING,
      defence: 2,
      hitpoints: 5,
      requiredLevel: 1,
      itemDrops: [
        ItemDropType(id: ItemId.MINNOW, weight: 1, unlockLevel: 1),
        ItemDropType(id: ItemId.CARP, weight: 0.5, unlockLevel: 5),
        // junk in place of a catch
        NestedDrop(fishingJunkDropTable, weight: fishingJunkWeight),
      ],
      bonusDrops: [
        DropRoll(chance: waterReagentChance, entries: pondReagentDropTable),
        DropRoll(
          chance: sunkenCacheChance,
          entries: [ItemDropType(id: ItemId.POND_CACHE)],
        ),
      ],
    ),
  ),
  CREEK(
    FishingEntityDefinition(
      name: "Creek",
      iconAsset: "assets/images/entities/creek.png",

      entityType: SkillId.FISHING,
      defence: 10,
      hitpoints: 5,
      requiredLevel: 7,
      itemDrops: [
        ItemDropType(id: ItemId.CRAYFISH, weight: 1, unlockLevel: 7),
        ItemDropType(id: ItemId.BLUEGILL, weight: 0.5, unlockLevel: 10),
        ItemDropType(id: ItemId.TROUT, weight: 0.25, unlockLevel: 15),
        // junk in place of a catch
        NestedDrop(fishingJunkDropTable, weight: fishingJunkWeight),
      ],
      bonusDrops: [
        DropRoll(chance: waterReagentChance, entries: creekReagentDropTable),
        DropRoll(
          chance: sunkenCacheChance,
          entries: [ItemDropType(id: ItemId.CREEK_CACHE)],
        ),
      ],
    ),
  ),
  // Mudmouth's brackish channels: no fish of their own, but the creek's
  // trout, the marsh's eels and the river's pike all come through
  DELTA_CHANNELS(
    FishingEntityDefinition(
      name: "Delta Channels",
      // shares the river's art until its own is drawn
      iconAsset: "assets/images/entities/river.png",

      entityType: SkillId.FISHING,
      defence: 20,
      hitpoints: 8,
      requiredLevel: 15,
      itemDrops: [
        ItemDropType(id: ItemId.TROUT, weight: 1, unlockLevel: 15),
        ItemDropType(id: ItemId.BOG_EEL, weight: 0.5, unlockLevel: 20),
        ItemDropType(id: ItemId.PIKE, weight: 0.25, unlockLevel: 25),
        // junk in place of a catch
        NestedDrop(fishingJunkDropTable, weight: fishingJunkWeight),
      ],
      bonusDrops: [
        DropRoll(chance: waterReagentChance, entries: deltaReagentDropTable),
        DropRoll(
          chance: sunkenCacheChance,
          entries: [ItemDropType(id: ItemId.DELTA_CACHE)],
        ),
      ],
    ),
  ),
  RIVER(
    FishingEntityDefinition(
      name: "River",
      iconAsset: "assets/images/entities/river.png",

      entityType: SkillId.FISHING,
      defence: 31,
      hitpoints: 10,
      requiredLevel: 20,
      itemDrops: [
        ItemDropType(id: ItemId.PIKE, weight: 1, unlockLevel: 20),
        ItemDropType(id: ItemId.SALMON, weight: 0.5, unlockLevel: 35),
        // junk in place of a catch
        NestedDrop(fishingJunkDropTable, weight: fishingJunkWeight),
      ],
      bonusDrops: [
        DropRoll(chance: waterReagentChance, entries: riverReagentDropTable),
        DropRoll(
          chance: sunkenCacheChance,
          entries: [ItemDropType(id: ItemId.RIVER_CACHE)],
        ),
      ],
    ),
  ),
  // the swamp's River: the same level and numbers, but the catch is half
  // eels and half alchemy reagents
  MURKY_MARSH(
    FishingEntityDefinition(
      name: "Murky Marsh",
      iconAsset: "assets/images/entities/murky_marsh.png",

      entityType: SkillId.FISHING,
      defence: 31,
      hitpoints: 10,
      requiredLevel: 20,
      itemDrops: [
        ItemDropType(id: ItemId.BOG_EEL, weight: 1, unlockLevel: 20),
        // the marsh's leech and frog, folded into the families: a catch
        // that is a reagent rather than a fish
        ItemDropType(id: ItemId.SMALL_VENOM, weight: 0.6, unlockLevel: 20),
        ItemDropType(id: ItemId.SMALL_SHELL, weight: 0.4, unlockLevel: 25),
        // junk in place of a catch
        NestedDrop(fishingJunkDropTable, weight: fishingJunkWeight),
      ],
      bonusDrops: [
        DropRoll(chance: waterReagentChance, entries: marshReagentDropTable),
        DropRoll(
          chance: sunkenCacheChance,
          entries: [ItemDropType(id: ItemId.MARSH_CACHE)],
        ),
      ],
    ),
  ),
  DEEP_POND(
    FishingEntityDefinition(
      name: "Small Lake",
      iconAsset: "assets/images/entities/tranquil_pond.png",

      entityType: SkillId.FISHING,
      defence: 78,
      hitpoints: 15,
      requiredLevel: 45,
      itemDrops: [
        ItemDropType(id: ItemId.CATFISH, weight: 1, unlockLevel: 45),
        ItemDropType(id: ItemId.BASS, weight: 0.5, unlockLevel: 55),
        // junk in place of a catch
        NestedDrop(fishingJunkDropTable, weight: fishingJunkWeight),
      ],
      bonusDrops: [
        DropRoll(
          chance: waterReagentChance,
          entries: smallLakeReagentDropTable,
        ),
        DropRoll(
          chance: sunkenCacheChance,
          entries: [ItemDropType(id: ItemId.SMALL_LAKE_CACHE)],
        ),
      ],
    ),
  ),
  LAKE(
    FishingEntityDefinition(
      name: "Lake",
      iconAsset: "assets/images/entities/lake.png",

      entityType: SkillId.FISHING,
      defence: 115,
      hitpoints: 20,
      requiredLevel: 60,
      itemDrops: [
        ItemDropType(id: ItemId.WHITEFISH, weight: 1, unlockLevel: 60),
        ItemDropType(id: ItemId.STURGEON, weight: 0.5, unlockLevel: 70),
        // junk in place of a catch
        NestedDrop(fishingJunkDropTable, weight: fishingJunkWeight),
      ],
      bonusDrops: [
        DropRoll(chance: waterReagentChance, entries: lakeReagentDropTable),
        DropRoll(
          chance: sunkenCacheChance,
          entries: [ItemDropType(id: ItemId.LAKE_CACHE)],
        ),
      ],
    ),
  ),
  OCEAN(
    FishingEntityDefinition(
      name: "Ocean",
      iconAsset: "assets/images/entities/ocean.png",

      entityType: SkillId.FISHING,
      defence: 176,
      hitpoints: 25,
      requiredLevel: 80,
      itemDrops: [
        ItemDropType(id: ItemId.TUNA, weight: 1, unlockLevel: 80),
        ItemDropType(id: ItemId.SWORDFISH, weight: 0.5, unlockLevel: 86),
        ItemDropType(id: ItemId.SHARK, weight: 0.25, unlockLevel: 93),
        // junk in place of a catch
        NestedDrop(fishingJunkDropTable, weight: fishingJunkWeight),
      ],
      bonusDrops: [
        DropRoll(chance: waterReagentChance, entries: oceanReagentDropTable),
        DropRoll(
          chance: sunkenCacheChance,
          entries: [ItemDropType(id: ItemId.OCEAN_CACHE)],
        ),
      ],
    ),
  ),

  // ── HERBS ───────────────────────────────────────────────────────
  // HerbEntityDefinition, requiredLevel ascending
  GUAM(
    HerbEntityDefinition(
      name: "Guam Leaf",
      iconAsset: "assets/images/entities/guam.png",
      requiredLevel: 1,
      defence: 1,
      itemDrops: [ItemDropType(id: ItemId.GUAM_LEAF, weight: 1)],
    ),
  ),
  MARRENTILL(
    HerbEntityDefinition(
      name: "Marrentill",
      iconAsset: "assets/images/entities/marrentill.png",
      requiredLevel: 5,
      defence: 5,
      itemDrops: [ItemDropType(id: ItemId.MARRENTILL, weight: 1)],
    ),
  ),
  TARROMIN(
    HerbEntityDefinition(
      name: "Tarromin",
      iconAsset: "assets/images/entities/tarromin.png",
      requiredLevel: 11,
      defence: 11,
      itemDrops: [ItemDropType(id: ItemId.TARROMIN, weight: 1)],
    ),
  ),
  HARRALANDER(
    HerbEntityDefinition(
      name: "Harralander",
      iconAsset: "assets/images/entities/reedmint.png",
      requiredLevel: 20,
      defence: 20,
      itemDrops: [ItemDropType(id: ItemId.HARRALANDER, weight: 1)],
    ),
  ),
  // the swamp's fungal herb, the base of the super potions
  MIRECAP(
    HerbEntityDefinition(
      name: "Mirecap",
      iconAsset: "assets/images/entities/mirecap.png",
      requiredLevel: 25,
      defence: 25,
      itemDrops: [ItemDropType(id: ItemId.MIRECAP, weight: 1)],
    ),
  ),
  RANARR(
    HerbEntityDefinition(
      name: "Ranarr Weed",
      iconAsset: "assets/images/entities/ranarr.png",
      requiredLevel: 25,
      defence: 25,
      itemDrops: [ItemDropType(id: ItemId.RANARR_WEED, weight: 1)],
    ),
  ),
  TOADFLAX(
    HerbEntityDefinition(
      name: "Toadflax",
      iconAsset: "assets/images/entities/toadflax.png",
      requiredLevel: 30,
      defence: 30,
      itemDrops: [ItemDropType(id: ItemId.TOADFLAX, weight: 1)],
    ),
  ),
  // the prairie's grasses: sweetgrass for the utility potions, bluestem
  // for the greater ones
  SWEETGRASS(
    HerbEntityDefinition(
      name: "Sweetgrass",
      iconAsset: "assets/images/entities/sweetgrass.png",
      requiredLevel: 30,
      defence: 30,
      itemDrops: [ItemDropType(id: ItemId.SWEETGRASS, weight: 1)],
    ),
  ),
  BLUESTEM(
    HerbEntityDefinition(
      name: "Bluestem",
      iconAsset: "assets/images/entities/bluestem.png",
      requiredLevel: 35,
      defence: 35,
      itemDrops: [ItemDropType(id: ItemId.BLUESTEM, weight: 1)],
    ),
  ),
  IRIT(
    HerbEntityDefinition(
      name: "Irit Leaf",
      iconAsset: "assets/images/entities/saltwort.png",
      requiredLevel: 40,
      defence: 40,
      itemDrops: [ItemDropType(id: ItemId.IRIT_LEAF, weight: 1)],
    ),
  ),
  AVANTOE(
    HerbEntityDefinition(
      name: "Avantoe",
      iconAsset: "assets/images/entities/avantoe.png",
      requiredLevel: 48,
      defence: 48,
      itemDrops: [ItemDropType(id: ItemId.AVANTOE, weight: 1)],
    ),
  ),
  KWUARM(
    HerbEntityDefinition(
      name: "Kwuarm",
      iconAsset: "assets/images/entities/duskthorn.png",
      requiredLevel: 54,
      defence: 54,
      itemDrops: [ItemDropType(id: ItemId.KWUARM, weight: 1)],
    ),
  ),
  SNAPDRAGON(
    HerbEntityDefinition(
      name: "Snapdragon",
      iconAsset: "assets/images/entities/bramblewort.png",
      requiredLevel: 59,
      defence: 59,
      itemDrops: [ItemDropType(id: ItemId.SNAPDRAGON, weight: 1)],
    ),
  ),
  CADANTINE(
    HerbEntityDefinition(
      name: "Cadantine",
      iconAsset: "assets/images/entities/cadantine.png",
      requiredLevel: 65,
      defence: 65,
      itemDrops: [ItemDropType(id: ItemId.CADANTINE, weight: 1)],
    ),
  ),
  LANTADYME(
    HerbEntityDefinition(
      name: "Lantadyme",
      iconAsset: "assets/images/entities/lantadyme.png",
      requiredLevel: 67,
      defence: 67,
      itemDrops: [ItemDropType(id: ItemId.LANTADYME, weight: 1)],
    ),
  ),
  DWARF_WEED(
    HerbEntityDefinition(
      name: "Dwarf Weed",
      iconAsset: "assets/images/entities/dwarf_weed.png",
      requiredLevel: 70,
      defence: 70,
      itemDrops: [ItemDropType(id: ItemId.DWARF_WEED, weight: 1)],
    ),
  ),
  TORSTOL(
    HerbEntityDefinition(
      name: "Torstol",
      iconAsset: "assets/images/entities/torstol.png",
      requiredLevel: 75,
      defence: 75,
      itemDrops: [ItemDropType(id: ItemId.TORSTOL, weight: 1)],
    ),
  ),

  // the zone herbs: each grows in one zone, and each potion tier brews
  // from two of them (design/ALCHEMY_POTIONS.md). Mirecap and Bluestem
  // above are two of the twelve; the old ladder grows nowhere now.
  MEADOWSWEET(
    HerbEntityDefinition(
      name: "Meadowsweet",
      iconAsset: "assets/images/entities/meadowsweet.png",
      requiredLevel: 1,
      defence: 1,
      itemDrops: [ItemDropType(id: ItemId.MEADOWSWEET, weight: 1)],
    ),
  ),
  BRAMBLEWORT(
    HerbEntityDefinition(
      name: "Bramblewort",
      iconAsset: "assets/images/entities/bramblewort.png",
      requiredLevel: 5,
      defence: 5,
      itemDrops: [ItemDropType(id: ItemId.BRAMBLEWORT, weight: 1)],
    ),
  ),
  REEDMINT(
    HerbEntityDefinition(
      name: "Reedmint",
      iconAsset: "assets/images/entities/reedmint.png",
      requiredLevel: 13,
      defence: 13,
      itemDrops: [ItemDropType(id: ItemId.REEDMINT, weight: 1)],
    ),
  ),
  DUSKTHORN(
    HerbEntityDefinition(
      name: "Duskthorn",
      iconAsset: "assets/images/entities/duskthorn.png",
      requiredLevel: 18,
      defence: 18,
      itemDrops: [ItemDropType(id: ItemId.DUSKTHORN, weight: 1)],
    ),
  ),
  SILT_LILY(
    HerbEntityDefinition(
      name: "Silt Lily",
      iconAsset: "assets/images/entities/silt_lily.png",
      requiredLevel: 21,
      defence: 21,
      itemDrops: [ItemDropType(id: ItemId.SILT_LILY, weight: 1)],
    ),
  ),
  SALTWORT(
    HerbEntityDefinition(
      name: "Saltwort",
      iconAsset: "assets/images/entities/saltwort.png",
      requiredLevel: 30,
      defence: 30,
      itemDrops: [ItemDropType(id: ItemId.SALTWORT, weight: 1)],
    ),
  ),
  GLIMMERCAP(
    HerbEntityDefinition(
      name: "Glimmercap",
      iconAsset: "assets/images/entities/glimmercap.png",
      requiredLevel: 50,
      defence: 50,
      itemDrops: [ItemDropType(id: ItemId.GLIMMERCAP, weight: 1)],
    ),
  ),
  BLOODROOT(
    HerbEntityDefinition(
      name: "Bloodroot",
      iconAsset: "assets/images/entities/bloodroot.png",
      requiredLevel: 55,
      defence: 55,
      itemDrops: [ItemDropType(id: ItemId.BLOODROOT, weight: 1)],
    ),
  ),
  FROSTBLOOM(
    HerbEntityDefinition(
      name: "Frostbloom",
      iconAsset: "assets/images/entities/frostbloom.png",
      requiredLevel: 80,
      defence: 80,
      itemDrops: [ItemDropType(id: ItemId.FROSTBLOOM, weight: 1)],
    ),
  ),
  EMBERROOT(
    HerbEntityDefinition(
      name: "Emberroot",
      iconAsset: "assets/images/entities/emberroot.png",
      requiredLevel: 89,
      defence: 89,
      itemDrops: [ItemDropType(id: ItemId.EMBERROOT, weight: 1)],
    ),
  ),

  // ── ALCHEMY STATION ─────────────────────────────────────────────
  // CraftingEntityDefinition with craftingSkill: SkillId.ALCHEMY, the
  // counterpart to the ALCHEMY REAGENTS and POTIONS item sections.
  ALCHEMY_STATION(
    CraftingEntityDefinition(
      name: "Alchemy Station",
      craftingSkill: SkillId.ALCHEMY,
      iconAsset: "assets/icons/alchemy_station.png",
    ),
  ),

  // ── COMBAT ─────────────────────────────────────────────────────
  // CombatEntityDefinition. Stats are not written here: the shared
  // CombatArchetype sets the art and how it fights, and each monster
  // names its own rung of the Fibonacci ladder with fibLevel (see
  // CombatEntityDefinition.level). Monsters are all common: the
  // definition takes no rarity.
  //
  // Ordered by archetype tier, and within a tier by the zone the monster
  // belongs to. A monster that writes no drops inherits its archetype's,
  // scaled by how many rungs above the archetype's lootFibLevel it stands
  // (see CombatEntityDefinition.itemDrops); one that writes itemDrops or
  // bonusDrops replaces that table, and extraItemDrops / extraBonusDrops
  // add to it.

  //
  // Tier 3 - Level 3
  //
  // Chicken · roster tier 1 · farm
  // its own meat and its feather on every kill, in place of the class's
  // generic meat
  CHICKEN(
    CombatEntityDefinition(
      chicken,
      fibLevel: 2,
      name: "Chicken",
      dropsClassItems: false,
      reagentChance: 1.0,
    ),
  ),

  //
  // Tier 4 - Level 5
  //
  // Cow · roster tier 1 · farm
  // cow meat in place of the class's generic meat
  COW(
    CombatEntityDefinition(
      cow,
      fibLevel: 3,
      name: "Cow",
      dropsClassItems: false,
    ),
  ),
  COW_BOSS(
    CombatEntityDefinition(
      cow,
      fibLevel: 4,
      name: "Bo",
      isDungeonBoss: true,
      // cow meat and beef in place of the class's generic meat, and a
      // proper pile of hides
      dropsClassItems: false,
      hideLowCount: 5,
      hideHighCount: 10,
      itemDrops: [
        ItemDropType(
          id: ItemId.COW_MEAT,
          weight: 1,
          lowCount: 20,
          highCount: 50,
        ),
        ItemDropType(
          id: ItemId.COOKED_BEEF,
          weight: 1,
          lowCount: 20,
          highCount: 50,
        ),
      ],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.COWHIDE_JERKIN, rarity: Rarity.COMMON),
          ],
        ),
        DropRoll(
          chance: 0.035,
          entries: [
            ItemDropType(id: ItemId.COWHIDE_JERKIN, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [ItemDropType(id: ItemId.MOOD_RING, rarity: Rarity.COMMON)],
        ),
        DropRoll(
          chance: 0.035,
          entries: [
            ItemDropType(id: ItemId.MOOD_RING, rarity: Rarity.UNCOMMON),
          ],
        ),
      ],
    ),
  ),

  //
  // Tier 5 - Level 8
  //
  // Giant Rat · roster tier 1 · farm
  GIANT_RAT(CombatEntityDefinition(giantRat, fibLevel: 4, name: "Giant Rat")),

  //
  // Tier 6 - Level 13
  //
  // Rotwood Scarecrow · roster tier 1 · farm
  ROTWOOD_SCARECROW(
    // a golem for its ore, but straw carries no gems and no ichor
    CombatEntityDefinition(
      scarecrow,
      fibLevel: 4,
      name: "Rotwood Scarecrow",
      dropsClassBonus: false,
      reagentChance: 0,
    ),
  ),
  ROTWOOD_SCARECROW_BOSS(
    CombatEntityDefinition(
      scarecrow,
      fibLevel: 5,
      name: "Brainless",
      isDungeonBoss: true,
      itemDrops: [
        ItemDropType(id: ItemId.LOGS, weight: 1, lowCount: 20, highCount: 50),
        ItemDropType(
          id: ItemId.IRON_ORE,
          weight: 1,
          lowCount: 20,
          highCount: 50,
        ),
        ItemDropType(
          id: ItemId.COPPER_BAR,
          weight: 1,
          lowCount: 20,
          highCount: 50,
        ),
        ItemDropType(
          id: ItemId.COPPER_ORE,
          weight: 1,
          lowCount: 20,
          highCount: 50,
        ),
      ],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.SCARECROW_LEGGINGS, rarity: Rarity.COMMON),
          ],
        ),
        DropRoll(
          chance: 0.035,
          entries: [
            ItemDropType(
              id: ItemId.SCARECROW_LEGGINGS,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.FARMHAND_GLOVES, rarity: Rarity.COMMON),
          ],
        ),
        DropRoll(
          chance: 0.035,
          entries: [
            ItemDropType(id: ItemId.FARMHAND_GLOVES, rarity: Rarity.UNCOMMON),
          ],
        ),
      ],
    ),
  ),
  ROTWOOD_SCARECROW_1(
    CombatEntityDefinition(
      scarecrow,
      fibLevel: 6,
      name: "Rotwood Scarecrow",
      itemDrops: [
        ItemDropType(id: ItemId.LOGS, weight: 1, lowCount: 1, highCount: 4),
        ItemDropType(id: ItemId.IRON_ORE, weight: 1, lowCount: 1, highCount: 2),
      ],
      // a rare pitchfork is the ordinary one at Rarity.RARE - two rungs up
      // its ladder - which is what retired the separate RARE_PITCHFORK item
      bonusDrops: [
        DropRoll(
          chance: 0.50,
          entries: [ItemDropType(id: ItemId.PITCHFORK, rarity: Rarity.RARE)],
        ),
      ],
    ),
  ),

  //
  // Tier 7 - Level 21
  //
  // Giant Spider · roster tier 2 · forest
  GIANT_SPIDER(
    CombatEntityDefinition(
      spider,
      fibLevel: 5,
      name: "Giant Spider",
      // below the archetype's loot rung, so it writes its own tables
      itemDrops: [],
      // its venom on every kill
      reagentChance: 1.0,
    ),
  ),
  GIANT_SPIDER_UNCOMMON(
    CombatEntityDefinition(
      spider,
      fibLevel: 6,
      name: "Den Spider",
      itemDrops: [],
      // its venom on every kill
      reagentChance: 1.0,
    ),
  ),
  // the Spider Den's Webbed Thicket boss: a rare giant spider, with the
  // regulars' drops in bulk
  THICKET_WEAVER(
    CombatEntityDefinition(
      spider,
      fibLevel: 7,
      name: "Thicket Weaver",
      isDungeonBoss: true,
      // a bulk haul of its silk, and a pile of venom
      itemDrops: [ItemDropType(id: ItemId.SILK, lowCount: 20, highCount: 40)],
      reagentLowCount: 5,
      reagentHighCount: 10,
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.3,
          entries: [
            ItemDropType(id: ItemId.WEAVERS_HOOD, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [ItemDropType(id: ItemId.WEAVERS_HOOD, rarity: Rarity.RARE)],
        ),
        DropRoll(
          chance: 0.3,
          entries: [
            ItemDropType(id: ItemId.WEBBED_CLOAK, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [ItemDropType(id: ItemId.WEBBED_CLOAK, rarity: Rarity.RARE)],
        ),
      ],
    ),
  ),
  // Forest Wolf · roster tier 2 · forest
  FOREST_WOLF(
    CombatEntityDefinition(
      wolf,
      fibLevel: 4,
      name: "Forest Wolf",
      // below the archetype's loot rung, so it writes its own tables
      itemDrops: [ItemDropType(id: ItemId.FANG, weight: 1)],
    ),
  ),
  FOREST_WOLF_UNCOMMON(
    CombatEntityDefinition(
      wolf,
      fibLevel: 5,
      name: "Elder Forest Wolf",
      itemDrops: [
        ItemDropType(
          id: ItemId.THIN_HIDE,
          lowCount: 2,
          highCount: 5,
          weight: 1,
        ),
      ],
      // the den's cloak, a rare stray from the Cave Bear's floor
      extraBonusDrops: [
        DropRoll(
          chance: 0.02,
          entries: [
            ItemDropType(id: ItemId.WOLF_DEN_CLOAK, rarity: Rarity.UNCOMMON),
          ],
        ),
      ],
    ),
  ),
  FOREST_WOLF_RARE(
    CombatEntityDefinition(
      wolf,
      fibLevel: 6,
      name: "Alpha Forest Wolf",
      itemDrops: [
        ItemDropType(id: ItemId.WOOL_CLOAK, weight: .1),
        ItemDropType(
          id: ItemId.WOOL_CLOAK,
          weight: .01,
          rarity: Rarity.UNCOMMON,
        ),
        ItemDropType(id: ItemId.WOOL_CLOAK, weight: .002, rarity: Rarity.RARE),
      ],
    ),
  ),
  // the Wolf Den's Deep Lair boss: a forest wolf's drops, and its own two
  // den pieces, the chestguard and the boots
  DEN_ALPHA_WOLF(
    CombatEntityDefinition(
      wolf,
      fibLevel: 6,
      name: "Den Alpha Wolf",
      isDungeonBoss: true,
      // a bulk haul of meat, the way the Grainery's bosses pay
      itemDrops: [
        ItemDropType(id: ItemId.MARBLED_MEAT, lowCount: 20, highCount: 50),
        ItemDropType(
          id: ItemId.COOKED_MARBLED_MEAT,
          lowCount: 20,
          highCount: 50,
        ),
      ],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.33,
          entries: [
            ItemDropType(id: ItemId.WOLF_DEN_CHESTGUARD, rarity: Rarity.COMMON),
          ],
        ),
        DropRoll(
          chance: 0.11,
          entries: [
            ItemDropType(
              id: ItemId.WOLF_DEN_CHESTGUARD,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.33,
          entries: [
            ItemDropType(id: ItemId.WOLF_DEN_BOOTS, rarity: Rarity.COMMON),
          ],
        ),
        DropRoll(
          chance: 0.11,
          entries: [
            ItemDropType(id: ItemId.WOLF_DEN_BOOTS, rarity: Rarity.UNCOMMON),
          ],
        ),
      ],
    ),
  ),
  // Giant Bat · roster tier 2 · mine
  GIANT_BAT(
    CombatEntityDefinition(
      giantBat,
      fibLevel: 6,
      name: "Giant Bat",
      // below the archetype's loot rung, so it writes its own tables: the
      // archetype's lines as written, nothing scaled up
      itemDrops: [],
    ),
  ),
  GIANT_BAT_UNCOMMON(
    CombatEntityDefinition(giantBat, fibLevel: 7, name: "Cave Bat"),
  ),
  // Slime · roster tier 2 · mine
  SLIME(CombatEntityDefinition(slime, fibLevel: 7, name: "Bog Slime")),
  // the Wolf Den's Sunken Grotto trash, two rungs under the bat and slime
  // the open world fields, so the floor sits with the den's other two.
  // Below their archetypes' loot rung, so they write their own tables: the
  // archetype's lines at their smallest.
  GROTTO_BAT(
    CombatEntityDefinition(
      giantBat,
      fibLevel: 4,
      name: "Grotto Bat",
      itemDrops: [],
    ),
  ),
  GROTTO_SLIME(
    // its ichor on every kill
    CombatEntityDefinition(
      slime,
      fibLevel: 5,
      name: "Slime",
      itemDrops: [],
      reagentChance: 1.0,
    ),
  ),
  // Carrion Crow · swamp. Quick and fragile; picks the bog's dead clean.
  CARRION_CROW(
    CombatEntityDefinition(carrionCrow, fibLevel: 7, name: "Carrion Crow"),
  ),
  // the Drowned Fen's Reedbank boss: an uncommon crow at level 55, the
  // flock's quills in bulk, and its bracers
  // the Drowned Fen's first boss: a flytrap grown fat on the Reedbank's
  // crows. Replaced the Murder King, whose id stays for saves
  FENMAW_BLOOM(
    CombatEntityDefinition(
      mireFlytrap,
      fibLevel: 8,
      name: "Fenmaw Bloom",
      isDungeonBoss: true,
      // its haul: the swamp's combat herb, in bulk
      itemDrops: [
        ItemDropType(id: ItemId.MIRECAP, lowCount: 20, highCount: 40),
      ],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.3,
          entries: [
            ItemDropType(
              id: ItemId.THORNPETAL_CIRCLET,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.THORNPETAL_CIRCLET, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.3,
          entries: [
            ItemDropType(
              id: ItemId.SNARETENDRIL_BRACERS,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.SNARETENDRIL_BRACERS, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  // retired: the Drowned Fen's first boss before the Fenmaw Bloom. Kept
  // because the id is the save format
  MURDER_KING(
    CombatEntityDefinition(
      carrionCrow,
      fibLevel: 8,
      name: "Murder King",
      isDungeonBoss: true,
      itemDrops: [],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.3,
          entries: [
            ItemDropType(id: ItemId.CROWQUILL_CROWN, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.CROWQUILL_CROWN, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.3,
          entries: [
            ItemDropType(id: ItemId.CROWQUILL_BRACERS, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.CROWQUILL_BRACERS, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),

  //
  // Tier 8 - Level 34
  //
  // Goblin · roster tier 2 · forest
  // The goblin family shares one set of tables: the gear nests take each
  // goblin's quality as an override, so the family is one-word edits
  // rather than hand-written copies of the same six lines. The fish nest never takes one — only equipment
  // carries a quality.
  GOBLIN(
    CombatEntityDefinition(
      goblin,
      fibLevel: 3,
      name: "Goblin",
      // the short goblin table: its purse and leather, then [goblinDrops]
      dropsClassItems: false,
      itemDrops: [
        ItemDropType(id: ItemId.COINS, lowCount: 5, highCount: 15, weight: 4),
        NestedDrop(lightLeatherMinorArmorDropTable, weight: 1),
        ...goblinDrops,
      ],
    ),
  ),
  GOBLIN_UNCOMMON(
    CombatEntityDefinition(
      goblin,
      fibLevel: 4,
      name: "Goblin Skirmisher",
      // the short goblin table: its purse and leather, then [goblinDrops]
      dropsClassItems: false,
      itemDrops: [
        ItemDropType(id: ItemId.COINS, lowCount: 8, highCount: 24, weight: 4),
        NestedDrop(
          lightLeatherMinorArmorDropTable,
          weight: 1,
          rarity: Rarity.UNCOMMON,
        ),
        ...goblinDrops,
      ],
    ),
  ),
  GOBLIN_RARE(
    CombatEntityDefinition(
      goblin,
      fibLevel: 5,
      name: "Goblin Warrior",
      // the short goblin table: its purse and leather, then [goblinDrops]
      dropsClassItems: false,
      itemDrops: [
        ItemDropType(id: ItemId.COINS, lowCount: 13, highCount: 39, weight: 4),
        NestedDrop(
          lightLeatherMinorArmorDropTable,
          weight: 1,
          rarity: Rarity.RARE,
        ),
        ...goblinDrops,
      ],
    ),
  ),
  GOBLIN_EPIC(
    CombatEntityDefinition(
      goblin,
      fibLevel: 6,
      name: "Goblin General",
      itemDrops: [
        NestedDrop(cookedFishDropTable, weight: 2),
        NestedDrop(
          lightLeatherMinorArmorDropTable,
          weight: 1,
          rarity: Rarity.EPIC,
        ),
        ...goblinSupplyDrops,
      ],
      // written in full, so the common's bonus rolls stay its own
      bonusDrops: const [],
    ),
  ),
  GOBLIN_LEGENDARY(
    CombatEntityDefinition(
      goblin,
      fibLevel: 7,
      name: "Goblin Queen",
      itemDrops: [
        NestedDrop(cookedFishDropTable, weight: 2),
        NestedDrop(
          heavyLeatherMinorArmorDropTable,
          weight: 1,
          rarity: Rarity.LEGENDARY,
        ),
        ...goblinQueenSupplyDrops,
      ],
      // written in full, so the common's bonus rolls stay its own
      bonusDrops: const [],
    ),
  ),
  // Bear · roster tier 2 · forest
  BEAR(
    CombatEntityDefinition(
      bear,
      fibLevel: 4,
      name: "Bear",
      // below the archetype's loot rung, so it writes its own tables: the
      // archetype's lines as written, nothing scaled up
      itemDrops: [ItemDropType(id: ItemId.BEAR_RUMP, weight: 1)],
    ),
  ),
  BEAR_UNCOMMON(
    CombatEntityDefinition(
      bear,
      fibLevel: 5,
      name: "Grizzly Bear",
      itemDrops: [
        ItemDropType(
          id: ItemId.THIN_HIDE,
          lowCount: 2,
          highCount: 5,
          weight: 1,
        ),
        ItemDropType(
          id: ItemId.BEAR_RUMP,
          lowCount: 2,
          highCount: 3,
          weight: 1,
        ),
      ],
      // a Wolf Den piece no den boss owns
      extraBonusDrops: [
        DropRoll(
          chance: 0.02,
          entries: [
            ItemDropType(id: ItemId.WOLF_HIDE_BELT, rarity: Rarity.UNCOMMON),
          ],
        ),
      ],
    ),
  ),
  // the Wolf Den's Cave Entrance boss: a bear's drops, its own two den
  // pieces, the helm and the bear hide bracers, and the den's cloak as a
  // third (2026-12-12). The cloak was trash-only (the Elder Forest Wolf's
  // 2%); no other den boss could take it without giving up a piece of its
  // own, so this one boss carries three, an exception the loot-structure
  // test names
  CAVE_BEAR(
    CombatEntityDefinition(
      bear,
      fibLevel: 6,
      name: "Cave Bear",
      isDungeonBoss: true,
      // a bulk haul of meat, the way the Grainery's bosses pay
      itemDrops: [
        ItemDropType(id: ItemId.BEAR_RUMP, weight: 1),
        ItemDropType(id: ItemId.MARBLED_MEAT, lowCount: 20, highCount: 50),
        ItemDropType(
          id: ItemId.COOKED_MARBLED_MEAT,
          lowCount: 20,
          highCount: 50,
        ),
      ],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.33,
          entries: [
            ItemDropType(id: ItemId.WOLF_DEN_HELM, rarity: Rarity.COMMON),
          ],
        ),
        DropRoll(
          chance: 0.11,
          entries: [
            ItemDropType(id: ItemId.WOLF_DEN_HELM, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.33,
          entries: [
            ItemDropType(id: ItemId.BEAR_HIDE_BRACERS, rarity: Rarity.COMMON),
          ],
        ),
        DropRoll(
          chance: 0.11,
          entries: [
            ItemDropType(id: ItemId.BEAR_HIDE_BRACERS, rarity: Rarity.UNCOMMON),
          ],
        ),
        // the den's cloak, its third piece (see above)
        DropRoll(
          chance: 0.33,
          entries: [
            ItemDropType(id: ItemId.WOLF_DEN_CLOAK, rarity: Rarity.COMMON),
          ],
        ),
        DropRoll(
          chance: 0.11,
          entries: [
            ItemDropType(id: ItemId.WOLF_DEN_CLOAK, rarity: Rarity.UNCOMMON),
          ],
        ),
      ],
    ),
  ),
  // Mudlurc · roster tier 2 · swamp
  MUDLURC(CombatEntityDefinition(mudlurc, fibLevel: 7, name: "Mudlurc")),
  MUDLURC_WARRIOR(
    CombatEntityDefinition(
      mudlurc,
      fibLevel: 8,
      name: "Mudlurc Warrior",
      // the mudlurc's table a rung up, its gear at uncommon
      itemDrops: [
        ItemDropType(id: ItemId.COINS, lowCount: 55, highCount: 165, weight: 4),
        ItemDropType(
          id: ItemId.COOKED_CATFISH,
          lowCount: 1,
          highCount: 2,
          weight: 2,
        ),
        ItemDropType(id: ItemId.STEEL_BAR, lowCount: 1, highCount: 2),
        ItemDropType(id: ItemId.GREATER_FISHING_POTION, weight: 0.5),
        ItemDropType(
          id: ItemId.FISHBONE_DAGGER,
          rarity: Rarity.UNCOMMON,
          weight: 0.1,
        ),
        NestedDrop(
          [
            ItemDropType(id: ItemId.TANNED_LEATHER_BELT),
            ItemDropType(id: ItemId.TANNED_LEATHER_BOOTS),
            ItemDropType(id: ItemId.TANNED_LEATHER_BRACERS),
            ItemDropType(id: ItemId.TANNED_LEATHER_GLOVES),
          ],
          weight: 1,
          rarity: Rarity.UNCOMMON,
        ),
      ],
    ),
  ),
  // Fungal Monster · roster tier 2 · swamp
  FUNGAL_MONSTER(
    CombatEntityDefinition(fungalMonster, fibLevel: 8, name: "Fungal Monster"),
  ),
  FUNGAL_MONSTER_UNCOMMON(
    CombatEntityDefinition(
      fungalMonster,
      fibLevel: 9,
      name: "Fungal Monster",
      itemDrops: [],
    ),
  ),
  // the Wolf Den's Sunken Grotto boss: a fungal monster's drops, and its own
  // two den pieces, the redcap ring and the gloves
  GROTTO_FUNGAL_MONSTER(
    CombatEntityDefinition(
      fungalMonster,
      fibLevel: 6,
      name: "Grotto Fungal Monster",
      isDungeonBoss: true,
      // a bulk haul: one stack of the grotto's growth per kill, kept to
      // the forest's own tier
      itemDrops: [
        ItemDropType(id: ItemId.MEADOWSWEET, lowCount: 10, highCount: 30),
        ItemDropType(id: ItemId.DUSKTHORN, lowCount: 10, highCount: 30),
        ItemDropType(id: ItemId.OAK_LOGS, lowCount: 10, highCount: 30),
      ],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.33,
          entries: [
            ItemDropType(id: ItemId.WOLF_DEN_LEGGUARDS, rarity: Rarity.COMMON),
          ],
        ),
        DropRoll(
          chance: 0.11,
          entries: [
            ItemDropType(
              id: ItemId.WOLF_DEN_LEGGUARDS,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.33,
          entries: [
            ItemDropType(id: ItemId.REDCAP_RING, rarity: Rarity.COMMON),
          ],
        ),
        DropRoll(
          chance: 0.11,
          entries: [
            ItemDropType(id: ItemId.REDCAP_RING, rarity: Rarity.UNCOMMON),
          ],
        ),
      ],
    ),
  ),
  // Ooze · swamp. The slime grown old in the bog: the same ooze in bulk,
  // and the core it was named for, often enough to brew with.
  OOZE(CombatEntityDefinition(ooze, fibLevel: 8, name: "Ooze")),
  // the Drowned Fen's Ooze Pits boss: an ooze at level 55, its cores in
  // bulk, and its belt
  PRIMORDIAL_OOZE(
    CombatEntityDefinition(
      ooze,
      fibLevel: 8,
      name: "Primordial Ooze",
      isDungeonBoss: true,
      // its haul: a stack of runes, the class's top enchanting line
      itemDrops: [
        ItemDropType(id: ItemId.ENCHANTING_RUNE, lowCount: 5, highCount: 10),
      ],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.3,
          entries: [
            ItemDropType(id: ItemId.MURKHIDE_CUIRASS, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.MURKHIDE_CUIRASS, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.3,
          entries: [
            ItemDropType(id: ItemId.OOZE_SLICK_GLOVES, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.OOZE_SLICK_GLOVES, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  // Murkjaw · swamp. The bog's rare ambusher, and the only thing that
  // drops its fang - the super attack potion's reagent.
  MURKJAW(CombatEntityDefinition(murkjaw, fibLevel: 8, name: "Murkjaw")),
  // Mire Flytrap · blackmire swamp, L55
  MIRE_FLYTRAP(
    CombatEntityDefinition(mireFlytrap, fibLevel: 8, name: "Mire Flytrap"),
  ),
  // the Drowned Fen's last boss: an uncommon murkjaw at level 89, the hide and
  // fang in bulk, and its pauldrons
  // the Drowned Fen's last boss: a moss golem grown huge in the nest's
  // standing water. Replaced the Murkjaw Matriarch, whose id stays for
  // saves. Below its archetype's loot rung (11), so it writes its own
  // tables
  MOSSHEART_COLOSSUS(
    CombatEntityDefinition(
      mossGolem,
      fibLevel: 9,
      name: "Mossheart Colossus",
      isDungeonBoss: true,
      dropsClassItems: false,
      dropsClassBonus: false,
      // its haul: coal in bulk, with the golem's steel and its tier's herbs
      itemDrops: [
        ItemDropType(id: ItemId.COAL, lowCount: 20, highCount: 40),
        ItemDropType(
          id: ItemId.STEEL_BAR,
          lowCount: 2,
          highCount: 4,
          weight: 2,
        ),
        NestedDrop([
          ItemDropType(id: ItemId.GLIMMERCAP, lowCount: 2, highCount: 4),
          ItemDropType(id: ItemId.BLOODROOT, lowCount: 2, highCount: 4),
        ], weight: 2),
      ],
      // the stone at its heart: a gem every kill
      bonusDrops: [DropRoll(entries: gemDropTable)],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.3,
          entries: [
            ItemDropType(
              id: ItemId.MOSSBOUND_LEGGUARDS,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.MOSSBOUND_LEGGUARDS, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.3,
          entries: [
            ItemDropType(id: ItemId.MOSSHEART_CHARM, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.MOSSHEART_CHARM, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  // retired: the Drowned Fen's last boss before the Mossheart Colossus.
  // Kept because the id is the save format
  MURKJAW_MATRIARCH(
    CombatEntityDefinition(
      murkjaw,
      fibLevel: 9,
      name: "Murkjaw Matriarch",
      isDungeonBoss: true,
      // its meat in bulk, raw and cooked, in place of the class's meat
      dropsClassItems: false,
      itemDrops: [
        ItemDropType(id: ItemId.PRIME_MEAT, lowCount: 20, highCount: 40),
        ItemDropType(id: ItemId.COOKED_PRIME_MEAT, lowCount: 20, highCount: 40),
      ],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.3,
          entries: [
            ItemDropType(id: ItemId.MURKJAW_LEGGUARDS, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.MURKJAW_LEGGUARDS, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.3,
          entries: [
            ItemDropType(
              id: ItemId.MURKJAW_FANG_CHARM,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.MURKJAW_FANG_CHARM, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  // Kobold · roster tier 2 · mine
  KOBOLD(CombatEntityDefinition(kobold, fibLevel: 7, name: "Kobold")),

  //
  // Tier 9 - Level 55
  //
  // Skeleton · roster tier 3 · dark forest
  SKELETON(CombatEntityDefinition(skeleton, fibLevel: 6, name: "Skeleton")),
  SKELETON_UNCOMMON(
    CombatEntityDefinition(skeleton, fibLevel: 7, name: "Skeleton Warrior"),
  ),
  // Zombie · roster tier 3 · dark forest
  ZOMBIE(
    CombatEntityDefinition(
      zombie,
      fibLevel: 7,
      name: "Zombie",
      // below the archetype's loot rung, so it writes its own tables
      itemDrops: [],
      bonusDrops: [DropRoll(entries: tatteredClothDropTable, chance: 0.04)],
    ),
  ),
  ZOMBIE_UNCOMMON(
    CombatEntityDefinition(zombie, fibLevel: 8, name: "Rotting Zombie"),
  ),
  // the Spider Den's Cocoon Hollow boss: an uncommon zombie, drops and all
  // (inherited from the common), kept apart from the regulars the
  // Broodmother's Lair fields
  THICKET_ZOMBIE(
    CombatEntityDefinition(
      zombie,
      fibLevel: 8,
      name: "Cocooned Zombie",
      isDungeonBoss: true,
      // a bulk purse, its flesh as junk on top
      itemDrops: [
        ItemDropType(id: ItemId.COINS, lowCount: 200, highCount: 500),
      ],
      // none of the zombie's Tattered rags: those stay overworld loot. Its
      // ring is in its pieces below, once
      bonusDrops: const [],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.3,
          entries: [
            ItemDropType(id: ItemId.COCOONMAIL, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [ItemDropType(id: ItemId.COCOONMAIL, rarity: Rarity.RARE)],
        ),
        DropRoll(
          chance: 0.3,
          entries: [
            ItemDropType(id: ItemId.VENOMFANG_RING, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.VENOMFANG_RING, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  // Harpy · roster tier 3 · unplaced (id kept for saves)
  HARPY(CombatEntityDefinition(harpy, fibLevel: 8, name: "Harpy")),
  // Rock Ram · roster tier 3 · ironroot hills
  ROCK_RAM(CombatEntityDefinition(rockRam, fibLevel: 8, name: "Rock Ram")),
  // Naga · roster tier 3 · coast
  // kept short: coins, a catch, a bar, its dust and the ocean's bonfire
  // reagent, one potion, its junk, and the class's 5% iron gear roll. No
  // shell part
  NAGA(
    CombatEntityDefinition(
      naga,
      fibLevel: 8,
      name: "Naga",
      dropsClassItems: false,
      reagentChance: 0,
      itemDrops: [
        ItemDropType(id: ItemId.COINS, lowCount: 55, highCount: 165, weight: 4),
        ItemDropType(
          id: ItemId.COOKED_CATFISH,
          lowCount: 1,
          highCount: 2,
          weight: 2,
        ),
        ItemDropType(id: ItemId.STEEL_BAR, lowCount: 1, highCount: 2),
        ItemDropType(id: ItemId.ENCHANTING_ESSENCE, lowCount: 1, highCount: 2),
        ItemDropType(id: ItemId.AMBERGRIS, weight: 0.5),
        ItemDropType(id: ItemId.GREATER_FISHING_POTION, weight: 0.5),
      ],
    ),
  ),

  //
  // Tier 10 - Level 89
  //
  // Giant Scorpion · roster tier 3 · copperdust flats
  GIANT_SCORPION(
    CombatEntityDefinition(giantScorpion, fibLevel: 9, name: "Giant Scorpion"),
  ),
  // Imp · roster tier 3 · unplaced (cut from Ironroot Hills; id kept)
  IMP(CombatEntityDefinition(imp, fibLevel: 9, name: "Imp")),
  // ── STORMGRASS PRAIRIE ──
  // Orc · stormgrass prairie. The common is the level 55 raider and the
  // uncommon the level 89 warband, one archetype between them. The tusk is
  // the greater strength potion's reagent, and a tenth of kills carry off a
  // piece of steel kit
  ORC(CombatEntityDefinition(orc, fibLevel: 8, name: "Orc")),
  ORC_UNCOMMON(
    CombatEntityDefinition(
      orc,
      fibLevel: 9,
      name: "Orc",
      // a rung over the orc archetype's iron, so it carries steel instead,
      // at the quality the inherited roll would have raised it to
      bonusDrops: [
        DropRoll(
          entries: [NestedDrop(orcSteelDropTable, rarity: Rarity.UNCOMMON)],
          chance: 0.1,
        ),
      ],
    ),
  ),
  // Rattlesnake · stormgrass prairie, level 55. Its skin and its venom are
  // the greater defence and recovery potions' reagents
  RATTLESNAKE(
    CombatEntityDefinition(rattlesnake, fibLevel: 8, name: "Rattlesnake"),
  ),
  // Sabertooth · stormgrass prairie, level 89. The fang is the greater
  // attack potion's reagent; the pelt waits on leatherworking
  SABERTOOTH(
    CombatEntityDefinition(sabertooth, fibLevel: 9, name: "Sabertooth"),
  ),
  // Tempest Reach's second boss: an uncommon sabertooth at level 144, its
  // fangs in bulk, and its fang and mantle
  SABERTOOTH_ALPHA(
    CombatEntityDefinition(
      sabertooth,
      fibLevel: 10,
      name: "Sabertooth Alpha",
      isDungeonBoss: true,
      itemDrops: [],
      bonusDrops: [],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(
              id: ItemId.SABERTOOTH_HIDE_JERKIN,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(
              id: ItemId.SABERTOOTH_HIDE_JERKIN,
              rarity: Rarity.RARE,
            ),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.ALPHAS_MANTLE, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.ALPHAS_MANTLE, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  // Centaur · stormgrass prairie, level 89. The hoof is the greater stamina
  // potion's reagent; the sinew waits on fletching
  CENTAUR(CombatEntityDefinition(centaur, fibLevel: 9, name: "Centaur")),
  // Dust Devil · stormgrass prairie, level 89, and the first magic thing in
  // the game. The wind mote is the greater speed potion's reagent; the
  // essence feeds enchanting
  DUST_DEVIL(
    CombatEntityDefinition(dustDevil, fibLevel: 9, name: "Dust Devil"),
  ),

  //
  // Tier 11 - Level 144
  //
  // Wraith · roster tier 4 · dark forest
  WRAITH(
    CombatEntityDefinition(
      wraith,
      fibLevel: 9,
      name: "Wraith",
      // below the archetype's loot rung, so it writes its own tables: the
      // archetype's lines as written, nothing scaled up
      itemDrops: [
        ItemDropType(id: ItemId.ENCHANTING_RUNE, weight: 1),
        ItemDropType(id: ItemId.BLACK_GREATSWORD, weight: 0.2),
      ],
    ),
  ),
  // Banshee · roster tier 4 · dark forest
  BANSHEE(CombatEntityDefinition(banshee, fibLevel: 10, name: "Banshee")),
  // Troll · roster tier 4 · ironroot hills
  TROLL(CombatEntityDefinition(troll, fibLevel: 10, name: "Troll")),
  // Minotaur · roster tier 4 · mine
  MINOTAUR(CombatEntityDefinition(minotaur, fibLevel: 10, name: "Minotaur")),
  // Basilisk · roster tier 4 · redwall bluffs
  BASILISK(CombatEntityDefinition(basilisk, fibLevel: 10, name: "Basilisk")),
  // Dark Wizard · roster tier 4 · crypt
  DARK_WIZARD(
    CombatEntityDefinition(darkWizard, fibLevel: 10, name: "Dark Wizard"),
  ),
  // Gargoyle · roster tier 4 · redwall bluffs
  GARGOYLE(CombatEntityDefinition(gargoyle, fibLevel: 10, name: "Gargoyle")),
  // Cliff Chimera · roster tier 4 · redwall bluffs
  CLIFF_CHIMERA(
    CombatEntityDefinition(cliffChimera, fibLevel: 10, name: "Cliff Chimera"),
  ),

  //
  // Tier 12 - Level 233
  //
  // Moss Golem · roster tier 5 · swamp
  MOSS_GOLEM(
    CombatEntityDefinition(
      mossGolem,
      fibLevel: 9,
      name: "Moss Golem",
      // below the archetype's loot rung (11), so it writes its own tables.
      // Kept short: steel and coal (its rung's metal, no mithril), one
      // log, its tier's two herbs, its junk, and the one gem roll the
      // archetype carries
      dropsClassItems: false,
      dropsClassBonus: false,
      itemDrops: [
        ItemDropType(
          id: ItemId.STEEL_BAR,
          lowCount: 1,
          highCount: 3,
          weight: 2,
        ),
        ItemDropType(id: ItemId.COAL, lowCount: 2, highCount: 5, weight: 2),
        ItemDropType(
          id: ItemId.MAPLE_LOGS,
          lowCount: 2,
          highCount: 4,
          weight: 1,
        ),
        NestedDrop([
          ItemDropType(id: ItemId.GLIMMERCAP, lowCount: 1, highCount: 3),
          ItemDropType(id: ItemId.BLOODROOT, lowCount: 1, highCount: 3),
        ], weight: 2),
      ],
      // the stone it is grown over carries gems: the archetype's roll
      bonusDrops: [DropRoll(entries: gemDropTable, chance: 0.3)],
    ),
  ),

  // Hill Giant · roster tier 5 · ironroot hills
  HILL_GIANT(
    CombatEntityDefinition(hillGiant, fibLevel: 11, name: "Hill Giant"),
  ),
  // Earth Elemental · roster tier 5 · mine
  EARTH_ELEMENTAL(
    CombatEntityDefinition(
      earthElemental,
      fibLevel: 11,
      name: "Earth Elemental",
    ),
  ),
  // Earth Elemental · ironroot hills, level 144: the same archetype as the
  // level 233 elemental, its uncommon
  EARTH_ELEMENTAL_UNCOMMON(
    CombatEntityDefinition(
      earthElemental,
      fibLevel: 10,
      name: "Earth Elemental",
    ),
  ),
  // Ogre · roster tier 5 · mountains
  OGRE(CombatEntityDefinition(ogre, fibLevel: 11, name: "Ogre")),
  // Stone Golem · roster tier 5 · mountains
  STONE_GOLEM(
    CombatEntityDefinition(stoneGolem, fibLevel: 11, name: "Stone Golem"),
  ),
  // Griffin · roster tier 5 · redwall bluffs
  GRIFFIN(CombatEntityDefinition(griffin, fibLevel: 11, name: "Griffin")),
  // Roc Fledgling · roster tier 5 · redwall bluffs: a young roc on the rim, a
  // rung below the full-grown one on its archetype
  ROC_FLEDGLING(
    CombatEntityDefinition(roc, fibLevel: 11, name: "Roc Fledgling"),
  ),
  // Fire Elemental · roster tier 5 · volcanic
  FIRE_ELEMENTAL(
    CombatEntityDefinition(fireElemental, fibLevel: 11, name: "Fire Elemental"),
  ),
  // Water Elemental · roster tier 5 · coast
  WATER_ELEMENTAL(
    CombatEntityDefinition(
      waterElemental,
      fibLevel: 11,
      name: "Water Elemental",
    ),
  ),

  //
  // Tier 13 - Level 377
  //
  // Yeti · roster tier 6 · frozen peaks
  YETI(CombatEntityDefinition(yeti, fibLevel: 12, name: "Yeti")),
  // Iron Golem · roster tier 6 · volcanic
  IRON_GOLEM(
    CombatEntityDefinition(ironGolem, fibLevel: 12, name: "Iron Golem"),
  ),
  // Steel Golem · roster tier 6 · mine
  STEEL_GOLEM(
    CombatEntityDefinition(steelGolem, fibLevel: 12, name: "Steel Golem"),
  ),
  // Lich · roster tier 6 · crypt
  LICH(CombatEntityDefinition(lich, fibLevel: 12, name: "Lich")),
  // Cloud Giant · roster tier 6 · mountains
  CLOUD_GIANT(
    CombatEntityDefinition(cloudGiant, fibLevel: 12, name: "Cloud Giant"),
  ),
  // Roc · roster tier 6 · frozen peaks
  ROC(CombatEntityDefinition(roc, fibLevel: 12, name: "Roc")),
  // Wyvern · roster tier 6 · volcanic
  WYVERN(CombatEntityDefinition(wyvern, fibLevel: 12, name: "Wyvern")),
  // Drake · roster tier 6 · volcanic
  DRAKE(CombatEntityDefinition(drake, fibLevel: 12, name: "Drake")),

  //
  // Tier 14 - Level 610
  //
  // Kraken · roster tier 7 · deep water dungeon
  KRAKEN(CombatEntityDefinition(kraken, fibLevel: 13, name: "Kraken")),
  // Dragon · roster tier 7 · dragon's lair
  DRAGON(CombatEntityDefinition(dragon, fibLevel: 13, name: "Dragon")),
  // Lesser Demon · roster tier 7 · underworld
  LESSER_DEMON(
    CombatEntityDefinition(lesserDemon, fibLevel: 13, name: "Lesser Demon"),
  ),
  // Greater Demon · roster tier 7 · underworld
  GREATER_DEMON(
    CombatEntityDefinition(greaterDemon, fibLevel: 13, name: "Greater Demon"),
  ),

  // ── COMBAT · WEST COAST ────────────────────────────────────────
  // The three zones off Southwood Forest, each a band of the ladder:
  // Reedwater Vale 13–34, Mudmouth Delta 21–55, Saltwind Coast 34–89.

  // Reedwater Vale
  RIVER_TOAD(
    CombatEntityDefinition(riverToad, fibLevel: 5, name: "River Toad"),
  ),
  WATER_STRIDER(
    // a pond insect: no meat
    CombatEntityDefinition(
      waterStrider,
      fibLevel: 5,
      name: "Water Strider",
      dropsClassItems: false,
    ),
  ),
  // the fen's mudlurc a rung below its archetype's loot, so it writes its
  // own table: river fish and iron tools instead of steel and leather
  MUDLURC_FISHER(
    CombatEntityDefinition(
      mudlurc,
      fibLevel: 6,
      name: "Mudlurc Fisher",
      // a short table of its own in place of the humanoid class lines: its
      // purse, its catch, a bar, and now and then its potion or its rod
      dropsClassItems: false,
      itemDrops: [
        ItemDropType(id: ItemId.COINS, lowCount: 21, highCount: 63, weight: 4),
        ItemDropType(
          id: ItemId.COOKED_PIKE,
          lowCount: 1,
          highCount: 3,
          weight: 2,
        ),
        ItemDropType(
          id: ItemId.COPPER_BAR,
          lowCount: 1,
          highCount: 2,
          weight: 1,
        ),
        ItemDropType(id: ItemId.FISHING_POTION, weight: 0.5),
        ItemDropType(id: ItemId.COPPER_FISHING_ROD, weight: 0.3),
      ],
      bonusDrops: const [],
    ),
  ),
  RIVER_BOAR(
    CombatEntityDefinition(riverBoar, fibLevel: 6, name: "River Boar"),
  ),
  MINOR_WATER_ELEMENTAL(
    CombatEntityDefinition(
      minorWaterElemental,
      fibLevel: 5,
      name: "Minor Water Elemental",
    ),
  ),
  SNAPPING_TURTLE(
    CombatEntityDefinition(
      snappingTurtle,
      fibLevel: 7,
      name: "Snapping Turtle",
    ),
  ),

  // Mudmouth Delta
  MUD_CRAB(CombatEntityDefinition(mudCrab, fibLevel: 6, name: "Mud Crab")),
  MIRE_HIPPO(
    CombatEntityDefinition(mireHippo, fibLevel: 7, name: "Mire Hippo"),
  ),
  CROCODILE(CombatEntityDefinition(crocodile, fibLevel: 8, name: "Crocodile")),

  // Saltwind Coast (the coast's naga is the roster's NAGA)
  // the mud crab a rung up: its meat and junk scaled, a broken shell of
  // its own, and no reagent: no shell part, no ambergris
  SHORE_CRAB(
    CombatEntityDefinition(
      crab,
      fibLevel: 7,
      name: "Shore Crab",
      itemDrops: [ItemDropType(id: ItemId.BROKEN_CARAPACE, weight: 1)],
      reagentChance: 0,
    ),
  ),
  // the Reedmaze's minor water elemental three rungs up: its motes, junk
  // and class lines scaled, no reagent part
  TIDAL_ELEMENTAL(
    CombatEntityDefinition(
      minorWaterElemental,
      fibLevel: 8,
      name: "Tidal Elemental",
    ),
  ),
  SEA_SERPENT(
    CombatEntityDefinition(seaSerpent, fibLevel: 9, name: "Sea Serpent"),
  ),
  // nests on the sea cliffs: its tier's meat and feathers, nothing more
  ALBATROSS(CombatEntityDefinition(albatross, fibLevel: 7, name: "Albatross")),

  // ── COMBAT · WEST-COAST DUNGEON BOSSES ─────────────────────────
  // One at the end of each card of the coast's three dungeons, each on its
  // zone monster's archetype, so it shares that monster's art. A boss's main
  // table is its material haul; its uniques ride the bonus rolls at its
  // band's two rarities (design/DUNGEON_LOOT_GUIDE.md).
  //
  // The Reedmaze · Reedwater Vale · level 34, tier 2 (uncommon / rare)
  OLD_CROAKER(
    CombatEntityDefinition(
      riverToad,
      fibLevel: 7,
      name: "Old Croaker",
      isDungeonBoss: true,
      // its legs in bulk, raw and cooked, in place of the class's meat
      dropsClassItems: false,
      itemDrops: [
        ItemDropType(id: ItemId.TOAD_LEGS, lowCount: 20, highCount: 40),
        ItemDropType(id: ItemId.COOKED_TOAD_LEGS, lowCount: 20, highCount: 40),
      ],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.3,
          entries: [
            ItemDropType(id: ItemId.CROAKERS_HIDE_VEST, rarity: Rarity.COMMON),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(
              id: ItemId.CROAKERS_HIDE_VEST,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.3,
          entries: [
            ItemDropType(id: ItemId.CROAKERS_CHARM, rarity: Rarity.COMMON),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.CROAKERS_CHARM, rarity: Rarity.UNCOMMON),
          ],
        ),
      ],
    ),
  ),
  // the Reedmaze's third boss, on the Wellspring floor: the helm the
  // dungeon lacked, and a flavor piece on the wrist
  WELLSPRING_ELEMENTAL(
    CombatEntityDefinition(
      minorWaterElemental,
      fibLevel: 7,
      name: "Wellspring Elemental",
      isDungeonBoss: true,
      // its motes in bulk
      itemDrops: [
        ItemDropType(id: ItemId.MOTE_OF_WATER, lowCount: 20, highCount: 40),
      ],
      // its pieces, at the band's two rarities
      // (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.3,
          entries: [
            ItemDropType(id: ItemId.RIVERMIST_HELM, rarity: Rarity.COMMON),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.RIVERMIST_HELM, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.3,
          entries: [
            ItemDropType(id: ItemId.EDDYGLASS_CUFFS, rarity: Rarity.COMMON),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.EDDYGLASS_CUFFS, rarity: Rarity.UNCOMMON),
          ],
        ),
      ],
    ),
  ),
  OLD_SNAPJAW(
    CombatEntityDefinition(
      snappingTurtle,
      fibLevel: 7,
      name: "Old Snapjaw",
      isDungeonBoss: true,
      // its meat in bulk, raw and cooked, in place of the class's meat
      dropsClassItems: false,
      itemDrops: [
        ItemDropType(id: ItemId.TURTLE_MEAT, lowCount: 20, highCount: 40),
        ItemDropType(
          id: ItemId.COOKED_TURTLE_MEAT,
          lowCount: 20,
          highCount: 40,
        ),
      ],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.3,
          entries: [
            ItemDropType(id: ItemId.SNAPJAW_GREAVES, rarity: Rarity.COMMON),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.SNAPJAW_GREAVES, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.3,
          entries: [
            ItemDropType(id: ItemId.TURTLESHELL_CLOAK, rarity: Rarity.COMMON),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.TURTLESHELL_CLOAK, rarity: Rarity.UNCOMMON),
          ],
        ),
      ],
    ),
  ),
  //
  // The Silt Warrens · Mudmouth Delta · 55, 55, 89, tier 3 (uncommon / rare)
  OLD_MUDCLAW(
    CombatEntityDefinition(
      crab,
      fibLevel: 8,
      name: "Old Mudclaw",
      isDungeonBoss: true,
      // its meat in bulk, raw and cooked, in place of the class's meat
      dropsClassItems: false,
      itemDrops: [
        ItemDropType(id: ItemId.CRAB_MEAT, lowCount: 20, highCount: 40),
        ItemDropType(id: ItemId.COOKED_CRAB_MEAT, lowCount: 20, highCount: 40),
      ],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.3,
          entries: [
            ItemDropType(id: ItemId.SILTSCALE_COIF, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.SILTSCALE_COIF, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.3,
          entries: [
            ItemDropType(id: ItemId.MUDCLAW_GRIPS, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.MUDCLAW_GRIPS, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  WALLOW_BULL(
    CombatEntityDefinition(
      mireHippo,
      fibLevel: 8,
      name: "Wallow Bull",
      isDungeonBoss: true,
      // the hippo's rump in bulk, raw and cooked, in place of the class's
      // meat: the only place it comes from
      dropsClassItems: false,
      itemDrops: [
        ItemDropType(id: ItemId.HIPPO_RUMP, lowCount: 20, highCount: 40),
        ItemDropType(id: ItemId.COOKED_HIPPO_RUMP, lowCount: 20, highCount: 40),
      ],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.3,
          entries: [
            ItemDropType(
              id: ItemId.WALLOWHIDE_HAUBERK,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.WALLOWHIDE_HAUBERK, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.3,
          entries: [
            ItemDropType(id: ItemId.WALLOWHIDE_TREADS, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.WALLOWHIDE_TREADS, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  MUDMAW(
    CombatEntityDefinition(
      crocodile,
      fibLevel: 8,
      name: "Mudmaw",
      isDungeonBoss: true,
      // no crocodile meat exists: its haul is the class's hearty meat in
      // bulk, raw and cooked, written so it replaces the 1-2 line
      itemDrops: [
        ItemDropType(id: ItemId.HEARTY_MEAT, lowCount: 20, highCount: 40),
        ItemDropType(
          id: ItemId.COOKED_HEARTY_MEAT,
          lowCount: 20,
          highCount: 40,
        ),
      ],
      // replaces the crocodile's heavy-leather roll, which would count as
      // eight more uniques: a bundle of steel bars on a tenth of kills
      bonusDrops: [
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.STEEL_BAR, lowCount: 5, highCount: 13),
          ],
        ),
      ],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.3,
          entries: [
            ItemDropType(
              id: ItemId.MUDMAW_HIDE_LEGGINGS,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.MUDMAW_HIDE_LEGGINGS, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.3,
          entries: [
            ItemDropType(id: ItemId.CROCSKIN_CLOAK, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.CROCSKIN_CLOAK, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  //
  // Brinedeep Caves · Saltwind Coast · level 89, tier 4 (rare / epic)
  BRINECRUSHER(
    CombatEntityDefinition(
      crab,
      fibLevel: 9,
      name: "Brinecrusher",
      isDungeonBoss: true,
      // its meat in bulk, raw and cooked, in place of the class's meat
      dropsClassItems: false,
      itemDrops: [
        ItemDropType(id: ItemId.CRAB_MEAT, lowCount: 20, highCount: 40),
        ItemDropType(id: ItemId.COOKED_CRAB_MEAT, lowCount: 20, highCount: 40),
      ],
      bonusDrops: [
        DropRoll(
          chance: 0.1,
          entries: [
            // steel: gear tier 3, its rung's tier
            ItemDropType(id: ItemId.STEEL_BAR, lowCount: 5, highCount: 13),
          ],
        ),
      ],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.BRINECRUSHER_HELM, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.BRINECRUSHER_HELM, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.BRINECLAW_BRACERS, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.BRINECLAW_BRACERS, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  NAGA_TIDECALLER(
    CombatEntityDefinition(
      naga,
      fibLevel: 9,
      name: "Naga Tidecaller",
      isDungeonBoss: true,
      // the class's lines written out, so its bar is steel (its rung's
      // tier), not the boss-raised adamantite. No class gear roll: a boss
      // drops its own pieces only
      dropsClassItems: false,
      dropsClassBonus: false,
      itemDrops: [
        ItemDropType(id: ItemId.COINS, lowCount: 89, highCount: 267, weight: 4),
        ItemDropType(id: ItemId.COOKED_WHITEFISH, lowCount: 1, highCount: 2),
        ItemDropType(id: ItemId.COOKED_STURGEON, lowCount: 1, highCount: 2),
        ItemDropType(id: ItemId.STEEL_BAR, lowCount: 1, highCount: 2),
        ItemDropType(
          id: ItemId.ENCHANTING_ESSENCE,
          lowCount: 3,
          highCount: 5,
          weight: 0.5,
        ),
        NestedDrop(grandPotionDropTable, weight: 1),
      ],
      // its haul: the ocean's bonfire reagent, every kill
      bonusDrops: [
        DropRoll(
          entries: [
            ItemDropType(id: ItemId.AMBERGRIS, lowCount: 5, highCount: 10),
          ],
        ),
      ],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(
              id: ItemId.PEARLSCALE_CUIRASS,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.PEARLSCALE_CUIRASS, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.SALTSCALE_SANDALS, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.SALTSCALE_SANDALS, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  LEVIATHAN(
    CombatEntityDefinition(
      seaSerpent,
      fibLevel: 9,
      name: "Leviathan",
      isDungeonBoss: true,
      // its meat in bulk, raw and cooked, in place of the class's meat
      dropsClassItems: false,
      itemDrops: [
        ItemDropType(id: ItemId.PRIME_MEAT, lowCount: 20, highCount: 40),
        ItemDropType(id: ItemId.COOKED_PRIME_MEAT, lowCount: 20, highCount: 40),
      ],
      bonusDrops: [],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(
              id: ItemId.LEVIATHAN_SCALE_GREAVES,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(
              id: ItemId.LEVIATHAN_SCALE_GREAVES,
              rarity: Rarity.RARE,
            ),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(
              id: ItemId.LEVIATHAN_TOOTH_RING,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.LEVIATHAN_TOOTH_RING, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),

  // ── COMBAT · NAMED CHARACTERS ──────────────────────────────────
  // One-offs that sit outside the roster, each its own archetype.
  FIELD_RAT(CombatEntityDefinition(fieldRat, fibLevel: 0, name: "Field Rat")),
  BIG_RED(
    CombatEntityDefinition(
      bigRed,
      fibLevel: 4,
      name: "Big Red",
      isDungeonBoss: true,
      itemDrops: [
        ItemDropType(
          id: ItemId.CHICKEN_MEAT,
          weight: 1,
          lowCount: 25,
          highCount: 50,
        ),
        ItemDropType(
          id: ItemId.COOKED_CHICKEN,
          weight: 1,
          lowCount: 25,
          highCount: 50,
        ),
      ],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.ROOSTER_CREST_CAP, rarity: Rarity.COMMON),
          ],
        ),
        DropRoll(
          chance: 0.035,
          entries: [
            ItemDropType(id: ItemId.ROOSTER_CREST_CAP, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.CHICKEN_CHARM, rarity: Rarity.COMMON),
          ],
        ),
        DropRoll(
          chance: 0.035,
          entries: [
            ItemDropType(id: ItemId.CHICKEN_CHARM, rarity: Rarity.UNCOMMON),
          ],
        ),
      ],
    ),
  ),
  GOBLIN_SCOUT(
    CombatEntityDefinition(
      goblinScout,
      fibLevel: 2,
      name: "Goblin Scout",
      itemDrops: [
        ItemDropType(id: ItemId.COPPER_DAGGER, weight: 1),
        ItemDropType(
          id: ItemId.COOKED_BLUEGILL,
          lowCount: 1,
          highCount: 3,
          weight: 1,
        ),
      ],
    ),
  ),
  GOBLIN_SEARGENT(
    CombatEntityDefinition(
      goblinSeargent,
      fibLevel: 4,
      name: "Goblin Sergeant",
      isDungeonBoss: true,
      itemDrops: [
        ItemDropType(id: ItemId.COPPER_DAGGER, weight: 1),
        ItemDropType(
          id: ItemId.COPPER_DAGGER,
          rarity: Rarity.UNCOMMON,
          weight: .1,
        ),
        ItemDropType(
          id: ItemId.COPPER_DAGGER,
          rarity: Rarity.RARE,
          weight: .01,
        ),
        ItemDropType(id: ItemId.MEADOWSWEET, weight: 1),
        ItemDropType(id: ItemId.ROUGH_LEATHER_BOOTS, weight: 1),
        ItemDropType(
          id: ItemId.COOKED_BLUEGILL,
          lowCount: 1,
          highCount: 3,
          weight: 1,
        ),
      ],
      // its uniques, at its band's two rarities (design/DUNGEON_LOOT_GUIDE.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.08,
          entries: [
            ItemDropType(id: ItemId.SERGEANTS_SHIV, rarity: Rarity.COMMON),
          ],
        ),
        DropRoll(
          chance: 0.03,
          entries: [
            ItemDropType(id: ItemId.SERGEANTS_SHIV, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.08,
          entries: [
            ItemDropType(id: ItemId.WARBAND_BELT, rarity: Rarity.COMMON),
          ],
        ),
        DropRoll(
          chance: 0.03,
          entries: [
            ItemDropType(id: ItemId.WARBAND_BELT, rarity: Rarity.UNCOMMON),
          ],
        ),
      ],
    ),
  ),
  SPIDER_BROODMOTHER(
    CombatEntityDefinition(
      spiderBroodmother,
      fibLevel: 8,
      name: "Spider Broodmother",
      isDungeonBoss: true,
      // a bulk haul of silk
      itemDrops: [ItemDropType(id: ItemId.SILK, lowCount: 20, highCount: 40)],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.3,
          entries: [
            ItemDropType(
              id: ItemId.BROODSILK_LEGGINGS,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.BROODSILK_LEGGINGS, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.3,
          entries: [
            ItemDropType(id: ItemId.WEBBED_BRACERS, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.WEBBED_BRACERS, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  GOBLIN_QUEEN(
    CombatEntityDefinition(
      goblinQueen,
      fibLevel: 11,
      name: "Goblin Queen",
      isDungeonBoss: true,
      // her hoard: a gem or a stack of bars on every kill
      itemDrops: [
        NestedDrop(gemDropTable, weight: 1),
        ItemDropType(
          id: ItemId.RUNITE_BAR,
          lowCount: 5,
          highCount: 13,
          weight: 1,
        ),
      ],
      // its uniques, at its band's two rarities (design/DUNGEON_LOOT_GUIDE.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [ItemDropType(id: ItemId.GOBLIN_CROWN, rarity: Rarity.RARE)],
        ),
        DropRoll(
          chance: 0.04,
          entries: [ItemDropType(id: ItemId.GOBLIN_CROWN, rarity: Rarity.EPIC)],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.GOBLIN_SCEPTER, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.GOBLIN_SCEPTER, rarity: Rarity.EPIC),
          ],
        ),
      ],
    ),
  ),
  // Tempest Reach's first boss, at level 144: the orcs' tusks in bulk, its
  // cleaver and warhelm, and a bundle of mithril bars on a tenth of kills
  ORC_WARLORD(
    CombatEntityDefinition(
      orcWarlord,
      fibLevel: 10,
      name: "Orc Warlord",
      isDungeonBoss: true,
      itemDrops: [],
      bonusDrops: [
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.MITHRIL_BAR, lowCount: 5, highCount: 13),
          ],
        ),
      ],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.WARLORDS_WARHELM, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.WARLORDS_WARHELM, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.WARLORDS_COLLAR, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.WARLORDS_COLLAR, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  // Tempest Reach's last boss, at level 144: wind motes in bulk, its
  // scepter and gauntlets, and on a tenth of kills the storm shard nothing
  // else drops
  TEMPEST(
    CombatEntityDefinition(
      tempest,
      fibLevel: 10,
      name: "Tempest",
      isDungeonBoss: true,
      itemDrops: [],
      bonusDrops: [
        DropRoll(chance: 0.1, entries: [ItemDropType(id: ItemId.STORM_SHARD)]),
      ],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.STORMHIDE_LEGS, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.STORMHIDE_LEGS, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(
              id: ItemId.GALEWRAP_GAUNTLETS,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.GALEWRAP_GAUNTLETS, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),

  // ── COMBAT · MOUNTAIN AND PEAK DUNGEON BOSSES ──────────────────
  // The mountains' zone monsters stop at 233 and the peaks' at 377: the
  // rung above each is held by these bosses alone, one at the end of each
  // card of the zone's dungeon. Each is its own entity on a roster
  // archetype, so it shares that monster's art and inherited loot.
  //
  // Spinehold Caverns · Greyspine Mountain · level 377
  //
  // the Hollow Arch's first boss, retired for the Bridge Troll; kept because
  // the id is the save format
  ELDER_ROC(CombatEntityDefinition(roc, fibLevel: 12, name: "Elder Roc")),
  // the bridge's own troll, grown a rung above the hills' ones
  BRIDGE_TROLL(
    CombatEntityDefinition(
      troll,
      fibLevel: 12,
      name: "Bridge Troll",
      isDungeonBoss: true,
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.ARCHWARDENS_HELM, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.ARCHWARDENS_HELM, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.TROLLHIDE_TREADS, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.TROLLHIDE_TREADS, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  STEEL_SENTINEL(
    CombatEntityDefinition(
      steelGolem,
      fibLevel: 12,
      name: "Steel Sentinel",
      isDungeonBoss: true,
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.SENTINELS_PLATE, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.SENTINELS_PLATE, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.SENTINELS_GORGET, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.SENTINELS_GORGET, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  GREYSPINE_DRAKE(
    CombatEntityDefinition(
      drake,
      fibLevel: 12,
      name: "Greyspine Drake",
      isDungeonBoss: true,
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(
              id: ItemId.DRAKESCALE_GREAVES,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.DRAKESCALE_GREAVES, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.WYRMCREST_RING, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.WYRMCREST_RING, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  // The Ashen Vaults · Ashridge Mountains · level 377
  ASH_WYVERN(
    CombatEntityDefinition(
      wyvern,
      fibLevel: 12,
      name: "Ash Wyvern",
      isDungeonBoss: true,
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.WYVERN_SKULL_HELM, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.WYVERN_SKULL_HELM, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.WYVERNWING_CLOAK, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.WYVERNWING_CLOAK, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  SLAG_WARDEN(
    CombatEntityDefinition(
      ironGolem,
      fibLevel: 12,
      name: "Slag Warden",
      isDungeonBoss: true,
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.ASHWEAVE_HAUBERK, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.ASHWEAVE_HAUBERK, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.SLAGPLATE_BRACERS, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.SLAGPLATE_BRACERS, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  // a fire elemental a rung above the ridge's own, fed by the vaults' slag
  HEART_OF_THE_RIDGE(
    CombatEntityDefinition(
      fireElemental,
      fibLevel: 12,
      name: "Heart of the Ridge",
      isDungeonBoss: true,
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(
              id: ItemId.RIDGEHEART_GREAVES,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.RIDGEHEART_GREAVES, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(
              id: ItemId.RIDGEHEART_GAUNTLETS,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.RIDGEHEART_GAUNTLETS, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  // Gaunt Tor · Ironroot Hills · level 233. Each boss is its roster
  // monster grown to the hills' top rung, on that monster's art.
  // the switchbacks' ram patriarch
  THUNDERHORN(
    CombatEntityDefinition(
      rockRam,
      fibLevel: 11,
      name: "Thunderhorn",
      isDungeonBoss: true,
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.THUNDERHORN_HELM, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.THUNDERHORN_HELM, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.RAMHIDE_MANTLE, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.RAMHIDE_MANTLE, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  // the cairn hollow's elemental, stacked stone over a living heart
  THE_CAIRNWARDEN(
    CombatEntityDefinition(
      earthElemental,
      fibLevel: 11,
      name: "The Cairnwarden",
      isDungeonBoss: true,
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.IRONROOT_CUIRASS, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.IRONROOT_CUIRASS, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(
              id: ItemId.CAIRNWARDENS_SIGNET,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.CAIRNWARDENS_SIGNET, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  // the giants' hall's lord
  THE_HILL_KING(
    CombatEntityDefinition(
      hillGiant,
      fibLevel: 11,
      name: "The Hill King",
      isDungeonBoss: true,
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(
              id: ItemId.CAIRNSTONE_GREAVES,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.CAIRNSTONE_GREAVES, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.GIANTBONE_BRACERS, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.GIANTBONE_BRACERS, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  // Hoarfrost Hollow · Frostcrown Peaks · level 610
  YETI_PATRIARCH(
    CombatEntityDefinition(
      yeti,
      fibLevel: 13,
      name: "Yeti Patriarch",
      isDungeonBoss: true,
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.YETI_HIDE_HELM, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.YETI_HIDE_HELM, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.YETI_CLAW_CHARM, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.YETI_CLAW_CHARM, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  FROST_GIANT(
    CombatEntityDefinition(
      frostGiant,
      fibLevel: 13,
      name: "Frost Giant",
      isDungeonBoss: true,
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(
              id: ItemId.FROSTGIANT_CUIRASS,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.FROSTGIANT_CUIRASS, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.FROSTGIANT_BOOTS, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.FROSTGIANT_BOOTS, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  FROST_WYRM(
    CombatEntityDefinition(
      frostWyrm,
      fibLevel: 13,
      name: "Frost Wyrm",
      isDungeonBoss: true,
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.WYRMSCALE_GREAVES, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.WYRMSCALE_GREAVES, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(
              id: ItemId.WYRMSCALE_GAUNTLETS,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.WYRMSCALE_GAUNTLETS, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  // Thunderhall · Stormcrown Peaks · level 610
  ROC_BROODMOTHER(
    CombatEntityDefinition(
      roc,
      fibLevel: 13,
      name: "Roc Broodmother",
      isDungeonBoss: true,
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.ROCFEATHER_HELM, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.ROCFEATHER_HELM, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.ROCPLUME_CLOAK, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.ROCPLUME_CLOAK, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  THUNDERBIRD(
    CombatEntityDefinition(
      thunderbird,
      fibLevel: 13,
      name: "Thunderbird",
      isDungeonBoss: true,
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(
              id: ItemId.STORMFEATHER_CUIRASS,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.STORMFEATHER_CUIRASS, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(
              id: ItemId.THUNDERBIRD_TALON_GAUNTLETS,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(
              id: ItemId.THUNDERBIRD_TALON_GAUNTLETS,
              rarity: Rarity.RARE,
            ),
          ],
        ),
      ],
    ),
  ),
  STORM_GIANT(
    CombatEntityDefinition(
      stormGiant,
      fibLevel: 13,
      name: "Storm Giant",
      isDungeonBoss: true,
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(
              id: ItemId.STORMGIANT_GREAVES,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.STORMGIANT_GREAVES, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.STORMGIANT_BOOTS, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.STORMGIANT_BOOTS, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  // The Caldera · Moltenspire Peaks · level 610
  CALDERA_LESSER_DEMON(
    CombatEntityDefinition(
      lesserDemon,
      fibLevel: 13,
      name: "Lesser Demon",
      isDungeonBoss: true,
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.IMP_HORN_HELM, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.IMP_HORN_HELM, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.EMBER_SIGNET, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [ItemDropType(id: ItemId.EMBER_SIGNET, rarity: Rarity.RARE)],
        ),
      ],
    ),
  ),
  CALDERA_GREATER_DEMON(
    CombatEntityDefinition(
      greaterDemon,
      fibLevel: 13,
      name: "Greater Demon",
      isDungeonBoss: true,
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.HELLPLATE_CUIRASS, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.HELLPLATE_CUIRASS, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.DEMONHIDE_BRACERS, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.DEMONHIDE_BRACERS, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  CALDERA_DRAGON(
    CombatEntityDefinition(
      dragon,
      fibLevel: 13,
      name: "Dragon",
      isDungeonBoss: true,
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(
              id: ItemId.DRAGONSCALE_GREAVES,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.DRAGONSCALE_GREAVES, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(
              id: ItemId.DRAGONCLAW_GAUNTLETS,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.DRAGONCLAW_GAUNTLETS, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),

  // ── COMBAT · MISTGRAVE HOLLOW ──────────────────────────────────
  // The haunted cemetery south of the darkwood and the Haunted Ruins
  // monastery in it, at Stormgrass Prairie's tier: regulars at 55 and 89,
  // a level-144 boss at the end of each of the ruins' floors. Each is a
  // named monster on an undead archetype, wearing that archetype's art.
  // The ones below their archetype's lootFibLevel write their own tables.
  //
  // level 55, the skeleton's loot a rung up
  RESTLESS_SKELETON(
    CombatEntityDefinition(skeleton, fibLevel: 8, name: "Restless Skeleton"),
  ),
  // level 89, the zombie's loot a rung up
  GRAVE_GHOUL(
    CombatEntityDefinition(
      zombie,
      fibLevel: 9,
      name: "Grave Ghoul",
      // the zombie's rags are a rung under a level-89 drop
      bonusDrops: [],
    ),
  ),
  // level 89
  WAILING_BANSHEE(
    CombatEntityDefinition(
      banshee,
      fibLevel: 9,
      name: "Wailing Banshee",
      itemDrops: [ItemDropType(id: ItemId.ENCHANTING_RUNE, weight: 1)],
    ),
  ),
  // level 89, the darkwood's wraith a rung down and thinner
  MIST_WRAITH(
    CombatEntityDefinition(
      wraith,
      fibLevel: 9,
      name: "Mist Wraith",
      itemDrops: [ItemDropType(id: ItemId.ENCHANTING_RUNE, weight: 1)],
    ),
  ),
  // level 89, the ruins' own: the brothers who stayed
  FALLEN_MONK(
    CombatEntityDefinition(
      darkWizard,
      fibLevel: 9,
      name: "Fallen Monk",
      // kept short: coins, its scrolls and wand, a meal, steel, its
      // enchanting dust and a herbalism draught from the monastery garden
      dropsClassItems: false,
      itemDrops: [
        ItemDropType(id: ItemId.COINS, lowCount: 55, highCount: 165, weight: 4),
        ItemDropType(
          id: ItemId.COOKED_WHITEFISH,
          lowCount: 1,
          highCount: 2,
          weight: 2,
        ),
        ItemDropType(id: ItemId.STEEL_BAR, lowCount: 1, highCount: 2),
        ItemDropType(
          id: ItemId.ENCHANTING_ESSENCE,
          lowCount: 1,
          highCount: 3,
          weight: 1,
        ),
        ItemDropType(id: ItemId.ENCHANTING_RUNE, weight: .5),
        ItemDropType(id: ItemId.GRAND_HERBALISM_POTION, weight: .5),
      ],
    ),
  ),
  // The Graveyard Gate's boss, level 144
  THE_GRAVEKEEPER(
    CombatEntityDefinition(
      skeleton,
      fibLevel: 10,
      name: "The Gravekeeper",
      isDungeonBoss: true,
      // gear only from its own pieces
      dropsClassBonus: false,
      // its haul: the burial fees it kept
      itemDrops: [
        ItemDropType(id: ItemId.COINS, lowCount: 1000, highCount: 2500),
      ],
      bonusDrops: [
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.MITHRIL_BAR, lowCount: 5, highCount: 13),
          ],
        ),
      ],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.GRAVEKEEPERS_COWL, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.GRAVEKEEPERS_COWL, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(
              id: ItemId.GRAVEKEEPERS_KEYRING,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.GRAVEKEEPERS_KEYRING, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  // The Silent Nave's boss, level 144
  THE_WEEPING_ABBESS(
    CombatEntityDefinition(
      banshee,
      fibLevel: 10,
      name: "The Weeping Abbess",
      isDungeonBoss: true,
      itemDrops: [
        ItemDropType(
          id: ItemId.ENCHANTING_RUNE,
          lowCount: 3,
          highCount: 5,
          weight: 1,
        ),
        ItemDropType(
          id: ItemId.ENCHANTING_ESSENCE,
          lowCount: 5,
          highCount: 13,
          weight: 1,
        ),
      ],
      bonusDrops: [
        DropRoll(
          chance: 0.1,
          entries: [ItemDropType(id: ItemId.ENCHANTING_PRISM)],
        ),
      ],
    ),
  ),
  // The Silent Nave's boss since the Weeping Abbess was retired, level 144:
  // the nave's own dead, risen in a shroud
  THE_SHROUDED_WRAITH(
    CombatEntityDefinition(
      wraith,
      fibLevel: 10,
      name: "The Shrouded Wraith",
      isDungeonBoss: true,
      // gear only from its own pieces
      dropsClassBonus: false,
      // its haul: a stack of runes
      itemDrops: [
        ItemDropType(id: ItemId.ENCHANTING_RUNE, lowCount: 10, highCount: 20),
      ],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.WRAITHCLOTH_ROBE, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.WRAITHCLOTH_ROBE, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.WEEPING_ROSARY, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.WEEPING_ROSARY, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  // The Ossuary's boss and the ruins' last, level 144
  THE_UNDYING_ABBOT(
    CombatEntityDefinition(
      lich,
      fibLevel: 10,
      name: "The Undying Abbot",
      isDungeonBoss: true,
      // gear only from its own pieces
      dropsClassBonus: false,
      // its haul: a stack of prisms
      itemDrops: [
        ItemDropType(id: ItemId.ENCHANTING_PRISM, lowCount: 3, highCount: 5),
      ],
      bonusDrops: [],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.OSSUARY_GREAVES, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.OSSUARY_GREAVES, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(
              id: ItemId.RELIQUARY_GAUNTLETS,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.RELIQUARY_GAUNTLETS, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),

  // ── OLD SORROW MINE · copperdust flats ──
  // The played-out mine under the flats' mesas, Tempest Reach's tier: L55
  // packrats and bats at the headframe, L89 crawlers and stone golems in
  // the deep works, a boss at the end of every floor and the L144 Lode
  // Golem at the bottom. Nothing in it is a man: the miners are long gone.
  //
  // level 55, the headframe's thieves: they carry off anything that
  // glints, so they drop the gold the mine never shipped
  GIANT_PACKRAT(
    CombatEntityDefinition(
      giantRat,
      fibLevel: 8,
      name: "Giant Packrat",
      itemDrops: [
        ItemDropType(id: ItemId.GOLD_ORE, lowCount: 1, highCount: 2, weight: 1),
        ItemDropType(id: ItemId.GOLD_RING, weight: 0.3),
      ],
    ),
  ),
  // level 55, the drift's colony, on the bat's own table a rung up
  TUNNEL_BAT(CombatEntityDefinition(giantBat, fibLevel: 8, name: "Tunnel Bat")),
  // level 89, plated in the rock it bores through. A fiftieth of kills
  // carry a piece of mithril armour off a long-dead miner
  ROCK_CRAWLER(
    CombatEntityDefinition(
      rockCrawler,
      fibLevel: 9,
      name: "Rock Crawler",
      itemDrops: [
        ItemDropType(id: ItemId.GOLD_ORE, lowCount: 1, highCount: 3, weight: 1),
        ItemDropType(id: ItemId.COAL, lowCount: 1, highCount: 3, weight: 1),
      ],
      bonusDrops: [DropRoll(entries: steelArmorDropTable, chance: 0.02)],
    ),
  ),
  // level 89, the mill's stone come alive. Below the golem archetype's loot
  // rung, so it writes its own table; a fiftieth of kills carry off a
  // mithril tool or blade
  MINE_GOLEM(
    CombatEntityDefinition(
      stoneGolem,
      fibLevel: 9,
      name: "Stone Golem",
      itemDrops: [
        ItemDropType(id: ItemId.GOLD_ORE, lowCount: 2, highCount: 5, weight: 1),
      ],
      bonusDrops: [DropRoll(entries: steelWeaponsDropTable, chance: 0.02)],
    ),
  ),
  // level 89, the Mother Lode's crawler, crusted in raw gems
  GEM_CRAWLER(
    CombatEntityDefinition(
      gemCrawler,
      fibLevel: 9,
      name: "Gem-Crusted Crawler",
      itemDrops: [
        ItemDropType(id: ItemId.GOLD_ORE, lowCount: 1, highCount: 3, weight: 1),
      ],
      bonusDrops: [
        DropRoll(
          chance: 0.05,
          entries: [ItemDropType(id: ItemId.CRYSTAL_GEODE)],
        ),
      ],
    ),
  ),
  // The Headframe's boss, level 89: the packrats' king on his midden of
  // stolen gold. A Speed ring (design/DUNGEON_LOOT_GUIDE.md)
  PACKRAT_KING(
    CombatEntityDefinition(
      giantRat,
      fibLevel: 9,
      name: "The Packrat King",
      isDungeonBoss: true,
      itemDrops: [
        ItemDropType(id: ItemId.GOLD_ORE, lowCount: 3, highCount: 5, weight: 1),
        ItemDropType(
          id: ItemId.GOLD_RING,
          lowCount: 1,
          highCount: 3,
          weight: 1,
        ),
      ],
      bonusDrops: [
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.GOLD_BAR, lowCount: 5, highCount: 13),
          ],
        ),
      ],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(
              id: ItemId.PROSPECTORS_HARDHAT,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.PROSPECTORS_HARDHAT, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.PACKRATS_TRINKET, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.PACKRATS_TRINKET, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  // The Collapsed Drift's boss, level 89: the colony's blood-drinking
  // mother. Recovery-led cuffs, for the lifesteal
  DUSKWING_MATRIARCH(
    CombatEntityDefinition(
      giantBat,
      fibLevel: 9,
      name: "Duskwing Matriarch",
      isDungeonBoss: true,
      itemDrops: [
        ItemDropType(
          id: ItemId.ANCIENT_FANG,
          lowCount: 3,
          highCount: 5,
          weight: 1,
        ),
      ],
      bonusDrops: [
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.GOLD_BAR, lowCount: 5, highCount: 13),
          ],
        ),
      ],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.DUSKWING_JERKIN, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.DUSKWING_JERKIN, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.DUSKWING_CUFFS, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.DUSKWING_CUFFS, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  // The Stamp Mill's boss, level 89: the worm that dug the deep tunnels,
  // burst up through the mill floor. Strength, a mandible and its shell
  THE_BORER(
    CombatEntityDefinition(
      theBorer,
      fibLevel: 9,
      name: "The Borer",
      isDungeonBoss: true,
      itemDrops: [
        ItemDropType(
          id: ItemId.GOLD_ORE,
          lowCount: 5,
          highCount: 13,
          weight: 1,
        ),
        ItemDropType(id: ItemId.COAL, lowCount: 5, highCount: 13, weight: 1),
      ],
      bonusDrops: [
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.MITHRIL_BAR, lowCount: 5, highCount: 13),
          ],
        ),
      ],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(
              id: ItemId.BORER_SHELL_GREAVES,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.BORER_SHELL_GREAVES, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.BORER_SHELL_BOOTS, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.BORER_SHELL_BOOTS, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  // The Mother Lode's boss and the mine's last, level 144: the vein
  // itself, awake. Tier-5 pieces, a maul and the heart it beats with
  LODE_GOLEM(
    CombatEntityDefinition(
      lodeGolem,
      fibLevel: 10,
      name: "The Lode Golem",
      isDungeonBoss: true,
      itemDrops: [
        ItemDropType(
          id: ItemId.GOLD_ORE,
          lowCount: 5,
          highCount: 13,
          weight: 1,
        ),
        ItemDropType(id: ItemId.GOLD_BAR, lowCount: 3, highCount: 5, weight: 1),
      ],
      bonusDrops: [
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.CRYSTAL_GEODE, lowCount: 1, highCount: 3),
          ],
        ),
      ],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.HEART_OF_THE_LODE, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.HEART_OF_THE_LODE, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(
              id: ItemId.MOTHER_LODE_NUGGET,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.MOTHER_LODE_NUGGET, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),

  // The Gorge Floor's boss, level 233: a basilisk grown huge in the cliff
  // foot's shade. A Speed dagger and a Strength ring
  OLD_STONEGAZE(
    CombatEntityDefinition(
      basilisk,
      fibLevel: 11,
      name: "Old Stonegaze",
      isDungeonBoss: true,
      itemDrops: [
        ItemDropType(
          id: ItemId.PRIMAL_VENOM,
          lowCount: 5,
          highCount: 13,
          weight: 1,
        ),
        ItemDropType(
          id: ItemId.VENOM_GLAND,
          lowCount: 3,
          highCount: 5,
          weight: 1,
        ),
      ],
      bonusDrops: [
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.ADAMANTITE_BAR, lowCount: 5, highCount: 13),
          ],
        ),
      ],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.GAZEGLASS_HELM, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.GAZEGLASS_HELM, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.GAZEGLASS_PENDANT, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.GAZEGLASS_PENDANT, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  // The Hanging Ledges' boss, level 233: the stone that has stood on this
  // wall longest. Stamina greaves
  LEDGE_WARDEN(
    CombatEntityDefinition(
      stoneGolem,
      fibLevel: 11,
      name: "The Ledge Warden",
      isDungeonBoss: true,
      itemDrops: [
        ItemDropType(
          id: ItemId.ADAMANTITE_ORE,
          lowCount: 5,
          highCount: 13,
          weight: 1,
        ),
        ItemDropType(
          id: ItemId.ADAMANTITE_BAR,
          lowCount: 3,
          highCount: 5,
          weight: 1,
        ),
      ],
      bonusDrops: [
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.CRYSTAL_GEODE, lowCount: 1, highCount: 3),
          ],
        ),
      ],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.REDWALL_CUIRASS, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.REDWALL_CUIRASS, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.EYRIE_WINDCLOAK, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.EYRIE_WINDCLOAK, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  // The Wind-Cut Arches' boss, level 233: the chimera that holds the span.
  // A Recovery scepter
  ARCH_CHIMERA(
    CombatEntityDefinition(
      cliffChimera,
      fibLevel: 11,
      name: "The Arch Chimera",
      isDungeonBoss: true,
      itemDrops: [
        ItemDropType(
          id: ItemId.VENOM_GLAND,
          lowCount: 5,
          highCount: 13,
          weight: 1,
        ),
        ItemDropType(
          id: ItemId.ADAMANTITE_ORE,
          lowCount: 3,
          highCount: 5,
          weight: 1,
        ),
      ],
      bonusDrops: [
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.ADAMANTITE_BAR, lowCount: 5, highCount: 13),
          ],
        ),
      ],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(
              id: ItemId.LEDGEWALKER_GREAVES,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.LEDGEWALKER_GREAVES, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(
              id: ItemId.CHIMERA_CLAW_BOOTS,
              rarity: Rarity.UNCOMMON,
            ),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.CHIMERA_CLAW_BOOTS, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),
  // The Eyrie's boss and the dungeon's last, level 233: the matriarch the
  // fledglings hatch under. Tier-6 pieces, a greatsword and a crest
  REDWING_MATRIARCH(
    CombatEntityDefinition(
      roc,
      fibLevel: 11,
      name: "Redwing, the Matriarch",
      isDungeonBoss: true,
      itemDrops: [
        ItemDropType(
          id: ItemId.ADAMANTITE_BAR,
          lowCount: 3,
          highCount: 5,
          weight: 1,
        ),
      ],
      bonusDrops: [
        DropRoll(
          chance: 0.1,
          entries: [
            ItemDropType(id: ItemId.CRYSTAL_GEODE, lowCount: 1, highCount: 3),
          ],
        ),
      ],
      // its pieces, floor by floor: a core piece and a flavor piece, at
      // the band's two rarities (design/DUNGEON_LOOT_STANDARD_DRAFT.md)
      extraBonusDrops: [
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.REDWINGS_CREST, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.REDWINGS_CREST, rarity: Rarity.RARE),
          ],
        ),
        DropRoll(
          chance: 0.17,
          entries: [
            ItemDropType(id: ItemId.MATRIARCHS_BROOCH, rarity: Rarity.UNCOMMON),
          ],
        ),
        DropRoll(
          chance: 0.04,
          entries: [
            ItemDropType(id: ItemId.MATRIARCHS_BROOCH, rarity: Rarity.RARE),
          ],
        ),
      ],
    ),
  ),

  // ── SHOPS ───────────────────────────────────────────────────────
  // ShopEntityDefinition, by zone then stock tier
  FARMER(
    ShopEntityDefinition(
      name: "Farmer's Stall",
      iconAsset: "assets/images/entities/farmer_john.png",
      // every line of the pool on the shelf at once
      stockSlots: 10,
      restockInterval: Duration(minutes: 30),
      shopStockPool: [
        // the meadow's own survey, always on the shelf
        ShopStockEntry(itemId: ItemId.SIMPLE_FISHING_ROD, count: 1),
        ShopStockEntry(itemId: ItemId.STONE_AXE, count: 1),
        ShopStockEntry(itemId: ItemId.STONE_PICKAXE, count: 1),
        ShopStockEntry(itemId: ItemId.COOKED_MINNOW, count: 200),
        ShopStockEntry(
          itemId: ItemId.COOKED_CHICKEN,
          count: 5,
          priceOverride: 0,
        ),
        ShopStockEntry(itemId: ItemId.LOGS, count: 1000),
        ShopStockEntry(itemId: ItemId.CHICKEN_MEAT, count: 1000),
        ShopStockEntry(itemId: ItemId.SMALL_FEATHER, count: 500),
        ShopStockEntry(itemId: ItemId.PITCHFORK, count: 1),
        ShopStockEntry(
          itemId: ItemId.SCOUTING_MAP_TUTORIAL_FARM,
          count: 5,
          alwaysStocked: true,
        ),
      ],

      // defaults: 25% markup, 6 hour restock, 10 stock slots
    ),
  ),
  TRADING_POST(
    ShopEntityDefinition(
      name: "Trading Post",
      iconAsset: "assets/images/entities/trading_post.png",
      rarity: Rarity.UNCOMMON,
      shopStockPool: [
        // the scouting maps, always on the shelf ahead of the rotating draw
        ShopStockEntry(
          itemId: ItemId.SCOUTING_MAP_SOUTHWOOD_FOREST,
          count: 5,
          alwaysStocked: true,
        ),
        ShopStockEntry(
          itemId: ItemId.SCOUTING_MAP_DARKWOOD_FOREST,
          count: 5,
          alwaysStocked: true,
        ),
        ShopStockEntry(
          itemId: ItemId.SCOUTING_MAP_FOREST_MINE,
          count: 5,
          alwaysStocked: true,
        ),
        // the full iron set, one entry per slot, the medium leather body
        // pieces (the goblins drop its extremities), and every skill's basic
        // gloves, boots and cloak but the woodcutter's and the fisher's,
        // which come out of bird's nests and sunken caches: far more than
        // stockSlots, so a restock shelves a rotating ten of them
        ShopStockEntry(itemId: ItemId.IRON_HELMET, count: 1),
        ShopStockEntry(itemId: ItemId.IRON_CHESTPLATE, count: 1),
        ShopStockEntry(itemId: ItemId.IRON_LEGS, count: 1),
        ShopStockEntry(itemId: ItemId.IRON_BOOTS, count: 1),
        ShopStockEntry(itemId: ItemId.IRON_GLOVES, count: 1),
        ShopStockEntry(itemId: ItemId.IRON_SHIELD, count: 1),
        ShopStockEntry(itemId: ItemId.IRON_DAGGER, count: 1),
        ShopStockEntry(itemId: ItemId.IRON_AXE, count: 1),
        ShopStockEntry(itemId: ItemId.IRON_PICKAXE, count: 1),
        ShopStockEntry(itemId: ItemId.IRON_SICKLE, count: 1),
        ShopStockEntry(itemId: ItemId.TANNED_LEATHER_SPAULDERS, count: 1),
        ShopStockEntry(itemId: ItemId.TANNED_LEATHER_CHEST, count: 1),
        ShopStockEntry(itemId: ItemId.TANNED_LEATHER_BELT, count: 1),
        ShopStockEntry(itemId: ItemId.TANNED_LEATHER_BRACERS, count: 1),
        ShopStockEntry(itemId: ItemId.TANNED_LEATHER_PANTS, count: 1),
        // no monster rung drops tier 1, so the shop is medium leather's one
        // source: the extremities rotate here with the body pieces
        ShopStockEntry(itemId: ItemId.TANNED_LEATHER_COIF, count: 1),
        ShopStockEntry(itemId: ItemId.TANNED_LEATHER_GLOVES, count: 1),
        ShopStockEntry(itemId: ItemId.TANNED_LEATHER_BOOTS, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_MINERS_GLOVES, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_HERBALISTS_GLOVES, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_FIREMAKERS_GLOVES, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_COOKS_GLOVES, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_BLACKSMITHS_GLOVES, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_ENCHANTERS_GLOVES, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_JEWELERS_GLOVES, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_ALCHEMISTS_GLOVES, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_EXPLORERS_GLOVES, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_MINERS_BOOTS, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_HERBALISTS_BOOTS, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_FIREMAKERS_BOOTS, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_COOKS_BOOTS, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_BLACKSMITHS_BOOTS, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_ENCHANTERS_BOOTS, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_JEWELERS_BOOTS, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_ALCHEMISTS_BOOTS, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_EXPLORERS_BOOTS, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_MINERS_CLOAK, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_HERBALISTS_CLOAK, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_FIREMAKERS_CLOAK, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_COOKS_CLOAK, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_BLACKSMITHS_CLOAK, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_ENCHANTERS_CLOAK, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_JEWELERS_CLOAK, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_ALCHEMISTS_CLOAK, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_EXPLORERS_CLOAK, count: 1),
      ],
      // defaults: 25% markup, 6 hour restock, 10 stock slots
    ),
  ),
  MINING_SHOP(
    ShopEntityDefinition(
      name: "Mining Shop",
      iconAsset: "assets/images/entities/trading_post.png",
      // the whole pool fits on the shelf, so a restock never hides an item
      stockSlots: 19,
      shopStockPool: [
        ShopStockEntry(itemId: ItemId.COPPER_ORE, count: 200),
        ShopStockEntry(itemId: ItemId.IRON_ORE, count: 200),
        ShopStockEntry(itemId: ItemId.COAL, count: 200),
        ShopStockEntry(itemId: ItemId.BASIC_MINERS_HAT, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_MINERS_TUNIC, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_MINERS_PANTS, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_MINERS_GLOVES, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_MINERS_BOOTS, count: 1),
        ShopStockEntry(itemId: ItemId.BASIC_MINERS_CLOAK, count: 1),
        ShopStockEntry(itemId: ItemId.NOVICE_MINERS_HAT, count: 1),
        ShopStockEntry(itemId: ItemId.NOVICE_MINERS_TUNIC, count: 1),
        ShopStockEntry(itemId: ItemId.NOVICE_MINERS_PANTS, count: 1),
        ShopStockEntry(itemId: ItemId.NOVICE_MINERS_GLOVES, count: 1),
        ShopStockEntry(itemId: ItemId.NOVICE_MINERS_BOOTS, count: 1),
        ShopStockEntry(itemId: ItemId.NOVICE_MINERS_CLOAK, count: 1),
        ShopStockEntry(itemId: ItemId.COPPER_PICKAXE, count: 1),
        ShopStockEntry(itemId: ItemId.IRON_PICKAXE, count: 1),
        ShopStockEntry(itemId: ItemId.STEEL_PICKAXE, count: 1),
        ShopStockEntry(itemId: ItemId.MITHRIL_PICKAXE, count: 1),
      ],
    ),
  ),
  // Maplewater Village's own trading post. The stock is TBD: a single
  // placeholder entry keeps the shop valid until the real pool is decided.
  MAPLEWATER_TRADING_POST(
    ShopEntityDefinition(
      name: "Maplewater Trading Post",
      iconAsset: "assets/images/entities/trading_post.png",
      rarity: Rarity.UNCOMMON,
      stockSlots: 1,
      shopStockPool: [
        // TBD: placeholder stock
        ShopStockEntry(itemId: ItemId.LOGS, count: 100),
      ],
    ),
  ),
  // The village's fishing shop: every raw fish up to catfish and the rods
  // up to mithril (the Fisher's set comes out of sunken caches). The whole
  // pool fits on the shelf so a restock never hides an item.
  FISHING_SHOP(
    ShopEntityDefinition(
      name: "Fishing Shop",
      iconAsset: "assets/images/entities/trading_post.png",
      stockSlots: 14,
      shopStockPool: [
        ShopStockEntry(itemId: ItemId.MINNOW, count: 500),
        ShopStockEntry(itemId: ItemId.CARP, count: 500),
        ShopStockEntry(itemId: ItemId.CRAYFISH, count: 500),
        ShopStockEntry(itemId: ItemId.BLUEGILL, count: 500),
        ShopStockEntry(itemId: ItemId.TROUT, count: 500),
        ShopStockEntry(itemId: ItemId.PIKE, count: 500),
        ShopStockEntry(itemId: ItemId.BOG_EEL, count: 500),
        ShopStockEntry(itemId: ItemId.SALMON, count: 500),
        ShopStockEntry(itemId: ItemId.CATFISH, count: 500),
        ShopStockEntry(itemId: ItemId.SIMPLE_FISHING_ROD, count: 1),
        ShopStockEntry(itemId: ItemId.COPPER_FISHING_ROD, count: 1),
        ShopStockEntry(itemId: ItemId.IRON_FISHING_ROD, count: 1),
        ShopStockEntry(itemId: ItemId.STEEL_FISHING_ROD, count: 1),
        ShopStockEntry(itemId: ItemId.MITHRIL_FISHING_ROD, count: 1),
      ],
    ),
  ),
  // The village's lumber mill: every log the game has, up to yew. Magic
  // logs are only ever cut, never bought.
  LUMBER_MILL(
    ShopEntityDefinition(
      name: "Lumber Mill",
      iconAsset: "assets/images/entities/trading_post.png",
      // the whole pool fits on the shelf, so a restock never hides an item
      stockSlots: 6,
      shopStockPool: [
        ShopStockEntry(itemId: ItemId.LOGS, count: 500),
        ShopStockEntry(itemId: ItemId.OAK_LOGS, count: 500),
        ShopStockEntry(itemId: ItemId.WILLOW_LOGS, count: 500),
        ShopStockEntry(itemId: ItemId.BOG_LOGS, count: 500),
        ShopStockEntry(itemId: ItemId.MAPLE_LOGS, count: 500),
        ShopStockEntry(itemId: ItemId.YEW_LOGS, count: 500),
      ],
    ),
  ),
  WANDERING_MERCHANT(
    ShopEntityDefinition(
      name: "Wandering Merchant",
      iconAsset: "assets/images/entities/wandering_merchant.png",
      rarity: Rarity.RARE,
      // pricier but restocks much faster than the trading post
      priceMarkup: 1.5,
      restockInterval: Duration(hours: 1),
      stockSlots: 1,
      shopStockPool: [
        ShopStockEntry(itemId: ItemId.COPPER_PICKAXE, count: 1),
        ShopStockEntry(itemId: ItemId.COPPER_AXE, count: 1),
        ShopStockEntry(itemId: ItemId.COPPER_SICKLE, count: 1),
        ShopStockEntry(itemId: ItemId.GOBLIN_QUEEN_KEY, count: 1),
        ShopStockEntry(itemId: ItemId.GOBLIN_SCEPTER, count: 1),
      ],
    ),
  ),

  DEV_SHOP(
    DevShopEntityDefinition(
      name: "Dev Shop",
      iconAsset: "assets/images/entities/trading_post.png",
      rarity: Rarity.LEGENDARY,
    ),
  ),

  // ── DUNGEON ENTRANCES ───────────────────────────────────────────
  // DungeonEntityDefinition, same order as dungeon_id.dart
  GRAINERY_ENTRANCE(
    DungeonEntityDefinition(
      name: "Grainery",
      iconAsset: "assets/images/entities/grainery.png",
      rarity: Rarity.UNCOMMON,
      dungeonId: DungeonId.GRAINERY,
    ),
  ),
  SPIDER_DEN_ENTRANCE(
    DungeonEntityDefinition(
      name: "Spider Den",
      iconAsset: "assets/images/entities/spider_den.png",
      rarity: Rarity.RARE,
      dungeonId: DungeonId.SPIDER_DEN,
    ),
  ),
  WOLF_DEN_ENTRANCE(
    DungeonEntityDefinition(
      name: "Wolf Den",
      iconAsset: "assets/images/entities/wolf_den.png",
      rarity: Rarity.RARE,
      dungeonId: DungeonId.WOLF_DEN,
    ),
  ),
  DROWNED_FEN_ENTRANCE(
    DungeonEntityDefinition(
      name: "Drowned Fen",
      iconAsset: "assets/images/entities/drowned_fen.png",
      rarity: Rarity.RARE,
      dungeonId: DungeonId.DROWNED_FEN,
    ),
  ),
  TEMPEST_REACH_ENTRANCE(
    DungeonEntityDefinition(
      name: "Tempest Reach",
      iconAsset: "assets/images/entities/tempest_reach.png",
      rarity: Rarity.RARE,
      dungeonId: DungeonId.TEMPEST_REACH,
    ),
  ),
  HAUNTED_RUINS_ENTRANCE(
    DungeonEntityDefinition(
      name: "Haunted Ruins",
      iconAsset: "assets/images/entities/haunted_ruins.png",
      rarity: Rarity.RARE,
      dungeonId: DungeonId.HAUNTED_RUINS,
    ),
  ),
  REEDMAZE_ENTRANCE(
    DungeonEntityDefinition(
      name: "The Reedmaze",
      iconAsset: "assets/images/entities/reedmaze.png",
      rarity: Rarity.RARE,
      dungeonId: DungeonId.REEDMAZE,
    ),
  ),
  SILT_WARRENS_ENTRANCE(
    DungeonEntityDefinition(
      name: "The Silt Warrens",
      iconAsset: "assets/images/entities/silt_warrens.png",
      rarity: Rarity.RARE,
      dungeonId: DungeonId.SILT_WARRENS,
    ),
  ),
  BRINEDEEP_CAVES_ENTRANCE(
    DungeonEntityDefinition(
      name: "Brinedeep Caves",
      iconAsset: "assets/images/entities/brinedeep_caves.png",
      rarity: Rarity.RARE,
      dungeonId: DungeonId.BRINEDEEP_CAVES,
    ),
  ),
  OLD_SORROW_MINE_ENTRANCE(
    DungeonEntityDefinition(
      name: "Old Sorrow Mine",
      iconAsset: "assets/images/entities/old_sorrow_mine.png",
      rarity: Rarity.RARE,
      dungeonId: DungeonId.OLD_SORROW_MINE,
    ),
  ),
  REDWALL_EYRIE_ENTRANCE(
    DungeonEntityDefinition(
      name: "The Redwall Eyrie",
      iconAsset: "assets/images/entities/redwall_eyrie.png",
      rarity: Rarity.RARE,
      dungeonId: DungeonId.REDWALL_EYRIE,
    ),
  ),
  SPINEHOLD_CAVERNS_ENTRANCE(
    DungeonEntityDefinition(
      name: "Spinehold Caverns",
      iconAsset: "assets/images/entities/spinehold_caverns.png",
      rarity: Rarity.RARE,
      dungeonId: DungeonId.SPINEHOLD_CAVERNS,
    ),
  ),
  ASHEN_VAULTS_ENTRANCE(
    DungeonEntityDefinition(
      name: "The Ashen Vaults",
      iconAsset: "assets/images/entities/ashen_vaults.png",
      rarity: Rarity.RARE,
      dungeonId: DungeonId.ASHEN_VAULTS,
    ),
  ),
  GAUNT_TOR_ENTRANCE(
    DungeonEntityDefinition(
      name: "Gaunt Tor",
      iconAsset: "assets/images/entities/gaunt_tor.png",
      rarity: Rarity.RARE,
      dungeonId: DungeonId.GAUNT_TOR,
    ),
  ),
  HOARFROST_HOLLOW_ENTRANCE(
    DungeonEntityDefinition(
      name: "Hoarfrost Hollow",
      iconAsset: "assets/images/entities/hoarfrost_hollow.png",
      rarity: Rarity.EPIC,
      dungeonId: DungeonId.HOARFROST_HOLLOW,
    ),
  ),
  THUNDERHALL_ENTRANCE(
    DungeonEntityDefinition(
      name: "Thunderhall",
      iconAsset: "assets/images/entities/thunderhall.png",
      rarity: Rarity.EPIC,
      dungeonId: DungeonId.THUNDERHALL,
    ),
  ),
  THE_CALDERA_ENTRANCE(
    DungeonEntityDefinition(
      name: "The Caldera",
      iconAsset: "assets/images/entities/the_caldera.png",
      rarity: Rarity.EPIC,
      dungeonId: DungeonId.THE_CALDERA,
    ),
  ),
  GOBLIN_CAMP(
    DungeonEntityDefinition(
      name: "Goblin Camp",
      iconAsset: "assets/images/entities/goblin_camp.png",
      rarity: Rarity.UNCOMMON,
      dungeonId: DungeonId.GOBLIN_CAMP,
    ),
  ),
  DEV_DUNGEON_ENTRANCE(
    DungeonEntityDefinition(
      name: "Dev Transient Dungeon",
      iconAsset: "assets/images/entities/spider_den.png",
      rarity: Rarity.LEGENDARY,
      dungeonId: DungeonId.DEV_TRANSIENT_DUNGEON,
    ),
  ),

  // ── HIDDEN CACHES ───────────────────────────────────────────────
  // HiddenCacheEntityDefinition, one per Explorer's set tier. Each zone
  // holds the one its Exploration level falls in.
  HIDDEN_CACHE(
    HiddenCacheEntityDefinition(
      name: "Hidden Cache",
      iconAsset: "assets/images/entities/hidden_cache.png",
      rarity: Rarity.COMMON,
      tier: SkillingGearTier.BASIC,
    ),
  ),
  BURIED_CACHE(
    HiddenCacheEntityDefinition(
      name: "Buried Cache",
      iconAsset: "assets/images/entities/buried_cache.png",
      rarity: Rarity.UNCOMMON,
      tier: SkillingGearTier.NOVICE,
    ),
  ),
  SEALED_CACHE(
    HiddenCacheEntityDefinition(
      name: "Sealed Cache",
      iconAsset: "assets/images/entities/sealed_cache.png",
      rarity: Rarity.RARE,
      tier: SkillingGearTier.APPRENTICE,
    ),
  ),
  ANCIENT_CACHE(
    HiddenCacheEntityDefinition(
      name: "Ancient Cache",
      iconAsset: "assets/images/entities/ancient_cache.png",
      rarity: Rarity.EPIC,
      tier: SkillingGearTier.ADVANCED,
    ),
  ),
  LOST_HOARD(
    HiddenCacheEntityDefinition(
      name: "Lost Hoard",
      iconAsset: "assets/images/entities/lost_hoard.png",
      rarity: Rarity.LEGENDARY,
      tier: SkillingGearTier.MASTER,
    ),
  );

  const EntityId(this.definition);

  /// The design-time template for this entity. Never mutate it.
  final EntityDefinition definition;

  /// A fresh, mutable runtime instance of this entity.
  Entity build() => definition.toEntity(this);

  String get iconAsset => definition.iconAsset;

  /// Icon lookup for [EnumImageProviderLookup], which keys on the id's Type
  /// and so hands back a `dynamic`.
  static ImageProvider? providerFor(dynamic id) {
    if (id is! EntityId) return null;
    final asset = id.iconAsset;
    return asset.isEmpty ? null : AssetImage(asset);
  }
}

import 'package:rpg/catalogs/drop_tables.dart';
import 'package:rpg/catalogs/entities/combat_type.dart';
import 'package:rpg/catalogs/entities/loot_class.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/data/item_drop_type.dart';
import 'package:rpg/services/weighted_drop_table_service.dart';

/// The kind of monster: what every monster built on it shares.
///
/// That is its art, how it fights ([combatType], [attackInterval]) and its
/// common loot. Everything else — name, level, its own loot, the rarity
/// border it is drawn with — belongs to each `CombatEntityDefinition`
/// built on it in `EntityId`, so one archetype can stand behind a level-3
/// regular and a level-89 named elite alike.
///
/// [itemDrops] and [bonusDrops] are written for a monster on
/// [lootFibLevel]. A monster further up the ladder inherits them scaled by
/// how many rungs above it sits (`CombatEntityDefinition.lootSteps`), so
/// the loot keeps pace with the fight without being written twice.
///
/// These consts are design-time only and are never persisted, so they may
/// be freely renamed — unlike the `EntityId` values that reference them.
///
/// fib   level   gear
/// 0     1       copper
/// 1     2       copper
/// 2     3       copper
/// 3     5       copper
/// 4     8       copper
/// 5     13      iron
/// 6     21      iron
/// 7     34      steel
/// 8     55      mith
/// 9     89      addy
/// 10    144     rune
/// 11    233     dragon
/// 12    377
/// 13    610
class CombatArchetype {
  final String iconAsset;

  /// The rung [itemDrops] and [bonusDrops] are written for. A monster on
  /// this rung drops them as written; each rung above multiplies them
  /// (`WeightedDrops.scaledBy`). No monster may sit below it.
  final int lootFibLevel;

  /// How the level's stat budget splits.
  final CombatType combatType;

  /// Seconds between swings, for every monster that does not set its own.
  final double attackInterval;

  /// The common loot: every monster on this archetype that does not write
  /// its own table drops this one, scaled to its rung.
  final List<ItemDropType> itemDrops;

  /// The common bonus rolls, inherited the way [itemDrops] is.
  final List<DropRoll> bonusDrops;

  /// The kind of creature this is, for alchemy: every monster on it drops
  /// this family's part at the grade its level reaches
  /// (`CombatEntityDefinition.reagentDrop`). Null for people, who leave
  /// nothing a potion wants. See design/ALCHEMY_POTIONS.md.
  final ReagentFamily? reagentFamily;

  /// Whether this is a beast with a hide worth tanning: every monster on it
  /// drops the generic hide its rung reaches, every kill
  /// (`CombatEntityDefinition.hideDrop`). Off for people — an orc or a
  /// troll leaves nothing a tannery wants.
  final bool dropsHide;

  /// What kind of loot it leaves (design/MONSTER_LOOT_CLASSES.md): the
  /// lines every monster on it adds to its main table and bonus rolls,
  /// derived from the monster's rung (`CombatEntityDefinition.itemDrops`).
  final LootClass lootClass;

  /// Its two junk items, the common one first: sells and nothing else.
  /// Written for [lootFibLevel] and scaled like [itemDrops], but kept apart
  /// from it so a monster that writes its own table still drops them.
  final List<ItemDropType> junk;

  /// Off for a kind whose own lines replace what its [lootClass] would add
  /// to the main table — a bat drops guano, not meat. A monster may still
  /// set its own (`CombatEntityDefinition.dropsClassItems`).
  final bool dropsClassItems;

  /// Class lines this kind never drops, though it keeps the rest: a
  /// skeleton is undead for its coins and dust, but has no flesh to rot.
  final List<ItemId> omitClassItems;

  const CombatArchetype({
    required this.iconAsset,
    required this.lootFibLevel,
    required this.combatType,
    this.attackInterval = 2.0,
    this.itemDrops = const [],
    this.bonusDrops = const [],
    this.reagentFamily,
    this.dropsHide = false,
    required this.lootClass,
    this.junk = const [],
    this.dropsClassItems = true,
    this.omitClassItems = const [],
  });
}

// ── ROSTER ARCHETYPES · by tier, then by the zone they belong to ──
//
// One const per kind of monster. The monsters built on it live in
// EntityId and point back here, each on its own rung of the ladder.

// ── Tier 3 · level 3 ──
// Chicken · roster tier 1 · farm
const chicken = CombatArchetype(
  iconAsset: 'assets/images/entities/chicken.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(
      id: ItemId.EGGSHELL_SHARDS,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.CHICKEN_FOOT, weight: 1),
  ],
  lootFibLevel: 2,
  combatType: CombatType.LEATHER_DPS,
  reagentFamily: ReagentFamily.FEATHER,
  attackInterval: 2.0,
  // its meat on every kill, not a line on the main table
  bonusDrops: [
    DropRoll(entries: [ItemDropType(id: ItemId.CHICKEN_MEAT)]),
  ],
);

// ── Tier 4 · level 5 ──
// Cow · roster tier 1 · farm
const cow = CombatArchetype(
  iconAsset: 'assets/images/entities/cow.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(id: ItemId.MATTED_TAIL, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.COWBELL, weight: 1),
  ],
  dropsHide: true,
  lootFibLevel: 3,
  combatType: CombatType.PLATE_DPS,
  reagentFamily: ReagentFamily.HORN,
  attackInterval: 2.0,
  itemDrops: [ItemDropType(id: ItemId.COW_MEAT, weight: 1)],
);

// ── Tier 5 · level 8 ──
// Giant Rat · roster tier 1 · farm
const giantRat = CombatArchetype(
  iconAsset: 'assets/images/entities/giant_rat.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(id: ItemId.RAT_TAIL, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.GNAWED_BUTTON, weight: 1),
  ],
  lootFibLevel: 4,
  combatType: CombatType.LEATHER_DPS,
  reagentFamily: ReagentFamily.FANG,
  attackInterval: 1.5,
  itemDrops: [ItemDropType(id: ItemId.GOLD_RING, lowCount: 1, weight: 1)],
);

// ── Tier 6 · level 13 ──
// River Boar · reedwater vale. A tusked charger that wallows on the banks.
const riverBoar = CombatArchetype(
  iconAsset: 'assets/images/entities/river_boar.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(id: ItemId.BRISTLE_TUFT, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.CHIPPED_TUSK, weight: 1),
  ],
  dropsHide: true,
  lootFibLevel: 6,
  combatType: CombatType.PLATE_DPS,
  reagentFamily: ReagentFamily.HORN,
  attackInterval: 2.0,
);
// Minor Water Elemental · reedwater vale. The coast's water elemental,
// small: its art, its river stone, a mote of water, and no ichor.
const minorWaterElemental = CombatArchetype(
  iconAsset: 'assets/images/entities/water_elemental.png',
  lootClass: LootClass.ELEMENTAL,
  junk: [
    ItemDropType(
      id: ItemId.SMOOTH_RIVER_STONE,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.WATERLOGGED_REED, weight: 1),
  ],
  lootFibLevel: 5,
  combatType: CombatType.BALANCE,
  attackInterval: 2.0,
  itemDrops: [ItemDropType(id: ItemId.MOTE_OF_WATER, weight: 2)],
);
// Rotwood Scarecrow · roster tier 1 · farm
const scarecrow = CombatArchetype(
  iconAsset: 'assets/images/entities/rotwood_scarecrow.png',
  lootClass: LootClass.GOLEM,
  junk: [
    ItemDropType(
      id: ItemId.STRAW_STUFFING,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.MOTH_EATEN_HAT, weight: 1),
  ],
  lootFibLevel: 4,
  combatType: CombatType.PLATE_TANK,
  reagentFamily: ReagentFamily.ICHOR,
  attackInterval: 2.5,
  itemDrops: [
    ItemDropType(id: ItemId.LOGS, weight: 1, lowCount: 1, highCount: 4),
    ItemDropType(id: ItemId.IRON_ORE, weight: 1, lowCount: 1, highCount: 2),
    // the pitchfork is a main-table line, not a bonus roll: it used to
    // be an independent 5% layered on top, and moving it inline is what
    // takes the other three drops from a third each down to 2/7
    ItemDropType(id: ItemId.PITCHFORK, weight: .5),
    ItemDropType(id: ItemId.WOOD_SHIELD, weight: .8),
  ],
);
// River Toad · reedwater vale. The vale's starter: tough-skinned and slow.
const riverToad = CombatArchetype(
  iconAsset: 'assets/images/entities/river_toad.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(id: ItemId.TOAD_WART, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.SLIMY_PEBBLE, weight: 1),
  ],
  // its tough skin tans: the vale's Thin Hide, and Old Croaker's Thick
  dropsHide: true,
  lootFibLevel: 5,
  combatType: CombatType.LEATHER_TANK,
  reagentFamily: ReagentFamily.VENOM,
  attackInterval: 2.0,
  // its meat is the class's generic meat; Toad Legs come from Old
  // Croaker's haul
  itemDrops: [NestedDrop(copperMinorArmorDropTable, weight: 0.3)],
  bonusDrops: [DropRoll(chance: 0.05, entries: riverReagentDropTable)],
);
// Water Strider · reedwater vale. Fast and fragile.
const waterStrider = CombatArchetype(
  iconAsset: 'assets/images/entities/water_strider.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(id: ItemId.POND_SCUM, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.STRIDER_LEG, weight: 1),
  ],
  lootFibLevel: 5,
  combatType: CombatType.GLASS_CANNON,
  reagentFamily: ReagentFamily.VENOM,
  attackInterval: 1.0,
  itemDrops: [ItemDropType(id: ItemId.LILY_PAD, weight: 1)],
  bonusDrops: [DropRoll(chance: 0.05, entries: riverReagentDropTable)],
);

// ── Tier 7 · level 21 ──
// Giant Spider · roster tier 2 · forest
const spider = CombatArchetype(
  iconAsset: 'assets/images/entities/giant_spider.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(id: ItemId.WEB_CLUMP, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.HUSKED_FLY, weight: 1),
  ],
  lootFibLevel: 6,
  combatType: CombatType.BALANCE,
  reagentFamily: ReagentFamily.VENOM,
  // its web and its venom, no meat
  dropsClassItems: false,
  attackInterval: 1.5,
);
// Forest Wolf · roster tier 2 · forest
const wolf = CombatArchetype(
  iconAsset: 'assets/images/entities/wolf.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(id: ItemId.TUFTED_FUR, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.WOLF_CLAW, weight: 1),
  ],
  dropsHide: true,
  lootFibLevel: 6,
  combatType: CombatType.LEATHER_DPS,
  reagentFamily: ReagentFamily.FANG,
  attackInterval: 1.0,
);
// Giant Bat · roster tier 2 · mine
const giantBat = CombatArchetype(
  iconAsset: 'assets/images/entities/giant_bat.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(id: ItemId.GUANO_CLUMP, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.BAT_WING, weight: 1),
  ],
  lootFibLevel: 7,
  combatType: CombatType.GLASS_CANNON,
  // guano and wings only, every bat: no meat, no feather
  dropsClassItems: false,
  attackInterval: 1.0,
  itemDrops: [],
);
// Slime · roster tier 2 · mine
const slime = CombatArchetype(
  iconAsset: 'assets/images/entities/slime.png',
  lootClass: LootClass.ELEMENTAL,
  junk: [
    ItemDropType(
      id: ItemId.SLIME_RESIDUE,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.DISSOLVED_COIN, weight: 1),
  ],
  lootFibLevel: 7,
  combatType: CombatType.ROCK_CRAB,
  reagentFamily: ReagentFamily.ICHOR,
  attackInterval: 2.5,
  itemDrops: [
    // rare, and for nothing yet
  ],
);
// Carrion Crow · swamp
const carrionCrow = CombatArchetype(
  iconAsset: 'assets/images/entities/carrion_crow.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(id: ItemId.BLACK_QUILL, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.SHINY_BAUBLE, weight: 1),
  ],
  lootFibLevel: 7,
  combatType: CombatType.GLASS_CANNON,
  reagentFamily: ReagentFamily.FEATHER,
  attackInterval: 1.0,
  itemDrops: [],
);
// Albatross · saltwind coast. A great seabird off the sea cliffs: its
// tier's meat and feathers, and the line and litter it swallows at sea
const albatross = CombatArchetype(
  iconAsset: 'assets/images/entities/albatross.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(id: ItemId.TANGLED_LINE, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.TIN_CAN, weight: 1),
  ],
  lootFibLevel: 7,
  combatType: CombatType.GLASS_CANNON,
  reagentFamily: ReagentFamily.FEATHER,
  attackInterval: 1.5,
  itemDrops: [],
);
// Mire Flytrap · blackmire swamp. A carnivorous bog plant: elemental for
// its enchanting dust and the swamp's herbs, its digestive juice the venom
// part
const mireFlytrap = CombatArchetype(
  iconAsset: 'assets/images/entities/mire_flytrap.png',
  lootClass: LootClass.ELEMENTAL,
  junk: [
    ItemDropType(
      id: ItemId.STICKY_NECTAR,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.SNAPTRAP_LEAF, weight: 1),
  ],
  lootFibLevel: 8,
  combatType: CombatType.PLATE_DPS,
  reagentFamily: ReagentFamily.VENOM,
  attackInterval: 2.0,
);
// Crab · mudmouth delta and saltwind coast. One loot table for both: the
// delta's mud crab (on mudCrab, below, for its own art) sits on the loot
// rung, the coast's shore crab one above it, inheriting the table scaled
// and adding the sea's kelp.
const _crabJunk = [
  ItemDropType(
    id: ItemId.CRACKED_CARAPACE,
    lowCount: 1,
    highCount: 2,
    weight: 2,
  ),
  ItemDropType(id: ItemId.BARNACLE_CLUSTER, weight: 1),
];
const crab = CombatArchetype(
  iconAsset: 'assets/images/entities/crab.png',
  lootClass: LootClass.BEAST,
  junk: _crabJunk,
  lootFibLevel: 6,
  combatType: CombatType.ROCK_CRAB,
  reagentFamily: ReagentFamily.SHELL,
  attackInterval: 2.5,
  // its meat is the class's generic meat; Crab Meat comes from Old
  // Mudclaw's haul. No low-grade marsh reagents: its own shell part is the
  // reagent it drops
);

// the delta's mud crab: the crab in every way but its art, a silt-grey
// mud crab rather than the coast's red one
const mudCrab = CombatArchetype(
  iconAsset: 'assets/images/entities/mud_crab.png',
  lootClass: LootClass.BEAST,
  junk: _crabJunk,
  lootFibLevel: 6,
  combatType: CombatType.ROCK_CRAB,
  reagentFamily: ReagentFamily.SHELL,
  attackInterval: 2.5,
);

// ── Tier 8 · level 34 ──
// Goblin · roster tier 2 · forest
const goblin = CombatArchetype(
  iconAsset: 'assets/images/entities/goblin.png',
  lootClass: LootClass.HUMANOID,
  junk: [
    ItemDropType(id: ItemId.RUSTY_SPOON, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.CRUDE_TOTEM, weight: 1),
  ],
  lootFibLevel: 5,
  combatType: CombatType.CLOTH_DPS,
  attackInterval: 2.0,
  itemDrops: [
    NestedDrop(cookedFishDropTable, weight: 2),
    NestedDrop(lightLeatherMinorArmorDropTable, weight: 1),
    ...goblinSupplyDrops,
  ],
);
// Bear · roster tier 2 · forest
const bear = CombatArchetype(
  iconAsset: 'assets/images/entities/bear.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(id: ItemId.MATTED_FUR, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.BEAR_CLAW, weight: 1),
  ],
  dropsHide: true,
  lootFibLevel: 6,
  combatType: CombatType.LEATHER_TANK,
  reagentFamily: ReagentFamily.FANG,
  attackInterval: 2.5,
  itemDrops: [ItemDropType(id: ItemId.BEAR_RUMP, weight: 1)],
);
// Mudlurc · roster tier 2 · swamp
const mudlurc = CombatArchetype(
  iconAsset: 'assets/images/entities/mudlurc.png',
  lootClass: LootClass.HUMANOID,
  junk: [
    ItemDropType(
      id: ItemId.FISH_SKELETON,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.MARSH_FROG, weight: 1),
  ],
  lootFibLevel: 7,
  combatType: CombatType.CLOTH_DPS,
  attackInterval: 1.0,
  // kept short, like the naga: coins, its catch, a bar, one potion, its
  // dagger and tanned leather (tier 2, its rung's), its junk, and the
  // class's 5% gear roll. No shell part on any mudlurc
  dropsClassItems: false,
  itemDrops: [
    ItemDropType(id: ItemId.COINS, lowCount: 34, highCount: 102, weight: 4),
    ItemDropType(
      id: ItemId.COOKED_SALMON,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.STEEL_BAR, weight: 1),
    ItemDropType(id: ItemId.SUPER_FISHING_POTION, weight: 0.5),
    ItemDropType(id: ItemId.FISHBONE_DAGGER, weight: 0.1),
    NestedDrop([
      ItemDropType(id: ItemId.TANNED_LEATHER_BELT),
      ItemDropType(id: ItemId.TANNED_LEATHER_BOOTS),
      ItemDropType(id: ItemId.TANNED_LEATHER_BRACERS),
      ItemDropType(id: ItemId.TANNED_LEATHER_GLOVES),
    ], weight: 1),
  ],
);
// Fungal Monster · roster tier 2 · swamp
const fungalMonster = CombatArchetype(
  iconAsset: 'assets/images/entities/fungal_monster.png',
  lootClass: LootClass.ELEMENTAL,
  junk: [
    ItemDropType(id: ItemId.SPORE_PUFF, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.RED_CAP_MUSHROOM, weight: 1),
  ],
  lootFibLevel: 8,
  combatType: CombatType.SHELL,
  reagentFamily: ReagentFamily.ICHOR,
  attackInterval: 2.5,
  itemDrops: [
    ItemDropType(id: ItemId.MIRECAP, weight: 1),
    ItemDropType(id: ItemId.BOG_LOGS, weight: 1),
    ItemDropType(id: ItemId.COAL, weight: 1),
  ],
);
// Ooze · swamp. The slime a rung further on: slower still, and harder.
const ooze = CombatArchetype(
  iconAsset: 'assets/images/entities/ooze.png',
  lootClass: LootClass.ELEMENTAL,
  junk: [
    ItemDropType(id: ItemId.OOZE_FILM, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.CORRODED_BUCKLE, weight: 1),
  ],
  lootFibLevel: 8,
  combatType: CombatType.ROCK_CRAB,
  reagentFamily: ReagentFamily.ICHOR,
  attackInterval: 2.5,
  itemDrops: [],
);
// Murkjaw · swamp. The bog's rare ambusher, a slow and tanky crocodilian.
const murkjaw = CombatArchetype(
  iconAsset: 'assets/images/entities/murkjaw.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(id: ItemId.LEECH, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.SCALY_PLATE_SHARD, weight: 1),
  ],
  dropsHide: true,
  lootFibLevel: 8,
  combatType: CombatType.LEATHER_TANK,
  reagentFamily: ReagentFamily.FANG,
  attackInterval: 2.5,
);
// Kobold · roster tier 2 · mine
const kobold = CombatArchetype(
  iconAsset: 'assets/images/entities/kobold.png',
  lootClass: LootClass.HUMANOID,
  junk: [
    ItemDropType(id: ItemId.CANDLE_STUB, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.CHIPPED_PICKHEAD, weight: 1),
  ],
  lootFibLevel: 7,
  combatType: CombatType.LEATHER_DPS,
  attackInterval: 1.5,
  itemDrops: [
    // todo ore drop table
    // todo big rat tail ach
  ],
);
// Snapping Turtle · reedwater vale. The vale's top end: all shell.
const snappingTurtle = CombatArchetype(
  iconAsset: 'assets/images/entities/snapping_turtle.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(id: ItemId.SHELL_FLAKE, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.CREEK_MOSS, weight: 1),
  ],
  // the leathery neck and legs: the vale's Coarse Hide, Old Snapjaw's Thick
  dropsHide: true,
  lootFibLevel: 7,
  combatType: CombatType.SHELL,
  reagentFamily: ReagentFamily.SHELL,
  attackInterval: 2.5,
  // its meat is the class's generic meat; Turtle Meat comes from Old
  // Snapjaw's haul
  itemDrops: [
    NestedDrop(ironMinorArmorDropTable, weight: 0.4),
    ItemDropType(id: ItemId.IRON_SHIELD, weight: 0.1),
  ],
  bonusDrops: [DropRoll(chance: 0.03, entries: riverReagentDropTable)],
);
// Mire Hippo · mudmouth delta. Slow, huge and very hard to put down.
const mireHippo = CombatArchetype(
  iconAsset: 'assets/images/entities/mire_hippo.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(id: ItemId.DUCKWEED, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.TUSK_CHIP, weight: 1),
  ],
  dropsHide: true,
  lootFibLevel: 7,
  combatType: CombatType.LEATHER_TANK,
  reagentFamily: ReagentFamily.HORN,
  attackInterval: 2.5,
  // its meat is the class's generic meat; Hippo Rump comes from the
  // Wallow Bull's haul
  itemDrops: [NestedDrop(heavyLeatherMinorArmorDropTable, weight: 0.4)],
);

// ── Tier 9 · level 55 ──
// Skeleton · roster tier 3 · dark forest
const skeleton = CombatArchetype(
  iconAsset: 'assets/images/entities/skeleton.png',
  lootClass: LootClass.UNDEAD,
  junk: [
    ItemDropType(
      id: ItemId.BONE_FRAGMENT,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.RUSTED_BUCKLE, weight: 1),
  ],
  lootFibLevel: 7,
  combatType: CombatType.BALANCE,
  reagentFamily: ReagentFamily.ICHOR,
  attackInterval: 2.0,
  // kept short: the undead class's coins and dust, its bones and buckle,
  // and the class's metal-gear roll for its armour. No flesh on it.
  omitClassItems: [ItemId.ROTTEN_FLESH],
);
// Zombie · roster tier 3 · dark forest
const zombie = CombatArchetype(
  iconAsset: 'assets/images/entities/zombie.png',
  lootClass: LootClass.UNDEAD,
  junk: [
    ItemDropType(id: ItemId.ROTTEN_FLESH, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.TORN_BURIAL_SHROUD, weight: 1),
  ],
  lootFibLevel: 8,
  combatType: CombatType.ROCK_CRAB,
  reagentFamily: ReagentFamily.ICHOR,
  attackInterval: 2.5,
  // its rotten flesh is its junk line; the class's grave scrap would be a
  // second one
  bonusDrops: [DropRoll(entries: tatteredClothDropTable, chance: 0.04)],
);
// Harpy · roster tier 3 · unplaced (cut from Ironroot Hills; id kept for saves)
const harpy = CombatArchetype(
  iconAsset: 'assets/images/entities/harpy.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(id: ItemId.TANGLED_HAIR, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.STOLEN_TRINKET, weight: 1),
  ],
  lootFibLevel: 8,
  combatType: CombatType.GLASS_CANNON,
  reagentFamily: ReagentFamily.FEATHER,
  attackInterval: 1.0,
  itemDrops: [],
);
// Rock Ram · roster tier 3 · ironroot hills. Charges down the switchbacks:
// slow, heavy hits, a pelt for the leatherworker
const rockRam = CombatArchetype(
  iconAsset: 'assets/images/entities/rock_ram.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(
      id: ItemId.BURR_MATTED_WOOL,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.HORN_SHAVINGS, weight: 1),
  ],
  dropsHide: true,
  lootFibLevel: 8,
  combatType: CombatType.LEATHER_DPS,
  reagentFamily: ReagentFamily.HORN,
  attackInterval: 2.0,
);
// Naga · roster tier 3 · coast
const naga = CombatArchetype(
  iconAsset: 'assets/images/entities/naga.png',
  lootClass: LootClass.HUMANOID,
  junk: [
    ItemDropType(id: ItemId.SHED_SCALE, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.CORAL_FRAGMENT, weight: 1),
  ],
  lootFibLevel: 8,
  combatType: CombatType.LEATHER_DPS,
  reagentFamily: ReagentFamily.SHELL,
  attackInterval: 1.5,
  itemDrops: [
    ItemDropType(
      id: ItemId.ENCHANTING_ESSENCE,
      lowCount: 1,
      highCount: 2,
      weight: 1,
    ),
    // the ocean's bonfire reagent. Not the whole oceanReagentDropTable: its
    // other half is the Heavy Shell the naga's reagentDrop already pays
    ItemDropType(id: ItemId.AMBERGRIS, weight: 0.5),
    NestedDrop(ironWeaponsDropTable, weight: 0.2),
  ],
);
// Crocodile · mudmouth delta. The delta's top end, and its biggest bite.
const crocodile = CombatArchetype(
  iconAsset: 'assets/images/entities/crocodile.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(
      id: ItemId.CROCODILE_TOOTH,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.SWALLOWED_STONE, weight: 1),
  ],
  dropsHide: true,
  lootFibLevel: 8,
  combatType: CombatType.LEATHER_TANK,
  reagentFamily: ReagentFamily.FANG,
  attackInterval: 2.5,
  bonusDrops: [DropRoll(chance: 0.05, entries: heavyLeatherDropTable)],
);
// Orc · roster tier 3 · stormgrass prairie. One archetype for every orc:
// the common is the prairie's level 55 raider and the uncommon its level
// 89 warband
const orc = CombatArchetype(
  iconAsset: 'assets/images/entities/orc.png',
  lootClass: LootClass.HUMANOID,
  junk: [
    ItemDropType(
      id: ItemId.RUSTY_CHAIN_LINKS,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.CRUDE_WAR_PAINT, weight: 1),
  ],
  lootFibLevel: 8,
  combatType: CombatType.PLATE_DPS,
  reagentFamily: ReagentFamily.HORN,
  attackInterval: 2.0,
  bonusDrops: [DropRoll(entries: orcIronDropTable, chance: 0.1)],
);
// Rattlesnake · roster tier 3 · stormgrass prairie
const rattlesnake = CombatArchetype(
  iconAsset: 'assets/images/entities/rattlesnake.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(id: ItemId.SHED_SKIN, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.SERPENT_FANG, weight: 1),
  ],
  lootFibLevel: 8,
  combatType: CombatType.GLASS_CANNON,
  reagentFamily: ReagentFamily.VENOM,
  attackInterval: 1.0,
  itemDrops: [ItemDropType(id: ItemId.VENOM_GLAND, weight: 1)],
);

// ── Tier 10 · level 89 ──
// Giant Scorpion · roster tier 3 · copperdust flats
const giantScorpion = CombatArchetype(
  iconAsset: 'assets/images/entities/giant_scorpion.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(id: ItemId.CHITIN_FLAKE, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.STINGER_TIP, weight: 1),
  ],
  lootFibLevel: 9,
  combatType: CombatType.PLATE_DPS,
  reagentFamily: ReagentFamily.VENOM,
  attackInterval: 1.5,
  itemDrops: [],
);
// Imp · roster tier 3 · ironroot hills
const imp = CombatArchetype(
  iconAsset: 'assets/images/entities/imp.png',
  lootClass: LootClass.FIEND,
  junk: [
    ItemDropType(
      id: ItemId.BRIMSTONE_CHIP,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.TORN_CONTRACT, weight: 1),
  ],
  lootFibLevel: 9,
  combatType: CombatType.GLASS_CANNON,
  reagentFamily: ReagentFamily.ICHOR,
  attackInterval: 1.0,
  itemDrops: [
    ItemDropType(
      id: ItemId.ENCHANTING_ESSENCE,
      lowCount: 1,
      highCount: 3,
      weight: 1,
    ),
  ],
);
// Sabertooth · roster tier 3 · stormgrass prairie
const sabertooth = CombatArchetype(
  iconAsset: 'assets/images/entities/sabertooth.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(
      id: ItemId.FROZEN_PELT_SCRAP,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.BROKEN_SABER_TIP, weight: 1),
  ],
  dropsHide: true,
  lootFibLevel: 9,
  combatType: CombatType.LEATHER_DPS,
  reagentFamily: ReagentFamily.FANG,
  attackInterval: 1.5,
);
// Centaur · roster tier 3 · stormgrass prairie
const centaur = CombatArchetype(
  iconAsset: 'assets/images/entities/centaur.png',
  lootClass: LootClass.HUMANOID,
  junk: [
    ItemDropType(id: ItemId.BROKEN_ARROW, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.CENTAUR_HOOF, weight: 1),
  ],
  lootFibLevel: 9,
  combatType: CombatType.BALANCE,
  reagentFamily: ReagentFamily.HORN,
  attackInterval: 1.5,
  itemDrops: [ItemDropType(id: ItemId.BOWSTRING_SINEW, weight: 1)],
);
// Dust Devil · roster tier 3 · stormgrass prairie. The first magic thing
// the player meets, so it fights like the casters do: all attack, little
// to stand behind
const dustDevil = CombatArchetype(
  iconAsset: 'assets/images/entities/dust_devil.png',
  lootClass: LootClass.ELEMENTAL,
  junk: [
    ItemDropType(id: ItemId.TUMBLEWEED, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.SAND_SCOURED_GLASS, weight: 1),
  ],
  lootFibLevel: 9,
  combatType: CombatType.CLOTH_DPS,
  reagentFamily: ReagentFamily.ICHOR,
  attackInterval: 1.5,
  itemDrops: [
    ItemDropType(
      id: ItemId.ENCHANTING_ESSENCE,
      lowCount: 1,
      highCount: 3,
      weight: 1,
    ),
  ],
);
// Sea Serpent · saltwind coast. The coast's top end.
const seaSerpent = CombatArchetype(
  iconAsset: 'assets/images/entities/sea_serpent.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(id: ItemId.SEA_KELP, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.BARNACLE_CLUSTER, weight: 1),
  ],
  dropsHide: true,
  lootFibLevel: 9,
  combatType: CombatType.LEATHER_DPS,
  reagentFamily: ReagentFamily.FANG,
  attackInterval: 1.5,
  itemDrops: [NestedDrop(oceanCookedFishDropTable, weight: 1)],
);

// ── Tier 11 · level 144 ──
// Wraith · roster tier 4 · dark forest
const wraith = CombatArchetype(
  iconAsset: 'assets/images/entities/wraith.png',
  lootClass: LootClass.UNDEAD,
  junk: [
    ItemDropType(
      id: ItemId.ECTOPLASM_SMEAR,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.GRAVE_MOSS, weight: 1),
  ],
  lootFibLevel: 10,
  combatType: CombatType.CLOTH_DPS,
  reagentFamily: ReagentFamily.ICHOR,
  attackInterval: 1.5,
  itemDrops: [
    ItemDropType(id: ItemId.ENCHANTING_RUNE, weight: 1),
    ItemDropType(id: ItemId.BLACK_GREATSWORD, weight: 0.2),
  ],
  // a ghost leaves no flesh behind
  omitClassItems: [ItemId.ROTTEN_FLESH],
);
// Banshee · roster tier 4 · dark forest
const banshee = CombatArchetype(
  iconAsset: 'assets/images/entities/banshee.png',
  lootClass: LootClass.UNDEAD,
  junk: [
    ItemDropType(
      id: ItemId.TEAR_STAINED_VEIL,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.WAILING_LOCKET, weight: 1),
  ],
  lootFibLevel: 10,
  combatType: CombatType.GLASS_CANNON,
  reagentFamily: ReagentFamily.ICHOR,
  attackInterval: 1.5,
  itemDrops: [ItemDropType(id: ItemId.ENCHANTING_RUNE, weight: 1)],
  // a ghost leaves no flesh behind
  omitClassItems: [ItemId.ROTTEN_FLESH],
);
// Troll · roster tier 4 · ironroot hills
const troll = CombatArchetype(
  iconAsset: 'assets/images/entities/troll.png',
  lootClass: LootClass.HUMANOID,
  junk: [
    ItemDropType(
      id: ItemId.TROLL_TOENAIL,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.GNAWED_FEMUR, weight: 1),
  ],
  lootFibLevel: 10,
  combatType: CombatType.LEATHER_TANK,
  reagentFamily: ReagentFamily.HORN,
  attackInterval: 2.5,
);
// Minotaur · roster tier 4 · mine
const minotaur = CombatArchetype(
  iconAsset: 'assets/images/entities/minotaur.png',
  lootClass: LootClass.HUMANOID,
  junk: [
    ItemDropType(
      id: ItemId.LABYRINTH_CHALK,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.NOSE_RING, weight: 1),
  ],
  lootFibLevel: 10,
  combatType: CombatType.PLATE_DPS,
  reagentFamily: ReagentFamily.HORN,
  attackInterval: 2.0,
);
// Basilisk · roster tier 4 · redwall bluffs
const basilisk = CombatArchetype(
  iconAsset: 'assets/images/entities/basilisk.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(id: ItemId.MOLTED_CREST, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.PETRIFIED_MOUSE, weight: 1),
  ],
  dropsHide: true,
  lootFibLevel: 10,
  combatType: CombatType.BALANCE,
  reagentFamily: ReagentFamily.FANG,
  attackInterval: 2.0,
);
// Dark Wizard · roster tier 4 · crypt
const darkWizard = CombatArchetype(
  iconAsset: 'assets/images/entities/dark_wizard.png',
  lootClass: LootClass.HUMANOID,
  junk: [
    ItemDropType(
      id: ItemId.SPOILED_SCROLL,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.BURNT_OUT_WAND, weight: 1),
  ],
  lootFibLevel: 10,
  combatType: CombatType.CLOTH_DPS,
  reagentFamily: ReagentFamily.ICHOR,
  attackInterval: 2.0,
);
// Gargoyle · roster tier 4 · redwall bluffs
const gargoyle = CombatArchetype(
  iconAsset: 'assets/images/entities/gargoyle.png',
  lootClass: LootClass.GOLEM,
  junk: [
    ItemDropType(
      id: ItemId.CHIPPED_STONEWORK,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.PIGEON_NEST, weight: 1),
  ],
  lootFibLevel: 10,
  combatType: CombatType.SHELL,
  reagentFamily: ReagentFamily.SHELL,
  attackInterval: 2.5,
);

// Cliff Chimera · roster tier 4 · redwall bluffs
const cliffChimera = CombatArchetype(
  iconAsset: 'assets/images/entities/cliff_chimera.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(
      id: ItemId.SINGED_MANE_TUFT,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.GOAT_BELL, weight: 1),
  ],
  dropsHide: true,
  lootFibLevel: 10,
  combatType: CombatType.SHELL,
  reagentFamily: ReagentFamily.FANG,
  attackInterval: 2.5,
);

// ── Tier 12 · level 233 ──
// Moss Golem · roster tier 5 · swamp
const mossGolem = CombatArchetype(
  iconAsset: 'assets/images/entities/moss_golem.png',
  lootClass: LootClass.GOLEM,
  junk: [
    ItemDropType(id: ItemId.MOSSY_CLUMP, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.TWIG_BUNDLE, weight: 1),
  ],
  lootFibLevel: 11,
  combatType: CombatType.PLATE_TANK,
  reagentFamily: ReagentFamily.ICHOR,
  attackInterval: 3.0,
  itemDrops: [
    // the mid-tier potions
    ItemDropType(id: ItemId.ATTACK_POTION, weight: 1),
    ItemDropType(id: ItemId.STRENGTH_POTION, weight: 1),
    ItemDropType(id: ItemId.DEFENCE_POTION, weight: 1),
    ItemDropType(id: ItemId.STAMINA_POTION, weight: 1),
    ItemDropType(id: ItemId.SPEED_POTION, weight: 1),
    NestedDrop(herbDropTable, weight: 3),
    ItemDropType(id: ItemId.OAK_LOGS, lowCount: 2, highCount: 5, weight: 1),
    ItemDropType(id: ItemId.WILLOW_LOGS, lowCount: 2, highCount: 5, weight: 1),
    ItemDropType(id: ItemId.MAPLE_LOGS, lowCount: 2, highCount: 4, weight: 1),
    ItemDropType(id: ItemId.STEEL_BAR, lowCount: 1, highCount: 3, weight: 1),
    ItemDropType(id: ItemId.MITHRIL_BAR, lowCount: 1, highCount: 2, weight: 1),
    NestedDrop(mithrilArmorDropTable, weight: 1),
    NestedDrop(mithrilWeaponsDropTable, weight: 1),
  ],
  // the stone it is grown over carries gems
  bonusDrops: [DropRoll(entries: gemDropTable, chance: 0.3)],
);
// Hill Giant · roster tier 5 · ironroot hills
const hillGiant = CombatArchetype(
  iconAsset: 'assets/images/entities/hill_giant.png',
  lootClass: LootClass.HUMANOID,
  junk: [
    ItemDropType(id: ItemId.BOULDER_CHIP, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.GIANTS_TOOTHPICK, weight: 1),
  ],
  lootFibLevel: 11,
  combatType: CombatType.PLATE_DPS,
  reagentFamily: ReagentFamily.HORN,
  attackInterval: 2.5,
  itemDrops: [
    ItemDropType(id: ItemId.COAL, lowCount: 1, highCount: 3, weight: 1),
    ItemDropType(id: ItemId.GOLD_ORE, weight: .5),
  ],
);
// Earth Elemental · roster tier 5 · mine
const earthElemental = CombatArchetype(
  iconAsset: 'assets/images/entities/earth_elemental.png',
  lootClass: LootClass.ELEMENTAL,
  junk: [
    ItemDropType(id: ItemId.LOOSE_GRAVEL, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.FOSSIL_FRAGMENT, weight: 1),
  ],
  lootFibLevel: 11,
  combatType: CombatType.SHELL,
  reagentFamily: ReagentFamily.ICHOR,
  attackInterval: 2.5,
);
// Ogre · roster tier 5 · mountains
const ogre = CombatArchetype(
  iconAsset: 'assets/images/entities/ogre.png',
  lootClass: LootClass.HUMANOID,
  junk: [
    ItemDropType(id: ItemId.GREASY_BONE, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.SPIT_POLISHED_SKULL, weight: 1),
  ],
  lootFibLevel: 11,
  combatType: CombatType.PLATE_DPS,
  reagentFamily: ReagentFamily.HORN,
  attackInterval: 2.5,
);
// Stone Golem · roster tier 5 · mountains
const stoneGolem = CombatArchetype(
  iconAsset: 'assets/images/entities/stone_golem.png',
  lootClass: LootClass.GOLEM,
  junk: [
    ItemDropType(id: ItemId.RUBBLE, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.RUNED_PEBBLE, weight: 1),
  ],
  lootFibLevel: 11,
  combatType: CombatType.PLATE_TANK,
  reagentFamily: ReagentFamily.SHELL,
  attackInterval: 3.0,
);
// Griffin · roster tier 5 · redwall bluffs
const griffin = CombatArchetype(
  iconAsset: 'assets/images/entities/griffin.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(id: ItemId.GRIFFIN_DOWN, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.LIONS_TAIL_TUFT, weight: 1),
  ],
  lootFibLevel: 11,
  combatType: CombatType.LEATHER_DPS,
  reagentFamily: ReagentFamily.FEATHER,
  attackInterval: 1.5,
);
// Fire Elemental · roster tier 5 · volcanic
const fireElemental = CombatArchetype(
  iconAsset: 'assets/images/entities/fire_elemental.png',
  lootClass: LootClass.ELEMENTAL,
  junk: [
    ItemDropType(id: ItemId.CINDERS, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.MELTED_SLAG_BEAD, weight: 1),
  ],
  lootFibLevel: 11,
  combatType: CombatType.GLASS_CANNON,
  reagentFamily: ReagentFamily.ICHOR,
  attackInterval: 1.5,
);
// Water Elemental · roster tier 5 · coast
const waterElemental = CombatArchetype(
  iconAsset: 'assets/images/entities/water_elemental.png',
  lootClass: LootClass.ELEMENTAL,
  junk: [
    ItemDropType(
      id: ItemId.SMOOTH_RIVER_STONE,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.LAKE_SPONGE, weight: 1),
  ],
  lootFibLevel: 11,
  combatType: CombatType.BALANCE,
  reagentFamily: ReagentFamily.ICHOR,
  attackInterval: 2.0,
);

// ── Tier 13 · level 377 ──
// Yeti · roster tier 6 · frozen peaks
const yeti = CombatArchetype(
  iconAsset: 'assets/images/entities/yeti.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(
      id: ItemId.FROZEN_FUR_CLUMP,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.ICICLE_SHARD, weight: 1),
  ],
  lootFibLevel: 12,
  combatType: CombatType.LEATHER_TANK,
  reagentFamily: ReagentFamily.FANG,
  attackInterval: 2.5,
);
// Iron Golem · roster tier 6 · volcanic
const ironGolem = CombatArchetype(
  iconAsset: 'assets/images/entities/iron_golem.png',
  lootClass: LootClass.GOLEM,
  junk: [
    ItemDropType(id: ItemId.RUSTED_RIVET, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.BENT_PLATE, weight: 1),
  ],
  lootFibLevel: 12,
  combatType: CombatType.PLATE_TANK,
  reagentFamily: ReagentFamily.SHELL,
  attackInterval: 3.0,
);
// Steel Golem · roster tier 6 · mine
const steelGolem = CombatArchetype(
  iconAsset: 'assets/images/entities/steel_golem.png',
  lootClass: LootClass.GOLEM,
  junk: [
    ItemDropType(id: ItemId.SHEARED_BOLT, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.GEAR_FRAGMENT, weight: 1),
  ],
  lootFibLevel: 12,
  combatType: CombatType.SHELL,
  reagentFamily: ReagentFamily.SHELL,
  attackInterval: 3.0,
);
// Lich · roster tier 6 · crypt
const lich = CombatArchetype(
  iconAsset: 'assets/images/entities/lich.png',
  lootClass: LootClass.UNDEAD,
  junk: [
    ItemDropType(
      id: ItemId.MOLDERING_TOME_PAGE,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.CRACKED_PHYLACTERY_SHARD, weight: 1),
  ],
  lootFibLevel: 12,
  combatType: CombatType.CLOTH_DPS,
  reagentFamily: ReagentFamily.ICHOR,
  attackInterval: 2.0,
);
// Cloud Giant · roster tier 6 · mountains
const cloudGiant = CombatArchetype(
  iconAsset: 'assets/images/entities/cloud_giant.png',
  lootClass: LootClass.HUMANOID,
  junk: [
    ItemDropType(
      id: ItemId.WISP_OF_CLOUD,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.OVERSIZED_BUTTON, weight: 1),
  ],
  lootFibLevel: 12,
  combatType: CombatType.PLATE_DPS,
  reagentFamily: ReagentFamily.HORN,
  attackInterval: 2.5,
);
// Roc · roster tier 6 · frozen peaks
const roc = CombatArchetype(
  iconAsset: 'assets/images/entities/roc.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(id: ItemId.NEST_TWIGS, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.ROC_EGGSHELL, weight: 1),
  ],
  lootFibLevel: 12,
  combatType: CombatType.LEATHER_DPS,
  reagentFamily: ReagentFamily.FEATHER,
  attackInterval: 1.5,
);
// Wyvern · roster tier 6 · volcanic
const wyvern = CombatArchetype(
  iconAsset: 'assets/images/entities/wyvern.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(
      id: ItemId.SCORCHED_SCALE,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.BARBED_TAIL_TIP, weight: 1),
  ],
  dropsHide: true,
  lootFibLevel: 12,
  combatType: CombatType.LEATHER_DPS,
  reagentFamily: ReagentFamily.FANG,
  attackInterval: 1.5,
);
// Drake · roster tier 6 · volcanic
const drake = CombatArchetype(
  iconAsset: 'assets/images/entities/drake.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(id: ItemId.DULL_SCALE, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.EMBER_BLACKENED_CLAW, weight: 1),
  ],
  dropsHide: true,
  lootFibLevel: 12,
  combatType: CombatType.BALANCE,
  reagentFamily: ReagentFamily.FANG,
  attackInterval: 2.0,
);

// ── Tier 14 · level 610 ──
// Kraken · roster tier 7 · deep water dungeon
const kraken = CombatArchetype(
  iconAsset: 'assets/images/entities/kraken.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(id: ItemId.SUCKER_RING, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.INK_STAINED_SHELL, weight: 1),
  ],
  lootFibLevel: 13,
  combatType: CombatType.PLATE_TANK,
  reagentFamily: ReagentFamily.SHELL,
  attackInterval: 3.0,
);
// Dragon · roster tier 7 · dragon's lair
const dragon = CombatArchetype(
  iconAsset: 'assets/images/entities/dragon.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(id: ItemId.CHARRED_BONE, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.TARNISHED_HOARD_GOBLET, weight: 1),
  ],
  dropsHide: true,
  lootFibLevel: 13,
  combatType: CombatType.BALANCE,
  reagentFamily: ReagentFamily.FANG,
  attackInterval: 3.0,
);
// Lesser Demon · roster tier 7 · underworld
const lesserDemon = CombatArchetype(
  iconAsset: 'assets/images/entities/lesser_demon.png',
  lootClass: LootClass.FIEND,
  junk: [
    ItemDropType(
      id: ItemId.SMOULDERING_ASH,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.CRACKED_HORN_TIP, weight: 1),
  ],
  lootFibLevel: 13,
  combatType: CombatType.LEATHER_DPS,
  reagentFamily: ReagentFamily.ICHOR,
  attackInterval: 2.0,
);
// Greater Demon · roster tier 7 · underworld
const greaterDemon = CombatArchetype(
  iconAsset: 'assets/images/entities/greater_demon.png',
  lootClass: LootClass.FIEND,
  junk: [
    ItemDropType(
      id: ItemId.CHARRED_CHAIN,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.INFERNAL_SIGIL, weight: 1),
  ],
  lootFibLevel: 13,
  combatType: CombatType.PLATE_DPS,
  reagentFamily: ReagentFamily.ICHOR,
  attackInterval: 2.5,
);
// Frost Giant · roster tier 7 · frostcrown peaks
const frostGiant = CombatArchetype(
  iconAsset: 'assets/images/entities/frost_giant.png',
  lootClass: LootClass.HUMANOID,
  junk: [
    ItemDropType(
      id: ItemId.FROZEN_BEARD_BRAID,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.ICE_LOCKED_PEBBLE, weight: 1),
  ],
  lootFibLevel: 13,
  combatType: CombatType.PLATE_TANK,
  reagentFamily: ReagentFamily.HORN,
  attackInterval: 3.0,
);
// Frost Wyrm · roster tier 7 · frostcrown peaks
const frostWyrm = CombatArchetype(
  iconAsset: 'assets/images/entities/frost_wyrm.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(
      id: ItemId.FROSTBITTEN_SCALE,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.HOARFROST_CRYSTAL, weight: 1),
  ],
  dropsHide: true,
  lootFibLevel: 13,
  combatType: CombatType.PLATE_DPS,
  reagentFamily: ReagentFamily.FANG,
  attackInterval: 2.5,
);
// Thunderbird · roster tier 7 · stormcrown peaks
const thunderbird = CombatArchetype(
  iconAsset: 'assets/images/entities/thunderbird.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(
      id: ItemId.SCORCHED_FEATHER,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.FULGURITE, weight: 1),
  ],
  lootFibLevel: 13,
  combatType: CombatType.GLASS_CANNON,
  reagentFamily: ReagentFamily.FEATHER,
  attackInterval: 1.5,
);
// Storm Giant · roster tier 7 · stormcrown peaks
const stormGiant = CombatArchetype(
  iconAsset: 'assets/images/entities/storm_giant.png',
  lootClass: LootClass.HUMANOID,
  junk: [
    ItemDropType(
      id: ItemId.RAIN_SOAKED_RAG,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.LIGHTNING_STRUCK_STONE, weight: 1),
  ],
  lootFibLevel: 13,
  combatType: CombatType.PLATE_DPS,
  reagentFamily: ReagentFamily.HORN,
  attackInterval: 2.5,
);

// ── BESPOKE ARCHETYPES ──
//
// Named characters and one-offs that are not roster rows: each has one
// monster built on it, which sets its own rung.
// The level-1 starter, older than the roster and kept off it.
const fieldRat = CombatArchetype(
  iconAsset: 'assets/images/entities/field_rat.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(id: ItemId.CHEWED_TWINE, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.NIBBLED_GRAIN, weight: 1),
  ],
  lootFibLevel: 0,
  combatType: CombatType.BALANCE,
  reagentFamily: ReagentFamily.FANG,
  attackInterval: 2.0,
  // The weakest thing in the game, so it pays the smallest purse rather
  // than nothing: an empty table is not rollable — roll() returns
  // `ObjectStack(id: 0 as T)` for one, which throws on the cast.
  itemDrops: [
    ItemDropType(id: ItemId.COINS, lowCount: 1, highCount: 5),
    ItemDropType(id: ItemId.RAT_TAIL),
  ],
);
// A named chicken, level 8.
const bigRed = CombatArchetype(
  iconAsset: 'assets/images/entities/big_red.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(id: ItemId.COCKSCOMB, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.PRIZE_RIBBON, weight: 1),
  ],
  lootFibLevel: 3,
  combatType: CombatType.LEATHER_DPS,
  reagentFamily: ReagentFamily.FEATHER,
  attackInterval: 2.0,
);
const goblinScout = CombatArchetype(
  iconAsset: 'assets/images/entities/goblin_scout.png',
  lootClass: LootClass.HUMANOID,
  junk: [
    ItemDropType(
      id: ItemId.SCOUTS_SCRIBBLES,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.BENT_SPYGLASS, weight: 1),
  ],
  lootFibLevel: 3,
  combatType: CombatType.LEATHER_DPS,
  attackInterval: 2.0,
);
const goblinSeargent = CombatArchetype(
  iconAsset: 'assets/images/entities/goblin_scout.png',
  lootClass: LootClass.HUMANOID,
  junk: [
    ItemDropType(id: ItemId.TIN_MEDAL, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.BROKEN_WAR_HORN, weight: 1),
  ],
  lootFibLevel: 4,
  combatType: CombatType.LEATHER_DPS,
  attackInterval: 2.0,
);
const spiderBroodmother = CombatArchetype(
  iconAsset: 'assets/images/entities/spider_broodmother.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(id: ItemId.EGG_SAC_HUSK, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.SILK_WRAPPED_BONES, weight: 1),
  ],
  lootFibLevel: 6,
  combatType: CombatType.LEATHER_TANK,
  reagentFamily: ReagentFamily.VENOM,
  attackInterval: 2.5,
);
const goblinQueen = CombatArchetype(
  iconAsset: 'assets/images/entities/goblin_queen.png',
  lootClass: LootClass.HUMANOID,
  junk: [
    ItemDropType(id: ItemId.PASTE_JEWEL, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.TARNISHED_SCEPTRE_HEAD, weight: 1),
  ],
  lootFibLevel: 7,
  combatType: CombatType.LEATHER_TANK,
  attackInterval: 2.5,
);
// Tempest Reach's first boss, level 144. It fights unlike its orcs — a wall to wear down rather than a brawler.
const orcWarlord = CombatArchetype(
  iconAsset: 'assets/images/entities/orc_warlord.png',
  lootClass: LootClass.HUMANOID,
  junk: [
    ItemDropType(
      id: ItemId.DENTED_BATTLE_STANDARD,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.TROPHY_SKULL, weight: 1),
  ],
  lootFibLevel: 9,
  combatType: CombatType.PLATE_TANK,
  reagentFamily: ReagentFamily.HORN,
  attackInterval: 2.5,
);
// Tempest Reach's last boss: a dust devil grown into a storm, level 144,
// and it swings faster than any dust devil.
const tempest = CombatArchetype(
  iconAsset: 'assets/images/entities/tempest.png',
  lootClass: LootClass.ELEMENTAL,
  junk: [
    ItemDropType(id: ItemId.WIND_MOTE, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.FUSED_SAND, weight: 1),
  ],
  lootFibLevel: 9,
  combatType: CombatType.CLOTH_DPS,
  reagentFamily: ReagentFamily.ICHOR,
  attackInterval: 1.0,
);

// ── Old Sorrow Mine · Copperdust Flats ──
// The mine's own kinds. Its packrats, bats and stone golems stand on the
// existing rat, bat and golem archetypes, and so do its first two bosses;
// these are the shapes nothing else in the game has.

// The drifts' crawler: a cave centipede plated in the rock it bores
// through, level 89.
const rockCrawler = CombatArchetype(
  iconAsset: 'assets/images/entities/rock_crawler.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(id: ItemId.CHITIN_SCRAP, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.GNAWED_PEBBLE, weight: 1),
  ],
  lootFibLevel: 9,
  combatType: CombatType.LEATHER_TANK,
  reagentFamily: ReagentFamily.SHELL,
  attackInterval: 2.0,
);
// The Mother Lode's crawler, grown a crust of raw gems, level 89.
const gemCrawler = CombatArchetype(
  iconAsset: 'assets/images/entities/gem_crawler.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(
      id: ItemId.GLITTERING_GRIT,
      lowCount: 1,
      highCount: 2,
      weight: 2,
    ),
    ItemDropType(id: ItemId.CLOUDY_GEM_CHIP, weight: 1),
  ],
  lootFibLevel: 9,
  combatType: CombatType.SHELL,
  reagentFamily: ReagentFamily.SHELL,
  attackInterval: 2.5,
);
// The Stamp Mill's boss, level 89: the burrowing worm that dug the deep
// tunnels, a brawler rather than a wall.
const theBorer = CombatArchetype(
  iconAsset: 'assets/images/entities/the_borer.png',
  lootClass: LootClass.BEAST,
  junk: [
    ItemDropType(id: ItemId.BORE_DUST, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.RINGED_PLATE_CHIP, weight: 1),
  ],
  lootFibLevel: 9,
  combatType: CombatType.PLATE_DPS,
  reagentFamily: ReagentFamily.ICHOR,
  attackInterval: 2.5,
);
// The mine's last boss, level 144: the gold vein itself, awake. A wall to
// wear down, slow and heavy.
const lodeGolem = CombatArchetype(
  iconAsset: 'assets/images/entities/lode_golem.png',
  lootClass: LootClass.GOLEM,
  junk: [
    ItemDropType(id: ItemId.SLAG_LUMP, lowCount: 1, highCount: 2, weight: 2),
    ItemDropType(id: ItemId.SPENT_FUSE, weight: 1),
  ],
  lootFibLevel: 10,
  combatType: CombatType.PLATE_TANK,
  reagentFamily: ReagentFamily.SHELL,
  attackInterval: 3.0,
);

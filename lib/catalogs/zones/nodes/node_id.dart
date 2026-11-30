// ignore_for_file: constant_identifier_names

import 'package:rpg/catalogs/entities/entity_id.dart';
import 'package:rpg/catalogs/zones/zone_id.dart';

import 'node_definition.dart';

/// Every named area exploring can find. The enum name is the save format:
/// never rename one (whether it is found is saved under it).
///
/// Grouped by zone, in the zone's own order; within a zone, by entity in
/// the order the zone lists them. How many areas an entity gets follows how
/// common it is there: three for a staple, two for the usual, one for a
/// rarity.
enum NodeId {
  // ── SOUTHGLEN MEADOW (TUTORIAL_FARM) ────────────────────────────
  // every node feeds a mix: its namesake at the full rate (and drawn as
  // it), then what else lives there at half
  SOUTHGLEN_HEDGEROW(
    NodeDefinition(
      ZoneId.TUTORIAL_FARM,
      'Hedgerow',
      rates: [
        NodeRate(EntityId.MEADOWSWEET),
        NodeRate(EntityId.TREE, scale: 0.5),
        NodeRate(EntityId.CHICKEN, scale: 0.5),
      ],
      hint: 'A sweet smell along the lane',
      unlockLevel: 2,
    ),
  ),
  SOUTHGLEN_MILLSTREAM_BANK(
    NodeDefinition(
      ZoneId.TUTORIAL_FARM,
      'Millstream Bank',
      rates: [
        NodeRate(EntityId.MEADOWSWEET),
        NodeRate(EntityId.TREE, scale: 0.5),
        NodeRate(EntityId.FIELD_RAT, scale: 0.5),
      ],
      hint: 'White flowers by the water',
      unlockLevel: 2,
    ),
  ),
  SOUTHGLEN_ORCHARD(
    NodeDefinition(
      ZoneId.TUTORIAL_FARM,
      'Orchard',
      rates: [
        NodeRate(EntityId.TREE),
        NodeRate(EntityId.MEADOWSWEET, scale: 0.5),
        NodeRate(EntityId.CHICKEN, scale: 0.5),
      ],
      hint: 'Fallen apples in the grass',
      unlockLevel: 2,
    ),
  ),
  SOUTHGLEN_WINDBREAK_ROW(
    NodeDefinition(
      ZoneId.TUTORIAL_FARM,
      'Windbreak Row',
      rates: [
        NodeRate(EntityId.TREE),
        NodeRate(EntityId.MEADOWSWEET, scale: 0.5),
        NodeRate(EntityId.FIELD_RAT, scale: 0.5),
      ],
      hint: 'A line of trees breaks the wind',
      unlockLevel: 2,
    ),
  ),
  SOUTHGLEN_FIELDSTONE_QUARRY(
    NodeDefinition(
      ZoneId.TUTORIAL_FARM,
      'Fieldstone Quarry',
      rates: [
        NodeRate(EntityId.COPPER),
        NodeRate(EntityId.FIELD_RAT, scale: 0.5),
      ],
      hint: 'Green streaks in the stone wall',
      unlockLevel: 1,
    ),
  ),
  SOUTHGLEN_HEN_HOUSE(
    NodeDefinition(
      ZoneId.TUTORIAL_FARM,
      'Hen House',
      rates: [
        NodeRate(EntityId.CHICKEN),
        NodeRate(EntityId.FIELD_RAT, scale: 0.5),
      ],
      hint: 'Clucking behind the barn',
      unlockLevel: 2,
    ),
  ),
  SOUTHGLEN_COOP_YARD(
    NodeDefinition(
      ZoneId.TUTORIAL_FARM,
      'Coop Yard',
      rates: [
        NodeRate(EntityId.CHICKEN),
        NodeRate(EntityId.MEADOWSWEET, scale: 0.5),
      ],
      hint: 'Feathers by the far fence',
      unlockLevel: 2,
    ),
  ),
  SOUTHGLEN_NORTH_PASTURE(
    NodeDefinition(
      ZoneId.TUTORIAL_FARM,
      'North Pasture',
      rates: [
        NodeRate(EntityId.COW),
        NodeRate(EntityId.MEADOWSWEET, scale: 0.5),
        NodeRate(EntityId.CHICKEN, scale: 0.5),
      ],
      hint: 'A bell on the hill',
      unlockLevel: 3,
    ),
  ),
  SOUTHGLEN_LOWER_PASTURE(
    NodeDefinition(
      ZoneId.TUTORIAL_FARM,
      'Lower Pasture',
      rates: [
        NodeRate(EntityId.COW),
        NodeRate(EntityId.TREE, scale: 0.5),
        NodeRate(EntityId.FIELD_RAT, scale: 0.5),
      ],
      hint: 'Hoofprints head down to the low field',
      unlockLevel: 3,
    ),
  ),
  SOUTHGLEN_GRAIN_LOFT(
    NodeDefinition(
      ZoneId.TUTORIAL_FARM,
      'Grain Loft',
      rates: [
        NodeRate(EntityId.FIELD_RAT),
        NodeRate(EntityId.CHICKEN, scale: 0.5),
      ],
      hint: 'Scratching up in the loft',
      unlockLevel: 1,
    ),
  ),
  SOUTHGLEN_ROOT_CELLAR(
    NodeDefinition(
      ZoneId.TUTORIAL_FARM,
      'Root Cellar',
      rates: [
        NodeRate(EntityId.FIELD_RAT),
        NodeRate(EntityId.COPPER, scale: 0.5),
      ],
      hint: 'Gnawed turnips by the cellar door',
      unlockLevel: 1,
    ),
  ),
  SOUTHGLEN_FEED_SHED(
    NodeDefinition(
      ZoneId.TUTORIAL_FARM,
      'Feed Shed',
      rates: [
        NodeRate(EntityId.FIELD_RAT),
        NodeRate(EntityId.CHICKEN, scale: 0.5),
      ],
      hint: 'A torn sack of feed',
      unlockLevel: 1,
    ),
  ),
  SOUTHGLEN_HAYRICK(
    NodeDefinition(
      ZoneId.TUTORIAL_FARM,
      'Hayrick',
      rates: [
        NodeRate(EntityId.FIELD_RAT),
        NodeRate(EntityId.CHICKEN, scale: 0.5),
      ],
      hint: 'Squeaking in the hay',
      unlockLevel: 1,
    ),
  ),
  SOUTHGLEN_SCARECROW_FIELD(
    NodeDefinition(
      ZoneId.TUTORIAL_FARM,
      'Scarecrow Field',
      rates: [
        NodeRate(EntityId.ROTWOOD_SCARECROW),
        NodeRate(EntityId.FIELD_RAT, scale: 0.5),
        NodeRate(EntityId.CHICKEN, scale: 0.5),
      ],
      hint: 'Something stands very still in the wheat',
      unlockLevel: 4,
    ),
  ),

  // ── SOUTHWOOD FOREST ────────────────────────────────────────────
  SOUTHWOOD_OLD_OAK_STAND(
    NodeDefinition(
      ZoneId.SOUTHWOOD_FOREST,
      'Old Oak Stand',
      rates: [NodeRate(EntityId.OAK_TREE)],
      unlockLevel: 7,
    ),
  ),
  SOUTHWOOD_GOBLIN_TRAIL(
    NodeDefinition(
      ZoneId.SOUTHWOOD_FOREST,
      'Goblin Trail',
      rates: [NodeRate(EntityId.GOBLIN)],
      unlockLevel: 10,
    ),
  ),
  SOUTHWOOD_BURNT_CLEARING(
    NodeDefinition(
      ZoneId.SOUTHWOOD_FOREST,
      'Burnt Clearing',
      rates: [NodeRate(EntityId.GOBLIN)],
      unlockLevel: 10,
    ),
  ),
  SOUTHWOOD_WOLF_RUN(
    NodeDefinition(
      ZoneId.SOUTHWOOD_FOREST,
      'Wolf Run',
      rates: [NodeRate(EntityId.FOREST_WOLF)],
      unlockLevel: 12,
    ),
  ),
  SOUTHWOOD_HOWLING_RIDGE(
    NodeDefinition(
      ZoneId.SOUTHWOOD_FOREST,
      'Howling Ridge',
      rates: [NodeRate(EntityId.FOREST_WOLF)],
      unlockLevel: 12,
    ),
  ),
  SOUTHWOOD_BEAR_HOLLOW(
    NodeDefinition(
      ZoneId.SOUTHWOOD_FOREST,
      'Bear Hollow',
      rates: [NodeRate(EntityId.BEAR)],
      unlockLevel: 13,
    ),
  ),
  SOUTHWOOD_BERRY_THICKET(
    NodeDefinition(
      ZoneId.SOUTHWOOD_FOREST,
      'Berry Thicket',
      rates: [NodeRate(EntityId.BEAR)],
      unlockLevel: 13,
    ),
  ),
  SOUTHWOOD_MOSSY_OUTCROP(
    NodeDefinition(
      ZoneId.SOUTHWOOD_FOREST,
      'Mossy Outcrop',
      rates: [NodeRate(EntityId.COPPER)],
      unlockLevel: 1,
    ),
  ),
  SOUTHWOOD_GOBLIN_CAMP(
    NodeDefinition(
      ZoneId.SOUTHWOOD_FOREST,
      'Goblin Camp',
      rates: [NodeRate(EntityId.GOBLIN_CAMP)],
      unlockLevel: 5,
    ),
  ),
  SOUTHWOOD_BRAMBLE_PATCH(
    NodeDefinition(
      ZoneId.SOUTHWOOD_FOREST,
      'Bramble Patch',
      rates: [NodeRate(EntityId.BRAMBLEWORT)],
      unlockLevel: 6,
    ),
  ),
  SOUTHWOOD_THORN_GULLY(
    NodeDefinition(
      ZoneId.SOUTHWOOD_FOREST,
      'Thorn Gully',
      rates: [NodeRate(EntityId.BRAMBLEWORT)],
      unlockLevel: 6,
    ),
  ),

  // ── REEDWATER VALE ──────────────────────────────────────────────
  REEDWATER_MINT_SHALLOWS(
    NodeDefinition(
      ZoneId.REEDWATER_VALE,
      'Mint Shallows',
      rates: [NodeRate(EntityId.REEDMINT)],
      unlockLevel: 10,
    ),
  ),
  REEDWATER_TOAD_POOLS(
    NodeDefinition(
      ZoneId.REEDWATER_VALE,
      'Toad Pools',
      rates: [NodeRate(EntityId.RIVER_TOAD)],
      unlockLevel: 10,
    ),
  ),
  REEDWATER_LILY_MARSH(
    NodeDefinition(
      ZoneId.REEDWATER_VALE,
      'Lily Marsh',
      rates: [NodeRate(EntityId.RIVER_TOAD)],
      unlockLevel: 10,
    ),
  ),
  REEDWATER_CROAKING_REEDS(
    NodeDefinition(
      ZoneId.REEDWATER_VALE,
      'Croaking Reeds',
      rates: [NodeRate(EntityId.RIVER_TOAD)],
      unlockLevel: 10,
    ),
  ),
  REEDWATER_STILL_POND(
    NodeDefinition(
      ZoneId.REEDWATER_VALE,
      'Still Pond',
      rates: [NodeRate(EntityId.WATER_STRIDER)],
      unlockLevel: 10,
    ),
  ),
  REEDWATER_REED_CHANNEL(
    NodeDefinition(
      ZoneId.REEDWATER_VALE,
      'Reed Channel',
      rates: [NodeRate(EntityId.WATER_STRIDER)],
      unlockLevel: 10,
    ),
  ),
  REEDWATER_GLASSY_BACKWATER(
    NodeDefinition(
      ZoneId.REEDWATER_VALE,
      'Glassy Backwater',
      rates: [NodeRate(EntityId.WATER_STRIDER)],
      unlockLevel: 10,
    ),
  ),
  REEDWATER_MUDLURC_WEIR(
    NodeDefinition(
      ZoneId.REEDWATER_VALE,
      'Mudlurc Weir',
      rates: [NodeRate(EntityId.MUDLURC_FISHER)],
      unlockLevel: 11,
    ),
  ),
  REEDWATER_FISHING_SHACKS(
    NodeDefinition(
      ZoneId.REEDWATER_VALE,
      'Fishing Shacks',
      rates: [NodeRate(EntityId.MUDLURC_FISHER)],
      unlockLevel: 11,
    ),
  ),
  REEDWATER_TURTLE_ROCK(
    NodeDefinition(
      ZoneId.REEDWATER_VALE,
      'Turtle Rock',
      rates: [NodeRate(EntityId.SNAPPING_TURTLE)],
      hidden: true,
      unlockLevel: 12,
    ),
  ),
  REEDWATER_RUSTED_BANK(
    NodeDefinition(
      ZoneId.REEDWATER_VALE,
      'Rusted Bank',
      rates: [NodeRate(EntityId.IRON)],
      unlockLevel: 20,
    ),
  ),

  // ── MUDMOUTH DELTA ──────────────────────────────────────────────
  MUDMOUTH_SILT_FLATS(
    NodeDefinition(
      ZoneId.MUDMOUTH_DELTA,
      'Silt Flats',
      rates: [NodeRate(EntityId.SILT_LILY)],
      unlockLevel: 15,
    ),
  ),
  MUDMOUTH_CRAB_MUDBANKS(
    NodeDefinition(
      ZoneId.MUDMOUTH_DELTA,
      'Crab Mudbanks',
      rates: [NodeRate(EntityId.MUD_CRAB)],
      unlockLevel: 15,
    ),
  ),
  MUDMOUTH_LOW_TIDE_FLATS(
    NodeDefinition(
      ZoneId.MUDMOUTH_DELTA,
      'Low Tide Flats',
      rates: [NodeRate(EntityId.MUD_CRAB)],
      unlockLevel: 15,
    ),
  ),
  MUDMOUTH_DROWNED_JETTY(
    NodeDefinition(
      ZoneId.MUDMOUTH_DELTA,
      'Drowned Jetty',
      rates: [NodeRate(EntityId.MUD_CRAB)],
      unlockLevel: 15,
    ),
  ),
  MUDMOUTH_HIPPO_WALLOW(
    NodeDefinition(
      ZoneId.MUDMOUTH_DELTA,
      'Hippo Wallow',
      rates: [NodeRate(EntityId.MIRE_HIPPO)],
      unlockLevel: 16,
    ),
  ),
  MUDMOUTH_DEEP_MIRE(
    NodeDefinition(
      ZoneId.MUDMOUTH_DELTA,
      'Deep Mire',
      rates: [NodeRate(EntityId.MIRE_HIPPO)],
      unlockLevel: 16,
    ),
  ),
  MUDMOUTH_BASKING_SANDBAR(
    NodeDefinition(
      ZoneId.MUDMOUTH_DELTA,
      'Basking Sandbar',
      rates: [NodeRate(EntityId.CROCODILE)],
      unlockLevel: 17,
    ),
  ),

  // ── SALTWIND COAST ──────────────────────────────────────────────
  SALTWIND_SALT_MARSH(
    NodeDefinition(
      ZoneId.SALTWIND_COAST,
      'Salt Marsh',
      rates: [NodeRate(EntityId.SALTWORT)],
      unlockLevel: 20,
    ),
  ),
  SALTWIND_TIDEPOOLS(
    NodeDefinition(
      ZoneId.SALTWIND_COAST,
      'Tidepools',
      rates: [NodeRate(EntityId.SHORE_CRAB)],
      unlockLevel: 20,
    ),
  ),
  SALTWIND_SHINGLE_BEACH(
    NodeDefinition(
      ZoneId.SALTWIND_COAST,
      'Shingle Beach',
      rates: [NodeRate(EntityId.SHORE_CRAB)],
      unlockLevel: 20,
    ),
  ),
  SALTWIND_WRECK_COVE(
    NodeDefinition(
      ZoneId.SALTWIND_COAST,
      'Wreck Cove',
      rates: [NodeRate(EntityId.SHORE_CRAB)],
      unlockLevel: 20,
    ),
  ),
  SALTWIND_NAGA_GROTTO(
    NodeDefinition(
      ZoneId.SALTWIND_COAST,
      'Naga Grotto',
      rates: [NodeRate(EntityId.NAGA)],
      unlockLevel: 21,
    ),
  ),
  SALTWIND_CORAL_STEPS(
    NodeDefinition(
      ZoneId.SALTWIND_COAST,
      'Coral Steps',
      rates: [NodeRate(EntityId.NAGA)],
      unlockLevel: 21,
    ),
  ),
  SALTWIND_SURGE_ROCKS(
    NodeDefinition(
      ZoneId.SALTWIND_COAST,
      'Surge Rocks',
      rates: [NodeRate(EntityId.TIDAL_ELEMENTAL)],
      unlockLevel: 22,
    ),
  ),
  SALTWIND_FOAM_POINT(
    NodeDefinition(
      ZoneId.SALTWIND_COAST,
      'Foam Point',
      rates: [NodeRate(EntityId.TIDAL_ELEMENTAL)],
      unlockLevel: 22,
    ),
  ),
  SALTWIND_SERPENTS_REACH(
    NodeDefinition(
      ZoneId.SALTWIND_COAST,
      "Serpent's Reach",
      rates: [NodeRate(EntityId.SEA_SERPENT)],
      hidden: true,
      unlockLevel: 23,
    ),
  ),

  // ── DARKWOOD FOREST ─────────────────────────────────────────────
  DARKWOOD_WEEPING_WILLOWS(
    NodeDefinition(
      ZoneId.DARKWOOD_FOREST,
      'Weeping Willows',
      rates: [NodeRate(EntityId.WILLOW_TREE)],
      unlockLevel: 20,
    ),
  ),
  DARKWOOD_BLACK_CREEK_BEND(
    NodeDefinition(
      ZoneId.DARKWOOD_FOREST,
      'Black Creek Bend',
      rates: [NodeRate(EntityId.WILLOW_TREE)],
      unlockLevel: 20,
    ),
  ),
  DARKWOOD_WILLOW_HOLLOW(
    NodeDefinition(
      ZoneId.DARKWOOD_FOREST,
      'Willow Hollow',
      rates: [NodeRate(EntityId.WILLOW_TREE)],
      unlockLevel: 20,
    ),
  ),
  DARKWOOD_CHARRED_SEAM(
    NodeDefinition(
      ZoneId.DARKWOOD_FOREST,
      'Charred Seam',
      rates: [NodeRate(EntityId.COAL_VEIN)],
      unlockLevel: 40,
    ),
  ),
  DARKWOOD_CHARCOAL_PIT(
    NodeDefinition(
      ZoneId.DARKWOOD_FOREST,
      'Old Charcoal Pit',
      rates: [NodeRate(EntityId.COAL_VEIN)],
      unlockLevel: 40,
    ),
  ),
  DARKWOOD_BAT_ROOST(
    NodeDefinition(
      ZoneId.DARKWOOD_FOREST,
      'Bat Roost',
      rates: [NodeRate(EntityId.GIANT_BAT)],
      unlockLevel: 20,
    ),
  ),
  DARKWOOD_HOLLOW_OAK(
    NodeDefinition(
      ZoneId.DARKWOOD_FOREST,
      'Hollow Oak',
      rates: [NodeRate(EntityId.GIANT_BAT)],
      unlockLevel: 20,
    ),
  ),
  DARKWOOD_DARK_CANOPY(
    NodeDefinition(
      ZoneId.DARKWOOD_FOREST,
      'Dark Canopy',
      rates: [NodeRate(EntityId.GIANT_BAT)],
      unlockLevel: 20,
    ),
  ),
  DARKWOOD_WEBBED_GLADE(
    NodeDefinition(
      ZoneId.DARKWOOD_FOREST,
      'Webbed Glade',
      rates: [NodeRate(EntityId.GIANT_SPIDER)],
      unlockLevel: 20,
    ),
  ),
  DARKWOOD_SILK_THICKET(
    NodeDefinition(
      ZoneId.DARKWOOD_FOREST,
      'Silk Thicket',
      rates: [NodeRate(EntityId.GIANT_SPIDER)],
      unlockLevel: 20,
    ),
  ),
  DARKWOOD_DUSKTHORN_BRIAR(
    NodeDefinition(
      ZoneId.DARKWOOD_FOREST,
      'Duskthorn Briar',
      rates: [NodeRate(EntityId.DUSKTHORN)],
      unlockLevel: 21,
    ),
  ),
  DARKWOOD_BARROW_MOUNDS(
    NodeDefinition(
      ZoneId.DARKWOOD_FOREST,
      'Barrow Mounds',
      rates: [NodeRate(EntityId.SKELETON)],
      unlockLevel: 23,
    ),
  ),
  DARKWOOD_OLD_BATTLEFIELD(
    NodeDefinition(
      ZoneId.DARKWOOD_FOREST,
      'Old Battlefield',
      rates: [NodeRate(EntityId.SKELETON)],
      unlockLevel: 23,
    ),
  ),
  DARKWOOD_ROTTING_GLADE(
    NodeDefinition(
      ZoneId.DARKWOOD_FOREST,
      'Rotting Glade',
      rates: [NodeRate(EntityId.ZOMBIE)],
      unlockLevel: 24,
    ),
  ),
  DARKWOOD_SUNKEN_GRAVES(
    NodeDefinition(
      ZoneId.DARKWOOD_FOREST,
      'Sunken Graves',
      rates: [NodeRate(EntityId.ZOMBIE)],
      unlockLevel: 24,
    ),
  ),

  // ── BLACKMIRE SWAMP (SWAMP) ─────────────────────────────────────
  BLACKMIRE_BOG_WOODS(
    NodeDefinition(
      ZoneId.SWAMP,
      'Bog Woods',
      rates: [NodeRate(EntityId.BOG_TREE)],
      unlockLevel: 25,
    ),
  ),
  BLACKMIRE_DROWNED_GROVE(
    NodeDefinition(
      ZoneId.SWAMP,
      'Drowned Grove',
      rates: [NodeRate(EntityId.BOG_TREE)],
      unlockLevel: 25,
    ),
  ),
  BLACKMIRE_STILT_ROOTS(
    NodeDefinition(
      ZoneId.SWAMP,
      'Stilt Roots',
      rates: [NodeRate(EntityId.BOG_TREE)],
      unlockLevel: 25,
    ),
  ),
  BLACKMIRE_MUDLURC_BURROWS(
    NodeDefinition(
      ZoneId.SWAMP,
      'Mudlurc Burrows',
      rates: [NodeRate(EntityId.MUDLURC)],
      unlockLevel: 25,
    ),
  ),
  BLACKMIRE_SUCKING_MUD(
    NodeDefinition(
      ZoneId.SWAMP,
      'Sucking Mud',
      rates: [NodeRate(EntityId.MUDLURC)],
      unlockLevel: 25,
    ),
  ),
  BLACKMIRE_REED_HUTS(
    NodeDefinition(
      ZoneId.SWAMP,
      'Reed Huts',
      rates: [NodeRate(EntityId.MUDLURC)],
      unlockLevel: 25,
    ),
  ),
  BLACKMIRE_SLIME_PITS(
    NodeDefinition(
      ZoneId.SWAMP,
      'Slime Pits',
      rates: [NodeRate(EntityId.SLIME)],
      unlockLevel: 25,
    ),
  ),
  BLACKMIRE_GREEN_POOLS(
    NodeDefinition(
      ZoneId.SWAMP,
      'Green Pools',
      rates: [NodeRate(EntityId.SLIME)],
      unlockLevel: 25,
    ),
  ),
  BLACKMIRE_BUBBLING_MIRE(
    NodeDefinition(
      ZoneId.SWAMP,
      'Bubbling Mire',
      rates: [NodeRate(EntityId.SLIME)],
      unlockLevel: 25,
    ),
  ),
  BLACKMIRE_CROW_GIBBET(
    NodeDefinition(
      ZoneId.SWAMP,
      'Crow Gibbet',
      rates: [NodeRate(EntityId.CARRION_CROW)],
      unlockLevel: 25,
    ),
  ),
  BLACKMIRE_DEAD_TREE_ROOST(
    NodeDefinition(
      ZoneId.SWAMP,
      'Dead Tree Roost',
      rates: [NodeRate(EntityId.CARRION_CROW)],
      unlockLevel: 25,
    ),
  ),
  BLACKMIRE_CARRION_FIELD(
    NodeDefinition(
      ZoneId.SWAMP,
      'Carrion Field',
      rates: [NodeRate(EntityId.CARRION_CROW)],
      unlockLevel: 25,
    ),
  ),
  BLACKMIRE_MIRECAP_RINGS(
    NodeDefinition(
      ZoneId.SWAMP,
      'Mirecap Rings',
      rates: [NodeRate(EntityId.MIRECAP)],
      unlockLevel: 25,
    ),
  ),
  BLACKMIRE_SPORE_HOLLOW(
    NodeDefinition(
      ZoneId.SWAMP,
      'Spore Hollow',
      rates: [NodeRate(EntityId.FUNGAL_MONSTER)],
      unlockLevel: 26,
    ),
  ),
  BLACKMIRE_FUNGAL_GROTTO(
    NodeDefinition(
      ZoneId.SWAMP,
      'Fungal Grotto',
      rates: [NodeRate(EntityId.FUNGAL_MONSTER)],
      unlockLevel: 26,
    ),
  ),
  BLACKMIRE_PUFFBALL_GLEN(
    NodeDefinition(
      ZoneId.SWAMP,
      'Puffball Glen',
      rates: [NodeRate(EntityId.FUNGAL_MONSTER)],
      unlockLevel: 26,
    ),
  ),
  BLACKMIRE_OOZE_SINK(
    NodeDefinition(
      ZoneId.SWAMP,
      'Ooze Sink',
      rates: [NodeRate(EntityId.OOZE)],
      unlockLevel: 27,
    ),
  ),
  BLACKMIRE_TAR_SEEP(
    NodeDefinition(
      ZoneId.SWAMP,
      'Tar Seep',
      rates: [NodeRate(EntityId.OOZE)],
      unlockLevel: 27,
    ),
  ),
  BLACKMIRE_MURKJAW_POOL(
    NodeDefinition(
      ZoneId.SWAMP,
      'Murkjaw Pool',
      rates: [NodeRate(EntityId.MURKJAW)],
      unlockLevel: 28,
    ),
  ),
  BLACKMIRE_MOSSGROWN_RUIN(
    NodeDefinition(
      ZoneId.SWAMP,
      'Moss-grown Ruin',
      rates: [NodeRate(EntityId.MOSS_GOLEM)],
      hidden: true,
      unlockLevel: 29,
    ),
  ),

  // ── MAPLEWATER LAKE ─────────────────────────────────────────────
  MAPLEWATER_RED_MAPLE_SHORE(
    NodeDefinition(
      ZoneId.MAPLEWATER_LAKE,
      'Red Maple Shore',
      rates: [NodeRate(EntityId.MAPLE_TREE)],
      unlockLevel: 30,
    ),
  ),
  MAPLEWATER_SUGAR_GROVE(
    NodeDefinition(
      ZoneId.MAPLEWATER_LAKE,
      'Sugar Grove',
      rates: [NodeRate(EntityId.MAPLE_TREE)],
      unlockLevel: 30,
    ),
  ),
  MAPLEWATER_LAKESIDE_MAPLES(
    NodeDefinition(
      ZoneId.MAPLEWATER_LAKE,
      'Lakeside Maples',
      rates: [NodeRate(EntityId.MAPLE_TREE)],
      unlockLevel: 30,
    ),
  ),
  MAPLEWATER_FISHERS_COPSE(
    NodeDefinition(
      ZoneId.MAPLEWATER_LAKE,
      "Fisher's Copse",
      rates: [NodeRate(EntityId.TREE)],
      unlockLevel: 30,
    ),
  ),
  MAPLEWATER_LONE_OAK_POINT(
    NodeDefinition(
      ZoneId.MAPLEWATER_LAKE,
      'Lone Oak Point',
      rates: [NodeRate(EntityId.OAK_TREE)],
      unlockLevel: 30,
    ),
  ),
  MAPLEWATER_WILLOW_INLET(
    NodeDefinition(
      ZoneId.MAPLEWATER_LAKE,
      'Willow Inlet',
      rates: [NodeRate(EntityId.WILLOW_TREE)],
      unlockLevel: 30,
    ),
  ),

  // ── OLD YEW GROVE ───────────────────────────────────────────────
  YEW_GROVE_ELDER_YEWS(
    NodeDefinition(
      ZoneId.YEW_GROVE,
      'Elder Yews',
      rates: [NodeRate(EntityId.YEW_TREE)],
      unlockLevel: 40,
    ),
  ),
  YEW_GROVE_YEW_CIRCLE(
    NodeDefinition(
      ZoneId.YEW_GROVE,
      'Yew Circle',
      rates: [NodeRate(EntityId.YEW_TREE)],
      unlockLevel: 40,
    ),
  ),
  YEW_GROVE_SHRINE_PATH(
    NodeDefinition(
      ZoneId.YEW_GROVE,
      'Shrine Path',
      rates: [NodeRate(EntityId.YEW_TREE)],
      unlockLevel: 40,
    ),
  ),
  YEW_GROVE_MAPLE_EDGE(
    NodeDefinition(
      ZoneId.YEW_GROVE,
      'Maple Edge',
      rates: [NodeRate(EntityId.MAPLE_TREE)],
      unlockLevel: 40,
    ),
  ),

  // ── WITCHLIGHT GROVE (MAGIC_GROVE) ──────────────────────────────
  WITCHLIGHT_GLIMMERING_RING(
    NodeDefinition(
      ZoneId.MAGIC_GROVE,
      'Glimmering Ring',
      rates: [NodeRate(EntityId.GLIMMERCAP)],
      unlockLevel: 55,
    ),
  ),
  WITCHLIGHT_WITCHLIGHT_TREES(
    NodeDefinition(
      ZoneId.MAGIC_GROVE,
      'Witchlight Trees',
      rates: [NodeRate(EntityId.MAGIC_TREE)],
      unlockLevel: 55,
    ),
  ),
  WITCHLIGHT_GLOWING_HEART(
    NodeDefinition(
      ZoneId.MAGIC_GROVE,
      'Glowing Heart',
      rates: [NodeRate(EntityId.MAGIC_TREE)],
      unlockLevel: 55,
    ),
  ),
  WITCHLIGHT_SILVER_BOUGHS(
    NodeDefinition(
      ZoneId.MAGIC_GROVE,
      'Silver Boughs',
      rates: [NodeRate(EntityId.MAGIC_TREE)],
      unlockLevel: 55,
    ),
  ),
  WITCHLIGHT_OLD_YEW_GATE(
    NodeDefinition(
      ZoneId.MAGIC_GROVE,
      'Old Yew Gate',
      rates: [NodeRate(EntityId.YEW_TREE)],
      unlockLevel: 55,
    ),
  ),

  // ── FOREST MINE ─────────────────────────────────────────────────
  FOREST_MINE_COPPER_GALLERY(
    NodeDefinition(
      ZoneId.FOREST_MINE,
      'Copper Gallery',
      rates: [NodeRate(EntityId.COPPER)],
      unlockLevel: 1,
    ),
  ),
  FOREST_MINE_UPPER_DRIFT(
    NodeDefinition(
      ZoneId.FOREST_MINE,
      'Upper Drift',
      rates: [NodeRate(EntityId.COPPER)],
      unlockLevel: 1,
    ),
  ),
  FOREST_MINE_CART_TUNNEL(
    NodeDefinition(
      ZoneId.FOREST_MINE,
      'Cart Tunnel',
      rates: [NodeRate(EntityId.COPPER)],
      unlockLevel: 1,
    ),
  ),
  FOREST_MINE_IRON_SEAM(
    NodeDefinition(
      ZoneId.FOREST_MINE,
      'Iron Seam',
      rates: [NodeRate(EntityId.IRON)],
      unlockLevel: 20,
    ),
  ),
  FOREST_MINE_PUMP_SHAFT(
    NodeDefinition(
      ZoneId.FOREST_MINE,
      'Pump Shaft',
      rates: [NodeRate(EntityId.IRON)],
      unlockLevel: 20,
    ),
  ),
  FOREST_MINE_WEB_SHAFT(
    NodeDefinition(
      ZoneId.FOREST_MINE,
      'Web Shaft',
      rates: [NodeRate(EntityId.GIANT_SPIDER)],
      unlockLevel: 18,
    ),
  ),
  FOREST_MINE_COLLAPSED_CROSSCUT(
    NodeDefinition(
      ZoneId.FOREST_MINE,
      'Collapsed Crosscut',
      rates: [NodeRate(EntityId.GIANT_SPIDER)],
      unlockLevel: 18,
    ),
  ),
  FOREST_MINE_COAL_FACE(
    NodeDefinition(
      ZoneId.FOREST_MINE,
      'Coal Face',
      rates: [NodeRate(EntityId.COAL_VEIN)],
      unlockLevel: 40,
    ),
  ),
  FOREST_MINE_GLITTERING_STOPE(
    NodeDefinition(
      ZoneId.FOREST_MINE,
      'Glittering Stope',
      rates: [NodeRate(EntityId.GOLD_VEIN)],
      unlockLevel: 25,
    ),
  ),
  FOREST_MINE_GEODE_POCKET(
    NodeDefinition(
      ZoneId.FOREST_MINE,
      'Geode Pocket',
      rates: [NodeRate(EntityId.GEM_VEIN)],
      hidden: true,
      unlockLevel: 19,
    ),
  ),

  // ── FOREST MINE DEPTHS ──────────────────────────────────────────
  DEPTHS_DEEP_COAL_FACE(
    NodeDefinition(
      ZoneId.FOREST_MINE_DEPTHS,
      'Deep Coal Face',
      rates: [NodeRate(EntityId.COAL_VEIN)],
      unlockLevel: 40,
    ),
  ),
  DEPTHS_BLACK_GALLERY(
    NodeDefinition(
      ZoneId.FOREST_MINE_DEPTHS,
      'Black Gallery',
      rates: [NodeRate(EntityId.COAL_VEIN)],
      unlockLevel: 40,
    ),
  ),
  DEPTHS_LOWER_IRON_SEAM(
    NodeDefinition(
      ZoneId.FOREST_MINE_DEPTHS,
      'Lower Iron Seam',
      rates: [NodeRate(EntityId.IRON)],
      unlockLevel: 20,
    ),
  ),
  DEPTHS_FLOODED_DRIFT(
    NodeDefinition(
      ZoneId.FOREST_MINE_DEPTHS,
      'Flooded Drift',
      rates: [NodeRate(EntityId.IRON)],
      unlockLevel: 20,
    ),
  ),
  DEPTHS_RUST_CHAMBER(
    NodeDefinition(
      ZoneId.FOREST_MINE_DEPTHS,
      'Rust Chamber',
      rates: [NodeRate(EntityId.IRON)],
      unlockLevel: 20,
    ),
  ),
  DEPTHS_GOLD_STOPE(
    NodeDefinition(
      ZoneId.FOREST_MINE_DEPTHS,
      'Gold Stope',
      rates: [NodeRate(EntityId.GOLD_VEIN)],
      unlockLevel: 25,
    ),
  ),
  DEPTHS_BLUE_SEAM(
    NodeDefinition(
      ZoneId.FOREST_MINE_DEPTHS,
      'Blue Seam',
      rates: [NodeRate(EntityId.MITHRIL_VEIN)],
      unlockLevel: 60,
    ),
  ),
  DEPTHS_CRYSTAL_POCKET(
    NodeDefinition(
      ZoneId.FOREST_MINE_DEPTHS,
      'Crystal Pocket',
      rates: [NodeRate(EntityId.GEM_VEIN)],
      hidden: true,
      unlockLevel: 30,
    ),
  ),

  // ── THE MOUNTAIN (CHALLENGING_MOUNTAIN) ─────────────────────────
  MOUNTAIN_PINE_SLOPE(
    NodeDefinition(
      ZoneId.CHALLENGING_MOUNTAIN,
      'Pine Slope',
      rates: [NodeRate(EntityId.TREE)],
      unlockLevel: 30,
    ),
  ),
  MOUNTAIN_SCRUB_LEDGE(
    NodeDefinition(
      ZoneId.CHALLENGING_MOUNTAIN,
      'Scrub Ledge',
      rates: [NodeRate(EntityId.TREE)],
      unlockLevel: 30,
    ),
  ),
  MOUNTAIN_GOBLIN_LOOKOUT(
    NodeDefinition(
      ZoneId.CHALLENGING_MOUNTAIN,
      'Goblin Lookout',
      rates: [NodeRate(EntityId.GOBLIN)],
      unlockLevel: 33,
    ),
  ),
  MOUNTAIN_ROCK_SHELTER(
    NodeDefinition(
      ZoneId.CHALLENGING_MOUNTAIN,
      'Rock Shelter',
      rates: [NodeRate(EntityId.GOBLIN)],
      unlockLevel: 33,
    ),
  ),
  MOUNTAIN_COPPER_SCREE(
    NodeDefinition(
      ZoneId.CHALLENGING_MOUNTAIN,
      'Copper Scree',
      rates: [NodeRate(EntityId.COPPER)],
      unlockLevel: 1,
    ),
  ),
  MOUNTAIN_SWITCHBACK_CUT(
    NodeDefinition(
      ZoneId.CHALLENGING_MOUNTAIN,
      'Switchback Cut',
      rates: [NodeRate(EntityId.COPPER)],
      unlockLevel: 1,
    ),
  ),

  // ── STORMGRASS PRAIRIE (FOOTHILLS) ──────────────────────────────
  PRAIRIE_SNAKE_ROCKS(
    NodeDefinition(
      ZoneId.FOOTHILLS,
      'Snake Rocks',
      rates: [NodeRate(EntityId.RATTLESNAKE)],
      unlockLevel: 35,
    ),
  ),
  PRAIRIE_SUNBAKED_WASH(
    NodeDefinition(
      ZoneId.FOOTHILLS,
      'Sunbaked Wash',
      rates: [NodeRate(EntityId.RATTLESNAKE)],
      unlockLevel: 35,
    ),
  ),
  PRAIRIE_RATTLING_GRASS(
    NodeDefinition(
      ZoneId.FOOTHILLS,
      'Rattling Grass',
      rates: [NodeRate(EntityId.RATTLESNAKE)],
      unlockLevel: 35,
    ),
  ),
  PRAIRIE_ORC_CAMP(
    NodeDefinition(
      ZoneId.FOOTHILLS,
      'Orc Camp',
      rates: [NodeRate(EntityId.ORC)],
      unlockLevel: 35,
    ),
  ),
  PRAIRIE_WAR_PATH(
    NodeDefinition(
      ZoneId.FOOTHILLS,
      'War Path',
      rates: [NodeRate(EntityId.ORC)],
      unlockLevel: 35,
    ),
  ),
  PRAIRIE_BURNED_FARMSTEAD(
    NodeDefinition(
      ZoneId.FOOTHILLS,
      'Burned Farmstead',
      rates: [NodeRate(EntityId.ORC)],
      unlockLevel: 35,
    ),
  ),
  PRAIRIE_STORM_SPLIT_BOULDER(
    NodeDefinition(
      ZoneId.FOOTHILLS,
      'Storm-split Boulder',
      rates: [NodeRate(EntityId.MITHRIL_VEIN)],
      unlockLevel: 60,
    ),
  ),
  PRAIRIE_SINKHOLE(
    NodeDefinition(
      ZoneId.FOOTHILLS,
      'Prairie Sinkhole',
      rates: [NodeRate(EntityId.MITHRIL_VEIN)],
      unlockLevel: 60,
    ),
  ),
  PRAIRIE_BLUESTEM_MEADOW(
    NodeDefinition(
      ZoneId.FOOTHILLS,
      'Bluestem Meadow',
      rates: [NodeRate(EntityId.BLUESTEM)],
      unlockLevel: 36,
    ),
  ),
  PRAIRIE_SABERTOOTH_DEN(
    NodeDefinition(
      ZoneId.FOOTHILLS,
      'Sabertooth Den',
      rates: [NodeRate(EntityId.SABERTOOTH)],
      unlockLevel: 37,
    ),
  ),
  PRAIRIE_TALL_GRASS(
    NodeDefinition(
      ZoneId.FOOTHILLS,
      'Tall Grass',
      rates: [NodeRate(EntityId.SABERTOOTH)],
      unlockLevel: 37,
    ),
  ),
  PRAIRIE_CENTAUR_RANGE(
    NodeDefinition(
      ZoneId.FOOTHILLS,
      'Centaur Range',
      rates: [NodeRate(EntityId.CENTAUR)],
      unlockLevel: 37,
    ),
  ),
  PRAIRIE_THUNDER_PLAIN(
    NodeDefinition(
      ZoneId.FOOTHILLS,
      'Thunder Plain',
      rates: [NodeRate(EntityId.CENTAUR)],
      unlockLevel: 37,
    ),
  ),
  PRAIRIE_WHIRLWIND_FLATS(
    NodeDefinition(
      ZoneId.FOOTHILLS,
      'Whirlwind Flats',
      rates: [NodeRate(EntityId.DUST_DEVIL)],
      unlockLevel: 38,
    ),
  ),
  PRAIRIE_TEMPEST_CRATER(
    NodeDefinition(
      ZoneId.FOOTHILLS,
      'Tempest Crater',
      rates: [NodeRate(EntityId.ADAMANTITE_VEIN)],
      hidden: true,
      unlockLevel: 70,
    ),
  ),

  // ── COPPERDUST FLATS ────────────────────────────────────────────
  COPPERDUST_DUST_BURROWS(
    NodeDefinition(
      ZoneId.COPPERDUST_FLATS,
      'Dust Burrows',
      rates: [NodeRate(EntityId.RATTLESNAKE)],
      unlockLevel: 35,
    ),
  ),
  COPPERDUST_CRACKED_BASIN(
    NodeDefinition(
      ZoneId.COPPERDUST_FLATS,
      'Cracked Basin',
      rates: [NodeRate(EntityId.RATTLESNAKE)],
      unlockLevel: 35,
    ),
  ),
  COPPERDUST_SCRUB_WASH(
    NodeDefinition(
      ZoneId.COPPERDUST_FLATS,
      'Scrub Wash',
      rates: [NodeRate(EntityId.RATTLESNAKE)],
      unlockLevel: 35,
    ),
  ),
  COPPERDUST_SCORPION_HOLLOWS(
    NodeDefinition(
      ZoneId.COPPERDUST_FLATS,
      'Scorpion Hollows',
      rates: [NodeRate(EntityId.GIANT_SCORPION)],
      unlockLevel: 36,
    ),
  ),
  COPPERDUST_RED_DUNES(
    NodeDefinition(
      ZoneId.COPPERDUST_FLATS,
      'Red Dunes',
      rates: [NodeRate(EntityId.GIANT_SCORPION)],
      unlockLevel: 36,
    ),
  ),
  COPPERDUST_BONE_FIELD(
    NodeDefinition(
      ZoneId.COPPERDUST_FLATS,
      'Bone Field',
      rates: [NodeRate(EntityId.GIANT_SCORPION)],
      unlockLevel: 36,
    ),
  ),
  COPPERDUST_DUST_BOWL(
    NodeDefinition(
      ZoneId.COPPERDUST_FLATS,
      'Dust Bowl',
      rates: [NodeRate(EntityId.DUST_DEVIL)],
      unlockLevel: 38,
    ),
  ),
  COPPERDUST_PANNING_CREEK(
    NodeDefinition(
      ZoneId.COPPERDUST_FLATS,
      'Panning Creek',
      rates: [NodeRate(EntityId.GOLD_VEIN)],
      unlockLevel: 25,
    ),
  ),
  COPPERDUST_GOLD_BLUFF(
    NodeDefinition(
      ZoneId.COPPERDUST_FLATS,
      'Gold Bluff',
      rates: [NodeRate(EntityId.GOLD_VEIN)],
      unlockLevel: 25,
    ),
  ),
  COPPERDUST_GLASS_SANDS(
    NodeDefinition(
      ZoneId.COPPERDUST_FLATS,
      'Glass Sands',
      rates: [NodeRate(EntityId.GEM_VEIN)],
      hidden: true,
      unlockLevel: 37,
    ),
  ),

  // ── MISTGRAVE HOLLOW ────────────────────────────────────────────
  MISTGRAVE_OSSUARY(
    NodeDefinition(
      ZoneId.MISTGRAVE_HOLLOW,
      'Ossuary',
      rates: [NodeRate(EntityId.RESTLESS_SKELETON)],
      unlockLevel: 35,
    ),
  ),
  MISTGRAVE_BROKEN_CRYPTS(
    NodeDefinition(
      ZoneId.MISTGRAVE_HOLLOW,
      'Broken Crypts',
      rates: [NodeRate(EntityId.RESTLESS_SKELETON)],
      unlockLevel: 35,
    ),
  ),
  MISTGRAVE_BONE_ROAD(
    NodeDefinition(
      ZoneId.MISTGRAVE_HOLLOW,
      'Bone Road',
      rates: [NodeRate(EntityId.RESTLESS_SKELETON)],
      unlockLevel: 35,
    ),
  ),
  MISTGRAVE_OPEN_GRAVES(
    NodeDefinition(
      ZoneId.MISTGRAVE_HOLLOW,
      'Open Graves',
      rates: [NodeRate(EntityId.ZOMBIE)],
      unlockLevel: 35,
    ),
  ),
  MISTGRAVE_PLAGUE_PIT(
    NodeDefinition(
      ZoneId.MISTGRAVE_HOLLOW,
      'Plague Pit',
      rates: [NodeRate(EntityId.ZOMBIE)],
      unlockLevel: 35,
    ),
  ),
  MISTGRAVE_MOURNERS_LANE(
    NodeDefinition(
      ZoneId.MISTGRAVE_HOLLOW,
      "Mourners' Lane",
      rates: [NodeRate(EntityId.ZOMBIE)],
      unlockLevel: 35,
    ),
  ),
  MISTGRAVE_GHOUL_WARRENS(
    NodeDefinition(
      ZoneId.MISTGRAVE_HOLLOW,
      'Ghoul Warrens',
      rates: [NodeRate(EntityId.GRAVE_GHOUL)],
      unlockLevel: 37,
    ),
  ),
  MISTGRAVE_CHARNEL_HOUSE(
    NodeDefinition(
      ZoneId.MISTGRAVE_HOLLOW,
      'Charnel House',
      rates: [NodeRate(EntityId.GRAVE_GHOUL)],
      unlockLevel: 37,
    ),
  ),
  MISTGRAVE_WEEPING_CHAPEL(
    NodeDefinition(
      ZoneId.MISTGRAVE_HOLLOW,
      'Weeping Chapel',
      rates: [NodeRate(EntityId.WAILING_BANSHEE)],
      unlockLevel: 37,
    ),
  ),
  MISTGRAVE_BELL_TOWER(
    NodeDefinition(
      ZoneId.MISTGRAVE_HOLLOW,
      'Bell Tower',
      rates: [NodeRate(EntityId.WAILING_BANSHEE)],
      unlockLevel: 37,
    ),
  ),
  MISTGRAVE_MISTMERE(
    NodeDefinition(
      ZoneId.MISTGRAVE_HOLLOW,
      'Mistmere',
      rates: [NodeRate(EntityId.MIST_WRAITH)],
      unlockLevel: 38,
    ),
  ),

  // ── IRONROOT HILLS ──────────────────────────────────────────────
  IRONROOT_RAM_LEDGES(
    NodeDefinition(
      ZoneId.IRONROOT_HILLS,
      'Ram Ledges',
      rates: [NodeRate(EntityId.ROCK_RAM)],
      unlockLevel: 50,
    ),
  ),
  IRONROOT_BUTTING_CRAGS(
    NodeDefinition(
      ZoneId.IRONROOT_HILLS,
      'Butting Crags',
      rates: [NodeRate(EntityId.ROCK_RAM)],
      unlockLevel: 50,
    ),
  ),
  IRONROOT_HIGH_PASTURE(
    NodeDefinition(
      ZoneId.IRONROOT_HILLS,
      'High Pasture',
      rates: [NodeRate(EntityId.ROCK_RAM)],
      unlockLevel: 50,
    ),
  ),
  IRONROOT_HILL_COAL_SEAM(
    NodeDefinition(
      ZoneId.IRONROOT_HILLS,
      'Hill Coal Seam',
      rates: [NodeRate(EntityId.COAL_VEIN)],
      unlockLevel: 40,
    ),
  ),
  IRONROOT_CHARCOAL_KILNS(
    NodeDefinition(
      ZoneId.IRONROOT_HILLS,
      'Charcoal Kilns',
      rates: [NodeRate(EntityId.COAL_VEIN)],
      unlockLevel: 40,
    ),
  ),
  IRONROOT_TROLL_BRIDGE(
    NodeDefinition(
      ZoneId.IRONROOT_HILLS,
      'Troll Bridge',
      rates: [NodeRate(EntityId.TROLL)],
      unlockLevel: 52,
    ),
  ),
  IRONROOT_TROLL_CAVES(
    NodeDefinition(
      ZoneId.IRONROOT_HILLS,
      'Troll Caves',
      rates: [NodeRate(EntityId.TROLL)],
      unlockLevel: 52,
    ),
  ),
  IRONROOT_LIVING_ROCK(
    NodeDefinition(
      ZoneId.IRONROOT_HILLS,
      'Living Rock',
      rates: [NodeRate(EntityId.EARTH_ELEMENTAL_UNCOMMON)],
      unlockLevel: 52,
    ),
  ),
  IRONROOT_TREMOR_FIELD(
    NodeDefinition(
      ZoneId.IRONROOT_HILLS,
      'Tremor Field',
      rates: [NodeRate(EntityId.EARTH_ELEMENTAL_UNCOMMON)],
      unlockLevel: 52,
    ),
  ),
  IRONROOT_GIANTS_SEAT(
    NodeDefinition(
      ZoneId.IRONROOT_HILLS,
      "Giant's Seat",
      rates: [NodeRate(EntityId.HILL_GIANT)],
      unlockLevel: 55,
    ),
  ),
  IRONROOT_OUTCROP(
    NodeDefinition(
      ZoneId.IRONROOT_HILLS,
      'Ironroot Outcrop',
      rates: [NodeRate(EntityId.ADAMANTITE_VEIN)],
      unlockLevel: 70,
    ),
  ),

  // ── IRONROOT MINE ───────────────────────────────────────────────
  IRONROOT_MINE_MAIN_COAL_GALLERY(
    NodeDefinition(
      ZoneId.IRONROOT_MINE,
      'Main Coal Gallery',
      rates: [NodeRate(EntityId.COAL_VEIN)],
      unlockLevel: 40,
    ),
  ),
  IRONROOT_MINE_LAMP_ROOM_SEAM(
    NodeDefinition(
      ZoneId.IRONROOT_MINE,
      'Lamp Room Seam',
      rates: [NodeRate(EntityId.COAL_VEIN)],
      unlockLevel: 40,
    ),
  ),
  IRONROOT_MINE_FIREDAMP_DRIFT(
    NodeDefinition(
      ZoneId.IRONROOT_MINE,
      'Fire-damp Drift',
      rates: [NodeRate(EntityId.COAL_VEIN)],
      unlockLevel: 40,
    ),
  ),
  IRONROOT_MINE_MITHRIL_STOPE(
    NodeDefinition(
      ZoneId.IRONROOT_MINE,
      'Mithril Stope',
      rates: [NodeRate(EntityId.MITHRIL_VEIN)],
      unlockLevel: 60,
    ),
  ),
  IRONROOT_MINE_SILVER_VEIN(
    NodeDefinition(
      ZoneId.IRONROOT_MINE,
      'Silver Vein',
      rates: [NodeRate(EntityId.MITHRIL_VEIN)],
      unlockLevel: 60,
    ),
  ),
  IRONROOT_MINE_GREEN_SEAM(
    NodeDefinition(
      ZoneId.IRONROOT_MINE,
      'Green Seam',
      rates: [NodeRate(EntityId.ADAMANTITE_VEIN)],
      unlockLevel: 70,
    ),
  ),
  IRONROOT_MINE_RUNIC_VAULT(
    NodeDefinition(
      ZoneId.IRONROOT_MINE,
      'Runic Vault',
      rates: [NodeRate(EntityId.RUNITE_VEIN)],
      hidden: true,
      unlockLevel: 80,
    ),
  ),

  // ── REDWALL BLUFFS ──────────────────────────────────────────────
  REDWALL_BLOODROOT_TERRACE(
    NodeDefinition(
      ZoneId.REDWALL_BLUFFS,
      'Bloodroot Terrace',
      rates: [NodeRate(EntityId.BLOODROOT)],
      unlockLevel: 50,
    ),
  ),
  REDWALL_RED_SAND_NESTS(
    NodeDefinition(
      ZoneId.REDWALL_BLUFFS,
      'Red Sand Nests',
      rates: [NodeRate(EntityId.GIANT_SCORPION)],
      unlockLevel: 50,
    ),
  ),
  REDWALL_SUNSTONE_LEDGE(
    NodeDefinition(
      ZoneId.REDWALL_BLUFFS,
      'Sunstone Ledge',
      rates: [NodeRate(EntityId.GIANT_SCORPION)],
      unlockLevel: 50,
    ),
  ),
  REDWALL_CHIMERA_AERIE(
    NodeDefinition(
      ZoneId.REDWALL_BLUFFS,
      'Chimera Aerie',
      rates: [NodeRate(EntityId.CLIFF_CHIMERA)],
      unlockLevel: 50,
    ),
  ),
  REDWALL_CLIFF_FACE(
    NodeDefinition(
      ZoneId.REDWALL_BLUFFS,
      'Cliff Face',
      rates: [NodeRate(EntityId.CLIFF_CHIMERA)],
      unlockLevel: 50,
    ),
  ),
  REDWALL_BROKEN_ARCH(
    NodeDefinition(
      ZoneId.REDWALL_BLUFFS,
      'Broken Arch',
      rates: [NodeRate(EntityId.CLIFF_CHIMERA)],
      unlockLevel: 50,
    ),
  ),
  REDWALL_BASILISK_LAIR(
    NodeDefinition(
      ZoneId.REDWALL_BLUFFS,
      'Basilisk Lair',
      rates: [NodeRate(EntityId.BASILISK)],
      unlockLevel: 52,
    ),
  ),
  REDWALL_PETRIFIED_GULLY(
    NodeDefinition(
      ZoneId.REDWALL_BLUFFS,
      'Petrified Gully',
      rates: [NodeRate(EntityId.BASILISK)],
      unlockLevel: 52,
    ),
  ),
  REDWALL_ROC_NEST(
    NodeDefinition(
      ZoneId.REDWALL_BLUFFS,
      'Roc Nest',
      rates: [NodeRate(EntityId.ROC_FLEDGLING)],
      unlockLevel: 55,
    ),
  ),
  REDWALL_SEAM(
    NodeDefinition(
      ZoneId.REDWALL_BLUFFS,
      'Redwall Seam',
      rates: [NodeRate(EntityId.ADAMANTITE_VEIN)],
      unlockLevel: 70,
    ),
  ),

  // ── GREYSPINE MOUNTAIN ──────────────────────────────────────────
  GREYSPINE_TROLL_HOLD(
    NodeDefinition(
      ZoneId.GREYSPINE_MOUNTAIN,
      'Troll Hold',
      rates: [NodeRate(EntityId.TROLL)],
      unlockLevel: 70,
    ),
  ),
  GREYSPINE_CAVE_MOUTH(
    NodeDefinition(
      ZoneId.GREYSPINE_MOUNTAIN,
      'Cave Mouth',
      rates: [NodeRate(EntityId.TROLL)],
      unlockLevel: 70,
    ),
  ),
  GREYSPINE_BOULDER_FIELD(
    NodeDefinition(
      ZoneId.GREYSPINE_MOUNTAIN,
      'Boulder Field',
      rates: [NodeRate(EntityId.TROLL)],
      unlockLevel: 70,
    ),
  ),
  GREYSPINE_LABYRINTH_GATE(
    NodeDefinition(
      ZoneId.GREYSPINE_MOUNTAIN,
      'Labyrinth Gate',
      rates: [NodeRate(EntityId.MINOTAUR)],
      unlockLevel: 70,
    ),
  ),
  GREYSPINE_HORNED_PASS(
    NodeDefinition(
      ZoneId.GREYSPINE_MOUNTAIN,
      'Horned Pass',
      rates: [NodeRate(EntityId.MINOTAUR)],
      unlockLevel: 70,
    ),
  ),
  GREYSPINE_BULL_RING(
    NodeDefinition(
      ZoneId.GREYSPINE_MOUNTAIN,
      'Bull Ring',
      rates: [NodeRate(EntityId.MINOTAUR)],
      unlockLevel: 70,
    ),
  ),
  GREYSPINE_COAL(
    NodeDefinition(
      ZoneId.GREYSPINE_MOUNTAIN,
      'Greyspine Coal',
      rates: [NodeRate(EntityId.COAL_VEIN)],
      unlockLevel: 40,
    ),
  ),
  GREYSPINE_BLACK_SCAR(
    NodeDefinition(
      ZoneId.GREYSPINE_MOUNTAIN,
      'Black Scar',
      rates: [NodeRate(EntityId.COAL_VEIN)],
      unlockLevel: 40,
    ),
  ),
  GREYSPINE_OGRE_KITCHEN(
    NodeDefinition(
      ZoneId.GREYSPINE_MOUNTAIN,
      'Ogre Kitchen',
      rates: [NodeRate(EntityId.OGRE)],
      unlockLevel: 72,
    ),
  ),
  GREYSPINE_RUBBLE_VALLEY(
    NodeDefinition(
      ZoneId.GREYSPINE_MOUNTAIN,
      'Rubble Valley',
      rates: [NodeRate(EntityId.OGRE)],
      unlockLevel: 72,
    ),
  ),
  GREYSPINE_GOLEM_QUARRY(
    NodeDefinition(
      ZoneId.GREYSPINE_MOUNTAIN,
      'Golem Quarry',
      rates: [NodeRate(EntityId.STONE_GOLEM)],
      unlockLevel: 75,
    ),
  ),
  GREYSPINE_SPINE_SEAM(
    NodeDefinition(
      ZoneId.GREYSPINE_MOUNTAIN,
      'Spine Seam',
      rates: [NodeRate(EntityId.ADAMANTITE_VEIN)],
      unlockLevel: 70,
    ),
  ),
  GREYSPINE_RUNE_LEDGE(
    NodeDefinition(
      ZoneId.GREYSPINE_MOUNTAIN,
      'Rune Ledge',
      rates: [NodeRate(EntityId.RUNITE_VEIN)],
      unlockLevel: 80,
    ),
  ),

  // ── ASHRIDGE MOUNTAINS ──────────────────────────────────────────
  ASHRIDGE_GARGOYLE_SPIRES(
    NodeDefinition(
      ZoneId.ASHRIDGE_MOUNTAINS,
      'Gargoyle Spires',
      rates: [NodeRate(EntityId.GARGOYLE)],
      unlockLevel: 70,
    ),
  ),
  ASHRIDGE_RUINED_CATHEDRAL(
    NodeDefinition(
      ZoneId.ASHRIDGE_MOUNTAINS,
      'Ruined Cathedral',
      rates: [NodeRate(EntityId.GARGOYLE)],
      unlockLevel: 70,
    ),
  ),
  ASHRIDGE_ASH_GUTTERS(
    NodeDefinition(
      ZoneId.ASHRIDGE_MOUNTAINS,
      'Ash Gutters',
      rates: [NodeRate(EntityId.GARGOYLE)],
      unlockLevel: 70,
    ),
  ),
  ASHRIDGE_WIZARDS_TOWER(
    NodeDefinition(
      ZoneId.ASHRIDGE_MOUNTAINS,
      "Wizard's Tower",
      rates: [NodeRate(EntityId.DARK_WIZARD)],
      unlockLevel: 70,
    ),
  ),
  ASHRIDGE_RITUAL_CIRCLE(
    NodeDefinition(
      ZoneId.ASHRIDGE_MOUNTAINS,
      'Ritual Circle',
      rates: [NodeRate(EntityId.DARK_WIZARD)],
      unlockLevel: 70,
    ),
  ),
  ASHRIDGE_EMBER_LIBRARY(
    NodeDefinition(
      ZoneId.ASHRIDGE_MOUNTAINS,
      'Ember Library',
      rates: [NodeRate(EntityId.DARK_WIZARD)],
      unlockLevel: 70,
    ),
  ),
  ASHRIDGE_ASH_COAL_SEAM(
    NodeDefinition(
      ZoneId.ASHRIDGE_MOUNTAINS,
      'Ash Coal Seam',
      rates: [NodeRate(EntityId.COAL_VEIN)],
      unlockLevel: 40,
    ),
  ),
  ASHRIDGE_SMOKING_CUT(
    NodeDefinition(
      ZoneId.ASHRIDGE_MOUNTAINS,
      'Smoking Cut',
      rates: [NodeRate(EntityId.COAL_VEIN)],
      unlockLevel: 40,
    ),
  ),
  ASHRIDGE_SHIFTING_SCREE(
    NodeDefinition(
      ZoneId.ASHRIDGE_MOUNTAINS,
      'Shifting Scree',
      rates: [NodeRate(EntityId.EARTH_ELEMENTAL)],
      unlockLevel: 72,
    ),
  ),
  ASHRIDGE_STONE_HEART(
    NodeDefinition(
      ZoneId.ASHRIDGE_MOUNTAINS,
      'Stone Heart',
      rates: [NodeRate(EntityId.EARTH_ELEMENTAL)],
      unlockLevel: 72,
    ),
  ),
  ASHRIDGE_EMBER_VENT(
    NodeDefinition(
      ZoneId.ASHRIDGE_MOUNTAINS,
      'Ember Vent',
      rates: [NodeRate(EntityId.FIRE_ELEMENTAL)],
      unlockLevel: 75,
    ),
  ),
  ASHRIDGE_CINDER_SEAM(
    NodeDefinition(
      ZoneId.ASHRIDGE_MOUNTAINS,
      'Cinder Seam',
      rates: [NodeRate(EntityId.MITHRIL_VEIN)],
      unlockLevel: 60,
    ),
  ),
  ASHRIDGE_ASHEN_RUNE_VEIN(
    NodeDefinition(
      ZoneId.ASHRIDGE_MOUNTAINS,
      'Ashen Rune Vein',
      rates: [NodeRate(EntityId.RUNITE_VEIN)],
      unlockLevel: 80,
    ),
  ),

  // ── FROSTCROWN PEAKS ────────────────────────────────────────────
  FROSTCROWN_FROSTBLOOM_SHELF(
    NodeDefinition(
      ZoneId.FROSTCROWN_PEAKS,
      'Frostbloom Shelf',
      rates: [NodeRate(EntityId.FROSTBLOOM)],
      unlockLevel: 90,
    ),
  ),
  FROSTCROWN_OGRE_IGLOOS(
    NodeDefinition(
      ZoneId.FROSTCROWN_PEAKS,
      'Ogre Igloos',
      rates: [NodeRate(EntityId.OGRE)],
      unlockLevel: 90,
    ),
  ),
  FROSTCROWN_FROZEN_CAMP(
    NodeDefinition(
      ZoneId.FROSTCROWN_PEAKS,
      'Frozen Camp',
      rates: [NodeRate(EntityId.OGRE)],
      unlockLevel: 90,
    ),
  ),
  FROSTCROWN_BONE_DRIFT(
    NodeDefinition(
      ZoneId.FROSTCROWN_PEAKS,
      'Bone Drift',
      rates: [NodeRate(EntityId.OGRE)],
      unlockLevel: 90,
    ),
  ),
  FROSTCROWN_MELTWATER_FALLS(
    NodeDefinition(
      ZoneId.FROSTCROWN_PEAKS,
      'Meltwater Falls',
      rates: [NodeRate(EntityId.WATER_ELEMENTAL)],
      unlockLevel: 90,
    ),
  ),
  FROSTCROWN_ICE_LAKE(
    NodeDefinition(
      ZoneId.FROSTCROWN_PEAKS,
      'Ice Lake',
      rates: [NodeRate(EntityId.WATER_ELEMENTAL)],
      unlockLevel: 90,
    ),
  ),
  FROSTCROWN_FROZEN_SPRING(
    NodeDefinition(
      ZoneId.FROSTCROWN_PEAKS,
      'Frozen Spring',
      rates: [NodeRate(EntityId.WATER_ELEMENTAL)],
      unlockLevel: 90,
    ),
  ),
  FROSTCROWN_YETI_CAVES(
    NodeDefinition(
      ZoneId.FROSTCROWN_PEAKS,
      'Yeti Caves',
      rates: [NodeRate(EntityId.YETI)],
      unlockLevel: 92,
    ),
  ),
  FROSTCROWN_WHITEOUT_RIDGE(
    NodeDefinition(
      ZoneId.FROSTCROWN_PEAKS,
      'Whiteout Ridge',
      rates: [NodeRate(EntityId.YETI)],
      unlockLevel: 92,
    ),
  ),
  FROSTCROWN_ICEBOUND_RUNE(
    NodeDefinition(
      ZoneId.FROSTCROWN_PEAKS,
      'Icebound Rune',
      rates: [NodeRate(EntityId.RUNITE_VEIN)],
      unlockLevel: 80,
    ),
  ),
  FROSTCROWN_FROST_WYRM_SCAR(
    NodeDefinition(
      ZoneId.FROSTCROWN_PEAKS,
      'Frost Wyrm Scar',
      rates: [NodeRate(EntityId.DRAGONITE_VEIN)],
      hidden: true,
      unlockLevel: 90,
    ),
  ),

  // ── STORMCROWN PEAKS ────────────────────────────────────────────
  STORMCROWN_GRIFFIN_EYRIES(
    NodeDefinition(
      ZoneId.STORMCROWN_PEAKS,
      'Griffin Eyries',
      rates: [NodeRate(EntityId.GRIFFIN)],
      unlockLevel: 90,
    ),
  ),
  STORMCROWN_WIND_SHELF(
    NodeDefinition(
      ZoneId.STORMCROWN_PEAKS,
      'Wind Shelf',
      rates: [NodeRate(EntityId.GRIFFIN)],
      unlockLevel: 90,
    ),
  ),
  STORMCROWN_THUNDER_CRAG(
    NodeDefinition(
      ZoneId.STORMCROWN_PEAKS,
      'Thunder Crag',
      rates: [NodeRate(EntityId.GRIFFIN)],
      unlockLevel: 90,
    ),
  ),
  STORMCROWN_ROC_HEIGHTS(
    NodeDefinition(
      ZoneId.STORMCROWN_PEAKS,
      'Roc Heights',
      rates: [NodeRate(EntityId.ROC)],
      unlockLevel: 92,
    ),
  ),
  STORMCROWN_STORM_NEST(
    NodeDefinition(
      ZoneId.STORMCROWN_PEAKS,
      'Storm Nest',
      rates: [NodeRate(EntityId.ROC)],
      unlockLevel: 92,
    ),
  ),
  STORMCROWN_WYVERN_SPIRE(
    NodeDefinition(
      ZoneId.STORMCROWN_PEAKS,
      'Wyvern Spire',
      rates: [NodeRate(EntityId.WYVERN)],
      hidden: true,
      unlockLevel: 95,
    ),
  ),
  STORMCROWN_LIGHTNING_RUNE(
    NodeDefinition(
      ZoneId.STORMCROWN_PEAKS,
      'Lightning Rune',
      rates: [NodeRate(EntityId.RUNITE_VEIN)],
      unlockLevel: 80,
    ),
  ),
  STORMCROWN_STORMSCAR(
    NodeDefinition(
      ZoneId.STORMCROWN_PEAKS,
      'Stormscar',
      rates: [NodeRate(EntityId.DRAGONITE_VEIN)],
      unlockLevel: 90,
    ),
  ),

  // ── MOLTENSPIRE PEAKS ───────────────────────────────────────────
  MOLTENSPIRE_EMBERROOT_VENTS(
    NodeDefinition(
      ZoneId.MOLTENSPIRE_PEAKS,
      'Emberroot Vents',
      rates: [NodeRate(EntityId.EMBERROOT)],
      unlockLevel: 90,
    ),
  ),
  MOLTENSPIRE_LAVA_RIVERS(
    NodeDefinition(
      ZoneId.MOLTENSPIRE_PEAKS,
      'Lava Rivers',
      rates: [NodeRate(EntityId.FIRE_ELEMENTAL)],
      unlockLevel: 90,
    ),
  ),
  MOLTENSPIRE_EMBER_FIELDS(
    NodeDefinition(
      ZoneId.MOLTENSPIRE_PEAKS,
      'Ember Fields',
      rates: [NodeRate(EntityId.FIRE_ELEMENTAL)],
      unlockLevel: 90,
    ),
  ),
  MOLTENSPIRE_FLAME_PITS(
    NodeDefinition(
      ZoneId.MOLTENSPIRE_PEAKS,
      'Flame Pits',
      rates: [NodeRate(EntityId.FIRE_ELEMENTAL)],
      unlockLevel: 90,
    ),
  ),
  MOLTENSPIRE_DRAKE_ROOST(
    NodeDefinition(
      ZoneId.MOLTENSPIRE_PEAKS,
      'Drake Roost',
      rates: [NodeRate(EntityId.DRAKE)],
      unlockLevel: 92,
    ),
  ),
  MOLTENSPIRE_OBSIDIAN_RIDGE(
    NodeDefinition(
      ZoneId.MOLTENSPIRE_PEAKS,
      'Obsidian Ridge',
      rates: [NodeRate(EntityId.DRAKE)],
      unlockLevel: 92,
    ),
  ),
  MOLTENSPIRE_FORGOTTEN_FORGE(
    NodeDefinition(
      ZoneId.MOLTENSPIRE_PEAKS,
      'Forgotten Forge',
      rates: [NodeRate(EntityId.IRON_GOLEM)],
      hidden: true,
      unlockLevel: 95,
    ),
  ),
  MOLTENSPIRE_MOLTEN_RUNE(
    NodeDefinition(
      ZoneId.MOLTENSPIRE_PEAKS,
      'Molten Rune',
      rates: [NodeRate(EntityId.RUNITE_VEIN)],
      unlockLevel: 80,
    ),
  ),
  MOLTENSPIRE_DRAGONITE_CALDERA(
    NodeDefinition(
      ZoneId.MOLTENSPIRE_PEAKS,
      'Dragonite Caldera',
      rates: [NodeRate(EntityId.DRAGONITE_VEIN)],
      unlockLevel: 90,
    ),
  ),

  // ── DEV FOREST ──────────────────────────────────────────────────
  DEV_TREE(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Trees',
      rates: [NodeRate(EntityId.TREE)],
      unlockLevel: 0,
    ),
  ),
  DEV_OAK_TREE(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Oaks',
      rates: [NodeRate(EntityId.OAK_TREE)],
      unlockLevel: 0,
    ),
  ),
  DEV_CHICKEN(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Coop',
      rates: [NodeRate(EntityId.CHICKEN)],
      unlockLevel: 0,
    ),
  ),
  DEV_GOBLIN(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Goblins',
      rates: [NodeRate(EntityId.GOBLIN)],
      unlockLevel: 0,
    ),
  ),
  DEV_COPPER(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Copper',
      rates: [NodeRate(EntityId.COPPER)],
      unlockLevel: 1,
    ),
  ),
  DEV_IRON(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Iron',
      rates: [NodeRate(EntityId.IRON)],
      unlockLevel: 20,
    ),
  ),
  DEV_GUAM(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Guam',
      rates: [NodeRate(EntityId.GUAM)],
      unlockLevel: 0,
    ),
  ),
  DEV_MARRENTILL(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Marrentill',
      rates: [NodeRate(EntityId.MARRENTILL)],
      unlockLevel: 0,
    ),
  ),
  DEV_TARROMIN(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Tarromin',
      rates: [NodeRate(EntityId.TARROMIN)],
      unlockLevel: 0,
    ),
  ),
  DEV_HARRALANDER(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Harralander',
      rates: [NodeRate(EntityId.HARRALANDER)],
      unlockLevel: 0,
    ),
  ),
  DEV_RANARR(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Ranarr',
      rates: [NodeRate(EntityId.RANARR)],
      unlockLevel: 0,
    ),
  ),
  DEV_TOADFLAX(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Toadflax',
      rates: [NodeRate(EntityId.TOADFLAX)],
      unlockLevel: 0,
    ),
  ),
  DEV_IRIT(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Irit',
      rates: [NodeRate(EntityId.IRIT)],
      unlockLevel: 0,
    ),
  ),
  DEV_AVANTOE(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Avantoe',
      rates: [NodeRate(EntityId.AVANTOE)],
      unlockLevel: 0,
    ),
  ),
  DEV_KWUARM(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Kwuarm',
      rates: [NodeRate(EntityId.KWUARM)],
      unlockLevel: 0,
    ),
  ),
  DEV_SNAPDRAGON(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Snapdragon',
      rates: [NodeRate(EntityId.SNAPDRAGON)],
      unlockLevel: 0,
    ),
  ),
  DEV_CADANTINE(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Cadantine',
      rates: [NodeRate(EntityId.CADANTINE)],
      unlockLevel: 0,
    ),
  ),
  DEV_LANTADYME(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Lantadyme',
      rates: [NodeRate(EntityId.LANTADYME)],
      unlockLevel: 0,
    ),
  ),
  DEV_DWARF_WEED(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Dwarf Weed',
      rates: [NodeRate(EntityId.DWARF_WEED)],
      unlockLevel: 0,
    ),
  ),
  DEV_TORSTOL(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Torstol',
      rates: [NodeRate(EntityId.TORSTOL)],
      unlockLevel: 0,
    ),
  ),
  DEV_MEADOWSWEET(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Meadowsweet',
      rates: [NodeRate(EntityId.MEADOWSWEET)],
      unlockLevel: 0,
    ),
  ),
  DEV_BRAMBLEWORT(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Bramblewort',
      rates: [NodeRate(EntityId.BRAMBLEWORT)],
      unlockLevel: 0,
    ),
  ),
  DEV_REEDMINT(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Reedmint',
      rates: [NodeRate(EntityId.REEDMINT)],
      unlockLevel: 0,
    ),
  ),
  DEV_DUSKTHORN(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Duskthorn',
      rates: [NodeRate(EntityId.DUSKTHORN)],
      unlockLevel: 0,
    ),
  ),
  DEV_SILT_LILY(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Silt Lily',
      rates: [NodeRate(EntityId.SILT_LILY)],
      unlockLevel: 0,
    ),
  ),
  DEV_SALTWORT(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Saltwort',
      rates: [NodeRate(EntityId.SALTWORT)],
      unlockLevel: 0,
    ),
  ),
  DEV_GLIMMERCAP(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Glimmercap',
      rates: [NodeRate(EntityId.GLIMMERCAP)],
      unlockLevel: 0,
    ),
  ),
  DEV_BLOODROOT(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Bloodroot',
      rates: [NodeRate(EntityId.BLOODROOT)],
      unlockLevel: 0,
    ),
  ),
  DEV_FROSTBLOOM(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Frostbloom',
      rates: [NodeRate(EntityId.FROSTBLOOM)],
      unlockLevel: 0,
    ),
  ),
  DEV_EMBERROOT(
    NodeDefinition(
      ZoneId.DEV_FOREST,
      'Dev Emberroot',
      rates: [NodeRate(EntityId.EMBERROOT)],
      unlockLevel: 0,
    ),
  ),

  // ── DEV DUNGEONS ────────────────────────────────────────────────
  DEV_DUNGEON_ENTRANCE(
    NodeDefinition(
      ZoneId.DEV_DUNGEON_TESTING,
      'Dev Transient Dungeon',
      rates: [NodeRate(EntityId.DEV_DUNGEON_ENTRANCE)],
      unlockLevel: 0,
    ),
  );

  final NodeDefinition definition;

  const NodeId(this.definition);

  static final Map<ZoneId, List<NodeId>> _byZone = () {
    final out = <ZoneId, List<NodeId>>{};
    for (final n in NodeId.values) {
      (out[n.definition.zone] ??= []).add(n);
    }
    return out;
  }();

  /// The zone's nodes, in catalog order — which is also the tie-break the
  /// weakest-first target order falls back on.
  static List<NodeId> inZone(ZoneId zone) => _byZone[zone] ?? const [];

  static final Map<String, NodeId> _byName = NodeId.values.asNameMap();

  /// The node a save names, or null when the catalog no longer has it.
  static NodeId? byName(String name) => _byName[name];
}

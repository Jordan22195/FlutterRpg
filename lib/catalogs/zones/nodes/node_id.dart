// ignore_for_file: constant_identifier_names

import 'package:rpg/catalogs/entities/entity_id.dart';
import 'package:rpg/catalogs/zones/zone_id.dart';

import 'node_definition.dart';

/// Every named area exploring can find. The enum name is the save format:
/// never rename one (whether it is found is saved under it).
///
/// Grouped by zone, in the zone's own order. Each entity a zone has is the
/// headline (first rate) of one node, which feeds 1–3 other entities that
/// open no later than it. A zone's total scale for each entity is what sets
/// how common it is there: about 60% sits on its own node, and the rest is
/// spread over the nodes it rides on. Dungeon entrances keep a node each.
enum NodeId {
  // ── SOUTHGLEN MEADOW (TUTORIAL_FARM) ────────────────────────────
  // Every entry weighs the same; an entity common here is written more than
  // once, each copy its own cell, found and respawning on its own, all
  // feeding the zone's one pool for it.
  // Zone entries: chicken 11, rat 8, meadowsweet 5, tree 4, copper 3,
  // scarecrow 3, cow 2. Retired nodes hand their finds on through NodeId.retiredSuccessor.
  SOUTHGLEN_ROOT_CELLAR(
    NodeDefinition(
      ZoneId.TUTORIAL_FARM,
      'Root Cellar',
      rates: [
        NodeRate(EntityId.FIELD_RAT),
        NodeRate(EntityId.FIELD_RAT),
        NodeRate(EntityId.FIELD_RAT),
        NodeRate(EntityId.COPPER),
      ],
      hint: 'Gnawed turnips by the cellar door',
      unlockLevel: 1,
    ),
  ),
  SOUTHGLEN_FIELDSTONE_QUARRY(
    NodeDefinition(
      ZoneId.TUTORIAL_FARM,
      'Fieldstone Quarry',
      rates: [
        NodeRate(EntityId.COPPER),
        NodeRate(EntityId.COPPER),
        NodeRate(EntityId.FIELD_RAT),
      ],
      hint: 'Green streaks in the stone wall',
      unlockLevel: 1,
    ),
  ),
  SOUTHGLEN_HEDGEROW(
    NodeDefinition(
      ZoneId.TUTORIAL_FARM,
      'Hedgerow',
      rates: [
        NodeRate(EntityId.MEADOWSWEET),
        NodeRate(EntityId.MEADOWSWEET),
        NodeRate(EntityId.MEADOWSWEET),
        NodeRate(EntityId.CHICKEN),
        NodeRate(EntityId.FIELD_RAT),
        NodeRate(EntityId.TREE),
      ],
      hint: 'A sweet smell along the lane',
      unlockLevel: 2,
    ),
  ),
  SOUTHGLEN_ORCHARD(
    NodeDefinition(
      ZoneId.TUTORIAL_FARM,
      'Orchard',
      rates: [
        NodeRate(EntityId.TREE),
        NodeRate(EntityId.TREE),
        NodeRate(EntityId.TREE),
        NodeRate(EntityId.CHICKEN),
        NodeRate(EntityId.CHICKEN),
        NodeRate(EntityId.FIELD_RAT),
      ],
      hint: 'Hens scratching under the apple trees',
      unlockLevel: 2,
    ),
  ),
  SOUTHGLEN_NORTH_PASTURE(
    NodeDefinition(
      ZoneId.TUTORIAL_FARM,
      'North Pasture',
      rates: [
        NodeRate(EntityId.COW),
        NodeRate(EntityId.COW),
        NodeRate(EntityId.CHICKEN),
        NodeRate(EntityId.CHICKEN),
        NodeRate(EntityId.MEADOWSWEET),
        NodeRate(EntityId.ROTWOOD_SCARECROW),
      ],
      hint: 'A bell on the hill',
      unlockLevel: 3,
    ),
  ),
  SOUTHGLEN_SCARECROW_FIELD(
    NodeDefinition(
      ZoneId.TUTORIAL_FARM,
      'Scarecrow Field',
      rates: [
        NodeRate(EntityId.ROTWOOD_SCARECROW),
        NodeRate(EntityId.ROTWOOD_SCARECROW),
        NodeRate(EntityId.CHICKEN),
        NodeRate(EntityId.CHICKEN),
        NodeRate(EntityId.FIELD_RAT),
        NodeRate(EntityId.MEADOWSWEET),
      ],
      hint: 'Something stands very still in the wheat',
      unlockLevel: 4,
    ),
  ),
  // the farm's hen house (2026-12-12): chickens, and the rat after their
  // feed
  SOUTHGLEN_CHICKEN_COOP(
    NodeDefinition(
      ZoneId.TUTORIAL_FARM,
      'Chicken Coop',
      rates: [
        NodeRate(EntityId.CHICKEN),
        NodeRate(EntityId.CHICKEN),
        NodeRate(EntityId.CHICKEN),
        NodeRate(EntityId.CHICKEN),
        NodeRate(EntityId.FIELD_RAT),
      ],
      hint: 'Clucking behind the barn',
      unlockLevel: 2,
    ),
  ),

  // ── SOUTHWOOD FOREST ────────────────────────────────────────────
  // Every entry weighs the same; an entity common here is written more than
  // once, each copy its own cell, found and respawning on its own, all
  // feeding the zone's one pool for it.
  // Zone entries: bramblewort 6, oak, goblin and wolf 5, copper and bear
  // 4.
  // The outcrop's wolf and the oak stand's bear come well before their
  // own gates.
  SOUTHWOOD_OLD_OAK_STAND(
    NodeDefinition(
      ZoneId.SOUTHWOOD_FOREST,
      'Old Oak Stand',
      rates: [
        NodeRate(EntityId.OAK_TREE),
        NodeRate(EntityId.OAK_TREE),
        NodeRate(EntityId.OAK_TREE),
        NodeRate(EntityId.BEAR),
        NodeRate(EntityId.BRAMBLEWORT),
      ],
      unlockLevel: 13,
    ),
  ),
  SOUTHWOOD_GOBLIN_TRAIL(
    NodeDefinition(
      ZoneId.SOUTHWOOD_FOREST,
      'Goblin Trail',
      rates: [
        NodeRate(EntityId.GOBLIN),
        NodeRate(EntityId.GOBLIN),
        NodeRate(EntityId.GOBLIN),
        NodeRate(EntityId.BRAMBLEWORT),
        NodeRate(EntityId.COPPER),
        NodeRate(EntityId.OAK_TREE),
      ],
      unlockLevel: 16,
    ),
  ),
  SOUTHWOOD_WOLF_RUN(
    NodeDefinition(
      ZoneId.SOUTHWOOD_FOREST,
      'Wolf Run',
      rates: [
        NodeRate(EntityId.FOREST_WOLF),
        NodeRate(EntityId.FOREST_WOLF),
        NodeRate(EntityId.FOREST_WOLF),
        NodeRate(EntityId.GOBLIN),
        NodeRate(EntityId.BRAMBLEWORT),
      ],
      unlockLevel: 18,
    ),
  ),
  SOUTHWOOD_BEAR_HOLLOW(
    NodeDefinition(
      ZoneId.SOUTHWOOD_FOREST,
      'Bear Hollow',
      rates: [
        NodeRate(EntityId.BEAR),
        NodeRate(EntityId.BEAR),
        NodeRate(EntityId.BEAR),
        NodeRate(EntityId.FOREST_WOLF),
        NodeRate(EntityId.GOBLIN),
        NodeRate(EntityId.OAK_TREE),
      ],
      unlockLevel: 19,
    ),
  ),
  SOUTHWOOD_MOSSY_OUTCROP(
    NodeDefinition(
      ZoneId.SOUTHWOOD_FOREST,
      'Mossy Outcrop',
      rates: [
        NodeRate(EntityId.COPPER),
        NodeRate(EntityId.COPPER),
        NodeRate(EntityId.BRAMBLEWORT),
        NodeRate(EntityId.FOREST_WOLF),
      ],
      unlockLevel: 11,
    ),
  ),
  SOUTHWOOD_BRAMBLE_PATCH(
    NodeDefinition(
      ZoneId.SOUTHWOOD_FOREST,
      'Bramble Patch',
      rates: [
        NodeRate(EntityId.BRAMBLEWORT),
        NodeRate(EntityId.BRAMBLEWORT),
        NodeRate(EntityId.COPPER),
      ],
      unlockLevel: 12,
    ),
  ),

  // ── REEDWATER VALE ──────────────────────────────────────────────
  // Every entry weighs the same; an entity common here is written more than
  // once, each copy its own cell, found and respawning on its own, all
  // feeding the zone's one pool for it.
  // Zone entries: toad 8, strider 8, fisher 5, reedmint 5, elemental 3,
  // boar 3, willow 3, turtle 2, iron 2.
  REEDWATER_MINT_SHALLOWS(
    NodeDefinition(
      ZoneId.REEDWATER_VALE,
      'Mint Shallows',
      rates: [
        NodeRate(EntityId.REEDMINT),
        NodeRate(EntityId.REEDMINT),
        NodeRate(EntityId.WATER_STRIDER),
        NodeRate(EntityId.RIVER_TOAD),
      ],
      unlockLevel: 25,
    ),
  ),
  REEDWATER_TOAD_POOLS(
    NodeDefinition(
      ZoneId.REEDWATER_VALE,
      'Toad Pools',
      rates: [
        NodeRate(EntityId.RIVER_TOAD),
        NodeRate(EntityId.RIVER_TOAD),
        NodeRate(EntityId.RIVER_TOAD),
        NodeRate(EntityId.WATER_STRIDER),
        NodeRate(EntityId.REEDMINT),
      ],
      unlockLevel: 25,
    ),
  ),
  REEDWATER_STILL_POND(
    NodeDefinition(
      ZoneId.REEDWATER_VALE,
      'Still Pond',
      rates: [
        NodeRate(EntityId.WATER_STRIDER),
        NodeRate(EntityId.WATER_STRIDER),
        NodeRate(EntityId.WATER_STRIDER),
        NodeRate(EntityId.RIVER_TOAD),
        NodeRate(EntityId.MINOR_WATER_ELEMENTAL),
      ],
      unlockLevel: 25,
    ),
  ),
  REEDWATER_MUDLURC_WEIR(
    NodeDefinition(
      ZoneId.REEDWATER_VALE,
      'Mudlurc Weir',
      rates: [
        NodeRate(EntityId.MUDLURC_FISHER),
        NodeRate(EntityId.MUDLURC_FISHER),
        NodeRate(EntityId.MUDLURC_FISHER),
        NodeRate(EntityId.RIVER_TOAD),
        NodeRate(EntityId.WATER_STRIDER),
      ],
      unlockLevel: 26,
    ),
  ),
  REEDWATER_TURTLE_ROCK(
    NodeDefinition(
      ZoneId.REEDWATER_VALE,
      'Turtle Rock',
      rates: [
        NodeRate(EntityId.SNAPPING_TURTLE),
        NodeRate(EntityId.SNAPPING_TURTLE),
        NodeRate(EntityId.RIVER_TOAD),
        NodeRate(EntityId.WATER_STRIDER),
      ],
      hidden: true,
      unlockLevel: 27,
    ),
  ),
  REEDWATER_SPRING_EDDY(
    NodeDefinition(
      ZoneId.REEDWATER_VALE,
      'Spring Eddy',
      rates: [
        NodeRate(EntityId.MINOR_WATER_ELEMENTAL),
        NodeRate(EntityId.MINOR_WATER_ELEMENTAL),
        NodeRate(EntityId.WATER_STRIDER),
        NodeRate(EntityId.REEDMINT),
      ],
      hint: 'Water turning where there is no current',
      unlockLevel: 25,
    ),
  ),
  REEDWATER_BOAR_WALLOW(
    NodeDefinition(
      ZoneId.REEDWATER_VALE,
      'Boar Wallow',
      rates: [
        NodeRate(EntityId.RIVER_BOAR),
        NodeRate(EntityId.RIVER_BOAR),
        NodeRate(EntityId.RIVER_TOAD),
        NodeRate(EntityId.REEDMINT),
      ],
      hint: 'Churned mud and tusk-scored roots',
      unlockLevel: 26,
    ),
  ),
  REEDWATER_RUSTED_BANK(
    NodeDefinition(
      ZoneId.REEDWATER_VALE,
      'Rusted Bank',
      rates: [
        NodeRate(EntityId.IRON),
        NodeRate(EntityId.IRON),
        NodeRate(EntityId.MUDLURC_FISHER),
        NodeRate(EntityId.WILLOW_TREE),
      ],
      unlockLevel: 25,
    ),
  ),
  REEDWATER_WILLOW_BEND(
    NodeDefinition(
      ZoneId.REEDWATER_VALE,
      'Willow Bend',
      rates: [
        NodeRate(EntityId.WILLOW_TREE),
        NodeRate(EntityId.WILLOW_TREE),
        NodeRate(EntityId.RIVER_BOAR),
        NodeRate(EntityId.MUDLURC_FISHER),
      ],
      hint: 'Long branches trailing in the current',
      unlockLevel: 25,
    ),
  ),

  // ── MUDMOUTH DELTA ──────────────────────────────────────────────
  // Every entry weighs the same; an entity common here is written more than
  // once, each copy its own cell, found and respawning on its own, all
  // feeding the zone's one pool for it.
  // Zone entries: crab 6, hippo 4, silt lily 4, crocodile 3, bog tree 2.
  MUDMOUTH_SILT_FLATS(
    NodeDefinition(
      ZoneId.MUDMOUTH_DELTA,
      'Silt Flats',
      rates: [
        NodeRate(EntityId.SILT_LILY),
        NodeRate(EntityId.SILT_LILY),
        NodeRate(EntityId.MUD_CRAB),
      ],
      unlockLevel: 31,
    ),
  ),
  MUDMOUTH_CRAB_MUDBANKS(
    NodeDefinition(
      ZoneId.MUDMOUTH_DELTA,
      'Crab Mudbanks',
      rates: [
        NodeRate(EntityId.MUD_CRAB),
        NodeRate(EntityId.MUD_CRAB),
        NodeRate(EntityId.MUD_CRAB),
        NodeRate(EntityId.SILT_LILY),
      ],
      unlockLevel: 31,
    ),
  ),
  MUDMOUTH_HIPPO_WALLOW(
    NodeDefinition(
      ZoneId.MUDMOUTH_DELTA,
      'Hippo Wallow',
      rates: [
        NodeRate(EntityId.MIRE_HIPPO),
        NodeRate(EntityId.MIRE_HIPPO),
        NodeRate(EntityId.MUD_CRAB),
        NodeRate(EntityId.SILT_LILY),
      ],
      unlockLevel: 32,
    ),
  ),
  MUDMOUTH_BASKING_SANDBAR(
    NodeDefinition(
      ZoneId.MUDMOUTH_DELTA,
      'Basking Sandbar',
      rates: [
        NodeRate(EntityId.CROCODILE),
        NodeRate(EntityId.CROCODILE),
        NodeRate(EntityId.MIRE_HIPPO),
        NodeRate(EntityId.MUD_CRAB),
      ],
      unlockLevel: 33,
    ),
  ),
  MUDMOUTH_DROWNED_GROVE(
    NodeDefinition(
      ZoneId.MUDMOUTH_DELTA,
      'Drowned Grove',
      rates: [
        NodeRate(EntityId.BOG_TREE),
        NodeRate(EntityId.BOG_TREE),
        NodeRate(EntityId.MIRE_HIPPO),
        NodeRate(EntityId.CROCODILE),
      ],
      hint: 'Grey trunks standing in the tide',
      unlockLevel: 36,
    ),
  ),

  // ── SALTWIND COAST ──────────────────────────────────────────────
  // Every entry weighs the same; an entity common here is written more than
  // once, each copy its own cell, found and respawning on its own, all
  // feeding the zone's one pool for it.
  // Zone entries: shore crab 6, naga 5, albatross 4, saltwort 4, coal 3,
  // tidal elemental 3, sea serpent 2.
  SALTWIND_SALT_MARSH(
    NodeDefinition(
      ZoneId.SALTWIND_COAST,
      'Salt Marsh',
      rates: [
        NodeRate(EntityId.SALTWORT),
        NodeRate(EntityId.SALTWORT),
        NodeRate(EntityId.SHORE_CRAB),
      ],
      unlockLevel: 35,
    ),
  ),
  SALTWIND_TIDEPOOLS(
    NodeDefinition(
      ZoneId.SALTWIND_COAST,
      'Tidepools',
      rates: [
        NodeRate(EntityId.SHORE_CRAB),
        NodeRate(EntityId.SHORE_CRAB),
        NodeRate(EntityId.SHORE_CRAB),
        NodeRate(EntityId.SALTWORT),
      ],
      unlockLevel: 35,
    ),
  ),
  SALTWIND_NAGA_GROTTO(
    NodeDefinition(
      ZoneId.SALTWIND_COAST,
      'Naga Grotto',
      rates: [
        NodeRate(EntityId.NAGA),
        NodeRate(EntityId.NAGA),
        NodeRate(EntityId.NAGA),
        NodeRate(EntityId.SHORE_CRAB),
      ],
      unlockLevel: 36,
    ),
  ),
  SALTWIND_SURGE_ROCKS(
    NodeDefinition(
      ZoneId.SALTWIND_COAST,
      'Surge Rocks',
      rates: [
        NodeRate(EntityId.TIDAL_ELEMENTAL),
        NodeRate(EntityId.TIDAL_ELEMENTAL),
        NodeRate(EntityId.NAGA),
        NodeRate(EntityId.SHORE_CRAB),
      ],
      unlockLevel: 37,
    ),
  ),
  SALTWIND_SERPENTS_REACH(
    NodeDefinition(
      ZoneId.SALTWIND_COAST,
      "Serpent's Reach",
      rates: [
        NodeRate(EntityId.SEA_SERPENT),
        NodeRate(EntityId.SEA_SERPENT),
        NodeRate(EntityId.TIDAL_ELEMENTAL),
        NodeRate(EntityId.NAGA),
      ],
      hidden: true,
      unlockLevel: 38,
    ),
  ),
  SALTWIND_ALBATROSS_ROOKERY(
    NodeDefinition(
      ZoneId.SALTWIND_COAST,
      'Albatross Rookery',
      rates: [
        NodeRate(EntityId.ALBATROSS),
        NodeRate(EntityId.ALBATROSS),
        NodeRate(EntityId.ALBATROSS),
        NodeRate(EntityId.SALTWORT),
      ],
      hint: 'Great white wings wheeling over the headland',
      unlockLevel: 36,
    ),
  ),
  SALTWIND_SEA_CLIFFS(
    NodeDefinition(
      ZoneId.SALTWIND_COAST,
      'Sea Cliffs',
      rates: [
        NodeRate(EntityId.COAL_VEIN),
        NodeRate(EntityId.COAL_VEIN),
        NodeRate(EntityId.COAL_VEIN),
        NodeRate(EntityId.ALBATROSS),
      ],
      hint: 'Black seams in the spray-slick rock',
      unlockLevel: 36,
    ),
  ),

  // ── DARKWOOD FOREST ─────────────────────────────────────────────
  // Every entry weighs the same; an entity common here is written more than
  // once, each copy its own cell, found and respawning on its own, all
  // feeding the zone's one pool for it.
  // Zone entries: willow 5, bat 5, spider 5, skeleton 4, duskthorn 3,
  // zombie 3, coal 3.
  DARKWOOD_WEEPING_WILLOWS(
    NodeDefinition(
      ZoneId.DARKWOOD_FOREST,
      'Weeping Willows',
      rates: [
        NodeRate(EntityId.WILLOW_TREE),
        NodeRate(EntityId.WILLOW_TREE),
        NodeRate(EntityId.WILLOW_TREE),
        NodeRate(EntityId.GIANT_SPIDER),
      ],
      unlockLevel: 25,
    ),
  ),
  DARKWOOD_CHARRED_SEAM(
    NodeDefinition(
      ZoneId.DARKWOOD_FOREST,
      'Charred Seam',
      rates: [
        NodeRate(EntityId.COAL_VEIN),
        NodeRate(EntityId.COAL_VEIN),
        NodeRate(EntityId.COAL_VEIN),
        NodeRate(EntityId.GIANT_BAT),
      ],
      unlockLevel: 40,
    ),
  ),
  DARKWOOD_BAT_ROOST(
    NodeDefinition(
      ZoneId.DARKWOOD_FOREST,
      'Bat Roost',
      rates: [
        NodeRate(EntityId.GIANT_BAT),
        NodeRate(EntityId.GIANT_BAT),
        NodeRate(EntityId.GIANT_BAT),
        NodeRate(EntityId.WILLOW_TREE),
      ],
      unlockLevel: 25,
    ),
  ),
  DARKWOOD_WEBBED_GLADE(
    NodeDefinition(
      ZoneId.DARKWOOD_FOREST,
      'Webbed Glade',
      rates: [
        NodeRate(EntityId.GIANT_SPIDER),
        NodeRate(EntityId.GIANT_SPIDER),
        NodeRate(EntityId.GIANT_SPIDER),
        NodeRate(EntityId.WILLOW_TREE),
      ],
      unlockLevel: 25,
    ),
  ),
  DARKWOOD_DUSKTHORN_BRIAR(
    NodeDefinition(
      ZoneId.DARKWOOD_FOREST,
      'Duskthorn Briar',
      rates: [
        NodeRate(EntityId.DUSKTHORN),
        NodeRate(EntityId.DUSKTHORN),
        NodeRate(EntityId.DUSKTHORN),
        NodeRate(EntityId.GIANT_SPIDER),
      ],
      unlockLevel: 26,
    ),
  ),
  DARKWOOD_BARROW_MOUNDS(
    NodeDefinition(
      ZoneId.DARKWOOD_FOREST,
      'Barrow Mounds',
      rates: [
        NodeRate(EntityId.SKELETON),
        NodeRate(EntityId.SKELETON),
        NodeRate(EntityId.SKELETON),
        NodeRate(EntityId.GIANT_BAT),
      ],
      unlockLevel: 28,
    ),
  ),
  DARKWOOD_ROTTING_GLADE(
    NodeDefinition(
      ZoneId.DARKWOOD_FOREST,
      'Rotting Glade',
      rates: [
        NodeRate(EntityId.ZOMBIE),
        NodeRate(EntityId.ZOMBIE),
        NodeRate(EntityId.ZOMBIE),
        NodeRate(EntityId.SKELETON),
      ],
      unlockLevel: 29,
    ),
  ),

  // ── BLACKMIRE SWAMP (SWAMP) ─────────────────────────────────────
  // Every entry weighs the same; an entity common here is written more than
  // once, each copy its own cell, found and respawning on its own, all
  // feeding the zone's one pool for it.
  // Zone entries: slime 6, carrion crow 5, mudlurc 4, ooze 4, bog tree 4,
  // mirecap 4, fungal monster 4, mire flytrap 3, murkjaw 2, moss golem 2.
  BLACKMIRE_BOG_WOODS(
    NodeDefinition(
      ZoneId.SWAMP,
      'Bog Woods',
      rates: [
        NodeRate(EntityId.BOG_TREE),
        NodeRate(EntityId.BOG_TREE),
        NodeRate(EntityId.BOG_TREE),
        NodeRate(EntityId.CARRION_CROW),
      ],
      unlockLevel: 25,
    ),
  ),
  BLACKMIRE_MUDLURC_BURROWS(
    NodeDefinition(
      ZoneId.SWAMP,
      'Mudlurc Burrows',
      rates: [
        NodeRate(EntityId.MUDLURC),
        NodeRate(EntityId.MUDLURC),
        NodeRate(EntityId.MUDLURC),
        NodeRate(EntityId.SLIME),
      ],
      unlockLevel: 25,
    ),
  ),
  BLACKMIRE_SLIME_PITS(
    NodeDefinition(
      ZoneId.SWAMP,
      'Slime Pits',
      rates: [
        NodeRate(EntityId.SLIME),
        NodeRate(EntityId.SLIME),
        NodeRate(EntityId.SLIME),
        NodeRate(EntityId.MUDLURC),
      ],
      unlockLevel: 25,
    ),
  ),
  BLACKMIRE_CROW_GIBBET(
    NodeDefinition(
      ZoneId.SWAMP,
      'Crow Gibbet',
      rates: [
        NodeRate(EntityId.CARRION_CROW),
        NodeRate(EntityId.CARRION_CROW),
        NodeRate(EntityId.CARRION_CROW),
        NodeRate(EntityId.BOG_TREE),
      ],
      unlockLevel: 25,
    ),
  ),
  BLACKMIRE_MIRECAP_RINGS(
    NodeDefinition(
      ZoneId.SWAMP,
      'Mirecap Rings',
      rates: [
        NodeRate(EntityId.MIRECAP),
        NodeRate(EntityId.MIRECAP),
        NodeRate(EntityId.MIRECAP),
        NodeRate(EntityId.SLIME),
      ],
      unlockLevel: 25,
    ),
  ),
  BLACKMIRE_SPORE_HOLLOW(
    NodeDefinition(
      ZoneId.SWAMP,
      'Spore Hollow',
      rates: [
        NodeRate(EntityId.FUNGAL_MONSTER),
        NodeRate(EntityId.FUNGAL_MONSTER),
        NodeRate(EntityId.FUNGAL_MONSTER),
        NodeRate(EntityId.MIRECAP),
      ],
      unlockLevel: 26,
    ),
  ),
  BLACKMIRE_OOZE_SINK(
    NodeDefinition(
      ZoneId.SWAMP,
      'Ooze Sink',
      rates: [
        NodeRate(EntityId.OOZE),
        NodeRate(EntityId.OOZE),
        NodeRate(EntityId.OOZE),
        NodeRate(EntityId.SLIME),
      ],
      unlockLevel: 27,
    ),
  ),
  BLACKMIRE_FLYTRAP_BOG(
    NodeDefinition(
      ZoneId.SWAMP,
      'Flytrap Bog',
      rates: [
        NodeRate(EntityId.MIRE_FLYTRAP),
        NodeRate(EntityId.MIRE_FLYTRAP),
        NodeRate(EntityId.MIRE_FLYTRAP),
        NodeRate(EntityId.CARRION_CROW),
      ],
      hint: 'Sweet rot on the air, and crow feathers in the reeds',
      unlockLevel: 27,
    ),
  ),
  BLACKMIRE_MURKJAW_POOL(
    NodeDefinition(
      ZoneId.SWAMP,
      'Murkjaw Pool',
      rates: [
        NodeRate(EntityId.MURKJAW),
        NodeRate(EntityId.MURKJAW),
        NodeRate(EntityId.MUDLURC),
        NodeRate(EntityId.OOZE),
      ],
      unlockLevel: 28,
    ),
  ),
  BLACKMIRE_MOSSGROWN_RUIN(
    NodeDefinition(
      ZoneId.SWAMP,
      'Moss-grown Ruin',
      rates: [
        NodeRate(EntityId.MOSS_GOLEM),
        NodeRate(EntityId.MOSS_GOLEM),
        NodeRate(EntityId.FUNGAL_MONSTER),
        NodeRate(EntityId.SLIME),
      ],
      hidden: true,
      unlockLevel: 29,
    ),
  ),

  // ── MAPLEWATER LAKE ─────────────────────────────────────────────
  MAPLEWATER_RED_MAPLE_SHORE(
    NodeDefinition(
      ZoneId.MAPLEWATER_LAKE,
      'Red Maple Shore',
      rates: [
        NodeRate(EntityId.MAPLE_TREE, scale: 1.8),
        NodeRate(EntityId.TREE, scale: 0.13),
        NodeRate(EntityId.OAK_TREE, scale: 0.13),
        NodeRate(EntityId.WILLOW_TREE, scale: 0.13),
      ],
      unlockLevel: 37,
    ),
  ),
  MAPLEWATER_FISHERS_COPSE(
    NodeDefinition(
      ZoneId.MAPLEWATER_LAKE,
      "Fisher's Copse",
      rates: [
        NodeRate(EntityId.TREE, scale: 0.6),
        NodeRate(EntityId.MAPLE_TREE, scale: 0.4),
        NodeRate(EntityId.OAK_TREE, scale: 0.13),
        NodeRate(EntityId.WILLOW_TREE, scale: 0.13),
      ],
      unlockLevel: 37,
    ),
  ),
  MAPLEWATER_LONE_OAK_POINT(
    NodeDefinition(
      ZoneId.MAPLEWATER_LAKE,
      'Lone Oak Point',
      rates: [
        NodeRate(EntityId.OAK_TREE, scale: 0.6),
        NodeRate(EntityId.MAPLE_TREE, scale: 0.4),
        NodeRate(EntityId.TREE, scale: 0.13),
        NodeRate(EntityId.WILLOW_TREE, scale: 0.13),
      ],
      unlockLevel: 37,
    ),
  ),
  MAPLEWATER_WILLOW_INLET(
    NodeDefinition(
      ZoneId.MAPLEWATER_LAKE,
      'Willow Inlet',
      rates: [
        NodeRate(EntityId.WILLOW_TREE, scale: 0.6),
        NodeRate(EntityId.MAPLE_TREE, scale: 0.4),
        NodeRate(EntityId.TREE, scale: 0.13),
        NodeRate(EntityId.OAK_TREE, scale: 0.13),
      ],
      unlockLevel: 37,
    ),
  ),

  // ── OLD YEW GROVE ───────────────────────────────────────────────
  YEW_GROVE_ELDER_YEWS(
    NodeDefinition(
      ZoneId.YEW_GROVE,
      'Elder Yews',
      rates: [
        NodeRate(EntityId.YEW_TREE, scale: 1.8),
        NodeRate(EntityId.MAPLE_TREE, scale: 0.4),
      ],
      unlockLevel: 41,
    ),
  ),
  YEW_GROVE_MAPLE_EDGE(
    NodeDefinition(
      ZoneId.YEW_GROVE,
      'Maple Edge',
      rates: [
        NodeRate(EntityId.MAPLE_TREE, scale: 0.6),
        NodeRate(EntityId.YEW_TREE, scale: 1.2),
      ],
      unlockLevel: 41,
    ),
  ),

  // ── WITCHLIGHT GROVE (MAGIC_GROVE) ──────────────────────────────
  WITCHLIGHT_GLIMMERING_RING(
    NodeDefinition(
      ZoneId.MAGIC_GROVE,
      'Glimmering Ring',
      rates: [
        NodeRate(EntityId.GLIMMERCAP, scale: 0.6),
        NodeRate(EntityId.MAGIC_TREE, scale: 0.6),
        NodeRate(EntityId.YEW_TREE, scale: 0.2),
      ],
      unlockLevel: 42,
    ),
  ),
  WITCHLIGHT_WITCHLIGHT_TREES(
    NodeDefinition(
      ZoneId.MAGIC_GROVE,
      'Witchlight Trees',
      rates: [
        NodeRate(EntityId.MAGIC_TREE, scale: 1.8),
        NodeRate(EntityId.GLIMMERCAP, scale: 0.2),
        NodeRate(EntityId.YEW_TREE, scale: 0.2),
      ],
      unlockLevel: 42,
    ),
  ),
  WITCHLIGHT_OLD_YEW_GATE(
    NodeDefinition(
      ZoneId.MAGIC_GROVE,
      'Old Yew Gate',
      rates: [
        NodeRate(EntityId.YEW_TREE, scale: 0.6),
        NodeRate(EntityId.MAGIC_TREE, scale: 0.6),
        NodeRate(EntityId.GLIMMERCAP, scale: 0.2),
      ],
      unlockLevel: 42,
    ),
  ),

  // ── FOREST MINE ─────────────────────────────────────────────────
  FOREST_MINE_COPPER_GALLERY(
    NodeDefinition(
      ZoneId.FOREST_MINE,
      'Copper Gallery',
      rates: [
        NodeRate(EntityId.COPPER, scale: 1.8),
        NodeRate(EntityId.GIANT_SPIDER, scale: 0.16),
      ],
      unlockLevel: 25,
    ),
  ),
  FOREST_MINE_IRON_SEAM(
    NodeDefinition(
      ZoneId.FOREST_MINE,
      'Iron Seam',
      rates: [
        NodeRate(EntityId.IRON, scale: 1.2),
        NodeRate(EntityId.COPPER, scale: 0.24),
        NodeRate(EntityId.GIANT_SPIDER, scale: 0.16),
      ],
      unlockLevel: 30,
    ),
  ),
  FOREST_MINE_WEB_SHAFT(
    NodeDefinition(
      ZoneId.FOREST_MINE,
      'Web Shaft',
      rates: [
        NodeRate(EntityId.GIANT_SPIDER, scale: 1.2),
        NodeRate(EntityId.COPPER, scale: 0.24),
      ],
      unlockLevel: 28,
    ),
  ),
  FOREST_MINE_COAL_FACE(
    NodeDefinition(
      ZoneId.FOREST_MINE,
      'Coal Face',
      rates: [
        NodeRate(EntityId.COAL_VEIN),
        NodeRate(EntityId.COPPER, scale: 0.24),
        NodeRate(EntityId.GIANT_SPIDER, scale: 0.16),
        NodeRate(EntityId.IRON, scale: 0.8),
      ],
      unlockLevel: 40,
    ),
  ),
  FOREST_MINE_GLITTERING_STOPE(
    NodeDefinition(
      ZoneId.FOREST_MINE,
      'Glittering Stope',
      rates: [
        NodeRate(EntityId.GOLD_VEIN),
        NodeRate(EntityId.COPPER, scale: 0.24),
        NodeRate(EntityId.GIANT_SPIDER, scale: 0.16),
      ],
      unlockLevel: 25,
    ),
  ),
  FOREST_MINE_GEODE_POCKET(
    NodeDefinition(
      ZoneId.FOREST_MINE,
      'Geode Pocket',
      rates: [
        NodeRate(EntityId.GEM_VEIN),
        NodeRate(EntityId.COPPER, scale: 0.24),
        NodeRate(EntityId.GIANT_SPIDER, scale: 0.16),
      ],
      hidden: true,
      unlockLevel: 29,
    ),
  ),

  // ── FOREST MINE DEPTHS ──────────────────────────────────────────
  DEPTHS_DEEP_COAL_FACE(
    NodeDefinition(
      ZoneId.FOREST_MINE_DEPTHS,
      'Deep Coal Face',
      rates: [
        NodeRate(EntityId.COAL_VEIN, scale: 1.2),
        NodeRate(EntityId.IRON, scale: 0.3),
        NodeRate(EntityId.GOLD_VEIN, scale: 0.1),
      ],
      unlockLevel: 40,
    ),
  ),
  DEPTHS_LOWER_IRON_SEAM(
    NodeDefinition(
      ZoneId.FOREST_MINE_DEPTHS,
      'Lower Iron Seam',
      rates: [
        NodeRate(EntityId.IRON, scale: 1.8),
        NodeRate(EntityId.GOLD_VEIN, scale: 0.1),
      ],
      unlockLevel: 34,
    ),
  ),
  DEPTHS_GOLD_STOPE(
    NodeDefinition(
      ZoneId.FOREST_MINE_DEPTHS,
      'Gold Stope',
      rates: [
        NodeRate(EntityId.GOLD_VEIN, scale: 0.6),
        NodeRate(EntityId.IRON, scale: 0.3),
      ],
      unlockLevel: 34,
    ),
  ),
  DEPTHS_BLUE_SEAM(
    NodeDefinition(
      ZoneId.FOREST_MINE_DEPTHS,
      'Blue Seam',
      rates: [
        NodeRate(EntityId.MITHRIL_VEIN),
        NodeRate(EntityId.IRON, scale: 0.3),
        NodeRate(EntityId.COAL_VEIN, scale: 0.8),
        NodeRate(EntityId.GOLD_VEIN, scale: 0.1),
      ],
      unlockLevel: 60,
    ),
  ),
  DEPTHS_CRYSTAL_POCKET(
    NodeDefinition(
      ZoneId.FOREST_MINE_DEPTHS,
      'Crystal Pocket',
      rates: [
        NodeRate(EntityId.GEM_VEIN),
        NodeRate(EntityId.IRON, scale: 0.3),
        NodeRate(EntityId.GOLD_VEIN, scale: 0.1),
      ],
      hidden: true,
      unlockLevel: 39,
    ),
  ),

  // ── THE MOUNTAIN (CHALLENGING_MOUNTAIN) ─────────────────────────
  MOUNTAIN_PINE_SLOPE(
    NodeDefinition(
      ZoneId.CHALLENGING_MOUNTAIN,
      'Pine Slope',
      rates: [
        NodeRate(EntityId.TREE, scale: 1.2),
        NodeRate(EntityId.COPPER, scale: 0.4),
      ],
      unlockLevel: 30,
    ),
  ),
  MOUNTAIN_GOBLIN_LOOKOUT(
    NodeDefinition(
      ZoneId.CHALLENGING_MOUNTAIN,
      'Goblin Lookout',
      rates: [
        NodeRate(EntityId.GOBLIN, scale: 2),
        NodeRate(EntityId.COPPER, scale: 0.4),
        NodeRate(EntityId.TREE, scale: 0.4),
      ],
      unlockLevel: 33,
    ),
  ),
  MOUNTAIN_COPPER_SCREE(
    NodeDefinition(
      ZoneId.CHALLENGING_MOUNTAIN,
      'Copper Scree',
      rates: [
        NodeRate(EntityId.COPPER, scale: 1.2),
        NodeRate(EntityId.TREE, scale: 0.4),
      ],
      unlockLevel: 1,
    ),
  ),

  // ── STORMGRASS PRAIRIE (FOOTHILLS) ──────────────────────────────
  PRAIRIE_SNAKE_ROCKS(
    NodeDefinition(
      ZoneId.FOOTHILLS,
      'Snake Rocks',
      rates: [
        NodeRate(EntityId.RATTLESNAKE, scale: 1.8),
        NodeRate(EntityId.ORC, scale: 0.17),
      ],
      unlockLevel: 37,
    ),
  ),
  PRAIRIE_ORC_CAMP(
    NodeDefinition(
      ZoneId.FOOTHILLS,
      'Orc Camp',
      rates: [
        NodeRate(EntityId.ORC, scale: 1.8),
        NodeRate(EntityId.RATTLESNAKE, scale: 0.17),
      ],
      unlockLevel: 37,
    ),
  ),
  PRAIRIE_STORM_SPLIT_BOULDER(
    NodeDefinition(
      ZoneId.FOOTHILLS,
      'Storm-split Boulder',
      rates: [
        NodeRate(EntityId.MITHRIL_VEIN, scale: 2),
        NodeRate(EntityId.RATTLESNAKE, scale: 0.17),
        NodeRate(EntityId.ORC, scale: 0.17),
      ],
      unlockLevel: 60,
    ),
  ),
  PRAIRIE_BLUESTEM_MEADOW(
    NodeDefinition(
      ZoneId.FOOTHILLS,
      'Bluestem Meadow',
      rates: [
        NodeRate(EntityId.BLUESTEM),
        NodeRate(EntityId.RATTLESNAKE, scale: 0.17),
        NodeRate(EntityId.ORC, scale: 0.17),
      ],
      unlockLevel: 38,
    ),
  ),
  PRAIRIE_SABERTOOTH_DEN(
    NodeDefinition(
      ZoneId.FOOTHILLS,
      'Sabertooth Den',
      rates: [
        NodeRate(EntityId.SABERTOOTH, scale: 1.2),
        NodeRate(EntityId.RATTLESNAKE, scale: 0.17),
        NodeRate(EntityId.ORC, scale: 0.17),
      ],
      unlockLevel: 39,
    ),
  ),
  PRAIRIE_CENTAUR_RANGE(
    NodeDefinition(
      ZoneId.FOOTHILLS,
      'Centaur Range',
      rates: [
        NodeRate(EntityId.CENTAUR, scale: 2),
        NodeRate(EntityId.RATTLESNAKE, scale: 0.17),
        NodeRate(EntityId.ORC, scale: 0.17),
      ],
      unlockLevel: 39,
    ),
  ),
  PRAIRIE_WHIRLWIND_FLATS(
    NodeDefinition(
      ZoneId.FOOTHILLS,
      'Whirlwind Flats',
      rates: [
        NodeRate(EntityId.DUST_DEVIL),
        NodeRate(EntityId.RATTLESNAKE, scale: 0.17),
        NodeRate(EntityId.ORC, scale: 0.17),
      ],
      unlockLevel: 40,
    ),
  ),
  PRAIRIE_TEMPEST_CRATER(
    NodeDefinition(
      ZoneId.FOOTHILLS,
      'Tempest Crater',
      rates: [
        NodeRate(EntityId.ADAMANTITE_VEIN),
        NodeRate(EntityId.RATTLESNAKE, scale: 0.17),
        NodeRate(EntityId.ORC, scale: 0.17),
        NodeRate(EntityId.SABERTOOTH, scale: 0.8),
      ],
      hidden: true,
      unlockLevel: 70,
    ),
  ),

  // ── COPPERDUST FLATS ────────────────────────────────────────────
  COPPERDUST_DUST_BURROWS(
    NodeDefinition(
      ZoneId.COPPERDUST_FLATS,
      'Dust Burrows',
      rates: [
        NodeRate(EntityId.RATTLESNAKE, scale: 1.8),
        NodeRate(EntityId.GOLD_VEIN, scale: 0.27),
      ],
      unlockLevel: 59,
    ),
  ),
  COPPERDUST_SCORPION_HOLLOWS(
    NodeDefinition(
      ZoneId.COPPERDUST_FLATS,
      'Scorpion Hollows',
      rates: [
        NodeRate(EntityId.GIANT_SCORPION, scale: 1.8),
        NodeRate(EntityId.RATTLESNAKE, scale: 0.3),
        NodeRate(EntityId.GOLD_VEIN, scale: 0.27),
      ],
      unlockLevel: 60,
    ),
  ),
  COPPERDUST_DUST_BOWL(
    NodeDefinition(
      ZoneId.COPPERDUST_FLATS,
      'Dust Bowl',
      rates: [
        NodeRate(EntityId.DUST_DEVIL),
        NodeRate(EntityId.RATTLESNAKE, scale: 0.3),
        NodeRate(EntityId.GIANT_SCORPION, scale: 0.6),
        NodeRate(EntityId.GOLD_VEIN, scale: 0.27),
      ],
      unlockLevel: 62,
    ),
  ),
  COPPERDUST_PANNING_CREEK(
    NodeDefinition(
      ZoneId.COPPERDUST_FLATS,
      'Panning Creek',
      rates: [
        NodeRate(EntityId.GOLD_VEIN, scale: 1.2),
        NodeRate(EntityId.RATTLESNAKE, scale: 0.3),
      ],
      unlockLevel: 59,
    ),
  ),
  COPPERDUST_GLASS_SANDS(
    NodeDefinition(
      ZoneId.COPPERDUST_FLATS,
      'Glass Sands',
      rates: [
        NodeRate(EntityId.GEM_VEIN),
        NodeRate(EntityId.RATTLESNAKE, scale: 0.3),
        NodeRate(EntityId.GIANT_SCORPION, scale: 0.6),
      ],
      hidden: true,
      unlockLevel: 61,
    ),
  ),

  // ── MISTGRAVE HOLLOW ────────────────────────────────────────────
  MISTGRAVE_OSSUARY(
    NodeDefinition(
      ZoneId.MISTGRAVE_HOLLOW,
      'Ossuary',
      rates: [
        NodeRate(EntityId.RESTLESS_SKELETON, scale: 1.8),
        NodeRate(EntityId.ZOMBIE, scale: 0.3),
      ],
      unlockLevel: 33,
    ),
  ),
  MISTGRAVE_OPEN_GRAVES(
    NodeDefinition(
      ZoneId.MISTGRAVE_HOLLOW,
      'Open Graves',
      rates: [
        NodeRate(EntityId.ZOMBIE, scale: 1.8),
        NodeRate(EntityId.RESTLESS_SKELETON, scale: 0.3),
      ],
      unlockLevel: 33,
    ),
  ),
  MISTGRAVE_GHOUL_WARRENS(
    NodeDefinition(
      ZoneId.MISTGRAVE_HOLLOW,
      'Ghoul Warrens',
      rates: [
        NodeRate(EntityId.GRAVE_GHOUL, scale: 1.2),
        NodeRate(EntityId.RESTLESS_SKELETON, scale: 0.3),
        NodeRate(EntityId.ZOMBIE, scale: 0.3),
      ],
      unlockLevel: 35,
    ),
  ),
  MISTGRAVE_WEEPING_CHAPEL(
    NodeDefinition(
      ZoneId.MISTGRAVE_HOLLOW,
      'Weeping Chapel',
      rates: [
        NodeRate(EntityId.WAILING_BANSHEE, scale: 2),
        NodeRate(EntityId.RESTLESS_SKELETON, scale: 0.3),
        NodeRate(EntityId.ZOMBIE, scale: 0.3),
      ],
      unlockLevel: 35,
    ),
  ),
  MISTGRAVE_MISTMERE(
    NodeDefinition(
      ZoneId.MISTGRAVE_HOLLOW,
      'Mistmere',
      rates: [
        NodeRate(EntityId.MIST_WRAITH),
        NodeRate(EntityId.RESTLESS_SKELETON, scale: 0.3),
        NodeRate(EntityId.ZOMBIE, scale: 0.3),
        NodeRate(EntityId.GRAVE_GHOUL, scale: 0.8),
      ],
      unlockLevel: 36,
    ),
  ),

  // ── IRONROOT HILLS ──────────────────────────────────────────────
  IRONROOT_RAM_LEDGES(
    NodeDefinition(
      ZoneId.IRONROOT_HILLS,
      'Ram Ledges',
      rates: [
        NodeRate(EntityId.ROCK_RAM, scale: 1.8),
        NodeRate(EntityId.COAL_VEIN, scale: 0.16),
      ],
      unlockLevel: 59,
    ),
  ),
  IRONROOT_HILL_COAL_SEAM(
    NodeDefinition(
      ZoneId.IRONROOT_HILLS,
      'Hill Coal Seam',
      rates: [
        NodeRate(EntityId.COAL_VEIN, scale: 1.2),
        NodeRate(EntityId.ROCK_RAM, scale: 0.24),
      ],
      unlockLevel: 59,
    ),
  ),
  IRONROOT_TROLL_BRIDGE(
    NodeDefinition(
      ZoneId.IRONROOT_HILLS,
      'Troll Bridge',
      rates: [
        NodeRate(EntityId.TROLL, scale: 1.2),
        NodeRate(EntityId.ROCK_RAM, scale: 0.24),
        NodeRate(EntityId.COAL_VEIN, scale: 0.16),
      ],
      unlockLevel: 61,
    ),
  ),
  IRONROOT_LIVING_ROCK(
    NodeDefinition(
      ZoneId.IRONROOT_HILLS,
      'Living Rock',
      rates: [
        NodeRate(EntityId.EARTH_ELEMENTAL_UNCOMMON, scale: 2),
        NodeRate(EntityId.ROCK_RAM, scale: 0.24),
        NodeRate(EntityId.COAL_VEIN, scale: 0.16),
      ],
      unlockLevel: 61,
    ),
  ),
  IRONROOT_GIANTS_SEAT(
    NodeDefinition(
      ZoneId.IRONROOT_HILLS,
      "Giant's Seat",
      rates: [
        NodeRate(EntityId.HILL_GIANT),
        NodeRate(EntityId.ROCK_RAM, scale: 0.24),
        NodeRate(EntityId.COAL_VEIN, scale: 0.16),
      ],
      unlockLevel: 64,
    ),
  ),
  IRONROOT_OUTCROP(
    NodeDefinition(
      ZoneId.IRONROOT_HILLS,
      'Ironroot Outcrop',
      rates: [
        NodeRate(EntityId.ADAMANTITE_VEIN),
        NodeRate(EntityId.ROCK_RAM, scale: 0.24),
        NodeRate(EntityId.COAL_VEIN, scale: 0.16),
        NodeRate(EntityId.TROLL, scale: 0.8),
      ],
      unlockLevel: 70,
    ),
  ),

  // ── IRONROOT MINE ───────────────────────────────────────────────
  IRONROOT_MINE_MAIN_COAL_GALLERY(
    NodeDefinition(
      ZoneId.IRONROOT_MINE,
      'Main Coal Gallery',
      rates: [
        NodeRate(EntityId.COAL_VEIN, scale: 1.8),
        NodeRate(EntityId.MITHRIL_VEIN, scale: 0.27),
      ],
      unlockLevel: 63,
    ),
  ),
  IRONROOT_MINE_MITHRIL_STOPE(
    NodeDefinition(
      ZoneId.IRONROOT_MINE,
      'Mithril Stope',
      rates: [
        NodeRate(EntityId.MITHRIL_VEIN, scale: 1.2),
        NodeRate(EntityId.COAL_VEIN, scale: 0.4),
      ],
      unlockLevel: 63,
    ),
  ),
  IRONROOT_MINE_GREEN_SEAM(
    NodeDefinition(
      ZoneId.IRONROOT_MINE,
      'Green Seam',
      rates: [
        NodeRate(EntityId.ADAMANTITE_VEIN, scale: 0.6),
        NodeRate(EntityId.COAL_VEIN, scale: 0.4),
        NodeRate(EntityId.MITHRIL_VEIN, scale: 0.27),
      ],
      unlockLevel: 70,
    ),
  ),
  IRONROOT_MINE_RUNIC_VAULT(
    NodeDefinition(
      ZoneId.IRONROOT_MINE,
      'Runic Vault',
      rates: [
        NodeRate(EntityId.RUNITE_VEIN),
        NodeRate(EntityId.COAL_VEIN, scale: 0.4),
        NodeRate(EntityId.MITHRIL_VEIN, scale: 0.27),
        NodeRate(EntityId.ADAMANTITE_VEIN, scale: 0.4),
      ],
      hidden: true,
      unlockLevel: 80,
    ),
  ),

  // ── REDWALL BLUFFS ──────────────────────────────────────────────
  REDWALL_BLOODROOT_TERRACE(
    NodeDefinition(
      ZoneId.REDWALL_BLUFFS,
      'Bloodroot Terrace',
      rates: [
        NodeRate(EntityId.BLOODROOT, scale: 0.6),
        NodeRate(EntityId.CLIFF_CHIMERA, scale: 0.24),
        NodeRate(EntityId.GIANT_SCORPION, scale: 0.16),
      ],
      unlockLevel: 60,
    ),
  ),
  REDWALL_RED_SAND_NESTS(
    NodeDefinition(
      ZoneId.REDWALL_BLUFFS,
      'Red Sand Nests',
      rates: [
        NodeRate(EntityId.GIANT_SCORPION, scale: 1.2),
        NodeRate(EntityId.CLIFF_CHIMERA, scale: 0.24),
        NodeRate(EntityId.BLOODROOT, scale: 0.2),
      ],
      unlockLevel: 60,
    ),
  ),
  REDWALL_CHIMERA_AERIE(
    NodeDefinition(
      ZoneId.REDWALL_BLUFFS,
      'Chimera Aerie',
      rates: [
        NodeRate(EntityId.CLIFF_CHIMERA, scale: 1.8),
        NodeRate(EntityId.GIANT_SCORPION, scale: 0.16),
        NodeRate(EntityId.BLOODROOT, scale: 0.2),
      ],
      unlockLevel: 60,
    ),
  ),
  REDWALL_BASILISK_LAIR(
    NodeDefinition(
      ZoneId.REDWALL_BLUFFS,
      'Basilisk Lair',
      rates: [
        NodeRate(EntityId.BASILISK, scale: 1.2),
        NodeRate(EntityId.CLIFF_CHIMERA, scale: 0.24),
        NodeRate(EntityId.GIANT_SCORPION, scale: 0.16),
      ],
      unlockLevel: 62,
    ),
  ),
  REDWALL_ROC_NEST(
    NodeDefinition(
      ZoneId.REDWALL_BLUFFS,
      'Roc Nest',
      rates: [
        NodeRate(EntityId.ROC_FLEDGLING),
        NodeRate(EntityId.CLIFF_CHIMERA, scale: 0.24),
        NodeRate(EntityId.GIANT_SCORPION, scale: 0.16),
      ],
      unlockLevel: 65,
    ),
  ),
  REDWALL_SEAM(
    NodeDefinition(
      ZoneId.REDWALL_BLUFFS,
      'Redwall Seam',
      rates: [
        NodeRate(EntityId.ADAMANTITE_VEIN),
        NodeRate(EntityId.CLIFF_CHIMERA, scale: 0.24),
        NodeRate(EntityId.GIANT_SCORPION, scale: 0.16),
        NodeRate(EntityId.BASILISK, scale: 0.8),
      ],
      unlockLevel: 70,
    ),
  ),

  // ── GREYSPINE MOUNTAIN ──────────────────────────────────────────
  GREYSPINE_TROLL_HOLD(
    NodeDefinition(
      ZoneId.GREYSPINE_MOUNTAIN,
      'Troll Hold',
      rates: [
        NodeRate(EntityId.TROLL, scale: 1.8),
        NodeRate(EntityId.MINOTAUR, scale: 0.24),
        NodeRate(EntityId.COAL_VEIN, scale: 0.27),
      ],
      unlockLevel: 63,
    ),
  ),
  GREYSPINE_LABYRINTH_GATE(
    NodeDefinition(
      ZoneId.GREYSPINE_MOUNTAIN,
      'Labyrinth Gate',
      rates: [
        NodeRate(EntityId.MINOTAUR, scale: 1.8),
        NodeRate(EntityId.TROLL, scale: 0.2),
        NodeRate(EntityId.COAL_VEIN, scale: 0.27),
      ],
      unlockLevel: 63,
    ),
  ),
  GREYSPINE_COAL(
    NodeDefinition(
      ZoneId.GREYSPINE_MOUNTAIN,
      'Greyspine Coal',
      rates: [
        NodeRate(EntityId.COAL_VEIN, scale: 1.2),
        NodeRate(EntityId.TROLL, scale: 0.2),
      ],
      unlockLevel: 63,
    ),
  ),
  GREYSPINE_OGRE_KITCHEN(
    NodeDefinition(
      ZoneId.GREYSPINE_MOUNTAIN,
      'Ogre Kitchen',
      rates: [
        NodeRate(EntityId.OGRE, scale: 2),
        NodeRate(EntityId.TROLL, scale: 0.2),
        NodeRate(EntityId.MINOTAUR, scale: 0.24),
      ],
      unlockLevel: 65,
    ),
  ),
  GREYSPINE_GOLEM_QUARRY(
    NodeDefinition(
      ZoneId.GREYSPINE_MOUNTAIN,
      'Golem Quarry',
      rates: [
        NodeRate(EntityId.STONE_GOLEM),
        NodeRate(EntityId.TROLL, scale: 0.2),
        NodeRate(EntityId.MINOTAUR, scale: 0.24),
      ],
      unlockLevel: 68,
    ),
  ),
  GREYSPINE_SPINE_SEAM(
    NodeDefinition(
      ZoneId.GREYSPINE_MOUNTAIN,
      'Spine Seam',
      rates: [
        NodeRate(EntityId.ADAMANTITE_VEIN),
        NodeRate(EntityId.TROLL, scale: 0.2),
        NodeRate(EntityId.MINOTAUR, scale: 0.24),
      ],
      unlockLevel: 63,
    ),
  ),
  GREYSPINE_RUNE_LEDGE(
    NodeDefinition(
      ZoneId.GREYSPINE_MOUNTAIN,
      'Rune Ledge',
      rates: [
        NodeRate(EntityId.RUNITE_VEIN),
        NodeRate(EntityId.TROLL, scale: 0.2),
        NodeRate(EntityId.MINOTAUR, scale: 0.24),
        NodeRate(EntityId.COAL_VEIN, scale: 0.27),
      ],
      unlockLevel: 80,
    ),
  ),

  // ── ASHRIDGE MOUNTAINS ──────────────────────────────────────────
  ASHRIDGE_GARGOYLE_SPIRES(
    NodeDefinition(
      ZoneId.ASHRIDGE_MOUNTAINS,
      'Gargoyle Spires',
      rates: [
        NodeRate(EntityId.GARGOYLE, scale: 1.8),
        NodeRate(EntityId.DARK_WIZARD, scale: 0.3),
        NodeRate(EntityId.COAL_VEIN, scale: 0.2),
      ],
      unlockLevel: 64,
    ),
  ),
  ASHRIDGE_WIZARDS_TOWER(
    NodeDefinition(
      ZoneId.ASHRIDGE_MOUNTAINS,
      "Wizard's Tower",
      rates: [
        NodeRate(EntityId.DARK_WIZARD, scale: 1.8),
        NodeRate(EntityId.GARGOYLE, scale: 0.3),
        NodeRate(EntityId.COAL_VEIN, scale: 0.2),
      ],
      unlockLevel: 64,
    ),
  ),
  ASHRIDGE_ASH_COAL_SEAM(
    NodeDefinition(
      ZoneId.ASHRIDGE_MOUNTAINS,
      'Ash Coal Seam',
      rates: [
        NodeRate(EntityId.COAL_VEIN, scale: 1.2),
        NodeRate(EntityId.MITHRIL_VEIN, scale: 0.4),
      ],
      unlockLevel: 64,
    ),
  ),
  ASHRIDGE_SHIFTING_SCREE(
    NodeDefinition(
      ZoneId.ASHRIDGE_MOUNTAINS,
      'Shifting Scree',
      rates: [
        NodeRate(EntityId.EARTH_ELEMENTAL, scale: 2),
        NodeRate(EntityId.GARGOYLE, scale: 0.3),
        NodeRate(EntityId.DARK_WIZARD, scale: 0.3),
      ],
      unlockLevel: 66,
    ),
  ),
  ASHRIDGE_EMBER_VENT(
    NodeDefinition(
      ZoneId.ASHRIDGE_MOUNTAINS,
      'Ember Vent',
      rates: [
        NodeRate(EntityId.FIRE_ELEMENTAL),
        NodeRate(EntityId.GARGOYLE, scale: 0.3),
        NodeRate(EntityId.DARK_WIZARD, scale: 0.3),
      ],
      unlockLevel: 69,
    ),
  ),
  ASHRIDGE_CINDER_SEAM(
    NodeDefinition(
      ZoneId.ASHRIDGE_MOUNTAINS,
      'Cinder Seam',
      rates: [
        NodeRate(EntityId.MITHRIL_VEIN, scale: 0.6),
        NodeRate(EntityId.COAL_VEIN, scale: 0.2),
      ],
      unlockLevel: 64,
    ),
  ),
  ASHRIDGE_ASHEN_RUNE_VEIN(
    NodeDefinition(
      ZoneId.ASHRIDGE_MOUNTAINS,
      'Ashen Rune Vein',
      rates: [
        NodeRate(EntityId.RUNITE_VEIN),
        NodeRate(EntityId.GARGOYLE, scale: 0.3),
        NodeRate(EntityId.DARK_WIZARD, scale: 0.3),
        NodeRate(EntityId.COAL_VEIN, scale: 0.2),
      ],
      unlockLevel: 80,
    ),
  ),

  // ── FROSTCROWN PEAKS ────────────────────────────────────────────
  FROSTCROWN_FROSTBLOOM_SHELF(
    NodeDefinition(
      ZoneId.FROSTCROWN_PEAKS,
      'Frostbloom Shelf',
      rates: [
        NodeRate(EntityId.FROSTBLOOM),
        NodeRate(EntityId.OGRE, scale: 0.24),
        NodeRate(EntityId.WATER_ELEMENTAL, scale: 0.3),
      ],
      unlockLevel: 67,
    ),
  ),
  FROSTCROWN_OGRE_IGLOOS(
    NodeDefinition(
      ZoneId.FROSTCROWN_PEAKS,
      'Ogre Igloos',
      rates: [
        NodeRate(EntityId.OGRE, scale: 1.8),
        NodeRate(EntityId.WATER_ELEMENTAL, scale: 0.3),
        NodeRate(EntityId.RUNITE_VEIN, scale: 0.13),
      ],
      unlockLevel: 67,
    ),
  ),
  FROSTCROWN_MELTWATER_FALLS(
    NodeDefinition(
      ZoneId.FROSTCROWN_PEAKS,
      'Meltwater Falls',
      rates: [
        NodeRate(EntityId.WATER_ELEMENTAL, scale: 1.8),
        NodeRate(EntityId.OGRE, scale: 0.24),
        NodeRate(EntityId.RUNITE_VEIN, scale: 0.13),
      ],
      unlockLevel: 67,
    ),
  ),
  FROSTCROWN_YETI_CAVES(
    NodeDefinition(
      ZoneId.FROSTCROWN_PEAKS,
      'Yeti Caves',
      rates: [
        NodeRate(EntityId.YETI, scale: 2),
        NodeRate(EntityId.OGRE, scale: 0.24),
        NodeRate(EntityId.WATER_ELEMENTAL, scale: 0.3),
        NodeRate(EntityId.RUNITE_VEIN, scale: 0.13),
      ],
      unlockLevel: 69,
    ),
  ),
  FROSTCROWN_ICEBOUND_RUNE(
    NodeDefinition(
      ZoneId.FROSTCROWN_PEAKS,
      'Icebound Rune',
      rates: [
        NodeRate(EntityId.RUNITE_VEIN, scale: 0.6),
        NodeRate(EntityId.OGRE, scale: 0.24),
      ],
      unlockLevel: 67,
    ),
  ),
  FROSTCROWN_FROST_WYRM_SCAR(
    NodeDefinition(
      ZoneId.FROSTCROWN_PEAKS,
      'Frost Wyrm Scar',
      rates: [
        NodeRate(EntityId.DRAGONITE_VEIN),
        NodeRate(EntityId.OGRE, scale: 0.24),
        NodeRate(EntityId.WATER_ELEMENTAL, scale: 0.3),
      ],
      hidden: true,
      unlockLevel: 67,
    ),
  ),

  // ── STORMCROWN PEAKS ────────────────────────────────────────────
  STORMCROWN_GRIFFIN_EYRIES(
    NodeDefinition(
      ZoneId.STORMCROWN_PEAKS,
      'Griffin Eyries',
      rates: [
        NodeRate(EntityId.GRIFFIN, scale: 1.8),
        NodeRate(EntityId.RUNITE_VEIN, scale: 0.1),
        NodeRate(EntityId.DRAGONITE_VEIN, scale: 0.4),
      ],
      unlockLevel: 67,
    ),
  ),
  STORMCROWN_ROC_HEIGHTS(
    NodeDefinition(
      ZoneId.STORMCROWN_PEAKS,
      'Roc Heights',
      rates: [
        NodeRate(EntityId.ROC, scale: 1.2),
        NodeRate(EntityId.GRIFFIN, scale: 0.3),
        NodeRate(EntityId.RUNITE_VEIN, scale: 0.1),
      ],
      unlockLevel: 69,
    ),
  ),
  STORMCROWN_WYVERN_SPIRE(
    NodeDefinition(
      ZoneId.STORMCROWN_PEAKS,
      'Wyvern Spire',
      rates: [
        NodeRate(EntityId.WYVERN),
        NodeRate(EntityId.GRIFFIN, scale: 0.3),
        NodeRate(EntityId.ROC, scale: 0.8),
        NodeRate(EntityId.RUNITE_VEIN, scale: 0.1),
      ],
      hidden: true,
      unlockLevel: 72,
    ),
  ),
  STORMCROWN_LIGHTNING_RUNE(
    NodeDefinition(
      ZoneId.STORMCROWN_PEAKS,
      'Lightning Rune',
      rates: [
        NodeRate(EntityId.RUNITE_VEIN, scale: 0.6),
        NodeRate(EntityId.GRIFFIN, scale: 0.3),
      ],
      unlockLevel: 67,
    ),
  ),
  STORMCROWN_STORMSCAR(
    NodeDefinition(
      ZoneId.STORMCROWN_PEAKS,
      'Stormscar',
      rates: [
        NodeRate(EntityId.DRAGONITE_VEIN, scale: 0.6),
        NodeRate(EntityId.GRIFFIN, scale: 0.3),
        NodeRate(EntityId.RUNITE_VEIN, scale: 0.1),
      ],
      unlockLevel: 67,
    ),
  ),

  // ── MOLTENSPIRE PEAKS ───────────────────────────────────────────
  MOLTENSPIRE_EMBERROOT_VENTS(
    NodeDefinition(
      ZoneId.MOLTENSPIRE_PEAKS,
      'Emberroot Vents',
      rates: [
        NodeRate(EntityId.EMBERROOT, scale: 0.6),
        NodeRate(EntityId.FIRE_ELEMENTAL, scale: 0.24),
        NodeRate(EntityId.RUNITE_VEIN, scale: 0.08),
      ],
      unlockLevel: 68,
    ),
  ),
  MOLTENSPIRE_LAVA_RIVERS(
    NodeDefinition(
      ZoneId.MOLTENSPIRE_PEAKS,
      'Lava Rivers',
      rates: [
        NodeRate(EntityId.FIRE_ELEMENTAL, scale: 1.8),
        NodeRate(EntityId.RUNITE_VEIN, scale: 0.08),
        NodeRate(EntityId.EMBERROOT, scale: 0.4),
      ],
      unlockLevel: 68,
    ),
  ),
  MOLTENSPIRE_DRAKE_ROOST(
    NodeDefinition(
      ZoneId.MOLTENSPIRE_PEAKS,
      'Drake Roost',
      rates: [
        NodeRate(EntityId.DRAKE, scale: 1.2),
        NodeRate(EntityId.FIRE_ELEMENTAL, scale: 0.24),
        NodeRate(EntityId.RUNITE_VEIN, scale: 0.08),
      ],
      unlockLevel: 70,
    ),
  ),
  MOLTENSPIRE_FORGOTTEN_FORGE(
    NodeDefinition(
      ZoneId.MOLTENSPIRE_PEAKS,
      'Forgotten Forge',
      rates: [
        NodeRate(EntityId.IRON_GOLEM),
        NodeRate(EntityId.FIRE_ELEMENTAL, scale: 0.24),
        NodeRate(EntityId.DRAKE, scale: 0.8),
        NodeRate(EntityId.RUNITE_VEIN, scale: 0.08),
      ],
      hidden: true,
      unlockLevel: 73,
    ),
  ),
  MOLTENSPIRE_MOLTEN_RUNE(
    NodeDefinition(
      ZoneId.MOLTENSPIRE_PEAKS,
      'Molten Rune',
      rates: [
        NodeRate(EntityId.RUNITE_VEIN, scale: 0.6),
        NodeRate(EntityId.FIRE_ELEMENTAL, scale: 0.24),
      ],
      unlockLevel: 68,
    ),
  ),
  MOLTENSPIRE_DRAGONITE_CALDERA(
    NodeDefinition(
      ZoneId.MOLTENSPIRE_PEAKS,
      'Dragonite Caldera',
      rates: [
        NodeRate(EntityId.DRAGONITE_VEIN),
        NodeRate(EntityId.FIRE_ELEMENTAL, scale: 0.24),
        NodeRate(EntityId.RUNITE_VEIN, scale: 0.08),
      ],
      unlockLevel: 68,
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

  /// Nodes cut from the catalog, by saved name, and the node that took
  /// their place: a save that had found one keeps the find on its
  /// successor. Southglen went from fifteen nodes to six on 2026-11-30;
  /// every other zone was folded to one node per entity the same day.
  static const Map<String, NodeId> retiredSuccessor = {
    'SOUTHGLEN_GRAIN_LOFT': SOUTHGLEN_ROOT_CELLAR,
    'SOUTHGLEN_FEED_SHED': SOUTHGLEN_ROOT_CELLAR,
    'SOUTHGLEN_HAYRICK': SOUTHGLEN_ROOT_CELLAR,
    'SOUTHGLEN_MILLSTREAM_BANK': SOUTHGLEN_HEDGEROW,
    'SOUTHGLEN_WINDBREAK_ROW': SOUTHGLEN_HEDGEROW,
    'SOUTHGLEN_HEN_HOUSE': SOUTHGLEN_ORCHARD,
    'SOUTHGLEN_COOP_YARD': SOUTHGLEN_ORCHARD,
    'SOUTHGLEN_LOWER_PASTURE': SOUTHGLEN_NORTH_PASTURE,
    'SOUTHWOOD_THORN_GULLY': SOUTHWOOD_BRAMBLE_PATCH,
    'SOUTHWOOD_BURNT_CLEARING': SOUTHWOOD_GOBLIN_TRAIL,
    'SOUTHWOOD_HOWLING_RIDGE': SOUTHWOOD_WOLF_RUN,
    // the Goblin Camp, switched off: its finds go to the goblins' trail
    'SOUTHWOOD_GOBLIN_CAMP': SOUTHWOOD_GOBLIN_TRAIL,
    'SOUTHWOOD_BERRY_THICKET': SOUTHWOOD_BEAR_HOLLOW,
    'REEDWATER_LILY_MARSH': REEDWATER_TOAD_POOLS,
    'REEDWATER_CROAKING_REEDS': REEDWATER_TOAD_POOLS,
    'REEDWATER_REED_CHANNEL': REEDWATER_STILL_POND,
    'REEDWATER_GLASSY_BACKWATER': REEDWATER_STILL_POND,
    'REEDWATER_FISHING_SHACKS': REEDWATER_MUDLURC_WEIR,
    'MUDMOUTH_LOW_TIDE_FLATS': MUDMOUTH_CRAB_MUDBANKS,
    'MUDMOUTH_DROWNED_JETTY': MUDMOUTH_CRAB_MUDBANKS,
    'MUDMOUTH_DEEP_MIRE': MUDMOUTH_HIPPO_WALLOW,
    'SALTWIND_SHINGLE_BEACH': SALTWIND_TIDEPOOLS,
    'SALTWIND_WRECK_COVE': SALTWIND_TIDEPOOLS,
    'SALTWIND_CORAL_STEPS': SALTWIND_NAGA_GROTTO,
    'SALTWIND_FOAM_POINT': SALTWIND_SURGE_ROCKS,
    'DARKWOOD_BLACK_CREEK_BEND': DARKWOOD_WEEPING_WILLOWS,
    'DARKWOOD_WILLOW_HOLLOW': DARKWOOD_WEEPING_WILLOWS,
    'DARKWOOD_HOLLOW_OAK': DARKWOOD_BAT_ROOST,
    'DARKWOOD_DARK_CANOPY': DARKWOOD_BAT_ROOST,
    'DARKWOOD_SILK_THICKET': DARKWOOD_WEBBED_GLADE,
    'DARKWOOD_OLD_BATTLEFIELD': DARKWOOD_BARROW_MOUNDS,
    'DARKWOOD_SUNKEN_GRAVES': DARKWOOD_ROTTING_GLADE,
    'DARKWOOD_CHARCOAL_PIT': DARKWOOD_CHARRED_SEAM,
    'BLACKMIRE_DROWNED_GROVE': BLACKMIRE_BOG_WOODS,
    'BLACKMIRE_STILT_ROOTS': BLACKMIRE_BOG_WOODS,
    'BLACKMIRE_SUCKING_MUD': BLACKMIRE_MUDLURC_BURROWS,
    'BLACKMIRE_REED_HUTS': BLACKMIRE_MUDLURC_BURROWS,
    'BLACKMIRE_GREEN_POOLS': BLACKMIRE_SLIME_PITS,
    'BLACKMIRE_BUBBLING_MIRE': BLACKMIRE_SLIME_PITS,
    'BLACKMIRE_DEAD_TREE_ROOST': BLACKMIRE_CROW_GIBBET,
    'BLACKMIRE_CARRION_FIELD': BLACKMIRE_CROW_GIBBET,
    'BLACKMIRE_FUNGAL_GROTTO': BLACKMIRE_SPORE_HOLLOW,
    'BLACKMIRE_PUFFBALL_GLEN': BLACKMIRE_SPORE_HOLLOW,
    'BLACKMIRE_TAR_SEEP': BLACKMIRE_OOZE_SINK,
    'MAPLEWATER_SUGAR_GROVE': MAPLEWATER_RED_MAPLE_SHORE,
    'MAPLEWATER_LAKESIDE_MAPLES': MAPLEWATER_RED_MAPLE_SHORE,
    'YEW_GROVE_YEW_CIRCLE': YEW_GROVE_ELDER_YEWS,
    'YEW_GROVE_SHRINE_PATH': YEW_GROVE_ELDER_YEWS,
    'WITCHLIGHT_GLOWING_HEART': WITCHLIGHT_WITCHLIGHT_TREES,
    'WITCHLIGHT_SILVER_BOUGHS': WITCHLIGHT_WITCHLIGHT_TREES,
    'FOREST_MINE_UPPER_DRIFT': FOREST_MINE_COPPER_GALLERY,
    'FOREST_MINE_CART_TUNNEL': FOREST_MINE_COPPER_GALLERY,
    'FOREST_MINE_COLLAPSED_CROSSCUT': FOREST_MINE_WEB_SHAFT,
    'FOREST_MINE_PUMP_SHAFT': FOREST_MINE_IRON_SEAM,
    'DEPTHS_FLOODED_DRIFT': DEPTHS_LOWER_IRON_SEAM,
    'DEPTHS_RUST_CHAMBER': DEPTHS_LOWER_IRON_SEAM,
    'DEPTHS_BLACK_GALLERY': DEPTHS_DEEP_COAL_FACE,
    'MOUNTAIN_SWITCHBACK_CUT': MOUNTAIN_COPPER_SCREE,
    'MOUNTAIN_SCRUB_LEDGE': MOUNTAIN_PINE_SLOPE,
    'MOUNTAIN_ROCK_SHELTER': MOUNTAIN_GOBLIN_LOOKOUT,
    'PRAIRIE_SUNBAKED_WASH': PRAIRIE_SNAKE_ROCKS,
    'PRAIRIE_RATTLING_GRASS': PRAIRIE_SNAKE_ROCKS,
    'PRAIRIE_WAR_PATH': PRAIRIE_ORC_CAMP,
    'PRAIRIE_BURNED_FARMSTEAD': PRAIRIE_ORC_CAMP,
    'PRAIRIE_TALL_GRASS': PRAIRIE_SABERTOOTH_DEN,
    'PRAIRIE_THUNDER_PLAIN': PRAIRIE_CENTAUR_RANGE,
    'PRAIRIE_SINKHOLE': PRAIRIE_STORM_SPLIT_BOULDER,
    'COPPERDUST_GOLD_BLUFF': COPPERDUST_PANNING_CREEK,
    'COPPERDUST_CRACKED_BASIN': COPPERDUST_DUST_BURROWS,
    'COPPERDUST_SCRUB_WASH': COPPERDUST_DUST_BURROWS,
    'COPPERDUST_RED_DUNES': COPPERDUST_SCORPION_HOLLOWS,
    'COPPERDUST_BONE_FIELD': COPPERDUST_SCORPION_HOLLOWS,
    'MISTGRAVE_BROKEN_CRYPTS': MISTGRAVE_OSSUARY,
    'MISTGRAVE_BONE_ROAD': MISTGRAVE_OSSUARY,
    'MISTGRAVE_PLAGUE_PIT': MISTGRAVE_OPEN_GRAVES,
    'MISTGRAVE_MOURNERS_LANE': MISTGRAVE_OPEN_GRAVES,
    'MISTGRAVE_CHARNEL_HOUSE': MISTGRAVE_GHOUL_WARRENS,
    'MISTGRAVE_BELL_TOWER': MISTGRAVE_WEEPING_CHAPEL,
    'IRONROOT_CHARCOAL_KILNS': IRONROOT_HILL_COAL_SEAM,
    'IRONROOT_BUTTING_CRAGS': IRONROOT_RAM_LEDGES,
    'IRONROOT_HIGH_PASTURE': IRONROOT_RAM_LEDGES,
    'IRONROOT_TROLL_CAVES': IRONROOT_TROLL_BRIDGE,
    'IRONROOT_TREMOR_FIELD': IRONROOT_LIVING_ROCK,
    'IRONROOT_MINE_LAMP_ROOM_SEAM': IRONROOT_MINE_MAIN_COAL_GALLERY,
    'IRONROOT_MINE_FIREDAMP_DRIFT': IRONROOT_MINE_MAIN_COAL_GALLERY,
    'IRONROOT_MINE_SILVER_VEIN': IRONROOT_MINE_MITHRIL_STOPE,
    'REDWALL_SUNSTONE_LEDGE': REDWALL_RED_SAND_NESTS,
    'REDWALL_CLIFF_FACE': REDWALL_CHIMERA_AERIE,
    'REDWALL_BROKEN_ARCH': REDWALL_CHIMERA_AERIE,
    'REDWALL_PETRIFIED_GULLY': REDWALL_BASILISK_LAIR,
    'GREYSPINE_BLACK_SCAR': GREYSPINE_COAL,
    'GREYSPINE_CAVE_MOUTH': GREYSPINE_TROLL_HOLD,
    'GREYSPINE_BOULDER_FIELD': GREYSPINE_TROLL_HOLD,
    'GREYSPINE_HORNED_PASS': GREYSPINE_LABYRINTH_GATE,
    'GREYSPINE_BULL_RING': GREYSPINE_LABYRINTH_GATE,
    'GREYSPINE_RUBBLE_VALLEY': GREYSPINE_OGRE_KITCHEN,
    'ASHRIDGE_SMOKING_CUT': ASHRIDGE_ASH_COAL_SEAM,
    'ASHRIDGE_RUINED_CATHEDRAL': ASHRIDGE_GARGOYLE_SPIRES,
    'ASHRIDGE_ASH_GUTTERS': ASHRIDGE_GARGOYLE_SPIRES,
    'ASHRIDGE_RITUAL_CIRCLE': ASHRIDGE_WIZARDS_TOWER,
    'ASHRIDGE_EMBER_LIBRARY': ASHRIDGE_WIZARDS_TOWER,
    'ASHRIDGE_STONE_HEART': ASHRIDGE_SHIFTING_SCREE,
    'FROSTCROWN_FROZEN_CAMP': FROSTCROWN_OGRE_IGLOOS,
    'FROSTCROWN_BONE_DRIFT': FROSTCROWN_OGRE_IGLOOS,
    'FROSTCROWN_ICE_LAKE': FROSTCROWN_MELTWATER_FALLS,
    'FROSTCROWN_FROZEN_SPRING': FROSTCROWN_MELTWATER_FALLS,
    'FROSTCROWN_WHITEOUT_RIDGE': FROSTCROWN_YETI_CAVES,
    'STORMCROWN_WIND_SHELF': STORMCROWN_GRIFFIN_EYRIES,
    'STORMCROWN_THUNDER_CRAG': STORMCROWN_GRIFFIN_EYRIES,
    'STORMCROWN_STORM_NEST': STORMCROWN_ROC_HEIGHTS,
    'MOLTENSPIRE_EMBER_FIELDS': MOLTENSPIRE_LAVA_RIVERS,
    'MOLTENSPIRE_FLAME_PITS': MOLTENSPIRE_LAVA_RIVERS,
    'MOLTENSPIRE_OBSIDIAN_RIDGE': MOLTENSPIRE_DRAKE_ROOST,
  };
}

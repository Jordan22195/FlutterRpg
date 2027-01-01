import 'package:rpg/utilities/image_resolver.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/data/equipment_data.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:flutter/widgets.dart';

// ignore_for_file: constant_identifier_names

/// Every item in the game, and its definition.
///
/// The definition rides on the enum constant, so an item is one entry in one
/// place: there is no separate map to keep in sync, and the compiler will not
/// let an id exist without a definition.
///
/// **Where does a new item go?** Sections appear in the fixed order below;
/// within a section, entries ascend by that section's natural progression
/// (tier, then level, then value). Put a new item in its section, in
/// progression order.
///
/// Definitions are `const`, so nothing here can be mutated. Call [build] for
/// a mutable runtime [Item], or `definition.copyWith(...)` for a variant
/// template.
///
/// The enum *value names* are the save format ([Item.toJson] writes
/// `id.name`), so they must never be renamed — typos included. Display names,
/// values and icons are all free to change.
enum ItemId {
  // ── SENTINEL ────────────────────────────────────────────────────
  NULL(ItemDefinition(name: "Nothing", value: 0)),

  /// The stand-in [BuffService] hands back when nothing is buffing a stat.
  /// Separate from [NULL] because it has to *be* a BuffItemDefinition for
  /// the buff plumbing to type-check, while [NULL] stays a plain item.
  /// Empty bonus and zero duration, so it always reads as expired.
  NULL_BUFF(
    BuffItemDefinition(
      name: "Nothing",
      value: 0,
      skillBonus: {},
      duration: Duration.zero,
    ),
  ),

  // ── CURRENCY ────────────────────────────────────────────────────
  COINS(
    ItemDefinition(
      name: "Coins",
      value: 1,
      iconAsset: "assets/icons/items/coins.png",
    ),
  ),

  // ── JUNK ────────────────────────────────────────────────────────
  // byproducts nobody wants
  BURNT_FOOD(
    ItemDefinition(
      quality: Rarity.JUNK,
      name: "Burnt Food",
      value: 1,
      iconAsset: "assets/icons/items/burnt_food.png",
    ),
  ),

  // ── MONSTER JUNK ────────────────────────────────────────────────
  // two per combat archetype, written on CombatArchetype.junk: sells and
  // nothing else. Icons are generated from tinted family sprites
  // (tool/loot_icons). design/MONSTER_LOOT_CLASSES.md §6b
  // chicken
  EGGSHELL_SHARDS(
    ItemDefinition(
      name: "Eggshell Shards",
      value: 3,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/eggshell_shards.png",
    ),
  ),
  CHICKEN_FOOT(
    ItemDefinition(
      name: "Chicken Foot",
      value: 9,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/chicken_foot.png",
    ),
  ),
  // bigRed
  COCKSCOMB(
    ItemDefinition(
      name: "Cockscomb",
      value: 5,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/cockscomb.png",
    ),
  ),
  PRIZE_RIBBON(
    ItemDefinition(
      name: "Prize Ribbon",
      value: 15,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/prize_ribbon.png",
    ),
  ),
  // cow
  MATTED_TAIL(
    ItemDefinition(
      name: "Matted Tail",
      value: 5,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/matted_tail.png",
    ),
  ),
  COWBELL(
    ItemDefinition(
      name: "Cowbell",
      value: 15,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/cowbell.png",
    ),
  ),
  // giantRat
  GNAWED_BUTTON(
    ItemDefinition(
      name: "Gnawed Button",
      value: 24,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/gnawed_button.png",
    ),
  ),
  // fieldRat
  CHEWED_TWINE(
    ItemDefinition(
      name: "Chewed Twine",
      value: 1,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/chewed_twine.png",
    ),
  ),
  NIBBLED_GRAIN(
    ItemDefinition(
      name: "Nibbled Grain",
      value: 3,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/nibbled_grain.png",
    ),
  ),
  // scarecrow
  STRAW_STUFFING(
    ItemDefinition(
      name: "Straw Stuffing",
      value: 8,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/straw_stuffing.png",
    ),
  ),
  MOTH_EATEN_HAT(
    ItemDefinition(
      name: "Moth-Eaten Hat",
      value: 24,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/moth_eaten_hat.png",
    ),
  ),
  // riverToad
  SLIMY_PEBBLE(
    ItemDefinition(
      name: "Slimy Pebble",
      value: 39,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/slimy_pebble.png",
    ),
  ),
  // waterStrider
  POND_SCUM(
    ItemDefinition(
      name: "Pond Scum",
      value: 13,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/pond_scum.png",
    ),
  ),
  // spider
  WEB_CLUMP(
    ItemDefinition(
      name: "Web Clump",
      value: 21,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/web_clump.png",
    ),
  ),
  HUSKED_FLY(
    ItemDefinition(
      name: "Husked Fly",
      value: 63,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/husked_fly.png",
    ),
  ),
  // spiderBroodmother
  EGG_SAC_HUSK(
    ItemDefinition(
      name: "Egg Sac Husk",
      value: 21,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/egg_sac_husk.png",
    ),
  ),
  SILK_WRAPPED_BONES(
    ItemDefinition(
      name: "Silk-Wrapped Bones",
      value: 63,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/silk_wrapped_bones.png",
    ),
  ),
  // wolf
  TUFTED_FUR(
    ItemDefinition(
      name: "Tufted Fur",
      value: 21,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/tufted_fur.png",
    ),
  ),
  // giantBat
  GUANO_CLUMP(
    ItemDefinition(
      name: "Guano Clump",
      value: 34,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/guano_clump.png",
    ),
  ),
  // carrionCrow
  BLACK_QUILL(
    ItemDefinition(
      name: "Black Quill",
      value: 34,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/black_quill.png",
    ),
  ),
  SHINY_BAUBLE(
    ItemDefinition(
      name: "Shiny Bauble",
      value: 102,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/shiny_bauble.png",
    ),
  ),
  // harpy
  TANGLED_HAIR(
    ItemDefinition(
      name: "Tangled Hair",
      value: 55,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/tangled_hair.png",
    ),
  ),
  STOLEN_TRINKET(
    ItemDefinition(
      name: "Stolen Trinket",
      value: 165,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/stolen_trinket.png",
    ),
  ),
  // crab
  CRACKED_CARAPACE(
    ItemDefinition(
      name: "Cracked Carapace",
      value: 21,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/cracked_carapace.png",
    ),
  ),
  STICKY_NECTAR(
    ItemDefinition(
      name: "Sticky Nectar",
      value: 55,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/sticky_nectar.png",
    ),
  ),
  SNAPTRAP_LEAF(
    ItemDefinition(
      name: "Snaptrap Leaf",
      value: 165,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/snaptrap_leaf.png",
    ),
  ),
  BROKEN_CARAPACE(
    ItemDefinition(
      name: "Broken Carapace",
      value: 34,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/broken_carapace.png",
    ),
  ),
  BARNACLE_CLUSTER(
    ItemDefinition(
      name: "Barnacle Cluster",
      value: 63,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/barnacle_cluster.png",
    ),
  ),
  // snappingTurtle
  SHELL_FLAKE(
    ItemDefinition(
      name: "Shell Flake",
      value: 34,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/shell_flake.png",
    ),
  ),
  // bear
  MATTED_FUR(
    ItemDefinition(
      name: "Matted Fur",
      value: 21,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/matted_fur.png",
    ),
  ),
  // murkjaw
  SCALY_PLATE_SHARD(
    ItemDefinition(
      name: "Scaly Plate Shard",
      value: 165,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/scaly_plate_shard.png",
    ),
  ),
  // mireHippo
  TUSK_CHIP(
    ItemDefinition(
      name: "Tusk Chip",
      value: 102,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/tusk_chip.png",
    ),
  ),
  // rockRam
  BURR_MATTED_WOOL(
    ItemDefinition(
      name: "Burr-Matted Wool",
      value: 55,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/burr_matted_wool.png",
    ),
  ),
  HORN_SHAVINGS(
    ItemDefinition(
      name: "Horn Shavings",
      value: 165,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/horn_shavings.png",
    ),
  ),
  // crocodile
  SWALLOWED_STONE(
    ItemDefinition(
      name: "Swallowed Stone",
      value: 165,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/swallowed_stone.png",
    ),
  ),
  // rattlesnake
  SHED_SKIN(
    ItemDefinition(
      name: "Shed Skin",
      value: 55,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/shed_skin.png",
    ),
  ),
  // giantScorpion
  CHITIN_FLAKE(
    ItemDefinition(
      name: "Chitin Flake",
      value: 89,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/chitin_flake.png",
    ),
  ),
  STINGER_TIP(
    ItemDefinition(
      name: "Stinger Tip",
      value: 267,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/stinger_tip.png",
    ),
  ),
  // sabertooth
  FROZEN_PELT_SCRAP(
    ItemDefinition(
      name: "Frozen Pelt Scrap",
      value: 89,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/frozen_pelt_scrap.png",
    ),
  ),
  BROKEN_SABER_TIP(
    ItemDefinition(
      name: "Broken Saber Tip",
      value: 267,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/broken_saber_tip.png",
    ),
  ),
  // seaSerpent
  SEA_WORN_SCALE(
    ItemDefinition(
      name: "Sea-Worn Scale",
      value: 267,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/sea_worn_scale.png",
    ),
  ),
  // basilisk
  MOLTED_CREST(
    ItemDefinition(
      name: "Molted Crest",
      value: 144,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/molted_crest.png",
    ),
  ),
  PETRIFIED_MOUSE(
    ItemDefinition(
      name: "Petrified Mouse",
      value: 432,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/petrified_mouse.png",
    ),
  ),
  // cliffChimera
  SINGED_MANE_TUFT(
    ItemDefinition(
      name: "Singed Mane Tuft",
      value: 144,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/singed_mane_tuft.png",
    ),
  ),
  GOAT_BELL(
    ItemDefinition(
      name: "Goat Bell",
      value: 432,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/goat_bell.png",
    ),
  ),
  // griffin
  GRIFFIN_DOWN(
    ItemDefinition(
      name: "Griffin Down",
      value: 233,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/griffin_down.png",
    ),
  ),
  LIONS_TAIL_TUFT(
    ItemDefinition(
      name: "Lion's Tail Tuft",
      value: 699,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/lions_tail_tuft.png",
    ),
  ),
  // yeti
  FROZEN_FUR_CLUMP(
    ItemDefinition(
      name: "Frozen Fur Clump",
      value: 377,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/frozen_fur_clump.png",
    ),
  ),
  ICICLE_SHARD(
    ItemDefinition(
      name: "Icicle Shard",
      value: 1131,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/icicle_shard.png",
    ),
  ),
  // roc
  NEST_TWIGS(
    ItemDefinition(
      name: "Nest Twigs",
      value: 377,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/nest_twigs.png",
    ),
  ),
  ROC_EGGSHELL(
    ItemDefinition(
      name: "Roc Eggshell",
      value: 1131,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/roc_eggshell.png",
    ),
  ),
  // wyvern
  SCORCHED_SCALE(
    ItemDefinition(
      name: "Scorched Scale",
      value: 377,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/scorched_scale.png",
    ),
  ),
  BARBED_TAIL_TIP(
    ItemDefinition(
      name: "Barbed Tail Tip",
      value: 1131,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/barbed_tail_tip.png",
    ),
  ),
  // drake
  DULL_SCALE(
    ItemDefinition(
      name: "Dull Scale",
      value: 377,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/dull_scale.png",
    ),
  ),
  EMBER_BLACKENED_CLAW(
    ItemDefinition(
      name: "Ember-Blackened Claw",
      value: 1131,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/ember_blackened_claw.png",
    ),
  ),
  // kraken
  SUCKER_RING(
    ItemDefinition(
      name: "Sucker Ring",
      value: 610,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/sucker_ring.png",
    ),
  ),
  INK_STAINED_SHELL(
    ItemDefinition(
      name: "Ink-Stained Shell",
      value: 1830,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/ink_stained_shell.png",
    ),
  ),
  // dragon
  CHARRED_BONE(
    ItemDefinition(
      name: "Charred Bone",
      value: 610,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/charred_bone.png",
    ),
  ),
  TARNISHED_HOARD_GOBLET(
    ItemDefinition(
      name: "Tarnished Hoard Goblet",
      value: 1830,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/tarnished_hoard_goblet.png",
    ),
  ),
  // frostWyrm
  FROSTBITTEN_SCALE(
    ItemDefinition(
      name: "Frostbitten Scale",
      value: 610,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/frostbitten_scale.png",
    ),
  ),
  HOARFROST_CRYSTAL(
    ItemDefinition(
      name: "Hoarfrost Crystal",
      value: 1830,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/hoarfrost_crystal.png",
    ),
  ),
  // thunderbird
  SCORCHED_FEATHER(
    ItemDefinition(
      name: "Scorched Feather",
      value: 610,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/scorched_feather.png",
    ),
  ),
  FULGURITE(
    ItemDefinition(
      name: "Fulgurite",
      value: 1830,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/fulgurite.png",
    ),
  ),
  // rockCrawler
  CHITIN_SCRAP(
    ItemDefinition(
      name: "Chitin Scrap",
      value: 89,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/chitin_scrap.png",
    ),
  ),
  GNAWED_PEBBLE(
    ItemDefinition(
      name: "Gnawed Pebble",
      value: 267,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/gnawed_pebble.png",
    ),
  ),
  // gemCrawler
  GLITTERING_GRIT(
    ItemDefinition(
      name: "Glittering Grit",
      value: 89,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/glittering_grit.png",
    ),
  ),
  CLOUDY_GEM_CHIP(
    ItemDefinition(
      name: "Cloudy Gem Chip",
      value: 267,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/cloudy_gem_chip.png",
    ),
  ),
  // theBorer
  BORE_DUST(
    ItemDefinition(
      name: "Bore Dust",
      value: 89,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/bore_dust.png",
    ),
  ),
  RINGED_PLATE_CHIP(
    ItemDefinition(
      name: "Ringed Plate Chip",
      value: 267,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/ringed_plate_chip.png",
    ),
  ),
  // earthElemental
  LOOSE_GRAVEL(
    ItemDefinition(
      name: "Loose Gravel",
      value: 233,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/loose_gravel.png",
    ),
  ),
  FOSSIL_FRAGMENT(
    ItemDefinition(
      name: "Fossil Fragment",
      value: 699,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/fossil_fragment.png",
    ),
  ),
  // fireElemental
  CINDERS(
    ItemDefinition(
      name: "Cinders",
      value: 233,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/cinders.png",
    ),
  ),
  MELTED_SLAG_BEAD(
    ItemDefinition(
      name: "Melted Slag Bead",
      value: 699,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/melted_slag_bead.png",
    ),
  ),
  // waterElemental
  SMOOTH_RIVER_STONE(
    ItemDefinition(
      name: "Smooth River Stone",
      value: 233,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/smooth_river_stone.png",
    ),
  ),
  // dustDevil
  TUMBLEWEED(
    ItemDefinition(
      name: "Tumbleweed",
      value: 89,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/tumbleweed.png",
    ),
  ),
  SAND_SCOURED_GLASS(
    ItemDefinition(
      name: "Sand-Scoured Glass",
      value: 267,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/sand_scoured_glass.png",
    ),
  ),
  // tempest
  FUSED_SAND(
    ItemDefinition(
      name: "Fused Sand",
      value: 267,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/fused_sand.png",
    ),
  ),
  // slime
  SLIME_RESIDUE(
    ItemDefinition(
      name: "Slime Residue",
      value: 34,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/slime_residue.png",
    ),
  ),
  DISSOLVED_COIN(
    ItemDefinition(
      name: "Dissolved Coin",
      value: 102,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/dissolved_coin.png",
    ),
  ),
  // ooze
  OOZE_FILM(
    ItemDefinition(
      name: "Ooze Film",
      value: 55,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/ooze_film.png",
    ),
  ),
  CORRODED_BUCKLE(
    ItemDefinition(
      name: "Corroded Buckle",
      value: 165,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/corroded_buckle.png",
    ),
  ),
  // fungalMonster
  SPORE_PUFF(
    ItemDefinition(
      name: "Spore Puff",
      value: 55,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/spore_puff.png",
    ),
  ),
  // mossGolem
  MOSSY_CLUMP(
    ItemDefinition(
      name: "Mossy Clump",
      value: 233,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/mossy_clump.png",
    ),
  ),
  TWIG_BUNDLE(
    ItemDefinition(
      name: "Twig Bundle",
      value: 699,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/twig_bundle.png",
    ),
  ),
  // stoneGolem
  RUBBLE(
    ItemDefinition(
      name: "Rubble",
      value: 233,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/rubble.png",
    ),
  ),
  RUNED_PEBBLE(
    ItemDefinition(
      name: "Runed Pebble",
      value: 699,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/runed_pebble.png",
    ),
  ),
  // ironGolem
  RUSTED_RIVET(
    ItemDefinition(
      name: "Rusted Rivet",
      value: 377,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/rusted_rivet.png",
    ),
  ),
  BENT_PLATE(
    ItemDefinition(
      name: "Bent Plate",
      value: 1131,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/bent_plate.png",
    ),
  ),
  // steelGolem
  SHEARED_BOLT(
    ItemDefinition(
      name: "Sheared Bolt",
      value: 377,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/sheared_bolt.png",
    ),
  ),
  GEAR_FRAGMENT(
    ItemDefinition(
      name: "Gear Fragment",
      value: 1131,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/gear_fragment.png",
    ),
  ),
  // lodeGolem
  SLAG_LUMP(
    ItemDefinition(
      name: "Slag Lump",
      value: 144,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/slag_lump.png",
    ),
  ),
  SPENT_FUSE(
    ItemDefinition(
      name: "Spent Fuse",
      value: 432,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/spent_fuse.png",
    ),
  ),
  // gargoyle
  CHIPPED_STONEWORK(
    ItemDefinition(
      name: "Chipped Stonework",
      value: 144,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/chipped_stonework.png",
    ),
  ),
  PIGEON_NEST(
    ItemDefinition(
      name: "Pigeon Nest",
      value: 432,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/pigeon_nest.png",
    ),
  ),
  // goblin
  RUSTY_SPOON(
    ItemDefinition(
      name: "Rusty Spoon",
      value: 13,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/rusty_spoon.png",
    ),
  ),
  CRUDE_TOTEM(
    ItemDefinition(
      name: "Crude Totem",
      value: 39,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/crude_totem.png",
    ),
  ),
  // goblinScout
  SCOUTS_SCRIBBLES(
    ItemDefinition(
      name: "Scout's Scribbles",
      value: 5,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/scouts_scribbles.png",
    ),
  ),
  BENT_SPYGLASS(
    ItemDefinition(
      name: "Bent Spyglass",
      value: 15,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/bent_spyglass.png",
    ),
  ),
  // goblinSeargent
  TIN_MEDAL(
    ItemDefinition(
      name: "Tin Medal",
      value: 8,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/tin_medal.png",
    ),
  ),
  BROKEN_WAR_HORN(
    ItemDefinition(
      name: "Broken War Horn",
      value: 24,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/broken_war_horn.png",
    ),
  ),
  // goblinQueen
  PASTE_JEWEL(
    ItemDefinition(
      name: "Paste Jewel",
      value: 34,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/paste_jewel.png",
    ),
  ),
  TARNISHED_SCEPTRE_HEAD(
    ItemDefinition(
      name: "Tarnished Sceptre Head",
      value: 102,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/tarnished_sceptre_head.png",
    ),
  ),
  // kobold
  CANDLE_STUB(
    ItemDefinition(
      name: "Candle Stub",
      value: 34,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/candle_stub.png",
    ),
  ),
  CHIPPED_PICKHEAD(
    ItemDefinition(
      name: "Chipped Pickhead",
      value: 102,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/chipped_pickhead.png",
    ),
  ),
  // orc
  RUSTY_CHAIN_LINKS(
    ItemDefinition(
      name: "Rusty Chain Links",
      value: 55,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/rusty_chain_links.png",
    ),
  ),
  CRUDE_WAR_PAINT(
    ItemDefinition(
      name: "Crude War Paint",
      value: 165,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/crude_war_paint.png",
    ),
  ),
  // orcWarlord
  DENTED_BATTLE_STANDARD(
    ItemDefinition(
      name: "Dented Battle Standard",
      value: 89,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/dented_battle_standard.png",
    ),
  ),
  TROPHY_SKULL(
    ItemDefinition(
      name: "Trophy Skull",
      value: 267,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/trophy_skull.png",
    ),
  ),
  // troll
  TROLL_TOENAIL(
    ItemDefinition(
      name: "Troll Toenail",
      value: 144,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/troll_toenail.png",
    ),
  ),
  GNAWED_FEMUR(
    ItemDefinition(
      name: "Gnawed Femur",
      value: 432,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/gnawed_femur.png",
    ),
  ),
  // ogre
  GREASY_BONE(
    ItemDefinition(
      name: "Greasy Bone",
      value: 233,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/greasy_bone.png",
    ),
  ),
  SPIT_POLISHED_SKULL(
    ItemDefinition(
      name: "Spit-Polished Skull",
      value: 699,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/spit_polished_skull.png",
    ),
  ),
  // minotaur
  LABYRINTH_CHALK(
    ItemDefinition(
      name: "Labyrinth Chalk",
      value: 144,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/labyrinth_chalk.png",
    ),
  ),
  NOSE_RING(
    ItemDefinition(
      name: "Nose Ring",
      value: 432,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/nose_ring.png",
    ),
  ),
  // hillGiant
  BOULDER_CHIP(
    ItemDefinition(
      name: "Boulder Chip",
      value: 233,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/boulder_chip.png",
    ),
  ),
  GIANTS_TOOTHPICK(
    ItemDefinition(
      name: "Giant's Toothpick",
      value: 699,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/giants_toothpick.png",
    ),
  ),
  // cloudGiant
  WISP_OF_CLOUD(
    ItemDefinition(
      name: "Wisp of Cloud",
      value: 377,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/wisp_of_cloud.png",
    ),
  ),
  OVERSIZED_BUTTON(
    ItemDefinition(
      name: "Oversized Button",
      value: 1131,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/oversized_button.png",
    ),
  ),
  // frostGiant
  FROZEN_BEARD_BRAID(
    ItemDefinition(
      name: "Frozen Beard Braid",
      value: 610,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/frozen_beard_braid.png",
    ),
  ),
  ICE_LOCKED_PEBBLE(
    ItemDefinition(
      name: "Ice-Locked Pebble",
      value: 1830,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/ice_locked_pebble.png",
    ),
  ),
  // stormGiant
  RAIN_SOAKED_RAG(
    ItemDefinition(
      name: "Rain-Soaked Rag",
      value: 610,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/rain_soaked_rag.png",
    ),
  ),
  LIGHTNING_STRUCK_STONE(
    ItemDefinition(
      name: "Lightning-Struck Stone",
      value: 1830,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/lightning_struck_stone.png",
    ),
  ),
  // centaur
  BROKEN_ARROW(
    ItemDefinition(
      name: "Broken Arrow",
      value: 89,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/broken_arrow.png",
    ),
  ),
  // naga
  SHED_SCALE(
    ItemDefinition(
      name: "Shed Scale",
      value: 55,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/shed_scale.png",
    ),
  ),
  CORAL_FRAGMENT(
    ItemDefinition(
      name: "Coral Fragment",
      value: 165,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/coral_fragment.png",
    ),
  ),
  // mudlurc
  FISH_SKELETON(
    ItemDefinition(
      name: "Fish Skeleton",
      value: 34,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/fish_skeleton.png",
    ),
  ),
  // darkWizard
  SPOILED_SCROLL(
    ItemDefinition(
      name: "Spoiled Scroll",
      value: 144,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/spoiled_scroll.png",
    ),
  ),
  BURNT_OUT_WAND(
    ItemDefinition(
      name: "Burnt-Out Wand",
      value: 432,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/burnt_out_wand.png",
    ),
  ),
  // skeleton
  BONE_FRAGMENT(
    ItemDefinition(
      name: "Bone Fragment",
      value: 34,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/bone_fragment.png",
    ),
  ),
  RUSTED_BUCKLE(
    ItemDefinition(
      name: "Rusted Buckle",
      value: 102,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/rusted_buckle.png",
    ),
  ),
  // zombie
  TORN_BURIAL_SHROUD(
    ItemDefinition(
      name: "Torn Burial Shroud",
      value: 165,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/torn_burial_shroud.png",
    ),
  ),
  // wraith
  ECTOPLASM_SMEAR(
    ItemDefinition(
      name: "Ectoplasm Smear",
      value: 144,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/ectoplasm_smear.png",
    ),
  ),
  // banshee
  TEAR_STAINED_VEIL(
    ItemDefinition(
      name: "Tear-Stained Veil",
      value: 144,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/tear_stained_veil.png",
    ),
  ),
  WAILING_LOCKET(
    ItemDefinition(
      name: "Wailing Locket",
      value: 432,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/wailing_locket.png",
    ),
  ),
  // lich
  MOLDERING_TOME_PAGE(
    ItemDefinition(
      name: "Moldering Tome Page",
      value: 377,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/moldering_tome_page.png",
    ),
  ),
  CRACKED_PHYLACTERY_SHARD(
    ItemDefinition(
      name: "Cracked Phylactery Shard",
      value: 1131,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/cracked_phylactery_shard.png",
    ),
  ),
  // imp
  BRIMSTONE_CHIP(
    ItemDefinition(
      name: "Brimstone Chip",
      value: 89,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/brimstone_chip.png",
    ),
  ),
  TORN_CONTRACT(
    ItemDefinition(
      name: "Torn Contract",
      value: 267,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/torn_contract.png",
    ),
  ),
  // lesserDemon
  SMOULDERING_ASH(
    ItemDefinition(
      name: "Smouldering Ash",
      value: 610,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/smouldering_ash.png",
    ),
  ),
  CRACKED_HORN_TIP(
    ItemDefinition(
      name: "Cracked Horn Tip",
      value: 1830,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/cracked_horn_tip.png",
    ),
  ),
  // greaterDemon
  CHARRED_CHAIN(
    ItemDefinition(
      name: "Charred Chain",
      value: 610,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/charred_chain.png",
    ),
  ),
  INFERNAL_SIGIL(
    ItemDefinition(
      name: "Infernal Sigil",
      value: 1830,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/infernal_sigil.png",
    ),
  ),
  // ── LEGACY HIDES ────────────────────────────────────────────────
  // the named hides beasts dropped before hides went generic by tier. No
  // longer dropped; a stack a save still holds tans into the leather of the
  // tier it used to sit at (see leatherworking_recipes.dart)
  COW_HIDE(
    ItemDefinition(
      name: "Cow Hide",
      value: 1,
      iconAsset: "assets/icons/items/cow_hide.png",
    ),
  ),
  ANIMAL_PELT(
    ItemDefinition(
      name: "Fur Pelt",
      value: 1,
      iconAsset: "assets/icons/items/fur_pelt.png",
    ),
  ),
  WOLF_PELT(
    ItemDefinition(
      name: "Wolf Pelt",
      value: 1,
      iconAsset: "assets/icons/items/wolf_pelt.png",
    ),
  ),
  BEAR_HIDE(
    ItemDefinition(
      name: "Bear Hide",
      value: 1,
      iconAsset: "assets/icons/items/bear_hide.png",
    ),
  ),
  MURKJAW_HIDE(
    ItemDefinition(
      name: "Murkjaw Hide",
      value: 30,
      description: "Thick, scaled and still smelling of the bog.",
      iconAsset: "assets/icons/items/murkjaw_hide.png",
    ),
  ),
  // the west-coast hides: Mudmouth Delta's hippo and crocodile, and the
  // Saltwind sea serpent's scale
  HIPPO_HIDE(
    ItemDefinition(
      name: "Hippo Hide",
      value: 20,
      description: "Grey, hairless and an inch thick.",
      iconAsset: "assets/icons/items/hippo_hide.png",
    ),
  ),
  CROCODILE_HIDE(
    ItemDefinition(
      name: "Crocodile Hide",
      value: 35,
      description: "Ridged armour plates, still caked in delta silt.",
      iconAsset: "assets/icons/items/crocodile_hide.png",
    ),
  ),
  SERPENT_SCALE(
    ItemDefinition(
      name: "Serpent Scale",
      value: 50,
      description: "A palm-wide scale that shimmers like a wet shell.",
      iconAsset: "assets/icons/items/serpent_scale.png",
    ),
  ),

  // what a line drags up instead of a fish: worth nothing, sold for a coin
  OLD_BOOT(
    ItemDefinition(
      quality: Rarity.JUNK,
      name: "Old Boot",
      value: 1,
      description: "Waterlogged and missing its partner.",
      iconAsset: "assets/icons/items/old_boot.png",
    ),
  ),
  TIN_CAN(
    ItemDefinition(
      quality: Rarity.JUNK,
      name: "Tin Can",
      value: 1,
      description: "Rusted through. Something used to live in it.",
      iconAsset: "assets/icons/items/tin_can.png",
    ),
  ),
  TANGLED_LINE(
    ItemDefinition(
      quality: Rarity.JUNK,
      name: "Tangled Line",
      value: 1,
      description: "Someone else's lost tackle, knotted past saving.",
      iconAsset: "assets/icons/items/tangled_line.png",
    ),
  ),
  SODDEN_DRIFTWOOD(
    ItemDefinition(
      quality: Rarity.JUNK,
      name: "Sodden Driftwood",
      value: 1,
      description: "Too wet to burn and too soft to carve.",
      iconAsset: "assets/icons/items/sodden_driftwood.png",
    ),
  ),

  // ── LOGS ────────────────────────────────────────────────────────
  // tier ascending
  LOGS(
    ItemDefinition(
      name: "Logs",
      value: 2,
      iconAsset: "assets/icons/items/regular_logs.png",
    ),
  ),
  OAK_LOGS(
    ItemDefinition(
      name: "Oak Logs",
      value: 5,
      iconAsset: "assets/icons/items/oak_logs.png",
    ),
  ),
  WILLOW_LOGS(
    ItemDefinition(
      name: "Willow Logs",
      value: 12,
      iconAsset: "assets/icons/items/willow_logs.png",
    ),
  ),
  // the swamp's side-grade to willow: the same tier, wetter wood
  BOG_LOGS(
    ItemDefinition(
      name: "Bog Logs",
      value: 12,
      description: "Dark, damp wood that smoulders more than it burns.",
      iconAsset: "assets/icons/items/bog_logs.png",
    ),
  ),
  MAPLE_LOGS(
    ItemDefinition(
      name: "Maple Logs",
      value: 25,
      iconAsset: "assets/icons/items/maple_logs.png",
    ),
  ),
  // the Old Yew Grove's wood, past the maple
  YEW_LOGS(
    ItemDefinition(
      name: "Yew Logs",
      value: 50,
      iconAsset: "assets/icons/items/yew_logs.png",
    ),
  ),
  // Witchlight Grove's wood, the top of the ladder
  MAGIC_LOGS(
    ItemDefinition(
      name: "Magic Logs",
      value: 100,
      description: "Faintly warm, and lighter than wood should be.",
      iconAsset: "assets/icons/items/magic_logs.png",
    ),
  ),

  // ── ORES ────────────────────────────────────────────────────────
  // value ascending
  COPPER_ORE(
    ItemDefinition(
      name: "Copper Ore",
      value: 3,
      iconAsset: "assets/icons/items/copper_ore.png",
    ),
  ),
  IRON_ORE(
    ItemDefinition(
      name: "Iron Ore",
      value: 6,
      iconAsset: "assets/icons/items/iron_ore.png",
    ),
  ),
  COAL(
    ItemDefinition(
      name: "Coal",
      value: 6,
      iconAsset: "assets/icons/items/coal.png",
    ),
  ),
  GOLD_ORE(
    ItemDefinition(
      name: "Gold Ore",
      value: 15,
      iconAsset: "assets/icons/items/gold_ore.png",
    ),
  ),
  MITHRIL_ORE(
    ItemDefinition(
      name: "Mithril Ore",
      value: 24,
      iconAsset: "assets/icons/items/mithril_ore.png",
    ),
  ),
  ADAMANTITE_ORE(
    ItemDefinition(
      name: "Adamantite Ore",
      value: 48,
      iconAsset: "assets/icons/items/adamantite_ore.png",
    ),
  ),
  RUNEITE_ORE(
    ItemDefinition(
      name: "Runite Ore",
      value: 96,
      iconAsset: "assets/icons/items/runeite_ore.png",
    ),
  ),
  DRAGON_ORE(
    ItemDefinition(
      name: "Dragon Ore",
      value: 192,
      iconAsset: "assets/icons/items/dragon_ore.png",
    ),
  ),

  // ── BARS ────────────────────────────────────────────────────────
  // same material order as the ores
  COPPER_BAR(
    ItemDefinition(
      name: "Copper Bar",
      value: 2,
      iconAsset: "assets/icons/items/copper_bar.png",
    ),
  ),
  IRON_BAR(
    ItemDefinition(
      name: "Iron Bar",
      value: 8,
      iconAsset: "assets/icons/items/iron_bar.png",
    ),
  ),
  STEEL_BAR(
    ItemDefinition(
      name: "Steel Bar",
      value: 16,
      iconAsset: "assets/icons/items/steel_bar.png",
    ),
  ),
  GOLD_BAR(
    ItemDefinition(
      name: "Gold Bar",
      value: 30,
      iconAsset: "assets/icons/items/gold_bar.png",
    ),
  ),
  MITHRIL_BAR(
    ItemDefinition(
      name: "Mithril Bar",
      value: 32,
      iconAsset: "assets/icons/items/mithril_bar.png",
    ),
  ),
  ADAMANTITE_BAR(
    ItemDefinition(
      name: "Adamantite Bar",
      value: 64,
      iconAsset: "assets/icons/items/adamantite_bar.png",
    ),
  ),
  RUNITE_BAR(
    ItemDefinition(
      name: "Runite Bar",
      value: 128,
      iconAsset: "assets/icons/items/runite_bar.png",
    ),
  ),
  DRAGON_BAR(
    ItemDefinition(
      name: "Dragon Bar",
      value: 256,
      iconAsset: "assets/icons/items/dragon_bar.png",
    ),
  ),

  // ── HIDES ───────────────────────────────────────────────────────
  // tier ascending. Generic by tier, not by beast: every beast drops the
  // hide its level reaches (CombatEntityDefinition.hideDrop)
  THIN_HIDE(
    ItemDefinition(
      name: "Light Hide",
      value: 2,
      description: "A papery hide off a small beast.",
      iconAsset: "assets/icons/items/thin_hide.png",
    ),
  ),
  COARSE_HIDE(
    ItemDefinition(
      name: "Coarse Hide",
      value: 6,
      description: "Stiff, bristled and worth tanning.",
      iconAsset: "assets/icons/items/coarse_hide.png",
    ),
  ),
  THICK_HIDE(
    ItemDefinition(
      name: "Thick Hide",
      value: 12,
      description: "A heavy hide, slow to cure.",
      iconAsset: "assets/icons/items/thick_hide.png",
    ),
  ),
  RUGGED_PELT(
    ItemDefinition(
      name: "Rugged Pelt",
      value: 24,
      description: "Scarred by a long life in the wild.",
      iconAsset: "assets/icons/items/rugged_pelt.png",
    ),
  ),
  TOUGH_PELT(
    ItemDefinition(
      name: "Tough Pelt",
      value: 48,
      description: "A blade has to work to part it.",
      iconAsset: "assets/icons/items/tough_pelt.png",
    ),
  ),
  WILD_PELT(
    ItemDefinition(
      name: "Wild Pelt",
      value: 96,
      description: "Still bristling with something untamed.",
      iconAsset: "assets/icons/items/wild_pelt.png",
    ),
  ),
  ANCIENT_PELT(
    ItemDefinition(
      name: "Ancient Pelt",
      value: 192,
      description: "Off a beast older than the roads.",
      iconAsset: "assets/icons/items/ancient_pelt.png",
    ),
  ),
  PRIMAL_PELT(
    ItemDefinition(
      name: "Primal Pelt",
      value: 384,
      description: "It looks like the first of its kind.",
      iconAsset: "assets/icons/items/primal_pelt.png",
    ),
  ),
  MYTHIC_PELT(
    ItemDefinition(
      name: "Mythic Pelt",
      value: 768,
      description: "The stuff of stories, and heavy with it.",
      iconAsset: "assets/icons/items/mythic_pelt.png",
    ),
  ),

  // ── LEATHER ─────────────────────────────────────────────────────
  // tier ascending: a hide tanned at the Tannery, stitched into leather
  // gear. Each is named for its EquipmentMaterialId
  ROUGH_LEATHER(
    ItemDefinition(
      name: "Rough Leather",
      value: 6,
      iconAsset: "assets/icons/items/rough_leather.png",
    ),
  ),
  TANNED_LEATHER(
    ItemDefinition(
      name: "Tanned Leather",
      value: 12,
      iconAsset: "assets/icons/items/tanned_leather.png",
    ),
  ),
  THICK_LEATHER(
    ItemDefinition(
      name: "Thick Leather",
      value: 24,
      iconAsset: "assets/icons/items/thick_leather.png",
    ),
  ),
  RUGGED_LEATHER(
    ItemDefinition(
      name: "Rugged Leather",
      value: 48,
      iconAsset: "assets/icons/items/rugged_leather.png",
    ),
  ),
  HARDENED_LEATHER(
    ItemDefinition(
      name: "Hardened Leather",
      value: 96,
      iconAsset: "assets/icons/items/hardened_leather.png",
    ),
  ),
  WILDHIDE(
    ItemDefinition(
      name: "Wildhide",
      value: 192,
      iconAsset: "assets/icons/items/wildhide.png",
    ),
  ),
  ANCIENT_HIDE(
    ItemDefinition(
      name: "Ancient Hide",
      value: 384,
      iconAsset: "assets/icons/items/ancient_hide.png",
    ),
  ),
  PRIMAL_HIDE(
    ItemDefinition(
      name: "Primal Hide",
      value: 768,
      iconAsset: "assets/icons/items/primal_hide.png",
    ),
  ),
  MYTHIC_HIDE(
    ItemDefinition(
      name: "Mythic Hide",
      value: 1536,
      iconAsset: "assets/icons/items/mythic_hide.png",
    ),
  ),

  // ── GEMS ────────────────────────────────────────────────────────
  // value ascending
  TOPAZ(
    ItemDefinition(
      name: "Topaz",
      value: 20,
      iconAsset: "assets/icons/items/topaz.png",
    ),
  ),
  SAPPHIRE(
    ItemDefinition(
      name: "Sapphire",
      value: 40,
      iconAsset: "assets/icons/items/sapphire.png",
    ),
  ),
  EMERALD(
    ItemDefinition(
      name: "Emerald",
      value: 60,
      iconAsset: "assets/icons/items/emerald.png",
    ),
  ),
  RUBY(
    ItemDefinition(
      name: "Ruby",
      value: 90,
      iconAsset: "assets/icons/items/ruby.png",
    ),
  ),
  DIAMOND(
    ItemDefinition(
      name: "Diamond",
      value: 130,
      iconAsset: "assets/icons/items/diamond.png",
    ),
  ),
  DRAGONSTONE(
    ItemDefinition(
      name: "Dragonstone",
      value: 200,
      iconAsset: "assets/icons/items/dragonstone.png",
    ),
  ),
  ONYX(
    ItemDefinition(
      name: "Onyx",
      value: 350,
      iconAsset: "assets/icons/items/onyx.png",
    ),
  ),

  // ── HERBS ───────────────────────────────────────────────────────
  // herbalism level ascending
  GUAM_LEAF(
    ItemDefinition(
      name: "Guam Leaf",
      value: 1,
      iconAsset: "assets/icons/items/guam_leaf.png",
      xpValue: 0.73,
    ),
  ),
  MARRENTILL(
    ItemDefinition(
      name: "Marrentill",
      value: 2,
      iconAsset: "assets/icons/items/marrentill.png",
      xpValue: 1.06,
    ),
  ),
  TARROMIN(
    ItemDefinition(
      name: "Tarromin",
      value: 3,
      iconAsset: "assets/icons/items/tarromin.png",
      xpValue: 1.17,
    ),
  ),
  HARRALANDER(
    ItemDefinition(
      name: "Harralander",
      value: 5,
      iconAsset: "assets/icons/items/reedmint.png",
      xpValue: 1.38,
    ),
  ),
  // the swamp's fungal herb, the base of the third potion tier
  MIRECAP(
    ItemDefinition(
      name: "Mirecap",
      value: 8,
      description:
          "A pale, spongy cap that only grows where the ground is wet.",
      iconAsset: "assets/icons/items/mirecap.png",
      xpValue: 1.47,
    ),
  ),
  RANARR_WEED(
    ItemDefinition(
      name: "Ranarr Weed",
      value: 12,
      iconAsset: "assets/icons/items/ranarr_weed.png",
      xpValue: 1.47,
    ),
  ),
  TOADFLAX(
    ItemDefinition(
      name: "Toadflax",
      value: 10,
      iconAsset: "assets/icons/items/toadflax.png",
      xpValue: 1.6,
    ),
  ),
  // Stormgrass Prairie's two grasses. Sweetgrass brews the utility potions
  // that speed gathering and crafting; bluestem is the base of the greater
  // potions, the rung past the swamp's mirecap
  SWEETGRASS(
    ItemDefinition(
      name: "Sweetgrass",
      value: 10,
      description: "A braid of pale grass that smells of hay and honey.",
      iconAsset: "assets/icons/items/sweetgrass.png",
      xpValue: 1.6,
    ),
  ),
  BLUESTEM(
    ItemDefinition(
      name: "Bluestem",
      value: 14,
      description: "Tall prairie grass, its stems blue-green at the joint.",
      iconAsset: "assets/icons/items/bluestem.png",
      xpValue: 1.73,
    ),
  ),
  IRIT_LEAF(
    ItemDefinition(
      name: "Irit Leaf",
      value: 12,
      iconAsset: "assets/icons/items/saltwort.png",
      xpValue: 1.76,
    ),
  ),
  AVANTOE(
    ItemDefinition(
      name: "Avantoe",
      value: 15,
      iconAsset: "assets/icons/items/avantoe.png",
      xpValue: 1.8,
    ),
  ),
  KWUARM(
    ItemDefinition(
      name: "Kwuarm",
      value: 18,
      iconAsset: "assets/icons/items/duskthorn.png",
      xpValue: 2.08,
    ),
  ),
  SNAPDRAGON(
    ItemDefinition(
      name: "Snapdragon",
      value: 25,
      iconAsset: "assets/icons/items/bramblewort.png",
      xpValue: 2.39,
    ),
  ),
  CADANTINE(
    ItemDefinition(
      name: "Cadantine",
      value: 22,
      iconAsset: "assets/icons/items/cadantine.png",
      xpValue: 2.75,
    ),
  ),
  LANTADYME(
    ItemDefinition(
      name: "Lantadyme",
      value: 24,
      iconAsset: "assets/icons/items/lantadyme.png",
      xpValue: 2.87,
    ),
  ),
  DWARF_WEED(
    ItemDefinition(
      name: "Dwarf Weed",
      value: 26,
      iconAsset: "assets/icons/items/dwarf_weed.png",
      xpValue: 3.04,
    ),
  ),
  TORSTOL(
    ItemDefinition(
      name: "Torstol",
      value: 40,
      iconAsset: "assets/icons/items/torstol.png",
      xpValue: 3.34,
    ),
  ),

  // The zone herbs: each zone grows its own, and each potion tier
  // brews from two of them (see design/ALCHEMY_POTIONS.md). Mirecap and
  // Bluestem above are two of the twelve. The old ladder above them no
  // longer grows anywhere; it stays so saves load.
  MEADOWSWEET(
    ItemDefinition(
      name: "Meadowsweet",
      value: 1,
      description:
          "Creamy meadow blossom that smells of almonds. Southglen's herb, the minor tier's core.",
      iconAsset: "assets/icons/items/meadowsweet.png",
      xpValue: 0.73,
    ),
  ),
  BRAMBLEWORT(
    ItemDefinition(
      name: "Bramblewort",
      value: 2,
      description:
          "A thorny creeper off the Southwood floor. The minor tier's combat herb.",
      iconAsset: "assets/icons/items/bramblewort.png",
      xpValue: 1.06,
    ),
  ),
  REEDMINT(
    ItemDefinition(
      name: "Reedmint",
      value: 4,
      description: "Mint that grows along the vale's reed beds.",
      iconAsset: "assets/icons/items/reedmint.png",
      xpValue: 1.2,
    ),
  ),
  DUSKTHORN(
    ItemDefinition(
      name: "Duskthorn",
      value: 6,
      description: "A black-barked thorn from the Darkwood's shade.",
      iconAsset: "assets/icons/items/duskthorn.png",
      xpValue: 1.29,
    ),
  ),
  SILT_LILY(
    ItemDefinition(
      name: "Silt Lily",
      value: 7,
      description: "A pale lily rooted in the delta's silt.",
      iconAsset: "assets/icons/items/silt_lily.png",
      xpValue: 1.43,
    ),
  ),
  SALTWORT(
    ItemDefinition(
      name: "Saltwort",
      value: 11,
      description: "A fleshy coastal herb that tastes of the sea.",
      iconAsset: "assets/icons/items/saltwort.png",
      xpValue: 1.6,
    ),
  ),
  GLIMMERCAP(
    ItemDefinition(
      name: "Glimmercap",
      value: 22,
      description: "A mushroom that glows faintly under the witchlight trees.",
      iconAsset: "assets/icons/items/glimmercap.png",
      xpValue: 1.81,
    ),
  ),
  BLOODROOT(
    ItemDefinition(
      name: "Bloodroot",
      value: 25,
      description: "A red root dug from the bluffs. It bleeds when cut.",
      iconAsset: "assets/icons/items/bloodroot.png",
      xpValue: 2.15,
    ),
  ),
  FROSTBLOOM(
    ItemDefinition(
      name: "Frostbloom",
      value: 36,
      description: "A white flower that only opens in the frost.",
      iconAsset: "assets/icons/items/frostbloom.png",
      xpValue: 3.64,
    ),
  ),
  EMBERROOT(
    ItemDefinition(
      name: "Emberroot",
      value: 40,
      description:
          "A root that stays warm in the hand, from the molten slopes.",
      iconAsset: "assets/icons/items/emberroot.png",
      xpValue: 5.43,
    ),
  ),

  // ── ALCHEMY REAGENTS ────────────────────────────────────────────
  // The creature-family parts: a potion's second half. Family picks the
  // potion, grade picks the tier, and a monster drops its archetype's
  // family at the grade its level reaches. ReagentPartDefinition, family
  // then grade.
  SMALL_FEATHER(
    ReagentPartDefinition(
      name: "Small Feather",
      value: 2,
      family: ReagentFamily.FEATHER,
      grade: ReagentGrade.SMALL,
      description: "Off anything that flies.",
      iconAsset: "assets/icons/items/small_feather.png",
    ),
  ),
  STURDY_FEATHER(
    ReagentPartDefinition(
      name: "Sturdy Feather",
      value: 5,
      family: ReagentFamily.FEATHER,
      grade: ReagentGrade.STURDY,
      description: "Off anything that flies.",
      iconAsset: "assets/icons/items/sturdy_feather.png",
    ),
  ),
  THICK_FEATHER(
    ReagentPartDefinition(
      name: "Thick Feather",
      value: 12,
      family: ReagentFamily.FEATHER,
      grade: ReagentGrade.THICK,
      description: "Off anything that flies.",
      iconAsset: "assets/icons/items/thick_feather.png",
    ),
  ),
  HEAVY_FEATHER(
    ReagentPartDefinition(
      name: "Heavy Feather",
      value: 25,
      family: ReagentFamily.FEATHER,
      grade: ReagentGrade.HEAVY,
      description: "Off anything that flies.",
      iconAsset: "assets/icons/items/heavy_feather.png",
    ),
  ),
  ANCIENT_FEATHER(
    ReagentPartDefinition(
      name: "Ancient Feather",
      value: 50,
      family: ReagentFamily.FEATHER,
      grade: ReagentGrade.ANCIENT,
      description: "Off anything that flies.",
      iconAsset: "assets/icons/items/ancient_feather.png",
    ),
  ),
  PRIMAL_FEATHER(
    ReagentPartDefinition(
      name: "Primal Feather",
      value: 100,
      family: ReagentFamily.FEATHER,
      grade: ReagentGrade.PRIMAL,
      description: "Off anything that flies.",
      iconAsset: "assets/icons/items/primal_feather.png",
    ),
  ),
  SMALL_FANG(
    ReagentPartDefinition(
      name: "Small Fang",
      value: 2,
      family: ReagentFamily.FANG,
      grade: ReagentGrade.SMALL,
      description: "Off a predator's jaw.",
      iconAsset: "assets/icons/items/small_fang.png",
    ),
  ),
  STURDY_FANG(
    ReagentPartDefinition(
      name: "Sturdy Fang",
      value: 5,
      family: ReagentFamily.FANG,
      grade: ReagentGrade.STURDY,
      description: "Off a predator's jaw.",
      iconAsset: "assets/icons/items/sturdy_fang.png",
    ),
  ),
  THICK_FANG(
    ReagentPartDefinition(
      name: "Thick Fang",
      value: 12,
      family: ReagentFamily.FANG,
      grade: ReagentGrade.THICK,
      description: "Off a predator's jaw.",
      iconAsset: "assets/icons/items/thick_fang.png",
    ),
  ),
  HEAVY_FANG(
    ReagentPartDefinition(
      name: "Heavy Fang",
      value: 25,
      family: ReagentFamily.FANG,
      grade: ReagentGrade.HEAVY,
      description: "Off a predator's jaw.",
      iconAsset: "assets/icons/items/heavy_fang.png",
    ),
  ),
  ANCIENT_FANG(
    ReagentPartDefinition(
      name: "Ancient Fang",
      value: 50,
      family: ReagentFamily.FANG,
      grade: ReagentGrade.ANCIENT,
      description: "Off a predator's jaw.",
      iconAsset: "assets/icons/items/ancient_fang.png",
    ),
  ),
  PRIMAL_FANG(
    ReagentPartDefinition(
      name: "Primal Fang",
      value: 100,
      family: ReagentFamily.FANG,
      grade: ReagentGrade.PRIMAL,
      description: "Off a predator's jaw.",
      iconAsset: "assets/icons/items/primal_fang.png",
    ),
  ),
  SMALL_HORN(
    ReagentPartDefinition(
      name: "Small Horn",
      value: 2,
      family: ReagentFamily.HORN,
      grade: ReagentGrade.SMALL,
      description: "Off a heavy beast.",
      iconAsset: "assets/icons/items/small_horn.png",
    ),
  ),
  STURDY_HORN(
    ReagentPartDefinition(
      name: "Sturdy Horn",
      value: 5,
      family: ReagentFamily.HORN,
      grade: ReagentGrade.STURDY,
      description: "Off a heavy beast.",
      iconAsset: "assets/icons/items/sturdy_horn.png",
    ),
  ),
  THICK_HORN(
    ReagentPartDefinition(
      name: "Thick Horn",
      value: 12,
      family: ReagentFamily.HORN,
      grade: ReagentGrade.THICK,
      description: "Off a heavy beast.",
      iconAsset: "assets/icons/items/thick_horn.png",
    ),
  ),
  HEAVY_HORN(
    ReagentPartDefinition(
      name: "Heavy Horn",
      value: 25,
      family: ReagentFamily.HORN,
      grade: ReagentGrade.HEAVY,
      description: "Off a heavy beast.",
      iconAsset: "assets/icons/items/heavy_horn.png",
    ),
  ),
  ANCIENT_HORN(
    ReagentPartDefinition(
      name: "Ancient Horn",
      value: 50,
      family: ReagentFamily.HORN,
      grade: ReagentGrade.ANCIENT,
      description: "Off a heavy beast.",
      iconAsset: "assets/icons/items/ancient_horn.png",
    ),
  ),
  PRIMAL_HORN(
    ReagentPartDefinition(
      name: "Primal Horn",
      value: 100,
      family: ReagentFamily.HORN,
      grade: ReagentGrade.PRIMAL,
      description: "Off a heavy beast.",
      iconAsset: "assets/icons/items/primal_horn.png",
    ),
  ),
  SMALL_SHELL(
    ReagentPartDefinition(
      name: "Small Shell",
      value: 2,
      family: ReagentFamily.SHELL,
      grade: ReagentGrade.SMALL,
      description: "Off anything that wears its armour, or out of the water.",
      iconAsset: "assets/icons/items/small_shell.png",
    ),
  ),
  STURDY_SHELL(
    ReagentPartDefinition(
      name: "Sturdy Shell",
      value: 5,
      family: ReagentFamily.SHELL,
      grade: ReagentGrade.STURDY,
      description: "Off anything that wears its armour, or out of the water.",
      iconAsset: "assets/icons/items/sturdy_shell.png",
    ),
  ),
  THICK_SHELL(
    ReagentPartDefinition(
      name: "Thick Shell",
      value: 12,
      family: ReagentFamily.SHELL,
      grade: ReagentGrade.THICK,
      description: "Off anything that wears its armour, or out of the water.",
      iconAsset: "assets/icons/items/thick_shell.png",
    ),
  ),
  HEAVY_SHELL(
    ReagentPartDefinition(
      name: "Heavy Shell",
      value: 25,
      family: ReagentFamily.SHELL,
      grade: ReagentGrade.HEAVY,
      description: "Off anything that wears its armour, or out of the water.",
      iconAsset: "assets/icons/items/heavy_shell.png",
    ),
  ),
  ANCIENT_SHELL(
    ReagentPartDefinition(
      name: "Ancient Shell",
      value: 50,
      family: ReagentFamily.SHELL,
      grade: ReagentGrade.ANCIENT,
      description: "Off anything that wears its armour, or out of the water.",
      iconAsset: "assets/icons/items/ancient_shell.png",
    ),
  ),
  PRIMAL_SHELL(
    ReagentPartDefinition(
      name: "Primal Shell",
      value: 100,
      family: ReagentFamily.SHELL,
      grade: ReagentGrade.PRIMAL,
      description: "Off anything that wears its armour, or out of the water.",
      iconAsset: "assets/icons/items/primal_shell.png",
    ),
  ),
  SMALL_VENOM(
    ReagentPartDefinition(
      name: "Small Venom",
      value: 2,
      family: ReagentFamily.VENOM,
      grade: ReagentGrade.SMALL,
      description: "Milked from something that bites.",
      iconAsset: "assets/icons/items/small_venom.png",
    ),
  ),
  STURDY_VENOM(
    ReagentPartDefinition(
      name: "Sturdy Venom",
      value: 5,
      family: ReagentFamily.VENOM,
      grade: ReagentGrade.STURDY,
      description: "Milked from something that bites.",
      iconAsset: "assets/icons/items/sturdy_venom.png",
    ),
  ),
  THICK_VENOM(
    ReagentPartDefinition(
      name: "Thick Venom",
      value: 12,
      family: ReagentFamily.VENOM,
      grade: ReagentGrade.THICK,
      description: "Milked from something that bites.",
      iconAsset: "assets/icons/items/thick_venom.png",
    ),
  ),
  HEAVY_VENOM(
    ReagentPartDefinition(
      name: "Heavy Venom",
      value: 25,
      family: ReagentFamily.VENOM,
      grade: ReagentGrade.HEAVY,
      description: "Milked from something that bites.",
      iconAsset: "assets/icons/items/heavy_venom.png",
    ),
  ),
  ANCIENT_VENOM(
    ReagentPartDefinition(
      name: "Ancient Venom",
      value: 50,
      family: ReagentFamily.VENOM,
      grade: ReagentGrade.ANCIENT,
      description: "Milked from something that bites.",
      iconAsset: "assets/icons/items/ancient_venom.png",
    ),
  ),
  PRIMAL_VENOM(
    ReagentPartDefinition(
      name: "Primal Venom",
      value: 100,
      family: ReagentFamily.VENOM,
      grade: ReagentGrade.PRIMAL,
      description: "Milked from something that bites.",
      iconAsset: "assets/icons/items/primal_venom.png",
    ),
  ),
  SMALL_ICHOR(
    ReagentPartDefinition(
      name: "Small Ichor",
      value: 2,
      family: ReagentFamily.ICHOR,
      grade: ReagentGrade.SMALL,
      description:
          "What leaks out of the strange ones: slimes, spirits, the dead.",
      iconAsset: "assets/icons/items/small_ichor.png",
    ),
  ),
  STURDY_ICHOR(
    ReagentPartDefinition(
      name: "Sturdy Ichor",
      value: 5,
      family: ReagentFamily.ICHOR,
      grade: ReagentGrade.STURDY,
      description:
          "What leaks out of the strange ones: slimes, spirits, the dead.",
      iconAsset: "assets/icons/items/sturdy_ichor.png",
    ),
  ),
  THICK_ICHOR(
    ReagentPartDefinition(
      name: "Thick Ichor",
      value: 12,
      family: ReagentFamily.ICHOR,
      grade: ReagentGrade.THICK,
      description:
          "What leaks out of the strange ones: slimes, spirits, the dead.",
      iconAsset: "assets/icons/items/thick_ichor.png",
    ),
  ),
  HEAVY_ICHOR(
    ReagentPartDefinition(
      name: "Heavy Ichor",
      value: 25,
      family: ReagentFamily.ICHOR,
      grade: ReagentGrade.HEAVY,
      description:
          "What leaks out of the strange ones: slimes, spirits, the dead.",
      iconAsset: "assets/icons/items/heavy_ichor.png",
    ),
  ),
  ANCIENT_ICHOR(
    ReagentPartDefinition(
      name: "Ancient Ichor",
      value: 50,
      family: ReagentFamily.ICHOR,
      grade: ReagentGrade.ANCIENT,
      description:
          "What leaks out of the strange ones: slimes, spirits, the dead.",
      iconAsset: "assets/icons/items/ancient_ichor.png",
    ),
  ),
  PRIMAL_ICHOR(
    ReagentPartDefinition(
      name: "Primal Ichor",
      value: 100,
      family: ReagentFamily.ICHOR,
      grade: ReagentGrade.PRIMAL,
      description:
          "What leaks out of the strange ones: slimes, spirits, the dead.",
      iconAsset: "assets/icons/items/primal_ichor.png",
    ),
  ),

  // The old specific reagents, from before the families. Nothing drops
  // them now and no recipe takes them, save the crafting potions' few;
  // they stay so saves load.
  // What a herb is brewed *with*, alchemy level ascending. A herb sets
  // what a potion is; the reagent it is paired with sets which stat the
  // potion moves. Iron ore doubles as one and stays in ORES.
  RAT_TAIL(
    ItemDefinition(
      name: "Rat Tail",
      value: 8,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/rat_tail.png",
    ),
  ),
  FEATHER(
    ItemDefinition(
      name: "Feather",
      value: 1,
      iconAsset: "assets/icons/items/small_feather.png",
    ),
  ),
  SCALE(
    ItemDefinition(
      name: "Scale",
      value: 4,
      iconAsset: "assets/icons/items/scale.png",
    ),
  ),
  SILK(
    ItemDefinition(
      name: "Silk",
      value: 8,
      iconAsset: "assets/icons/items/silk.png",
    ),
  ),
  FANG(
    ItemDefinition(
      name: "Fang",
      value: 6,
      iconAsset: "assets/icons/items/fang.png",
    ),
  ),
  CLAW(
    ItemDefinition(
      name: "Claw",
      value: 6,
      iconAsset: "assets/icons/items/claw.png",
    ),
  ),
  WOLF_CLAW(
    ItemDefinition(
      name: "Wolf Claw",
      value: 63,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/wolf_claw.png",
    ),
  ),
  BEAR_CLAW(
    ItemDefinition(
      name: "Bear Claw",
      value: 63,
      quality: Rarity.JUNK,
      iconAsset: "assets/icons/items/bear_claw.png",
    ),
  ),
  VENOM(
    ItemDefinition(
      name: "Venom",
      value: 10,
      iconAsset: "assets/icons/items/venom.png",
    ),
  ),
  ROTTEN_FLESH(
    ItemDefinition(
      name: "Rotten Flesh",
      value: 3,
      quality: Rarity.JUNK,
      description: "Past saving. Dropped by the dark forest's dead.",
      iconAsset: "assets/icons/items/rotten_flesh.png",
    ),
  ),
  GRAVE_MOSS(
    ItemDefinition(
      name: "Grave Moss",
      value: 432,
      quality: Rarity.JUNK,
      description: "Pale moss that only grows where something was buried.",
      iconAsset: "assets/icons/items/grave_moss.png",
    ),
  ),
  BAT_WING(
    ItemDefinition(
      name: "Bat Wing",
      value: 102,
      quality: Rarity.JUNK,
      description: "A leathery wing, still twitching.",
      iconAsset: "assets/icons/items/bat_wing.png",
    ),
  ),
  BAT_FANG(
    ItemDefinition(
      name: "Bat Fang",
      value: 7,
      description: "A needle-thin fang from a mine bat.",
      iconAsset: "assets/icons/items/small_fang.png",
    ),
  ),
  SLIME_OOZE(
    ItemDefinition(
      name: "Slime Ooze",
      value: 4,
      description: "Thick, cold and faintly sweet. It clings to everything.",
      iconAsset: "assets/icons/items/sturdy_ichor.png",
    ),
  ),
  SLIME_CORE(
    ItemDefinition(
      name: "Slime Core",
      value: 60,
      description: "The dense heart of a slime. Alchemists prize it.",
      iconAsset: "assets/icons/items/small_ichor.png",
    ),
  ),
  RED_CAP_MUSHROOM(
    ItemDefinition(
      name: "Red Cap Mushroom",
      value: 165,
      quality: Rarity.JUNK,
      description: "Bright, spotted and best left uneaten.",
      iconAsset: "assets/icons/items/red_cap_mushroom.png",
    ),
  ),
  // the swamp's reagents: three from the marsh, one off its crows, and the
  // Murkjaw's fang, which nothing else drops
  LEECH(
    ItemDefinition(
      name: "Leech",
      value: 55,
      quality: Rarity.JUNK,
      description: "Fat and still wriggling. Draws out what ails you.",
      iconAsset: "assets/icons/items/leech.png",
    ),
  ),
  CROW_QUILL(
    ItemDefinition(
      name: "Crow Quill",
      value: 10,
      description: "A long black flight feather, stiff as a nib.",
      iconAsset: "assets/icons/items/thick_feather.png",
    ),
  ),
  MARSH_FROG(
    ItemDefinition(
      name: "Marsh Frog",
      value: 102,
      quality: Rarity.JUNK,
      description: "All leg and no sense. Kicks like a mule.",
      iconAsset: "assets/icons/items/marsh_frog.png",
    ),
  ),
  MURKJAW_FANG(
    ItemDefinition(
      name: "Murkjaw Fang",
      value: 40,
      description: "A yellowed, hooked tooth from something that waits.",
      iconAsset: "assets/icons/items/thick_fang.png",
    ),
  ),
  // the west-coast monster parts, by zone: Reedwater Vale, Mudmouth Delta,
  // Saltwind Coast. Meant as alchemy secondaries; no recipe uses them yet.
  TOAD_WART(
    ItemDefinition(
      name: "Toad Wart",
      value: 13,
      quality: Rarity.JUNK,
      description: "A lumpy nodule that weeps something bitter.",
      iconAsset: "assets/icons/items/toad_wart.png",
    ),
  ),
  STRIDER_LEG(
    ItemDefinition(
      name: "Strider Leg",
      value: 39,
      quality: Rarity.JUNK,
      description: "Long, hair-fine and impossibly light.",
      iconAsset: "assets/icons/items/strider_leg.png",
    ),
  ),
  // river boar · reedwater vale
  BRISTLE_TUFT(
    ItemDefinition(
      name: "Bristle Tuft",
      value: 13,
      quality: Rarity.JUNK,
      description: "Coarse boar hair, caked with river mud.",
      iconAsset: "assets/icons/items/bristle_tuft.png",
    ),
  ),
  CHIPPED_TUSK(
    ItemDefinition(
      name: "Chipped Tusk",
      value: 39,
      quality: Rarity.JUNK,
      description: "Yellowed ivory, broken off against a root.",
      iconAsset: "assets/icons/items/chipped_tusk.png",
    ),
  ),
  // minor water elemental · reedwater vale
  WATERLOGGED_REED(
    ItemDefinition(
      name: "Waterlogged Reed",
      value: 8,
      quality: Rarity.JUNK,
      description: "A bent reed stem, still dripping. It never dries.",
      iconAsset: "assets/icons/items/waterlogged_reed.png",
    ),
  ),
  TURTLE_SHELL(
    ItemDefinition(
      name: "Turtle Shell",
      value: 20,
      description: "Mossy on top, hard as iron underneath.",
      iconAsset: "assets/icons/items/sturdy_shell.png",
    ),
  ),
  CRAB_CLAW(
    ItemDefinition(
      name: "Crab Claw",
      value: 10,
      description: "It still snaps if you press the joint.",
      iconAsset: "assets/icons/items/heavy_shell.png",
    ),
  ),
  HIPPO_TUSK(
    ItemDefinition(
      name: "Hippo Tusk",
      value: 30,
      description: "A curved ivory blade worn smooth by river mud.",
      iconAsset: "assets/icons/items/sturdy_horn.png",
    ),
  ),
  CROCODILE_TOOTH(
    ItemDefinition(
      name: "Crocodile Tooth",
      value: 55,
      quality: Rarity.JUNK,
      description: "One of many. It grows another.",
      iconAsset: "assets/icons/items/crocodile_tooth.png",
    ),
  ),
  SERPENT_FANG(
    ItemDefinition(
      name: "Serpent Fang",
      value: 165,
      quality: Rarity.JUNK,
      description: "As long as a dagger, and salt-white.",
      iconAsset: "assets/icons/items/serpent_fang.png",
    ),
  ),
  // Stormgrass Prairie's reagents, one off each of its monsters: the
  // greater potions' second halves
  ORC_TUSK(
    ItemDefinition(
      name: "Orc Tusk",
      value: 20,
      description: "A chipped yellow tusk, filed to a point.",
      iconAsset: "assets/icons/items/thick_horn.png",
    ),
  ),
  SNAKESKIN(
    ItemDefinition(
      name: "Snakeskin",
      value: 18,
      description: "A shed rattlesnake skin, dry and diamond-patterned.",
      iconAsset: "assets/icons/items/small_shell.png",
    ),
  ),
  VENOM_GLAND(
    ItemDefinition(
      name: "Venom Gland",
      value: 22,
      description: "A rattlesnake's venom sac. Handle it by the edges.",
      iconAsset: "assets/icons/items/venom_gland.png",
    ),
  ),
  CENTAUR_HOOF(
    ItemDefinition(
      name: "Centaur Hoof",
      value: 267,
      quality: Rarity.JUNK,
      description: "A worn hoof, still shod in iron.",
      iconAsset: "assets/icons/items/centaur_hoof.png",
    ),
  ),
  WIND_MOTE(
    ItemDefinition(
      name: "Wind Mote",
      value: 89,
      quality: Rarity.JUNK,
      description: "A speck of grit that will not stop spinning.",
      iconAsset: "assets/icons/items/wind_mote.png",
    ),
  ),
  SABERTOOTH_FANG(
    ItemDefinition(
      name: "Sabertooth Fang",
      value: 40,
      description: "A curved fang as long as a dagger.",
      iconAsset: "assets/icons/items/heavy_fang.png",
    ),
  ),
  // a legacy hide (see LEGACY HIDES); still held for fletching to come
  SABERTOOTH_PELT(
    ItemDefinition(
      name: "Sabertooth Pelt",
      value: 30,
      description: "A tawny pelt the color of dry grass.",
      iconAsset: "assets/icons/items/sabertooth_pelt.png",
    ),
  ),
  BOWSTRING_SINEW(
    ItemDefinition(
      name: "Bowstring Sinew",
      value: 15,
      description: "Twisted sinew off a centaur's bow, still taut.",
      iconAsset: "assets/icons/items/bowstring_sinew.png",
    ),
  ),

  // the waters' alchemy reagents, one per fishing spot, pulled up now and
  // then in place of nothing and lining that water's sunken cache. The
  // marsh has none of its own here: its leech and frog come up as catches
  LILY_PAD(
    ItemDefinition(
      name: "Lily Pad",
      value: 6,
      description: "Broad, waxy and cool. Settles a cook's nerves.",
      iconAsset: "assets/icons/items/lily_pad.png",
    ),
  ),
  // the minor water elemental's signature: what is left when one comes apart
  MOTE_OF_WATER(
    ItemDefinition(
      name: "Mote of Water",
      value: 20,
      description: "A bead of river water that will not spill.",
      iconAsset: "assets/icons/items/mote_of_water.png",
    ),
  ),
  CREEK_MOSS(
    ItemDefinition(
      name: "Creek Moss",
      value: 102,
      quality: Rarity.JUNK,
      description: "A green fist of it, torn off a streambed stone.",
      iconAsset: "assets/icons/items/creek_moss.png",
    ),
  ),
  FRESHWATER_MUSSEL(
    ItemDefinition(
      name: "Freshwater Mussel",
      value: 20,
      description: "Clamped shut on whatever it found.",
      iconAsset: "assets/icons/items/freshwater_mussel.png",
    ),
  ),
  DUCKWEED(
    ItemDefinition(
      name: "Duckweed",
      value: 34,
      quality: Rarity.JUNK,
      description: "A dripping mat of tiny leaves, thick as felt.",
      iconAsset: "assets/icons/items/duckweed.png",
    ),
  ),
  LAKE_SPONGE(
    ItemDefinition(
      name: "Lake Sponge",
      value: 699,
      quality: Rarity.JUNK,
      description: "Soft, pale and full of cold deep water.",
      iconAsset: "assets/icons/items/lake_sponge.png",
    ),
  ),
  SEA_KELP(
    ItemDefinition(
      name: "Sea Kelp",
      value: 89,
      quality: Rarity.JUNK,
      description: "A long ribbon of brown kelp, slick with salt.",
      iconAsset: "assets/icons/items/sea_kelp.png",
    ),
  ),

  // ── FIRE REAGENTS ───────────────────────────────────────────────
  // FireReagentDefinition, firemaking level ascending. Woodcutting's side
  // drops: three off the tree, four off the oak, and all seven off every
  // tree above them. Laid into a bonfire, each picks the stat it buffs
  // (see firemaking_recipes).
  DRY_TWIGS(
    FireReagentDefinition(
      name: "Dry Twigs",
      value: 2,
      stat: SkillId.STAMINA,
      levelRequirement: 5,
      description: "Snaps clean and catches fast. Keeps you going.",
      iconAsset: "assets/icons/items/dry_twigs.png",
    ),
  ),
  TREE_BARK(
    FireReagentDefinition(
      name: "Tree Bark",
      value: 2,
      stat: SkillId.DEFENCE,
      levelRequirement: 5,
      description: "A curl of rough bark that burns slow and steady.",
      iconAsset: "assets/icons/items/tree_bark.png",
    ),
  ),
  PINE_RESIN(
    FireReagentDefinition(
      name: "Pine Resin",
      value: 2,
      stat: SkillId.RECOVERY,
      levelRequirement: 8,
      description: "Sticky and fragrant. The smoke clears the head.",
      iconAsset: "assets/icons/items/pine_resin.png",
    ),
  ),
  ACORN(
    FireReagentDefinition(
      name: "Acorn",
      value: 2,
      stat: SkillId.STRENGTH,
      levelRequirement: 8,
      description: "Pops in the heat with a crack like a knuckle.",
      iconAsset: "assets/icons/items/acorn.png",
    ),
  ),
  OAK_GALL(
    FireReagentDefinition(
      name: "Oak Gall",
      value: 2,
      stat: SkillId.ATTACK,
      levelRequirement: 8,
      description:
          "A hard little knot from an oak twig. Burns bitter and sharp.",
      iconAsset: "assets/icons/items/oak_gall.png",
    ),
  ),
  DRY_LEAVES(
    FireReagentDefinition(
      name: "Dry Leaves",
      value: 2,
      stat: SkillId.SPEED,
      levelRequirement: 13,
      description: "A crisp handful that flares up in a rush.",
      iconAsset: "assets/icons/items/dry_leaves.png",
    ),
  ),
  OAK_SAP(
    FireReagentDefinition(
      name: "Oak Sap",
      value: 2,
      stat: SkillId.HITPOINTS,
      levelRequirement: 13,
      description: "Thick, dark sap that hisses and warms the blood.",
      iconAsset: "assets/icons/items/oak_sap.png",
    ),
  ),

  // the waters' fire reagents, one per fishing spot. Every wood reagent
  // already holds a combat stat, so these buff the skills instead, on the
  // Fibonacci rungs past the oak's 13
  CATTAIL_FLUFF(
    FireReagentDefinition(
      name: "Cattail Fluff",
      value: 4,
      stat: SkillId.FISHING,
      levelRequirement: 21,
      description:
          "Burst seed-heads that catch in a breath. The smoke smells of the pond.",
      iconAsset: "assets/icons/items/cattail_fluff.png",
    ),
  ),
  DRIED_REEDS(
    FireReagentDefinition(
      name: "Dried Reeds",
      value: 4,
      stat: SkillId.COOKING,
      levelRequirement: 21,
      description: "A bundle of creek reeds, dry enough to crackle.",
      iconAsset: "assets/icons/items/dried_reeds.png",
    ),
  ),
  RIVER_DRIFTWOOD(
    FireReagentDefinition(
      name: "River Driftwood",
      value: 8,
      stat: SkillId.WOODCUTTING,
      levelRequirement: 34,
      description: "Grey and smooth, worn bare by the current.",
      iconAsset: "assets/icons/items/river_driftwood.png",
    ),
  ),
  PEAT_CLOD(
    FireReagentDefinition(
      name: "Peat Clod",
      value: 8,
      stat: SkillId.HERBALISM,
      levelRequirement: 34,
      description: "Dense black bog earth that smoulders for hours.",
      iconAsset: "assets/icons/items/peat_clod.png",
    ),
  ),
  DRIED_RUSHES(
    FireReagentDefinition(
      name: "Dried Rushes",
      value: 14,
      stat: SkillId.MINING,
      levelRequirement: 55,
      description: "Stiff lake rushes that burn hot and fast.",
      iconAsset: "assets/icons/items/dried_rushes.png",
    ),
  ),
  BONE_CORAL(
    FireReagentDefinition(
      name: "Bleached Bone Coral",
      value: 20,
      stat: SkillId.ALCHEMY,
      levelRequirement: 55,
      description: "Chalk-white and brittle. Its smoke burns blue.",
      iconAsset: "assets/icons/items/bone_coral.png",
    ),
  ),
  AMBERGRIS(
    FireReagentDefinition(
      name: "Ambergris",
      value: 40,
      stat: SkillId.EXPLORATION,
      levelRequirement: 89,
      description:
          "A waxy grey lump from the deep. Its smoke carries a long way.",
      iconAsset: "assets/icons/items/ambergris.png",
    ),
  ),

  // ── BIRD'S NESTS ────────────────────────────────────────────────
  // Woodcutting's treasure chests, tree tier ascending. Opened from the
  // bag; what is inside is birdsNestRolls in drop_tables.dart. One nest a
  // tier of Woodcutter's gear: small and woven off the low trees, sturdy
  // off the maple, gilded off the yew, enchanted off the magic tree.
  SMALL_BIRDS_NEST(
    ItemDefinition(
      name: "Small Bird's Nest",
      value: 20,
      description: "Knocked loose from a low branch. Something glints inside.",
      iconAsset: "assets/icons/items/small_birds_nest.png",
    ),
  ),
  WOVEN_BIRDS_NEST(
    ItemDefinition(
      name: "Woven Bird's Nest",
      value: 60,
      description: "Tightly woven and heavier than it looks.",
      iconAsset: "assets/icons/items/woven_birds_nest.png",
    ),
  ),
  STURDY_BIRDS_NEST(
    ItemDefinition(
      name: "Sturdy Bird's Nest",
      value: 150,
      description: "Built of maple twigs to last a dozen springs.",
      iconAsset: "assets/icons/items/sturdy_birds_nest.png",
    ),
  ),
  GILDED_BIRDS_NEST(
    ItemDefinition(
      name: "Gilded Bird's Nest",
      value: 400,
      description: "Some magpie has lined it with gold thread.",
      iconAsset: "assets/icons/items/gilded_birds_nest.png",
    ),
  ),
  ENCHANTED_BIRDS_NEST(
    ItemDefinition(
      name: "Enchanted Bird's Nest",
      value: 1000,
      description: "It hums softly, and the eggs inside never hatch.",
      iconAsset: "assets/icons/items/enchanted_birds_nest.png",
    ),
  ),

  // ── GEODES ──────────────────────────────────────────────────────
  // Mining's treasure chests, opened from the bag like a bird's nest. A
  // geode's quality is the tier of the vein it came out of, copper to
  // adamantite, and sets what is inside: the Miner's set of the matching
  // tier, and a gem from a richer table the higher it goes. Contents are
  // geodeRolls in drop_tables.dart.
  DULL_GEODE(
    ItemDefinition(
      name: "Dull Geode",
      value: 25,
      quality: Rarity.COMMON,
      description: "Plain grey stone. It rattles when shaken.",
      iconAsset: "assets/icons/items/dull_geode.png",
    ),
  ),
  BANDED_GEODE(
    ItemDefinition(
      name: "Banded Geode",
      value: 70,
      quality: Rarity.UNCOMMON,
      description: "Ringed with bands of iron-red mineral.",
      iconAsset: "assets/icons/items/banded_geode.png",
    ),
  ),
  CRYSTAL_GEODE(
    ItemDefinition(
      name: "Crystal Geode",
      value: 160,
      quality: Rarity.RARE,
      description: "A hairline crack shows a lining of glittering crystal.",
      iconAsset: "assets/icons/items/crystal_geode.png",
    ),
  ),
  PRISMATIC_GEODE(
    ItemDefinition(
      name: "Prismatic Geode",
      value: 400,
      quality: Rarity.EPIC,
      description: "Throws a small rainbow wherever the light touches it.",
      iconAsset: "assets/icons/items/prismatic_geode.png",
    ),
  ),
  RADIANT_GEODE(
    ItemDefinition(
      name: "Radiant Geode",
      value: 1000,
      quality: Rarity.LEGENDARY,
      description: "Warm to the touch, and faintly glowing.",
      iconAsset: "assets/icons/items/radiant_geode.png",
    ),
  ),

  // ── SUNKEN CACHES ───────────────────────────────────────────────
  // Fishing's treasure chests, opened from the bag like a geode. One per
  // body of water, its quality the water's tier: inside are that water's
  // own reagents, its cooked fish, a fishing potion, now and then a
  // scouting map of the zone it lies in, and a long shot at the Fisher's
  // set of the matching tier. Contents are sunkenCacheRolls in
  // drop_tables.dart.
  POND_CACHE(
    ItemDefinition(
      name: "Silted Tackle Box",
      value: 20,
      quality: Rarity.COMMON,
      description: "Someone's lost tackle box, clogged with pond silt.",
      iconAsset: "assets/icons/items/pond_cache.png",
    ),
  ),
  CREEK_CACHE(
    ItemDefinition(
      name: "Mossy Creek Cache",
      value: 30,
      quality: Rarity.COMMON,
      description: "A little tin box, green with moss, wedged under a stone.",
      iconAsset: "assets/icons/items/creek_cache.png",
    ),
  ),
  // the Delta Channels' cache: brackish water between the creek and the river
  DELTA_CACHE(
    ItemDefinition(
      name: "Tide-Wrack Cache",
      value: 50,
      quality: Rarity.COMMON,
      description: "A salt-scoured crate, tangled in reeds and delta silt.",
      // shares the river cache's art until its own is drawn
      iconAsset: "assets/icons/items/river_cache.png",
    ),
  ),
  RIVER_CACHE(
    ItemDefinition(
      name: "Rusted River Cache",
      value: 70,
      quality: Rarity.UNCOMMON,
      description: "A rusted lockbox the current rolled downstream.",
      iconAsset: "assets/icons/items/river_cache.png",
    ),
  ),
  MARSH_CACHE(
    ItemDefinition(
      name: "Bog-Sunk Cache",
      value: 80,
      quality: Rarity.UNCOMMON,
      description: "Black with peat and heavier than it should be.",
      iconAsset: "assets/icons/items/marsh_cache.png",
    ),
  ),
  SMALL_LAKE_CACHE(
    ItemDefinition(
      name: "Silt-Crusted Chest",
      value: 160,
      quality: Rarity.RARE,
      description: "A small chest, crusted shut with lake silt.",
      iconAsset: "assets/icons/items/small_lake_cache.png",
    ),
  ),
  LAKE_CACHE(
    ItemDefinition(
      name: "Waterlogged Strongbox",
      value: 400,
      quality: Rarity.EPIC,
      description: "Iron-banded and swollen with lake water.",
      iconAsset: "assets/icons/items/lake_cache.png",
    ),
  ),
  OCEAN_CACHE(
    ItemDefinition(
      name: "Barnacled Sea Chest",
      value: 1000,
      quality: Rarity.LEGENDARY,
      description: "Crusted in barnacles. Something rattles inside.",
      iconAsset: "assets/icons/items/ocean_cache.png",
    ),
  ),

  // ── POTIONS ─────────────────────────────────────────────────────
  // The ladder: PotionDefinition, tier then skill. One herb and one
  // creature-family part for +5/8/13/21/34/55 to one skill for three
  // minutes; the recipes are derived from these (alchemy_recipes.dart),
  // and design/ALCHEMY_POTIONS.md is the whole design. Drinking one is
  // PotionSystem's job. A restore-type potion is a FoodItemDefinition with
  // restoreSkill set.
  // Minor tier
  MINOR_SPEED_POTION(
    PotionDefinition(
      name: "Minor Speed Potion",
      value: 12,
      tier: PotionTier.MINOR,
      skill: SkillId.SPEED,
      description: "Meadowsweet and a small feather. Quickens every step.",
      iconAsset: "assets/icons/items/minor_speed_potion.png",
    ),
  ),
  MINOR_STAMINA_POTION(
    PotionDefinition(
      name: "Minor Stamina Potion",
      value: 25,
      tier: PotionTier.MINOR,
      skill: SkillId.STAMINA,
      description:
          "Meadowsweet and a small horn. Keeps the legs under you longer.",
      iconAsset: "assets/icons/items/minor_stamina_potion.png",
    ),
  ),
  MINOR_STRENGTH_POTION(
    PotionDefinition(
      name: "Minor Strength Potion",
      value: 45,
      tier: PotionTier.MINOR,
      skill: SkillId.STRENGTH,
      description:
          "Meadowsweet and a small fang. Puts weight behind every blow.",
      iconAsset: "assets/icons/items/minor_strength_potion.png",
    ),
  ),
  MINOR_RECOVERY_POTION(
    PotionDefinition(
      name: "Minor Recovery Potion",
      value: 30,
      tier: PotionTier.MINOR,
      skill: SkillId.RECOVERY,
      description:
          "Meadowsweet and a small venom. The breath comes back sooner.",
      iconAsset: "assets/icons/items/minor_recovery_potion.png",
    ),
  ),
  MINOR_EXPLORATION_POTION(
    PotionDefinition(
      name: "Minor Exploration Potion",
      value: 15,
      tier: PotionTier.MINOR,
      skill: SkillId.EXPLORATION,
      description:
          "Meadowsweet and a small ichor. Sharpens the eye for what is hidden.",
      iconAsset: "assets/icons/items/minor_exploration_potion.png",
    ),
  ),
  MINOR_DEFENCE_POTION(
    PotionDefinition(
      name: "Minor Defence Potion",
      value: 18,
      tier: PotionTier.MINOR,
      skill: SkillId.DEFENCE,
      description:
          "Bramblewort and a small shell. Hardens the skin against a blow.",
      iconAsset: "assets/icons/items/minor_defence_potion.png",
    ),
  ),
  MINOR_WOODCUTTING_POTION(
    PotionDefinition(
      name: "Minor Woodcutting Potion",
      value: 16,
      tier: PotionTier.MINOR,
      skill: SkillId.WOODCUTTING,
      description: "Bramblewort and a small fang. Steadies the axe.",
      iconAsset: "assets/icons/items/minor_woodcutting_potion.png",
    ),
  ),
  MINOR_FISHING_POTION(
    PotionDefinition(
      name: "Minor Fishing Potion",
      value: 12,
      tier: PotionTier.MINOR,
      skill: SkillId.FISHING,
      description: "Bramblewort and a small shell. The fish come to the line.",
      iconAsset: "assets/icons/items/minor_fishing_potion.png",
    ),
  ),
  MINOR_MINING_POTION(
    PotionDefinition(
      name: "Minor Mining Potion",
      value: 15,
      tier: PotionTier.MINOR,
      skill: SkillId.MINING,
      description: "Bramblewort and a small horn. Finds the seam in the rock.",
      iconAsset: "assets/icons/items/minor_mining_potion.png",
    ),
  ),
  MINOR_HERBALISM_POTION(
    PotionDefinition(
      name: "Minor Herbalism Potion",
      value: 15,
      tier: PotionTier.MINOR,
      skill: SkillId.HERBALISM,
      description:
          "Bramblewort and a small venom. Draws the eye to what grows.",
      iconAsset: "assets/icons/items/minor_herbalism_potion.png",
    ),
  ),
  // Regular tier
  SPEED_POTION(
    PotionDefinition(
      name: "Speed Potion",
      value: 80,
      tier: PotionTier.REGULAR,
      skill: SkillId.SPEED,
      description: "Reedmint and a sturdy feather. Quickens every step.",
      iconAsset: "assets/icons/items/speed_potion.png",
    ),
  ),
  STAMINA_POTION(
    PotionDefinition(
      name: "Stamina Potion",
      value: 95,
      tier: PotionTier.REGULAR,
      skill: SkillId.STAMINA,
      description:
          "Reedmint and a sturdy horn. Keeps the legs under you longer.",
      iconAsset: "assets/icons/items/stamina_potion.png",
    ),
  ),
  STRENGTH_POTION(
    PotionDefinition(
      name: "Strength Potion",
      value: 120,
      tier: PotionTier.REGULAR,
      skill: SkillId.STRENGTH,
      description: "Reedmint and a sturdy fang. Puts weight behind every blow.",
      iconAsset: "assets/icons/items/strength_potion.png",
    ),
  ),
  RECOVERY_POTION(
    PotionDefinition(
      name: "Recovery Potion",
      value: 90,
      tier: PotionTier.REGULAR,
      skill: SkillId.RECOVERY,
      description: "Reedmint and a sturdy venom. The breath comes back sooner.",
      iconAsset: "assets/icons/items/recovery_potion.png",
    ),
  ),
  EXPLORATION_POTION(
    PotionDefinition(
      name: "Exploration Potion",
      value: 60,
      tier: PotionTier.REGULAR,
      skill: SkillId.EXPLORATION,
      description:
          "Reedmint and a sturdy ichor. Sharpens the eye for what is hidden.",
      iconAsset: "assets/icons/items/exploration_potion.png",
    ),
  ),
  DEFENCE_POTION(
    PotionDefinition(
      name: "Defence Potion",
      value: 100,
      tier: PotionTier.REGULAR,
      skill: SkillId.DEFENCE,
      description:
          "Duskthorn and a sturdy shell. Hardens the skin against a blow.",
      iconAsset: "assets/icons/items/defence_potion.png",
    ),
  ),
  WOODCUTTING_POTION(
    PotionDefinition(
      name: "Woodcutting Potion",
      value: 60,
      tier: PotionTier.REGULAR,
      skill: SkillId.WOODCUTTING,
      description: "Duskthorn and a sturdy fang. Steadies the axe.",
      iconAsset: "assets/icons/items/woodcutting_potion.png",
    ),
  ),
  FISHING_POTION(
    PotionDefinition(
      name: "Fishing Potion",
      value: 90,
      tier: PotionTier.REGULAR,
      skill: SkillId.FISHING,
      description: "Duskthorn and a sturdy shell. The fish come to the line.",
      iconAsset: "assets/icons/items/fishing_potion.png",
    ),
  ),
  MINING_POTION(
    PotionDefinition(
      name: "Mining Potion",
      value: 60,
      tier: PotionTier.REGULAR,
      skill: SkillId.MINING,
      description: "Duskthorn and a sturdy horn. Finds the seam in the rock.",
      iconAsset: "assets/icons/items/mining_potion.png",
    ),
  ),
  HERBALISM_POTION(
    PotionDefinition(
      name: "Herbalism Potion",
      value: 60,
      tier: PotionTier.REGULAR,
      skill: SkillId.HERBALISM,
      description: "Duskthorn and a sturdy venom. Draws the eye to what grows.",
      iconAsset: "assets/icons/items/herbalism_potion.png",
    ),
  ),
  // Super tier
  SUPER_SPEED_POTION(
    PotionDefinition(
      name: "Super Speed Potion",
      value: 150,
      tier: PotionTier.SUPER,
      skill: SkillId.SPEED,
      description: "Silt lily and a thick feather. Quickens every step.",
      iconAsset: "assets/icons/items/super_speed_potion.png",
    ),
  ),
  SUPER_STAMINA_POTION(
    PotionDefinition(
      name: "Super Stamina Potion",
      value: 160,
      tier: PotionTier.SUPER,
      skill: SkillId.STAMINA,
      description:
          "Silt lily and a thick horn. Keeps the legs under you longer.",
      iconAsset: "assets/icons/items/super_stamina_potion.png",
    ),
  ),
  SUPER_STRENGTH_POTION(
    PotionDefinition(
      name: "Super Strength Potion",
      value: 190,
      tier: PotionTier.SUPER,
      skill: SkillId.STRENGTH,
      description: "Silt lily and a thick fang. Puts weight behind every blow.",
      iconAsset: "assets/icons/items/super_strength_potion.png",
    ),
  ),
  SUPER_RECOVERY_POTION(
    PotionDefinition(
      name: "Super Recovery Potion",
      value: 150,
      tier: PotionTier.SUPER,
      skill: SkillId.RECOVERY,
      description: "Silt lily and a thick venom. The breath comes back sooner.",
      iconAsset: "assets/icons/items/super_recovery_potion.png",
    ),
  ),
  EXPLORERS_POTION(
    PotionDefinition(
      name: "Explorer's Potion",
      value: 170,
      tier: PotionTier.SUPER,
      skill: SkillId.EXPLORATION,
      description:
          "Silt lily and a thick ichor. Sharpens the eye for what is hidden.",
      iconAsset: "assets/icons/items/explorers_potion.png",
    ),
  ),
  SUPER_DEFENCE_POTION(
    PotionDefinition(
      name: "Super Defence Potion",
      value: 160,
      tier: PotionTier.SUPER,
      skill: SkillId.DEFENCE,
      description:
          "Mirecap and a thick shell. Hardens the skin against a blow.",
      iconAsset: "assets/icons/items/super_defence_potion.png",
    ),
  ),
  WOODSMANS_POTION(
    PotionDefinition(
      name: "Woodsman's Potion",
      value: 150,
      tier: PotionTier.SUPER,
      skill: SkillId.WOODCUTTING,
      description: "Mirecap and a thick fang. Steadies the axe.",
      iconAsset: "assets/icons/items/woodsmans_potion.png",
    ),
  ),
  SUPER_FISHING_POTION(
    PotionDefinition(
      name: "Super Fishing Potion",
      value: 150,
      tier: PotionTier.SUPER,
      skill: SkillId.FISHING,
      description: "Mirecap and a thick shell. The fish come to the line.",
      iconAsset: "assets/icons/items/super_fishing_potion.png",
    ),
  ),
  PROSPECTORS_POTION(
    PotionDefinition(
      name: "Prospector's Potion",
      value: 150,
      tier: PotionTier.SUPER,
      skill: SkillId.MINING,
      description: "Mirecap and a thick horn. Finds the seam in the rock.",
      iconAsset: "assets/icons/items/prospectors_potion.png",
    ),
  ),
  FORAGERS_POTION(
    PotionDefinition(
      name: "Forager's Potion",
      value: 150,
      tier: PotionTier.SUPER,
      skill: SkillId.HERBALISM,
      description: "Mirecap and a thick venom. Draws the eye to what grows.",
      iconAsset: "assets/icons/items/foragers_potion.png",
    ),
  ),
  // Greater tier
  GREATER_SPEED_POTION(
    PotionDefinition(
      name: "Greater Speed Potion",
      value: 240,
      tier: PotionTier.GREATER,
      skill: SkillId.SPEED,
      description: "Saltwort and a heavy feather. Quickens every step.",
      iconAsset: "assets/icons/items/greater_speed_potion.png",
    ),
  ),
  GREATER_STAMINA_POTION(
    PotionDefinition(
      name: "Greater Stamina Potion",
      value: 250,
      tier: PotionTier.GREATER,
      skill: SkillId.STAMINA,
      description:
          "Saltwort and a heavy horn. Keeps the legs under you longer.",
      iconAsset: "assets/icons/items/greater_stamina_potion.png",
    ),
  ),
  GREATER_STRENGTH_POTION(
    PotionDefinition(
      name: "Greater Strength Potion",
      value: 300,
      tier: PotionTier.GREATER,
      skill: SkillId.STRENGTH,
      description: "Saltwort and a heavy fang. Puts weight behind every blow.",
      iconAsset: "assets/icons/items/greater_strength_potion.png",
    ),
  ),
  GREATER_RECOVERY_POTION(
    PotionDefinition(
      name: "Greater Recovery Potion",
      value: 240,
      tier: PotionTier.GREATER,
      skill: SkillId.RECOVERY,
      description: "Saltwort and a heavy venom. The breath comes back sooner.",
      iconAsset: "assets/icons/items/greater_recovery_potion.png",
    ),
  ),
  GREATER_EXPLORATION_POTION(
    PotionDefinition(
      name: "Greater Exploration Potion",
      value: 250,
      tier: PotionTier.GREATER,
      skill: SkillId.EXPLORATION,
      description:
          "Saltwort and a heavy ichor. Sharpens the eye for what is hidden.",
      iconAsset: "assets/icons/items/greater_exploration_potion.png",
    ),
  ),
  GREATER_DEFENCE_POTION(
    PotionDefinition(
      name: "Greater Defence Potion",
      value: 260,
      tier: PotionTier.GREATER,
      skill: SkillId.DEFENCE,
      description:
          "Bluestem and a heavy shell. Hardens the skin against a blow.",
      iconAsset: "assets/icons/items/greater_defence_potion.png",
    ),
  ),
  GREATER_WOODCUTTING_POTION(
    PotionDefinition(
      name: "Greater Woodcutting Potion",
      value: 250,
      tier: PotionTier.GREATER,
      skill: SkillId.WOODCUTTING,
      description: "Bluestem and a heavy fang. Steadies the axe.",
      iconAsset: "assets/icons/items/greater_woodcutting_potion.png",
    ),
  ),
  GREATER_FISHING_POTION(
    PotionDefinition(
      name: "Greater Fishing Potion",
      value: 260,
      tier: PotionTier.GREATER,
      skill: SkillId.FISHING,
      description: "Bluestem and a heavy shell. The fish come to the line.",
      iconAsset: "assets/icons/items/greater_fishing_potion.png",
    ),
  ),
  GREATER_MINING_POTION(
    PotionDefinition(
      name: "Greater Mining Potion",
      value: 250,
      tier: PotionTier.GREATER,
      skill: SkillId.MINING,
      description: "Bluestem and a heavy horn. Finds the seam in the rock.",
      iconAsset: "assets/icons/items/greater_mining_potion.png",
    ),
  ),
  GREATER_HERBALISM_POTION(
    PotionDefinition(
      name: "Greater Herbalism Potion",
      value: 250,
      tier: PotionTier.GREATER,
      skill: SkillId.HERBALISM,
      description: "Bluestem and a heavy venom. Draws the eye to what grows.",
      iconAsset: "assets/icons/items/greater_herbalism_potion.png",
    ),
  ),
  // Grand tier
  GRAND_SPEED_POTION(
    PotionDefinition(
      name: "Grand Speed Potion",
      value: 450,
      tier: PotionTier.GRAND,
      skill: SkillId.SPEED,
      description: "Glimmercap and a ancient feather. Quickens every step.",
      iconAsset: "assets/icons/items/grand_speed_potion.png",
    ),
  ),
  GRAND_STAMINA_POTION(
    PotionDefinition(
      name: "Grand Stamina Potion",
      value: 450,
      tier: PotionTier.GRAND,
      skill: SkillId.STAMINA,
      description:
          "Glimmercap and a ancient horn. Keeps the legs under you longer.",
      iconAsset: "assets/icons/items/grand_stamina_potion.png",
    ),
  ),
  GRAND_STRENGTH_POTION(
    PotionDefinition(
      name: "Grand Strength Potion",
      value: 450,
      tier: PotionTier.GRAND,
      skill: SkillId.STRENGTH,
      description:
          "Glimmercap and a ancient fang. Puts weight behind every blow.",
      iconAsset: "assets/icons/items/grand_strength_potion.png",
    ),
  ),
  GRAND_RECOVERY_POTION(
    PotionDefinition(
      name: "Grand Recovery Potion",
      value: 450,
      tier: PotionTier.GRAND,
      skill: SkillId.RECOVERY,
      description:
          "Glimmercap and a ancient venom. The breath comes back sooner.",
      iconAsset: "assets/icons/items/grand_recovery_potion.png",
    ),
  ),
  GRAND_EXPLORATION_POTION(
    PotionDefinition(
      name: "Grand Exploration Potion",
      value: 450,
      tier: PotionTier.GRAND,
      skill: SkillId.EXPLORATION,
      description:
          "Glimmercap and a ancient ichor. Sharpens the eye for what is hidden.",
      iconAsset: "assets/icons/items/grand_exploration_potion.png",
    ),
  ),
  GRAND_DEFENCE_POTION(
    PotionDefinition(
      name: "Grand Defence Potion",
      value: 450,
      tier: PotionTier.GRAND,
      skill: SkillId.DEFENCE,
      description:
          "Bloodroot and a ancient shell. Hardens the skin against a blow.",
      iconAsset: "assets/icons/items/grand_defence_potion.png",
    ),
  ),
  GRAND_WOODCUTTING_POTION(
    PotionDefinition(
      name: "Grand Woodcutting Potion",
      value: 450,
      tier: PotionTier.GRAND,
      skill: SkillId.WOODCUTTING,
      description: "Bloodroot and a ancient fang. Steadies the axe.",
      iconAsset: "assets/icons/items/grand_woodcutting_potion.png",
    ),
  ),
  GRAND_FISHING_POTION(
    PotionDefinition(
      name: "Grand Fishing Potion",
      value: 450,
      tier: PotionTier.GRAND,
      skill: SkillId.FISHING,
      description: "Bloodroot and a ancient shell. The fish come to the line.",
      iconAsset: "assets/icons/items/grand_fishing_potion.png",
    ),
  ),
  GRAND_MINING_POTION(
    PotionDefinition(
      name: "Grand Mining Potion",
      value: 450,
      tier: PotionTier.GRAND,
      skill: SkillId.MINING,
      description: "Bloodroot and a ancient horn. Finds the seam in the rock.",
      iconAsset: "assets/icons/items/grand_mining_potion.png",
    ),
  ),
  GRAND_HERBALISM_POTION(
    PotionDefinition(
      name: "Grand Herbalism Potion",
      value: 450,
      tier: PotionTier.GRAND,
      skill: SkillId.HERBALISM,
      description:
          "Bloodroot and a ancient venom. Draws the eye to what grows.",
      iconAsset: "assets/icons/items/grand_herbalism_potion.png",
    ),
  ),
  // Supreme tier
  SUPREME_SPEED_POTION(
    PotionDefinition(
      name: "Supreme Speed Potion",
      value: 800,
      tier: PotionTier.SUPREME,
      skill: SkillId.SPEED,
      description: "Frostbloom and a primal feather. Quickens every step.",
      iconAsset: "assets/icons/items/supreme_speed_potion.png",
    ),
  ),
  SUPREME_STAMINA_POTION(
    PotionDefinition(
      name: "Supreme Stamina Potion",
      value: 800,
      tier: PotionTier.SUPREME,
      skill: SkillId.STAMINA,
      description:
          "Frostbloom and a primal horn. Keeps the legs under you longer.",
      iconAsset: "assets/icons/items/supreme_stamina_potion.png",
    ),
  ),
  SUPREME_STRENGTH_POTION(
    PotionDefinition(
      name: "Supreme Strength Potion",
      value: 800,
      tier: PotionTier.SUPREME,
      skill: SkillId.STRENGTH,
      description:
          "Frostbloom and a primal fang. Puts weight behind every blow.",
      iconAsset: "assets/icons/items/supreme_strength_potion.png",
    ),
  ),
  SUPREME_RECOVERY_POTION(
    PotionDefinition(
      name: "Supreme Recovery Potion",
      value: 800,
      tier: PotionTier.SUPREME,
      skill: SkillId.RECOVERY,
      description:
          "Frostbloom and a primal venom. The breath comes back sooner.",
      iconAsset: "assets/icons/items/supreme_recovery_potion.png",
    ),
  ),
  SUPREME_EXPLORATION_POTION(
    PotionDefinition(
      name: "Supreme Exploration Potion",
      value: 800,
      tier: PotionTier.SUPREME,
      skill: SkillId.EXPLORATION,
      description:
          "Frostbloom and a primal ichor. Sharpens the eye for what is hidden.",
      iconAsset: "assets/icons/items/supreme_exploration_potion.png",
    ),
  ),
  SUPREME_DEFENCE_POTION(
    PotionDefinition(
      name: "Supreme Defence Potion",
      value: 800,
      tier: PotionTier.SUPREME,
      skill: SkillId.DEFENCE,
      description:
          "Emberroot and a primal shell. Hardens the skin against a blow.",
      iconAsset: "assets/icons/items/supreme_defence_potion.png",
    ),
  ),
  SUPREME_WOODCUTTING_POTION(
    PotionDefinition(
      name: "Supreme Woodcutting Potion",
      value: 800,
      tier: PotionTier.SUPREME,
      skill: SkillId.WOODCUTTING,
      description: "Emberroot and a primal fang. Steadies the axe.",
      iconAsset: "assets/icons/items/supreme_woodcutting_potion.png",
    ),
  ),
  SUPREME_FISHING_POTION(
    PotionDefinition(
      name: "Supreme Fishing Potion",
      value: 800,
      tier: PotionTier.SUPREME,
      skill: SkillId.FISHING,
      description: "Emberroot and a primal shell. The fish come to the line.",
      iconAsset: "assets/icons/items/supreme_fishing_potion.png",
    ),
  ),
  SUPREME_MINING_POTION(
    PotionDefinition(
      name: "Supreme Mining Potion",
      value: 800,
      tier: PotionTier.SUPREME,
      skill: SkillId.MINING,
      description: "Emberroot and a primal horn. Finds the seam in the rock.",
      iconAsset: "assets/icons/items/supreme_mining_potion.png",
    ),
  ),
  SUPREME_HERBALISM_POTION(
    PotionDefinition(
      name: "Supreme Herbalism Potion",
      value: 800,
      tier: PotionTier.SUPREME,
      skill: SkillId.HERBALISM,
      description: "Emberroot and a primal venom. Draws the eye to what grows.",
      iconAsset: "assets/icons/items/supreme_herbalism_potion.png",
    ),
  ),

  // Attack, every tier: ladder potions like the ones above
  ATTACK_POTION(
    PotionDefinition(
      name: "Attack Potion",
      value: 100,
      tier: PotionTier.REGULAR,
      skill: SkillId.ATTACK,
      description:
          "Duskthorn and a sturdy feather. Guides the hand to its mark.",
      iconAsset: "assets/icons/items/attack_potion.png",
    ),
  ),
  MINOR_ATTACK_POTION(
    PotionDefinition(
      name: "Minor Attack Potion",
      value: 18,
      tier: PotionTier.MINOR,
      skill: SkillId.ATTACK,
      description:
          "Bramblewort and a small feather. Guides the hand to its mark.",
      iconAsset: "assets/icons/items/minor_attack_potion.png",
    ),
  ),
  SUPER_ATTACK_POTION(
    PotionDefinition(
      name: "Super Attack Potion",
      value: 160,
      tier: PotionTier.SUPER,
      skill: SkillId.ATTACK,
      description:
          "Mirecap and a thick feather. Guides the hand to its mark.",
      iconAsset: "assets/icons/items/super_attack_potion.png",
    ),
  ),
  GREATER_ATTACK_POTION(
    PotionDefinition(
      name: "Greater Attack Potion",
      value: 260,
      tier: PotionTier.GREATER,
      skill: SkillId.ATTACK,
      description:
          "Bluestem and a heavy feather. Guides the hand to its mark.",
      iconAsset: "assets/icons/items/greater_attack_potion.png",
    ),
  ),
  GRAND_ATTACK_POTION(
    PotionDefinition(
      name: "Grand Attack Potion",
      value: 450,
      tier: PotionTier.GRAND,
      skill: SkillId.ATTACK,
      description:
          "Bloodroot and an ancient feather. Guides the hand to its mark.",
      iconAsset: "assets/icons/items/grand_attack_potion.png",
    ),
  ),
  SUPREME_ATTACK_POTION(
    PotionDefinition(
      name: "Supreme Attack Potion",
      value: 800,
      tier: PotionTier.SUPREME,
      skill: SkillId.ATTACK,
      description:
          "Emberroot and a primal feather. Guides the hand to its mark.",
      iconAsset: "assets/icons/items/supreme_attack_potion.png",
    ),
  ),

  // Off the ladder. The crafting potions keep hand-written recipes until
  // crafting potions get their own reagents (design/ALCHEMY_POTIONS.md,
  // "Held off").
  SMITHS_POTION(
    BuffItemDefinition(
      name: "Smith's Potion",
      value: 160,
      description: "Sweetgrass and a mithril bar. A steady hammer hand.",
      skillBonus: {SkillId.BLACKSMITHING: 13},
      duration: Duration(minutes: 3),
      iconAsset: "assets/icons/items/smiths_potion.png",
    ),
  ),
  ALCHEMISTS_POTION(
    BuffItemDefinition(
      name: "Alchemist's Potion",
      value: 160,
      description: "Sweetgrass and a venom gland. Measures by eye.",
      skillBonus: {SkillId.ALCHEMY: 13},
      duration: Duration(minutes: 3),
      iconAsset: "assets/icons/items/alchemists_potion.png",
    ),
  ),
  MINOR_COOKING_POTION(
    BuffItemDefinition(
      name: "Minor Cooking Potion",
      value: 14,
      skillBonus: {SkillId.COOKING: 5},
      duration: Duration(minutes: 3),
      description: "Guam and a lily pad. Burns a little less.",
      iconAsset: "assets/icons/items/minor_cooking_potion.png",
    ),
  ),
  COOKING_POTION(
    BuffItemDefinition(
      name: "Cooking Potion",
      value: 90,
      skillBonus: {SkillId.COOKING: 10},
      duration: Duration(minutes: 3),
      description: "Harralander and a mussel. A cook's steady hand.",
      iconAsset: "assets/icons/items/cooking_potion.png",
    ),
  ),

  // ── RAW FOOD · MEAT ─────────────────────────────────────────────
  // level ascending
  CHICKEN_MEAT(
    ItemDefinition(
      name: "Raw Chicken Meat",
      value: 2,
      iconAsset: "assets/icons/items/chicken_meat.png",
    ),
  ),
  COW_MEAT(
    ItemDefinition(
      name: "Raw Cow Meat",
      value: 1,
      iconAsset: "assets/icons/items/cow_meat.png",
      xpValue: 5,
    ),
  ),
  BEAR_RUMP(
    ItemDefinition(
      name: "Bear Rump",
      value: 2,
      iconAsset: "assets/icons/items/bear_rump.png",
    ),
  ),
  // the west-coast meats; nothing cooks them yet
  TOAD_LEGS(
    ItemDefinition(
      name: "Toad Legs",
      value: 3,
      iconAsset: "assets/icons/items/toad_legs.png",
    ),
  ),
  CRAB_MEAT(
    ItemDefinition(
      name: "Raw Crab Meat",
      value: 4,
      iconAsset: "assets/icons/items/crab_meat.png",
    ),
  ),
  TURTLE_MEAT(
    ItemDefinition(
      name: "Raw Turtle Meat",
      value: 5,
      iconAsset: "assets/icons/items/turtle_meat.png",
    ),
  ),
  HIPPO_RUMP(
    ItemDefinition(
      name: "Hippo Rump",
      value: 6,
      iconAsset: "assets/icons/items/hippo_rump.png",
    ),
  ),

  // ── RAW FOOD · TIERED MEAT ──────────────────────────────────────
  // one per MeatTier, the meat a beast on that tier drops
  // (LootClass.BEAST), tier ascending
  SCRAWNY_MEAT(
    ItemDefinition(
      name: "Raw Scrawny Meat",
      value: 2,
      iconAsset: "assets/icons/items/scrawny_meat.png",
    ),
  ),
  GAMEY_MEAT(
    ItemDefinition(
      name: "Raw Gamey Meat",
      value: 3,
      iconAsset: "assets/icons/items/gamey_meat.png",
    ),
  ),
  LEAN_MEAT(
    ItemDefinition(
      name: "Raw Lean Meat",
      value: 6,
      iconAsset: "assets/icons/items/lean_meat.png",
    ),
  ),
  MARBLED_MEAT(
    ItemDefinition(
      name: "Raw Marbled Meat",
      value: 12,
      iconAsset: "assets/icons/items/marbled_meat.png",
    ),
  ),
  HEARTY_MEAT(
    ItemDefinition(
      name: "Raw Hearty Meat",
      value: 18,
      iconAsset: "assets/icons/items/hearty_meat.png",
    ),
  ),
  PRIME_MEAT(
    ItemDefinition(
      name: "Raw Prime Meat",
      value: 25,
      iconAsset: "assets/icons/items/prime_meat.png",
    ),
  ),
  WILD_MEAT(
    ItemDefinition(
      name: "Raw Wild Meat",
      value: 35,
      iconAsset: "assets/icons/items/wild_meat.png",
    ),
  ),
  ANCIENT_MEAT(
    ItemDefinition(
      name: "Raw Ancient Meat",
      value: 50,
      iconAsset: "assets/icons/items/ancient_meat.png",
    ),
  ),
  PRIMAL_MEAT(
    ItemDefinition(
      name: "Raw Primal Meat",
      value: 75,
      iconAsset: "assets/icons/items/primal_meat.png",
    ),
  ),
  MYTHIC_MEAT(
    ItemDefinition(
      name: "Raw Mythic Meat",
      value: 100,
      iconAsset: "assets/icons/items/mythic_meat.png",
    ),
  ),

  // ── RAW FOOD · FISH ─────────────────────────────────────────────
  // fishing level ascending
  //
  // A fish's xp is about what one blacksmithing action pays at the level the
  // fish opens at - the tier's xp per bar, 3 at copper up to 17.5 at dragon -
  // so a cast and a smelt train at the same rate. Every fish a cast lands
  // pays it, overkill catches included.
  MINNOW(
    ItemDefinition(
      name: "Minnow",
      value: 1,
      iconAsset: "assets/icons/items/minnow.png",
      xpValue: 1.9,
    ),
  ),
  CARP(
    ItemDefinition(
      name: "Carp",
      value: 2,
      iconAsset: "assets/icons/items/carp.png",
      xpValue: 2.0,
    ),
  ),
  CRAYFISH(
    ItemDefinition(
      name: "Crayfish",
      value: 2,
      iconAsset: "assets/icons/items/crayfish.png",
      xpValue: 2.2,
    ),
  ),
  BLUEGILL(
    ItemDefinition(
      name: "Bluegill",
      value: 3,
      iconAsset: "assets/icons/items/bluegill.png",
      xpValue: 2.3,
    ),
  ),
  TROUT(
    ItemDefinition(
      name: "Trout",
      value: 5,
      iconAsset: "assets/icons/items/trout.png",
      xpValue: 2.4,
    ),
  ),
  PIKE(
    ItemDefinition(
      name: "Pike",
      value: 7,
      iconAsset: "assets/icons/items/pike.png",
      xpValue: 4.9,
    ),
  ),
  // the marsh's catch, the River's level-20 equivalent
  BOG_EEL(
    ItemDefinition(
      name: "Bog Eel",
      value: 7,
      iconAsset: "assets/icons/items/bog_eel.png",
      xpValue: 6.1,
    ),
  ),
  SALMON(
    ItemDefinition(
      name: "Salmon",
      value: 10,
      iconAsset: "assets/icons/items/salmon.png",
      xpValue: 5.0,
    ),
  ),
  CATFISH(
    ItemDefinition(
      name: "Catfish",
      value: 15,
      iconAsset: "assets/icons/items/catfish.png",
      xpValue: 8.3,
    ),
  ),
  BASS(
    ItemDefinition(
      name: "Bass",
      value: 20,
      iconAsset: "assets/icons/items/bass.png",
      xpValue: 8.7,
    ),
  ),
  WHITEFISH(
    ItemDefinition(
      name: "Whitefish",
      value: 25,
      iconAsset: "assets/icons/items/whitefish.png",
      xpValue: 12.7,
    ),
  ),
  STURGEON(
    ItemDefinition(
      name: "Sturgeon",
      value: 27,
      iconAsset: "assets/icons/items/sturgeon.png",
      xpValue: 13.2,
    ),
  ),
  TUNA(
    ItemDefinition(
      name: "Tuna",
      value: 30,
      iconAsset: "assets/icons/items/tuna.png",
      xpValue: 17.5,
    ),
  ),
  SWORDFISH(
    ItemDefinition(
      name: "Swordfish",
      value: 50,
      iconAsset: "assets/icons/items/swordfish.png",
      xpValue: 18.3,
    ),
  ),
  SHARK(
    ItemDefinition(
      name: "Shark",
      value: 100,
      iconAsset: "assets/icons/items/shark.png",
      xpValue: 19.0,
    ),
  ),

  // ── COOKED FOOD ─────────────────────────────────────────────────
  // same order as the raw counterpart above
  COOKED_CHICKEN(
    FoodItemDefinition(
      name: "Cooked Chicken",
      value: 4,
      restoreAmount: 4,
      xpValue: 10,
      iconAsset: "assets/icons/items/cooked_chicken.png",
    ),
  ),
  COOKED_BEEF(
    FoodItemDefinition(
      name: "Cooked Beef",
      value: 4,
      restoreAmount: 5,
      xpValue: 10,
      iconAsset: "assets/icons/items/cooked_beef.png",
    ),
  ),
  COOKED_MINNOW(
    FoodItemDefinition(
      name: "Cooked Minnow",
      value: 2,
      restoreAmount: 1,
      xpValue: 10,
      iconAsset: "assets/icons/items/cooked_minnow.png",
    ),
  ),
  COOKED_CARP(
    FoodItemDefinition(
      name: "Cooked Carp",
      value: 4,
      restoreAmount: 2,
      xpValue: 20,
      iconAsset: "assets/icons/items/cooked_carp.png",
    ),
  ),
  COOKED_CRAYFISH(
    FoodItemDefinition(
      name: "Cooked Crayfish",
      value: 5,
      restoreAmount: 3,
      xpValue: 25,
      iconAsset: "assets/icons/items/cooked_crayfish.png",
    ),
  ),
  COOKED_BLUEGILL(
    FoodItemDefinition(
      name: "Cooked Bluegill",
      value: 6,
      restoreAmount: 5,
      xpValue: 30,
      iconAsset: "assets/icons/items/cooked_bluegill.png",
    ),
  ),
  COOKED_TROUT(
    FoodItemDefinition(
      name: "Cooked Trout",
      value: 10,
      restoreAmount: 8,
      xpValue: 50,
      iconAsset: "assets/icons/items/cooked_trout.png",
    ),
  ),
  COOKED_PIKE(
    FoodItemDefinition(
      name: "Cooked Pike",
      value: 14,
      restoreAmount: 13,
      xpValue: 70,
      iconAsset: "assets/icons/items/cooked_pike.png",
    ),
  ),
  COOKED_BOG_EEL(
    FoodItemDefinition(
      name: "Cooked Bog Eel",
      value: 14,
      restoreAmount: 13,
      xpValue: 70,
      iconAsset: "assets/icons/items/cooked_bog_eel.png",
    ),
  ),
  COOKED_SALMON(
    FoodItemDefinition(
      name: "Cooked Salmon",
      value: 20,
      restoreAmount: 21,
      xpValue: 100,
      iconAsset: "assets/icons/items/cooked_salmon.png",
    ),
  ),
  COOKED_CATFISH(
    FoodItemDefinition(
      name: "Cooked Catfish",
      value: 30,
      restoreAmount: 34,
      xpValue: 150,
      iconAsset: "assets/icons/items/cooked_catfish.png",
    ),
  ),
  COOKED_BASS(
    FoodItemDefinition(
      name: "Cooked Bass",
      value: 40,
      restoreAmount: 55,
      xpValue: 200,
      iconAsset: "assets/icons/items/cooked_bass.png",
    ),
  ),
  COOKED_WHITEFISH(
    FoodItemDefinition(
      name: "Cooked Whitefish",
      value: 50,
      restoreAmount: 89,
      xpValue: 250,
      iconAsset: "assets/icons/items/cooked_whitefish.png",
    ),
  ),
  COOKED_STURGEON(
    FoodItemDefinition(
      name: "Cooked Sturgeon",
      value: 55,
      restoreAmount: 144,
      xpValue: 275,
      iconAsset: "assets/icons/items/cooked_sturgeon.png",
    ),
  ),
  COOKED_TUNA(
    FoodItemDefinition(
      name: "Cooked Tuna",
      value: 60,
      restoreAmount: 233,
      xpValue: 300,
      iconAsset: "assets/icons/items/cooked_tuna.png",
    ),
  ),
  COOKED_SWORDFISH(
    FoodItemDefinition(
      name: "Cooked Swordfish",
      value: 100,
      restoreAmount: 377,
      xpValue: 500,
      iconAsset: "assets/icons/items/cooked_swordfish.png",
    ),
  ),
  COOKED_SHARK(
    FoodItemDefinition(
      name: "Cooked Shark",
      value: 200,
      restoreAmount: 610,
      xpValue: 1000,
      iconAsset: "assets/icons/items/cooked_shark.png",
    ),
  ),

  // cooked species meats, same order as their raw entries
  COOKED_BEAR_RUMP(
    FoodItemDefinition(
      name: "Cooked Bear Rump",
      value: 10,
      restoreAmount: 13,
      xpValue: 60,
      iconAsset: "assets/icons/items/cooked_bear_rump.png",
    ),
  ),
  COOKED_TOAD_LEGS(
    FoodItemDefinition(
      name: "Cooked Toad Legs",
      value: 8,
      restoreAmount: 7,
      xpValue: 40,
      iconAsset: "assets/icons/items/cooked_toad_legs.png",
    ),
  ),
  COOKED_CRAB_MEAT(
    FoodItemDefinition(
      name: "Cooked Crab Meat",
      value: 10,
      restoreAmount: 12,
      xpValue: 60,
      iconAsset: "assets/icons/items/cooked_crab_meat.png",
    ),
  ),
  COOKED_TURTLE_MEAT(
    FoodItemDefinition(
      name: "Cooked Turtle Meat",
      value: 18,
      restoreAmount: 21,
      xpValue: 95,
      iconAsset: "assets/icons/items/cooked_turtle_meat.png",
    ),
  ),
  COOKED_HIPPO_RUMP(
    FoodItemDefinition(
      name: "Cooked Hippo Rump",
      value: 20,
      restoreAmount: 22,
      xpValue: 100,
      iconAsset: "assets/icons/items/cooked_hippo_rump.png",
    ),
  ),

  // cooked tiered meat, same order as the raw tiers
  COOKED_SCRAWNY_MEAT(
    FoodItemDefinition(
      name: "Cooked Scrawny Meat",
      value: 4,
      restoreAmount: 3,
      xpValue: 10,
      iconAsset: "assets/icons/items/cooked_scrawny_meat.png",
    ),
  ),
  COOKED_GAMEY_MEAT(
    FoodItemDefinition(
      name: "Cooked Gamey Meat",
      value: 6,
      restoreAmount: 5,
      xpValue: 20,
      iconAsset: "assets/icons/items/cooked_gamey_meat.png",
    ),
  ),
  COOKED_LEAN_MEAT(
    FoodItemDefinition(
      name: "Cooked Lean Meat",
      value: 15,
      restoreAmount: 13,
      xpValue: 75,
      iconAsset: "assets/icons/items/cooked_lean_meat.png",
    ),
  ),
  COOKED_MARBLED_MEAT(
    FoodItemDefinition(
      name: "Cooked Marbled Meat",
      value: 30,
      restoreAmount: 34,
      xpValue: 150,
      iconAsset: "assets/icons/items/cooked_marbled_meat.png",
    ),
  ),
  COOKED_HEARTY_MEAT(
    FoodItemDefinition(
      name: "Cooked Hearty Meat",
      value: 45,
      restoreAmount: 55,
      xpValue: 200,
      iconAsset: "assets/icons/items/cooked_hearty_meat.png",
    ),
  ),
  COOKED_PRIME_MEAT(
    FoodItemDefinition(
      name: "Cooked Prime Meat",
      value: 60,
      restoreAmount: 89,
      xpValue: 260,
      iconAsset: "assets/icons/items/cooked_prime_meat.png",
    ),
  ),
  COOKED_WILD_MEAT(
    FoodItemDefinition(
      name: "Cooked Wild Meat",
      value: 90,
      restoreAmount: 144,
      xpValue: 350,
      iconAsset: "assets/icons/items/cooked_wild_meat.png",
    ),
  ),
  COOKED_ANCIENT_MEAT(
    FoodItemDefinition(
      name: "Cooked Ancient Meat",
      value: 130,
      restoreAmount: 233,
      xpValue: 500,
      iconAsset: "assets/icons/items/cooked_ancient_meat.png",
    ),
  ),
  COOKED_PRIMAL_MEAT(
    FoodItemDefinition(
      name: "Cooked Primal Meat",
      value: 190,
      restoreAmount: 377,
      xpValue: 800,
      iconAsset: "assets/icons/items/cooked_primal_meat.png",
    ),
  ),
  COOKED_MYTHIC_MEAT(
    FoodItemDefinition(
      name: "Cooked Mythic Meat",
      value: 260,
      restoreAmount: 610,
      xpValue: 1100,
      iconAsset: "assets/icons/items/cooked_mythic_meat.png",
    ),
  ),

  // ── ENCHANTING MATERIALS ────────────────────────────────────────
  // tier ascending
  ENCHANTING_DUST(
    ItemDefinition(
      name: "Enchanting Dust",
      value: 1,
      description: "Disenchanted from common equipment.",
      iconAsset: "assets/icons/items/enchanting_dust.png",
    ),
  ),
  ENCHANTING_ESSENCE(
    ItemDefinition(
      name: "Enchanting Essence",
      value: 4,
      description: "Disenchanted from uncommon equipment.",
      iconAsset: "assets/icons/items/enchanting_essence.png",
    ),
  ),
  ENCHANTING_RUNE(
    ItemDefinition(
      name: "Enchanting Rune",
      value: 15,
      description: "Disenchanted from rare equipment.",
      iconAsset: "assets/icons/items/enchanting_rune.png",
    ),
  ),
  ENCHANTING_PRISM(
    ItemDefinition(
      name: "Enchanting Prism",
      value: 50,
      description: "Disenchanted from epic equipment.",
      iconAsset: "assets/icons/items/enchanting_prism.png",
    ),
  ),
  SOUL_SHARD(
    ItemDefinition(
      name: "Soul Shard",
      value: 200,
      description: "Disenchanted from legendary equipment.",
      iconAsset: "assets/icons/items/soul_shard.png",
    ),
  ),
  // Tempest's alone: never disenchanted, and it stands in for the two
  // prisms of a grand enchant
  STORM_SHARD(
    ItemDefinition(
      name: "Storm Shard",
      value: 150,
      description: "A sliver of lightning, caught and gone glassy.",
      iconAsset: "assets/icons/items/storm_shard.png",
    ),
  ),

  // ── JEWELLERY BASES ─────────────────────────────────────────────
  GOLD_RING(
    ItemDefinition(
      name: "Gold Ring",
      value: 8,
      description: "A plain band, ready for a gem.",
      iconAsset: "assets/icons/jewellery/ring_base.png",
    ),
  ),
  GOLD_NECKLACE(
    ItemDefinition(
      name: "Gold Necklace",
      value: 16,
      description: "A plain chain, ready for a gem.",
      iconAsset: "assets/icons/jewellery/necklace_base.png",
    ),
  ),

  // ── JEWELLERY ───────────────────────────────────────────────────
  // gem x cut x setting, everything derived (see JewelleryDefinition).
  // The round cuts keep the names they had before cuts existed, so saves
  // holding them still load.
  TOPAZ_RING(
    JewelleryDefinition(
      gem: GemType.TOPAZ,
      cut: GemCut.ROUND,
      setting: JewellerySetting.RING,
    ),
  ),
  TOPAZ_NECKLACE(
    JewelleryDefinition(
      gem: GemType.TOPAZ,
      cut: GemCut.ROUND,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  TOPAZ_SQUARE_RING(
    JewelleryDefinition(
      gem: GemType.TOPAZ,
      cut: GemCut.SQUARE,
      setting: JewellerySetting.RING,
    ),
  ),
  TOPAZ_SQUARE_NECKLACE(
    JewelleryDefinition(
      gem: GemType.TOPAZ,
      cut: GemCut.SQUARE,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  TOPAZ_CUSHION_RING(
    JewelleryDefinition(
      gem: GemType.TOPAZ,
      cut: GemCut.CUSHION,
      setting: JewellerySetting.RING,
    ),
  ),
  TOPAZ_CUSHION_NECKLACE(
    JewelleryDefinition(
      gem: GemType.TOPAZ,
      cut: GemCut.CUSHION,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  TOPAZ_MARQUISE_RING(
    JewelleryDefinition(
      gem: GemType.TOPAZ,
      cut: GemCut.MARQUISE,
      setting: JewellerySetting.RING,
    ),
  ),
  TOPAZ_MARQUISE_NECKLACE(
    JewelleryDefinition(
      gem: GemType.TOPAZ,
      cut: GemCut.MARQUISE,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  TOPAZ_ASSCHER_RING(
    JewelleryDefinition(
      gem: GemType.TOPAZ,
      cut: GemCut.ASSCHER,
      setting: JewellerySetting.RING,
    ),
  ),
  TOPAZ_ASSCHER_NECKLACE(
    JewelleryDefinition(
      gem: GemType.TOPAZ,
      cut: GemCut.ASSCHER,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  TOPAZ_RADIANT_RING(
    JewelleryDefinition(
      gem: GemType.TOPAZ,
      cut: GemCut.RADIANT,
      setting: JewellerySetting.RING,
    ),
  ),
  TOPAZ_RADIANT_NECKLACE(
    JewelleryDefinition(
      gem: GemType.TOPAZ,
      cut: GemCut.RADIANT,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  SAPPHIRE_RING(
    JewelleryDefinition(
      gem: GemType.SAPPHIRE,
      cut: GemCut.ROUND,
      setting: JewellerySetting.RING,
    ),
  ),
  SAPPHIRE_NECKLACE(
    JewelleryDefinition(
      gem: GemType.SAPPHIRE,
      cut: GemCut.ROUND,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  SAPPHIRE_SQUARE_RING(
    JewelleryDefinition(
      gem: GemType.SAPPHIRE,
      cut: GemCut.SQUARE,
      setting: JewellerySetting.RING,
    ),
  ),
  SAPPHIRE_SQUARE_NECKLACE(
    JewelleryDefinition(
      gem: GemType.SAPPHIRE,
      cut: GemCut.SQUARE,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  SAPPHIRE_CUSHION_RING(
    JewelleryDefinition(
      gem: GemType.SAPPHIRE,
      cut: GemCut.CUSHION,
      setting: JewellerySetting.RING,
    ),
  ),
  SAPPHIRE_CUSHION_NECKLACE(
    JewelleryDefinition(
      gem: GemType.SAPPHIRE,
      cut: GemCut.CUSHION,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  SAPPHIRE_MARQUISE_RING(
    JewelleryDefinition(
      gem: GemType.SAPPHIRE,
      cut: GemCut.MARQUISE,
      setting: JewellerySetting.RING,
    ),
  ),
  SAPPHIRE_MARQUISE_NECKLACE(
    JewelleryDefinition(
      gem: GemType.SAPPHIRE,
      cut: GemCut.MARQUISE,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  SAPPHIRE_ASSCHER_RING(
    JewelleryDefinition(
      gem: GemType.SAPPHIRE,
      cut: GemCut.ASSCHER,
      setting: JewellerySetting.RING,
    ),
  ),
  SAPPHIRE_ASSCHER_NECKLACE(
    JewelleryDefinition(
      gem: GemType.SAPPHIRE,
      cut: GemCut.ASSCHER,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  SAPPHIRE_RADIANT_RING(
    JewelleryDefinition(
      gem: GemType.SAPPHIRE,
      cut: GemCut.RADIANT,
      setting: JewellerySetting.RING,
    ),
  ),
  SAPPHIRE_RADIANT_NECKLACE(
    JewelleryDefinition(
      gem: GemType.SAPPHIRE,
      cut: GemCut.RADIANT,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  EMERALD_RING(
    JewelleryDefinition(
      gem: GemType.EMERALD,
      cut: GemCut.ROUND,
      setting: JewellerySetting.RING,
    ),
  ),
  EMERALD_NECKLACE(
    JewelleryDefinition(
      gem: GemType.EMERALD,
      cut: GemCut.ROUND,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  EMERALD_SQUARE_RING(
    JewelleryDefinition(
      gem: GemType.EMERALD,
      cut: GemCut.SQUARE,
      setting: JewellerySetting.RING,
    ),
  ),
  EMERALD_SQUARE_NECKLACE(
    JewelleryDefinition(
      gem: GemType.EMERALD,
      cut: GemCut.SQUARE,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  EMERALD_CUSHION_RING(
    JewelleryDefinition(
      gem: GemType.EMERALD,
      cut: GemCut.CUSHION,
      setting: JewellerySetting.RING,
    ),
  ),
  EMERALD_CUSHION_NECKLACE(
    JewelleryDefinition(
      gem: GemType.EMERALD,
      cut: GemCut.CUSHION,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  EMERALD_MARQUISE_RING(
    JewelleryDefinition(
      gem: GemType.EMERALD,
      cut: GemCut.MARQUISE,
      setting: JewellerySetting.RING,
    ),
  ),
  EMERALD_MARQUISE_NECKLACE(
    JewelleryDefinition(
      gem: GemType.EMERALD,
      cut: GemCut.MARQUISE,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  EMERALD_ASSCHER_RING(
    JewelleryDefinition(
      gem: GemType.EMERALD,
      cut: GemCut.ASSCHER,
      setting: JewellerySetting.RING,
    ),
  ),
  EMERALD_ASSCHER_NECKLACE(
    JewelleryDefinition(
      gem: GemType.EMERALD,
      cut: GemCut.ASSCHER,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  EMERALD_RADIANT_RING(
    JewelleryDefinition(
      gem: GemType.EMERALD,
      cut: GemCut.RADIANT,
      setting: JewellerySetting.RING,
    ),
  ),
  EMERALD_RADIANT_NECKLACE(
    JewelleryDefinition(
      gem: GemType.EMERALD,
      cut: GemCut.RADIANT,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  RUBY_RING(
    JewelleryDefinition(
      gem: GemType.RUBY,
      cut: GemCut.ROUND,
      setting: JewellerySetting.RING,
    ),
  ),
  RUBY_NECKLACE(
    JewelleryDefinition(
      gem: GemType.RUBY,
      cut: GemCut.ROUND,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  RUBY_SQUARE_RING(
    JewelleryDefinition(
      gem: GemType.RUBY,
      cut: GemCut.SQUARE,
      setting: JewellerySetting.RING,
    ),
  ),
  RUBY_SQUARE_NECKLACE(
    JewelleryDefinition(
      gem: GemType.RUBY,
      cut: GemCut.SQUARE,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  RUBY_CUSHION_RING(
    JewelleryDefinition(
      gem: GemType.RUBY,
      cut: GemCut.CUSHION,
      setting: JewellerySetting.RING,
    ),
  ),
  RUBY_CUSHION_NECKLACE(
    JewelleryDefinition(
      gem: GemType.RUBY,
      cut: GemCut.CUSHION,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  RUBY_MARQUISE_RING(
    JewelleryDefinition(
      gem: GemType.RUBY,
      cut: GemCut.MARQUISE,
      setting: JewellerySetting.RING,
    ),
  ),
  RUBY_MARQUISE_NECKLACE(
    JewelleryDefinition(
      gem: GemType.RUBY,
      cut: GemCut.MARQUISE,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  RUBY_ASSCHER_RING(
    JewelleryDefinition(
      gem: GemType.RUBY,
      cut: GemCut.ASSCHER,
      setting: JewellerySetting.RING,
    ),
  ),
  RUBY_ASSCHER_NECKLACE(
    JewelleryDefinition(
      gem: GemType.RUBY,
      cut: GemCut.ASSCHER,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  RUBY_RADIANT_RING(
    JewelleryDefinition(
      gem: GemType.RUBY,
      cut: GemCut.RADIANT,
      setting: JewellerySetting.RING,
    ),
  ),
  RUBY_RADIANT_NECKLACE(
    JewelleryDefinition(
      gem: GemType.RUBY,
      cut: GemCut.RADIANT,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  DIAMOND_RING(
    JewelleryDefinition(
      gem: GemType.DIAMOND,
      cut: GemCut.ROUND,
      setting: JewellerySetting.RING,
    ),
  ),
  DIAMOND_NECKLACE(
    JewelleryDefinition(
      gem: GemType.DIAMOND,
      cut: GemCut.ROUND,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  DIAMOND_SQUARE_RING(
    JewelleryDefinition(
      gem: GemType.DIAMOND,
      cut: GemCut.SQUARE,
      setting: JewellerySetting.RING,
    ),
  ),
  DIAMOND_SQUARE_NECKLACE(
    JewelleryDefinition(
      gem: GemType.DIAMOND,
      cut: GemCut.SQUARE,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  DIAMOND_CUSHION_RING(
    JewelleryDefinition(
      gem: GemType.DIAMOND,
      cut: GemCut.CUSHION,
      setting: JewellerySetting.RING,
    ),
  ),
  DIAMOND_CUSHION_NECKLACE(
    JewelleryDefinition(
      gem: GemType.DIAMOND,
      cut: GemCut.CUSHION,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  DIAMOND_MARQUISE_RING(
    JewelleryDefinition(
      gem: GemType.DIAMOND,
      cut: GemCut.MARQUISE,
      setting: JewellerySetting.RING,
    ),
  ),
  DIAMOND_MARQUISE_NECKLACE(
    JewelleryDefinition(
      gem: GemType.DIAMOND,
      cut: GemCut.MARQUISE,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  DIAMOND_ASSCHER_RING(
    JewelleryDefinition(
      gem: GemType.DIAMOND,
      cut: GemCut.ASSCHER,
      setting: JewellerySetting.RING,
    ),
  ),
  DIAMOND_ASSCHER_NECKLACE(
    JewelleryDefinition(
      gem: GemType.DIAMOND,
      cut: GemCut.ASSCHER,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  DIAMOND_RADIANT_RING(
    JewelleryDefinition(
      gem: GemType.DIAMOND,
      cut: GemCut.RADIANT,
      setting: JewellerySetting.RING,
    ),
  ),
  DIAMOND_RADIANT_NECKLACE(
    JewelleryDefinition(
      gem: GemType.DIAMOND,
      cut: GemCut.RADIANT,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  DRAGONSTONE_RING(
    JewelleryDefinition(
      gem: GemType.DRAGONSTONE,
      cut: GemCut.ROUND,
      setting: JewellerySetting.RING,
    ),
  ),
  DRAGONSTONE_NECKLACE(
    JewelleryDefinition(
      gem: GemType.DRAGONSTONE,
      cut: GemCut.ROUND,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  DRAGONSTONE_SQUARE_RING(
    JewelleryDefinition(
      gem: GemType.DRAGONSTONE,
      cut: GemCut.SQUARE,
      setting: JewellerySetting.RING,
    ),
  ),
  DRAGONSTONE_SQUARE_NECKLACE(
    JewelleryDefinition(
      gem: GemType.DRAGONSTONE,
      cut: GemCut.SQUARE,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  DRAGONSTONE_CUSHION_RING(
    JewelleryDefinition(
      gem: GemType.DRAGONSTONE,
      cut: GemCut.CUSHION,
      setting: JewellerySetting.RING,
    ),
  ),
  DRAGONSTONE_CUSHION_NECKLACE(
    JewelleryDefinition(
      gem: GemType.DRAGONSTONE,
      cut: GemCut.CUSHION,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  DRAGONSTONE_MARQUISE_RING(
    JewelleryDefinition(
      gem: GemType.DRAGONSTONE,
      cut: GemCut.MARQUISE,
      setting: JewellerySetting.RING,
    ),
  ),
  DRAGONSTONE_MARQUISE_NECKLACE(
    JewelleryDefinition(
      gem: GemType.DRAGONSTONE,
      cut: GemCut.MARQUISE,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  DRAGONSTONE_ASSCHER_RING(
    JewelleryDefinition(
      gem: GemType.DRAGONSTONE,
      cut: GemCut.ASSCHER,
      setting: JewellerySetting.RING,
    ),
  ),
  DRAGONSTONE_ASSCHER_NECKLACE(
    JewelleryDefinition(
      gem: GemType.DRAGONSTONE,
      cut: GemCut.ASSCHER,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  DRAGONSTONE_RADIANT_RING(
    JewelleryDefinition(
      gem: GemType.DRAGONSTONE,
      cut: GemCut.RADIANT,
      setting: JewellerySetting.RING,
    ),
  ),
  DRAGONSTONE_RADIANT_NECKLACE(
    JewelleryDefinition(
      gem: GemType.DRAGONSTONE,
      cut: GemCut.RADIANT,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  ONYX_RING(
    JewelleryDefinition(
      gem: GemType.ONYX,
      cut: GemCut.ROUND,
      setting: JewellerySetting.RING,
    ),
  ),
  ONYX_NECKLACE(
    JewelleryDefinition(
      gem: GemType.ONYX,
      cut: GemCut.ROUND,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  ONYX_SQUARE_RING(
    JewelleryDefinition(
      gem: GemType.ONYX,
      cut: GemCut.SQUARE,
      setting: JewellerySetting.RING,
    ),
  ),
  ONYX_SQUARE_NECKLACE(
    JewelleryDefinition(
      gem: GemType.ONYX,
      cut: GemCut.SQUARE,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  ONYX_CUSHION_RING(
    JewelleryDefinition(
      gem: GemType.ONYX,
      cut: GemCut.CUSHION,
      setting: JewellerySetting.RING,
    ),
  ),
  ONYX_CUSHION_NECKLACE(
    JewelleryDefinition(
      gem: GemType.ONYX,
      cut: GemCut.CUSHION,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  ONYX_MARQUISE_RING(
    JewelleryDefinition(
      gem: GemType.ONYX,
      cut: GemCut.MARQUISE,
      setting: JewellerySetting.RING,
    ),
  ),
  ONYX_MARQUISE_NECKLACE(
    JewelleryDefinition(
      gem: GemType.ONYX,
      cut: GemCut.MARQUISE,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  ONYX_ASSCHER_RING(
    JewelleryDefinition(
      gem: GemType.ONYX,
      cut: GemCut.ASSCHER,
      setting: JewellerySetting.RING,
    ),
  ),
  ONYX_ASSCHER_NECKLACE(
    JewelleryDefinition(
      gem: GemType.ONYX,
      cut: GemCut.ASSCHER,
      setting: JewellerySetting.NECKLACE,
    ),
  ),
  ONYX_RADIANT_RING(
    JewelleryDefinition(
      gem: GemType.ONYX,
      cut: GemCut.RADIANT,
      setting: JewellerySetting.RING,
    ),
  ),
  ONYX_RADIANT_NECKLACE(
    JewelleryDefinition(
      gem: GemType.ONYX,
      cut: GemCut.RADIANT,
      setting: JewellerySetting.NECKLACE,
    ),
  ),

  // ── FIRES ───────────────────────────────────────────────────────
  // Every number is a Fibonacci rung.
  //
  // A cookfire cooks and carries its own cooking + hitpoints bonus.
  // A bonfire is laid from its wood and one fire reagent, and carries the
  // reagent's stat at its wood's power for as long as it burns: one bonfire
  // per wood per reagent, each its own recipe (see firemaking_recipes).
  COOKFIRE(
    FireItemDefinition(
      name: "Cookfire",
      value: 4,
      skillBonus: {SkillId.COOKING: 3, SkillId.HITPOINTS: 3},
      duration: Duration(minutes: 3),
      canCook: true,
      description: "Cooks food. +3 cooking and hitpoints while it burns.",
      iconAsset: "assets/images/entities/cookfire.png",
    ),
  ),
  OAK_COOKFIRE(
    FireItemDefinition(
      name: "Oak Cookfire",
      value: 10,
      skillBonus: {SkillId.COOKING: 5, SkillId.HITPOINTS: 5},
      duration: Duration(minutes: 5),
      canCook: true,
      description: "Cooks food. +5 cooking and hitpoints while it burns.",
      iconAsset: "assets/images/entities/oak_cookfire.png",
    ),
  ),
  WILLOW_COOKFIRE(
    FireItemDefinition(
      name: "Willow Cookfire",
      value: 22,
      skillBonus: {SkillId.COOKING: 8, SkillId.HITPOINTS: 8},
      duration: Duration(minutes: 8),
      canCook: true,
      description: "Cooks food. +8 cooking and hitpoints while it burns.",
      iconAsset: "assets/images/entities/willow_cookfire.png",
    ),
  ),
  BOG_COOKFIRE(
    FireItemDefinition(
      name: "Bog Cookfire",
      value: 22,
      skillBonus: {SkillId.COOKING: 5, SkillId.HITPOINTS: 5},
      duration: Duration(minutes: 13),
      canCook: true,
      description: "Cooks food. +5 cooking and hitpoints while it burns.",
      iconAsset: "assets/images/entities/bog_cookfire.png",
    ),
  ),
  MAPLE_COOKFIRE(
    FireItemDefinition(
      name: "Maple Cookfire",
      value: 45,
      skillBonus: {SkillId.COOKING: 13, SkillId.HITPOINTS: 13},
      duration: Duration(minutes: 13),
      canCook: true,
      description: "Cooks food. +13 cooking and hitpoints while it burns.",
      iconAsset: "assets/images/entities/maple_cookfire.png",
    ),
  ),
  YEW_COOKFIRE(
    FireItemDefinition(
      name: "Yew Cookfire",
      value: 95,
      skillBonus: {SkillId.COOKING: 21, SkillId.HITPOINTS: 21},
      duration: Duration(minutes: 21),
      canCook: true,
      description: "Cooks food. +21 cooking and hitpoints while it burns.",
      iconAsset: "assets/images/entities/yew_cookfire.png",
    ),
  ),
  MAGIC_COOKFIRE(
    FireItemDefinition(
      name: "Magic Cookfire",
      value: 200,
      skillBonus: {SkillId.COOKING: 34, SkillId.HITPOINTS: 34},
      duration: Duration(minutes: 34),
      canCook: true,
      description: "Cooks food. +34 cooking and hitpoints while it burns.",
      iconAsset: "assets/images/entities/magic_cookfire.png",
    ),
  ),

  // Bonfires: wood ascending, then reagent in catalog order. Bog is
  // willow's side-grade, one rung weaker and one rung longer.
  BONFIRE_STAMINA(
    FireItemDefinition(
      name: "Stamina Bonfire",
      value: 5,
      skillBonus: {SkillId.STAMINA: 5},
      duration: Duration(minutes: 5),
      wood: ItemId.LOGS,
      reagent: ItemId.DRY_TWIGS,
      description: "Logs burnt with dry twigs. +5 stamina while it burns.",
      iconAsset: "assets/images/entities/bonfire.png",
    ),
  ),
  BONFIRE_DEFENCE(
    FireItemDefinition(
      name: "Defence Bonfire",
      value: 5,
      skillBonus: {SkillId.DEFENCE: 5},
      duration: Duration(minutes: 5),
      wood: ItemId.LOGS,
      reagent: ItemId.TREE_BARK,
      description: "Logs burnt with tree bark. +5 defence while it burns.",
      iconAsset: "assets/images/entities/bonfire.png",
    ),
  ),
  BONFIRE_RECOVERY(
    FireItemDefinition(
      name: "Recovery Bonfire",
      value: 5,
      skillBonus: {SkillId.RECOVERY: 5},
      duration: Duration(minutes: 5),
      wood: ItemId.LOGS,
      reagent: ItemId.PINE_RESIN,
      description: "Logs burnt with pine resin. +5 recovery while it burns.",
      iconAsset: "assets/images/entities/bonfire.png",
    ),
  ),
  BONFIRE_STRENGTH(
    FireItemDefinition(
      name: "Strength Bonfire",
      value: 5,
      skillBonus: {SkillId.STRENGTH: 5},
      duration: Duration(minutes: 5),
      wood: ItemId.LOGS,
      reagent: ItemId.ACORN,
      description: "Logs burnt with acorns. +5 strength while it burns.",
      iconAsset: "assets/images/entities/bonfire.png",
    ),
  ),
  BONFIRE_ATTACK(
    FireItemDefinition(
      name: "Attack Bonfire",
      value: 5,
      skillBonus: {SkillId.ATTACK: 5},
      duration: Duration(minutes: 5),
      wood: ItemId.LOGS,
      reagent: ItemId.OAK_GALL,
      description: "Logs burnt with oak galls. +5 attack while it burns.",
      iconAsset: "assets/images/entities/bonfire.png",
    ),
  ),
  BONFIRE_SPEED(
    FireItemDefinition(
      name: "Speed Bonfire",
      value: 5,
      skillBonus: {SkillId.SPEED: 5},
      duration: Duration(minutes: 5),
      wood: ItemId.LOGS,
      reagent: ItemId.DRY_LEAVES,
      description: "Logs burnt with dry leaves. +5 speed while it burns.",
      iconAsset: "assets/images/entities/bonfire.png",
    ),
  ),
  BONFIRE_HITPOINTS(
    FireItemDefinition(
      name: "Hitpoints Bonfire",
      value: 5,
      skillBonus: {SkillId.HITPOINTS: 5},
      duration: Duration(minutes: 5),
      wood: ItemId.LOGS,
      reagent: ItemId.OAK_SAP,
      description: "Logs burnt with oak sap. +5 hitpoints while it burns.",
      iconAsset: "assets/images/entities/bonfire.png",
    ),
  ),
  BONFIRE_FISHING(
    FireItemDefinition(
      name: "Fishing Bonfire",
      value: 5,
      skillBonus: {SkillId.FISHING: 5},
      duration: Duration(minutes: 5),
      wood: ItemId.LOGS,
      reagent: ItemId.CATTAIL_FLUFF,
      description: "Logs burnt with cattail fluff. +5 fishing while it burns.",
      iconAsset: "assets/images/entities/bonfire.png",
    ),
  ),
  BONFIRE_COOKING(
    FireItemDefinition(
      name: "Cooking Bonfire",
      value: 5,
      skillBonus: {SkillId.COOKING: 5},
      duration: Duration(minutes: 5),
      wood: ItemId.LOGS,
      reagent: ItemId.DRIED_REEDS,
      description: "Logs burnt with dried reeds. +5 cooking while it burns.",
      iconAsset: "assets/images/entities/bonfire.png",
    ),
  ),
  BONFIRE_WOODCUTTING(
    FireItemDefinition(
      name: "Woodcutting Bonfire",
      value: 5,
      skillBonus: {SkillId.WOODCUTTING: 5},
      duration: Duration(minutes: 5),
      wood: ItemId.LOGS,
      reagent: ItemId.RIVER_DRIFTWOOD,
      description:
          "Logs burnt with river driftwood. +5 woodcutting while it burns.",
      iconAsset: "assets/images/entities/bonfire.png",
    ),
  ),
  BONFIRE_HERBALISM(
    FireItemDefinition(
      name: "Herbalism Bonfire",
      value: 5,
      skillBonus: {SkillId.HERBALISM: 5},
      duration: Duration(minutes: 5),
      wood: ItemId.LOGS,
      reagent: ItemId.PEAT_CLOD,
      description: "Logs burnt with a peat clod. +5 herbalism while it burns.",
      iconAsset: "assets/images/entities/bonfire.png",
    ),
  ),
  BONFIRE_MINING(
    FireItemDefinition(
      name: "Mining Bonfire",
      value: 5,
      skillBonus: {SkillId.MINING: 5},
      duration: Duration(minutes: 5),
      wood: ItemId.LOGS,
      reagent: ItemId.DRIED_RUSHES,
      description: "Logs burnt with dried rushes. +5 mining while it burns.",
      iconAsset: "assets/images/entities/bonfire.png",
    ),
  ),
  BONFIRE_ALCHEMY(
    FireItemDefinition(
      name: "Alchemy Bonfire",
      value: 5,
      skillBonus: {SkillId.ALCHEMY: 5},
      duration: Duration(minutes: 5),
      wood: ItemId.LOGS,
      reagent: ItemId.BONE_CORAL,
      description: "Logs burnt with bone coral. +5 alchemy while it burns.",
      iconAsset: "assets/images/entities/bonfire.png",
    ),
  ),
  BONFIRE_EXPLORATION(
    FireItemDefinition(
      name: "Exploration Bonfire",
      value: 5,
      skillBonus: {SkillId.EXPLORATION: 5},
      duration: Duration(minutes: 5),
      wood: ItemId.LOGS,
      reagent: ItemId.AMBERGRIS,
      description: "Logs burnt with ambergris. +5 exploration while it burns.",
      iconAsset: "assets/images/entities/bonfire.png",
    ),
  ),
  OAK_BONFIRE_STAMINA(
    FireItemDefinition(
      name: "Oak Stamina Bonfire",
      value: 12,
      skillBonus: {SkillId.STAMINA: 8},
      duration: Duration(minutes: 8),
      wood: ItemId.OAK_LOGS,
      reagent: ItemId.DRY_TWIGS,
      description: "Oak logs burnt with dry twigs. +8 stamina while it burns.",
      iconAsset: "assets/images/entities/oak_bonfire.png",
    ),
  ),
  OAK_BONFIRE_DEFENCE(
    FireItemDefinition(
      name: "Oak Defence Bonfire",
      value: 12,
      skillBonus: {SkillId.DEFENCE: 8},
      duration: Duration(minutes: 8),
      wood: ItemId.OAK_LOGS,
      reagent: ItemId.TREE_BARK,
      description: "Oak logs burnt with tree bark. +8 defence while it burns.",
      iconAsset: "assets/images/entities/oak_bonfire.png",
    ),
  ),
  OAK_BONFIRE_RECOVERY(
    FireItemDefinition(
      name: "Oak Recovery Bonfire",
      value: 12,
      skillBonus: {SkillId.RECOVERY: 8},
      duration: Duration(minutes: 8),
      wood: ItemId.OAK_LOGS,
      reagent: ItemId.PINE_RESIN,
      description:
          "Oak logs burnt with pine resin. +8 recovery while it burns.",
      iconAsset: "assets/images/entities/oak_bonfire.png",
    ),
  ),
  OAK_BONFIRE_STRENGTH(
    FireItemDefinition(
      name: "Oak Strength Bonfire",
      value: 12,
      skillBonus: {SkillId.STRENGTH: 8},
      duration: Duration(minutes: 8),
      wood: ItemId.OAK_LOGS,
      reagent: ItemId.ACORN,
      description: "Oak logs burnt with acorns. +8 strength while it burns.",
      iconAsset: "assets/images/entities/oak_bonfire.png",
    ),
  ),
  OAK_BONFIRE_ATTACK(
    FireItemDefinition(
      name: "Oak Attack Bonfire",
      value: 12,
      skillBonus: {SkillId.ATTACK: 8},
      duration: Duration(minutes: 8),
      wood: ItemId.OAK_LOGS,
      reagent: ItemId.OAK_GALL,
      description: "Oak logs burnt with oak galls. +8 attack while it burns.",
      iconAsset: "assets/images/entities/oak_bonfire.png",
    ),
  ),
  OAK_BONFIRE_SPEED(
    FireItemDefinition(
      name: "Oak Speed Bonfire",
      value: 12,
      skillBonus: {SkillId.SPEED: 8},
      duration: Duration(minutes: 8),
      wood: ItemId.OAK_LOGS,
      reagent: ItemId.DRY_LEAVES,
      description: "Oak logs burnt with dry leaves. +8 speed while it burns.",
      iconAsset: "assets/images/entities/oak_bonfire.png",
    ),
  ),
  OAK_BONFIRE_HITPOINTS(
    FireItemDefinition(
      name: "Oak Hitpoints Bonfire",
      value: 12,
      skillBonus: {SkillId.HITPOINTS: 8},
      duration: Duration(minutes: 8),
      wood: ItemId.OAK_LOGS,
      reagent: ItemId.OAK_SAP,
      description: "Oak logs burnt with oak sap. +8 hitpoints while it burns.",
      iconAsset: "assets/images/entities/oak_bonfire.png",
    ),
  ),
  OAK_BONFIRE_FISHING(
    FireItemDefinition(
      name: "Oak Fishing Bonfire",
      value: 12,
      skillBonus: {SkillId.FISHING: 8},
      duration: Duration(minutes: 8),
      wood: ItemId.OAK_LOGS,
      reagent: ItemId.CATTAIL_FLUFF,
      description:
          "Oak logs burnt with cattail fluff. +8 fishing while it burns.",
      iconAsset: "assets/images/entities/oak_bonfire.png",
    ),
  ),
  OAK_BONFIRE_COOKING(
    FireItemDefinition(
      name: "Oak Cooking Bonfire",
      value: 12,
      skillBonus: {SkillId.COOKING: 8},
      duration: Duration(minutes: 8),
      wood: ItemId.OAK_LOGS,
      reagent: ItemId.DRIED_REEDS,
      description:
          "Oak logs burnt with dried reeds. +8 cooking while it burns.",
      iconAsset: "assets/images/entities/oak_bonfire.png",
    ),
  ),
  OAK_BONFIRE_WOODCUTTING(
    FireItemDefinition(
      name: "Oak Woodcutting Bonfire",
      value: 12,
      skillBonus: {SkillId.WOODCUTTING: 8},
      duration: Duration(minutes: 8),
      wood: ItemId.OAK_LOGS,
      reagent: ItemId.RIVER_DRIFTWOOD,
      description:
          "Oak logs burnt with river driftwood. +8 woodcutting while it burns.",
      iconAsset: "assets/images/entities/oak_bonfire.png",
    ),
  ),
  OAK_BONFIRE_HERBALISM(
    FireItemDefinition(
      name: "Oak Herbalism Bonfire",
      value: 12,
      skillBonus: {SkillId.HERBALISM: 8},
      duration: Duration(minutes: 8),
      wood: ItemId.OAK_LOGS,
      reagent: ItemId.PEAT_CLOD,
      description:
          "Oak logs burnt with a peat clod. +8 herbalism while it burns.",
      iconAsset: "assets/images/entities/oak_bonfire.png",
    ),
  ),
  OAK_BONFIRE_MINING(
    FireItemDefinition(
      name: "Oak Mining Bonfire",
      value: 12,
      skillBonus: {SkillId.MINING: 8},
      duration: Duration(minutes: 8),
      wood: ItemId.OAK_LOGS,
      reagent: ItemId.DRIED_RUSHES,
      description:
          "Oak logs burnt with dried rushes. +8 mining while it burns.",
      iconAsset: "assets/images/entities/oak_bonfire.png",
    ),
  ),
  OAK_BONFIRE_ALCHEMY(
    FireItemDefinition(
      name: "Oak Alchemy Bonfire",
      value: 12,
      skillBonus: {SkillId.ALCHEMY: 8},
      duration: Duration(minutes: 8),
      wood: ItemId.OAK_LOGS,
      reagent: ItemId.BONE_CORAL,
      description: "Oak logs burnt with bone coral. +8 alchemy while it burns.",
      iconAsset: "assets/images/entities/oak_bonfire.png",
    ),
  ),
  OAK_BONFIRE_EXPLORATION(
    FireItemDefinition(
      name: "Oak Exploration Bonfire",
      value: 12,
      skillBonus: {SkillId.EXPLORATION: 8},
      duration: Duration(minutes: 8),
      wood: ItemId.OAK_LOGS,
      reagent: ItemId.AMBERGRIS,
      description:
          "Oak logs burnt with ambergris. +8 exploration while it burns.",
      iconAsset: "assets/images/entities/oak_bonfire.png",
    ),
  ),
  WILLOW_BONFIRE_STAMINA(
    FireItemDefinition(
      name: "Willow Stamina Bonfire",
      value: 26,
      skillBonus: {SkillId.STAMINA: 13},
      duration: Duration(minutes: 13),
      wood: ItemId.WILLOW_LOGS,
      reagent: ItemId.DRY_TWIGS,
      description:
          "Willow logs burnt with dry twigs. +13 stamina while it burns.",
      iconAsset: "assets/images/entities/willow_bonfire.png",
    ),
  ),
  WILLOW_BONFIRE_DEFENCE(
    FireItemDefinition(
      name: "Willow Defence Bonfire",
      value: 26,
      skillBonus: {SkillId.DEFENCE: 13},
      duration: Duration(minutes: 13),
      wood: ItemId.WILLOW_LOGS,
      reagent: ItemId.TREE_BARK,
      description:
          "Willow logs burnt with tree bark. +13 defence while it burns.",
      iconAsset: "assets/images/entities/willow_bonfire.png",
    ),
  ),
  WILLOW_BONFIRE_RECOVERY(
    FireItemDefinition(
      name: "Willow Recovery Bonfire",
      value: 26,
      skillBonus: {SkillId.RECOVERY: 13},
      duration: Duration(minutes: 13),
      wood: ItemId.WILLOW_LOGS,
      reagent: ItemId.PINE_RESIN,
      description:
          "Willow logs burnt with pine resin. +13 recovery while it burns.",
      iconAsset: "assets/images/entities/willow_bonfire.png",
    ),
  ),
  WILLOW_BONFIRE_STRENGTH(
    FireItemDefinition(
      name: "Willow Strength Bonfire",
      value: 26,
      skillBonus: {SkillId.STRENGTH: 13},
      duration: Duration(minutes: 13),
      wood: ItemId.WILLOW_LOGS,
      reagent: ItemId.ACORN,
      description:
          "Willow logs burnt with acorns. +13 strength while it burns.",
      iconAsset: "assets/images/entities/willow_bonfire.png",
    ),
  ),
  WILLOW_BONFIRE_ATTACK(
    FireItemDefinition(
      name: "Willow Attack Bonfire",
      value: 26,
      skillBonus: {SkillId.ATTACK: 13},
      duration: Duration(minutes: 13),
      wood: ItemId.WILLOW_LOGS,
      reagent: ItemId.OAK_GALL,
      description:
          "Willow logs burnt with oak galls. +13 attack while it burns.",
      iconAsset: "assets/images/entities/willow_bonfire.png",
    ),
  ),
  WILLOW_BONFIRE_SPEED(
    FireItemDefinition(
      name: "Willow Speed Bonfire",
      value: 26,
      skillBonus: {SkillId.SPEED: 13},
      duration: Duration(minutes: 13),
      wood: ItemId.WILLOW_LOGS,
      reagent: ItemId.DRY_LEAVES,
      description:
          "Willow logs burnt with dry leaves. +13 speed while it burns.",
      iconAsset: "assets/images/entities/willow_bonfire.png",
    ),
  ),
  WILLOW_BONFIRE_HITPOINTS(
    FireItemDefinition(
      name: "Willow Hitpoints Bonfire",
      value: 26,
      skillBonus: {SkillId.HITPOINTS: 13},
      duration: Duration(minutes: 13),
      wood: ItemId.WILLOW_LOGS,
      reagent: ItemId.OAK_SAP,
      description:
          "Willow logs burnt with oak sap. +13 hitpoints while it burns.",
      iconAsset: "assets/images/entities/willow_bonfire.png",
    ),
  ),
  WILLOW_BONFIRE_FISHING(
    FireItemDefinition(
      name: "Willow Fishing Bonfire",
      value: 26,
      skillBonus: {SkillId.FISHING: 13},
      duration: Duration(minutes: 13),
      wood: ItemId.WILLOW_LOGS,
      reagent: ItemId.CATTAIL_FLUFF,
      description:
          "Willow logs burnt with cattail fluff. +13 fishing while it burns.",
      iconAsset: "assets/images/entities/willow_bonfire.png",
    ),
  ),
  WILLOW_BONFIRE_COOKING(
    FireItemDefinition(
      name: "Willow Cooking Bonfire",
      value: 26,
      skillBonus: {SkillId.COOKING: 13},
      duration: Duration(minutes: 13),
      wood: ItemId.WILLOW_LOGS,
      reagent: ItemId.DRIED_REEDS,
      description:
          "Willow logs burnt with dried reeds. +13 cooking while it burns.",
      iconAsset: "assets/images/entities/willow_bonfire.png",
    ),
  ),
  WILLOW_BONFIRE_WOODCUTTING(
    FireItemDefinition(
      name: "Willow Woodcutting Bonfire",
      value: 26,
      skillBonus: {SkillId.WOODCUTTING: 13},
      duration: Duration(minutes: 13),
      wood: ItemId.WILLOW_LOGS,
      reagent: ItemId.RIVER_DRIFTWOOD,
      description:
          "Willow logs burnt with river driftwood. +13 woodcutting while it burns.",
      iconAsset: "assets/images/entities/willow_bonfire.png",
    ),
  ),
  WILLOW_BONFIRE_HERBALISM(
    FireItemDefinition(
      name: "Willow Herbalism Bonfire",
      value: 26,
      skillBonus: {SkillId.HERBALISM: 13},
      duration: Duration(minutes: 13),
      wood: ItemId.WILLOW_LOGS,
      reagent: ItemId.PEAT_CLOD,
      description:
          "Willow logs burnt with a peat clod. +13 herbalism while it burns.",
      iconAsset: "assets/images/entities/willow_bonfire.png",
    ),
  ),
  WILLOW_BONFIRE_MINING(
    FireItemDefinition(
      name: "Willow Mining Bonfire",
      value: 26,
      skillBonus: {SkillId.MINING: 13},
      duration: Duration(minutes: 13),
      wood: ItemId.WILLOW_LOGS,
      reagent: ItemId.DRIED_RUSHES,
      description:
          "Willow logs burnt with dried rushes. +13 mining while it burns.",
      iconAsset: "assets/images/entities/willow_bonfire.png",
    ),
  ),
  WILLOW_BONFIRE_ALCHEMY(
    FireItemDefinition(
      name: "Willow Alchemy Bonfire",
      value: 26,
      skillBonus: {SkillId.ALCHEMY: 13},
      duration: Duration(minutes: 13),
      wood: ItemId.WILLOW_LOGS,
      reagent: ItemId.BONE_CORAL,
      description:
          "Willow logs burnt with bone coral. +13 alchemy while it burns.",
      iconAsset: "assets/images/entities/willow_bonfire.png",
    ),
  ),
  WILLOW_BONFIRE_EXPLORATION(
    FireItemDefinition(
      name: "Willow Exploration Bonfire",
      value: 26,
      skillBonus: {SkillId.EXPLORATION: 13},
      duration: Duration(minutes: 13),
      wood: ItemId.WILLOW_LOGS,
      reagent: ItemId.AMBERGRIS,
      description:
          "Willow logs burnt with ambergris. +13 exploration while it burns.",
      iconAsset: "assets/images/entities/willow_bonfire.png",
    ),
  ),
  BOG_BONFIRE_STAMINA(
    FireItemDefinition(
      name: "Bog Stamina Bonfire",
      value: 26,
      skillBonus: {SkillId.STAMINA: 8},
      duration: Duration(minutes: 21),
      wood: ItemId.BOG_LOGS,
      reagent: ItemId.DRY_TWIGS,
      description: "Bog logs burnt with dry twigs. +8 stamina while it burns.",
      iconAsset: "assets/images/entities/bog_bonfire.png",
    ),
  ),
  BOG_BONFIRE_DEFENCE(
    FireItemDefinition(
      name: "Bog Defence Bonfire",
      value: 26,
      skillBonus: {SkillId.DEFENCE: 8},
      duration: Duration(minutes: 21),
      wood: ItemId.BOG_LOGS,
      reagent: ItemId.TREE_BARK,
      description: "Bog logs burnt with tree bark. +8 defence while it burns.",
      iconAsset: "assets/images/entities/bog_bonfire.png",
    ),
  ),
  BOG_BONFIRE_RECOVERY(
    FireItemDefinition(
      name: "Bog Recovery Bonfire",
      value: 26,
      skillBonus: {SkillId.RECOVERY: 8},
      duration: Duration(minutes: 21),
      wood: ItemId.BOG_LOGS,
      reagent: ItemId.PINE_RESIN,
      description:
          "Bog logs burnt with pine resin. +8 recovery while it burns.",
      iconAsset: "assets/images/entities/bog_bonfire.png",
    ),
  ),
  BOG_BONFIRE_STRENGTH(
    FireItemDefinition(
      name: "Bog Strength Bonfire",
      value: 26,
      skillBonus: {SkillId.STRENGTH: 8},
      duration: Duration(minutes: 21),
      wood: ItemId.BOG_LOGS,
      reagent: ItemId.ACORN,
      description: "Bog logs burnt with acorns. +8 strength while it burns.",
      iconAsset: "assets/images/entities/bog_bonfire.png",
    ),
  ),
  BOG_BONFIRE_ATTACK(
    FireItemDefinition(
      name: "Bog Attack Bonfire",
      value: 26,
      skillBonus: {SkillId.ATTACK: 8},
      duration: Duration(minutes: 21),
      wood: ItemId.BOG_LOGS,
      reagent: ItemId.OAK_GALL,
      description: "Bog logs burnt with oak galls. +8 attack while it burns.",
      iconAsset: "assets/images/entities/bog_bonfire.png",
    ),
  ),
  BOG_BONFIRE_SPEED(
    FireItemDefinition(
      name: "Bog Speed Bonfire",
      value: 26,
      skillBonus: {SkillId.SPEED: 8},
      duration: Duration(minutes: 21),
      wood: ItemId.BOG_LOGS,
      reagent: ItemId.DRY_LEAVES,
      description: "Bog logs burnt with dry leaves. +8 speed while it burns.",
      iconAsset: "assets/images/entities/bog_bonfire.png",
    ),
  ),
  BOG_BONFIRE_HITPOINTS(
    FireItemDefinition(
      name: "Bog Hitpoints Bonfire",
      value: 26,
      skillBonus: {SkillId.HITPOINTS: 8},
      duration: Duration(minutes: 21),
      wood: ItemId.BOG_LOGS,
      reagent: ItemId.OAK_SAP,
      description: "Bog logs burnt with oak sap. +8 hitpoints while it burns.",
      iconAsset: "assets/images/entities/bog_bonfire.png",
    ),
  ),
  BOG_BONFIRE_FISHING(
    FireItemDefinition(
      name: "Bog Fishing Bonfire",
      value: 26,
      skillBonus: {SkillId.FISHING: 8},
      duration: Duration(minutes: 21),
      wood: ItemId.BOG_LOGS,
      reagent: ItemId.CATTAIL_FLUFF,
      description:
          "Bog logs burnt with cattail fluff. +8 fishing while it burns.",
      iconAsset: "assets/images/entities/bog_bonfire.png",
    ),
  ),
  BOG_BONFIRE_COOKING(
    FireItemDefinition(
      name: "Bog Cooking Bonfire",
      value: 26,
      skillBonus: {SkillId.COOKING: 8},
      duration: Duration(minutes: 21),
      wood: ItemId.BOG_LOGS,
      reagent: ItemId.DRIED_REEDS,
      description:
          "Bog logs burnt with dried reeds. +8 cooking while it burns.",
      iconAsset: "assets/images/entities/bog_bonfire.png",
    ),
  ),
  BOG_BONFIRE_WOODCUTTING(
    FireItemDefinition(
      name: "Bog Woodcutting Bonfire",
      value: 26,
      skillBonus: {SkillId.WOODCUTTING: 8},
      duration: Duration(minutes: 21),
      wood: ItemId.BOG_LOGS,
      reagent: ItemId.RIVER_DRIFTWOOD,
      description:
          "Bog logs burnt with river driftwood. +8 woodcutting while it burns.",
      iconAsset: "assets/images/entities/bog_bonfire.png",
    ),
  ),
  BOG_BONFIRE_HERBALISM(
    FireItemDefinition(
      name: "Bog Herbalism Bonfire",
      value: 26,
      skillBonus: {SkillId.HERBALISM: 8},
      duration: Duration(minutes: 21),
      wood: ItemId.BOG_LOGS,
      reagent: ItemId.PEAT_CLOD,
      description:
          "Bog logs burnt with a peat clod. +8 herbalism while it burns.",
      iconAsset: "assets/images/entities/bog_bonfire.png",
    ),
  ),
  BOG_BONFIRE_MINING(
    FireItemDefinition(
      name: "Bog Mining Bonfire",
      value: 26,
      skillBonus: {SkillId.MINING: 8},
      duration: Duration(minutes: 21),
      wood: ItemId.BOG_LOGS,
      reagent: ItemId.DRIED_RUSHES,
      description:
          "Bog logs burnt with dried rushes. +8 mining while it burns.",
      iconAsset: "assets/images/entities/bog_bonfire.png",
    ),
  ),
  BOG_BONFIRE_ALCHEMY(
    FireItemDefinition(
      name: "Bog Alchemy Bonfire",
      value: 26,
      skillBonus: {SkillId.ALCHEMY: 8},
      duration: Duration(minutes: 21),
      wood: ItemId.BOG_LOGS,
      reagent: ItemId.BONE_CORAL,
      description: "Bog logs burnt with bone coral. +8 alchemy while it burns.",
      iconAsset: "assets/images/entities/bog_bonfire.png",
    ),
  ),
  BOG_BONFIRE_EXPLORATION(
    FireItemDefinition(
      name: "Bog Exploration Bonfire",
      value: 26,
      skillBonus: {SkillId.EXPLORATION: 8},
      duration: Duration(minutes: 21),
      wood: ItemId.BOG_LOGS,
      reagent: ItemId.AMBERGRIS,
      description:
          "Bog logs burnt with ambergris. +8 exploration while it burns.",
      iconAsset: "assets/images/entities/bog_bonfire.png",
    ),
  ),
  MAPLE_BONFIRE_STAMINA(
    FireItemDefinition(
      name: "Maple Stamina Bonfire",
      value: 55,
      skillBonus: {SkillId.STAMINA: 21},
      duration: Duration(minutes: 21),
      wood: ItemId.MAPLE_LOGS,
      reagent: ItemId.DRY_TWIGS,
      description:
          "Maple logs burnt with dry twigs. +21 stamina while it burns.",
      iconAsset: "assets/images/entities/maple_bonfire.png",
    ),
  ),
  MAPLE_BONFIRE_DEFENCE(
    FireItemDefinition(
      name: "Maple Defence Bonfire",
      value: 55,
      skillBonus: {SkillId.DEFENCE: 21},
      duration: Duration(minutes: 21),
      wood: ItemId.MAPLE_LOGS,
      reagent: ItemId.TREE_BARK,
      description:
          "Maple logs burnt with tree bark. +21 defence while it burns.",
      iconAsset: "assets/images/entities/maple_bonfire.png",
    ),
  ),
  MAPLE_BONFIRE_RECOVERY(
    FireItemDefinition(
      name: "Maple Recovery Bonfire",
      value: 55,
      skillBonus: {SkillId.RECOVERY: 21},
      duration: Duration(minutes: 21),
      wood: ItemId.MAPLE_LOGS,
      reagent: ItemId.PINE_RESIN,
      description:
          "Maple logs burnt with pine resin. +21 recovery while it burns.",
      iconAsset: "assets/images/entities/maple_bonfire.png",
    ),
  ),
  MAPLE_BONFIRE_STRENGTH(
    FireItemDefinition(
      name: "Maple Strength Bonfire",
      value: 55,
      skillBonus: {SkillId.STRENGTH: 21},
      duration: Duration(minutes: 21),
      wood: ItemId.MAPLE_LOGS,
      reagent: ItemId.ACORN,
      description: "Maple logs burnt with acorns. +21 strength while it burns.",
      iconAsset: "assets/images/entities/maple_bonfire.png",
    ),
  ),
  MAPLE_BONFIRE_ATTACK(
    FireItemDefinition(
      name: "Maple Attack Bonfire",
      value: 55,
      skillBonus: {SkillId.ATTACK: 21},
      duration: Duration(minutes: 21),
      wood: ItemId.MAPLE_LOGS,
      reagent: ItemId.OAK_GALL,
      description:
          "Maple logs burnt with oak galls. +21 attack while it burns.",
      iconAsset: "assets/images/entities/maple_bonfire.png",
    ),
  ),
  MAPLE_BONFIRE_SPEED(
    FireItemDefinition(
      name: "Maple Speed Bonfire",
      value: 55,
      skillBonus: {SkillId.SPEED: 21},
      duration: Duration(minutes: 21),
      wood: ItemId.MAPLE_LOGS,
      reagent: ItemId.DRY_LEAVES,
      description:
          "Maple logs burnt with dry leaves. +21 speed while it burns.",
      iconAsset: "assets/images/entities/maple_bonfire.png",
    ),
  ),
  MAPLE_BONFIRE_HITPOINTS(
    FireItemDefinition(
      name: "Maple Hitpoints Bonfire",
      value: 55,
      skillBonus: {SkillId.HITPOINTS: 21},
      duration: Duration(minutes: 21),
      wood: ItemId.MAPLE_LOGS,
      reagent: ItemId.OAK_SAP,
      description:
          "Maple logs burnt with oak sap. +21 hitpoints while it burns.",
      iconAsset: "assets/images/entities/maple_bonfire.png",
    ),
  ),
  MAPLE_BONFIRE_FISHING(
    FireItemDefinition(
      name: "Maple Fishing Bonfire",
      value: 55,
      skillBonus: {SkillId.FISHING: 21},
      duration: Duration(minutes: 21),
      wood: ItemId.MAPLE_LOGS,
      reagent: ItemId.CATTAIL_FLUFF,
      description:
          "Maple logs burnt with cattail fluff. +21 fishing while it burns.",
      iconAsset: "assets/images/entities/maple_bonfire.png",
    ),
  ),
  MAPLE_BONFIRE_COOKING(
    FireItemDefinition(
      name: "Maple Cooking Bonfire",
      value: 55,
      skillBonus: {SkillId.COOKING: 21},
      duration: Duration(minutes: 21),
      wood: ItemId.MAPLE_LOGS,
      reagent: ItemId.DRIED_REEDS,
      description:
          "Maple logs burnt with dried reeds. +21 cooking while it burns.",
      iconAsset: "assets/images/entities/maple_bonfire.png",
    ),
  ),
  MAPLE_BONFIRE_WOODCUTTING(
    FireItemDefinition(
      name: "Maple Woodcutting Bonfire",
      value: 55,
      skillBonus: {SkillId.WOODCUTTING: 21},
      duration: Duration(minutes: 21),
      wood: ItemId.MAPLE_LOGS,
      reagent: ItemId.RIVER_DRIFTWOOD,
      description:
          "Maple logs burnt with river driftwood. +21 woodcutting while it burns.",
      iconAsset: "assets/images/entities/maple_bonfire.png",
    ),
  ),
  MAPLE_BONFIRE_HERBALISM(
    FireItemDefinition(
      name: "Maple Herbalism Bonfire",
      value: 55,
      skillBonus: {SkillId.HERBALISM: 21},
      duration: Duration(minutes: 21),
      wood: ItemId.MAPLE_LOGS,
      reagent: ItemId.PEAT_CLOD,
      description:
          "Maple logs burnt with a peat clod. +21 herbalism while it burns.",
      iconAsset: "assets/images/entities/maple_bonfire.png",
    ),
  ),
  MAPLE_BONFIRE_MINING(
    FireItemDefinition(
      name: "Maple Mining Bonfire",
      value: 55,
      skillBonus: {SkillId.MINING: 21},
      duration: Duration(minutes: 21),
      wood: ItemId.MAPLE_LOGS,
      reagent: ItemId.DRIED_RUSHES,
      description:
          "Maple logs burnt with dried rushes. +21 mining while it burns.",
      iconAsset: "assets/images/entities/maple_bonfire.png",
    ),
  ),
  MAPLE_BONFIRE_ALCHEMY(
    FireItemDefinition(
      name: "Maple Alchemy Bonfire",
      value: 55,
      skillBonus: {SkillId.ALCHEMY: 21},
      duration: Duration(minutes: 21),
      wood: ItemId.MAPLE_LOGS,
      reagent: ItemId.BONE_CORAL,
      description:
          "Maple logs burnt with bone coral. +21 alchemy while it burns.",
      iconAsset: "assets/images/entities/maple_bonfire.png",
    ),
  ),
  MAPLE_BONFIRE_EXPLORATION(
    FireItemDefinition(
      name: "Maple Exploration Bonfire",
      value: 55,
      skillBonus: {SkillId.EXPLORATION: 21},
      duration: Duration(minutes: 21),
      wood: ItemId.MAPLE_LOGS,
      reagent: ItemId.AMBERGRIS,
      description:
          "Maple logs burnt with ambergris. +21 exploration while it burns.",
      iconAsset: "assets/images/entities/maple_bonfire.png",
    ),
  ),
  YEW_BONFIRE_STAMINA(
    FireItemDefinition(
      name: "Yew Stamina Bonfire",
      value: 115,
      skillBonus: {SkillId.STAMINA: 34},
      duration: Duration(minutes: 34),
      wood: ItemId.YEW_LOGS,
      reagent: ItemId.DRY_TWIGS,
      description: "Yew logs burnt with dry twigs. +34 stamina while it burns.",
      iconAsset: "assets/images/entities/yew_bonfire.png",
    ),
  ),
  YEW_BONFIRE_DEFENCE(
    FireItemDefinition(
      name: "Yew Defence Bonfire",
      value: 115,
      skillBonus: {SkillId.DEFENCE: 34},
      duration: Duration(minutes: 34),
      wood: ItemId.YEW_LOGS,
      reagent: ItemId.TREE_BARK,
      description: "Yew logs burnt with tree bark. +34 defence while it burns.",
      iconAsset: "assets/images/entities/yew_bonfire.png",
    ),
  ),
  YEW_BONFIRE_RECOVERY(
    FireItemDefinition(
      name: "Yew Recovery Bonfire",
      value: 115,
      skillBonus: {SkillId.RECOVERY: 34},
      duration: Duration(minutes: 34),
      wood: ItemId.YEW_LOGS,
      reagent: ItemId.PINE_RESIN,
      description:
          "Yew logs burnt with pine resin. +34 recovery while it burns.",
      iconAsset: "assets/images/entities/yew_bonfire.png",
    ),
  ),
  YEW_BONFIRE_STRENGTH(
    FireItemDefinition(
      name: "Yew Strength Bonfire",
      value: 115,
      skillBonus: {SkillId.STRENGTH: 34},
      duration: Duration(minutes: 34),
      wood: ItemId.YEW_LOGS,
      reagent: ItemId.ACORN,
      description: "Yew logs burnt with acorns. +34 strength while it burns.",
      iconAsset: "assets/images/entities/yew_bonfire.png",
    ),
  ),
  YEW_BONFIRE_ATTACK(
    FireItemDefinition(
      name: "Yew Attack Bonfire",
      value: 115,
      skillBonus: {SkillId.ATTACK: 34},
      duration: Duration(minutes: 34),
      wood: ItemId.YEW_LOGS,
      reagent: ItemId.OAK_GALL,
      description: "Yew logs burnt with oak galls. +34 attack while it burns.",
      iconAsset: "assets/images/entities/yew_bonfire.png",
    ),
  ),
  YEW_BONFIRE_SPEED(
    FireItemDefinition(
      name: "Yew Speed Bonfire",
      value: 115,
      skillBonus: {SkillId.SPEED: 34},
      duration: Duration(minutes: 34),
      wood: ItemId.YEW_LOGS,
      reagent: ItemId.DRY_LEAVES,
      description: "Yew logs burnt with dry leaves. +34 speed while it burns.",
      iconAsset: "assets/images/entities/yew_bonfire.png",
    ),
  ),
  YEW_BONFIRE_HITPOINTS(
    FireItemDefinition(
      name: "Yew Hitpoints Bonfire",
      value: 115,
      skillBonus: {SkillId.HITPOINTS: 34},
      duration: Duration(minutes: 34),
      wood: ItemId.YEW_LOGS,
      reagent: ItemId.OAK_SAP,
      description: "Yew logs burnt with oak sap. +34 hitpoints while it burns.",
      iconAsset: "assets/images/entities/yew_bonfire.png",
    ),
  ),
  YEW_BONFIRE_FISHING(
    FireItemDefinition(
      name: "Yew Fishing Bonfire",
      value: 115,
      skillBonus: {SkillId.FISHING: 34},
      duration: Duration(minutes: 34),
      wood: ItemId.YEW_LOGS,
      reagent: ItemId.CATTAIL_FLUFF,
      description:
          "Yew logs burnt with cattail fluff. +34 fishing while it burns.",
      iconAsset: "assets/images/entities/yew_bonfire.png",
    ),
  ),
  YEW_BONFIRE_COOKING(
    FireItemDefinition(
      name: "Yew Cooking Bonfire",
      value: 115,
      skillBonus: {SkillId.COOKING: 34},
      duration: Duration(minutes: 34),
      wood: ItemId.YEW_LOGS,
      reagent: ItemId.DRIED_REEDS,
      description:
          "Yew logs burnt with dried reeds. +34 cooking while it burns.",
      iconAsset: "assets/images/entities/yew_bonfire.png",
    ),
  ),
  YEW_BONFIRE_WOODCUTTING(
    FireItemDefinition(
      name: "Yew Woodcutting Bonfire",
      value: 115,
      skillBonus: {SkillId.WOODCUTTING: 34},
      duration: Duration(minutes: 34),
      wood: ItemId.YEW_LOGS,
      reagent: ItemId.RIVER_DRIFTWOOD,
      description:
          "Yew logs burnt with river driftwood. +34 woodcutting while it burns.",
      iconAsset: "assets/images/entities/yew_bonfire.png",
    ),
  ),
  YEW_BONFIRE_HERBALISM(
    FireItemDefinition(
      name: "Yew Herbalism Bonfire",
      value: 115,
      skillBonus: {SkillId.HERBALISM: 34},
      duration: Duration(minutes: 34),
      wood: ItemId.YEW_LOGS,
      reagent: ItemId.PEAT_CLOD,
      description:
          "Yew logs burnt with a peat clod. +34 herbalism while it burns.",
      iconAsset: "assets/images/entities/yew_bonfire.png",
    ),
  ),
  YEW_BONFIRE_MINING(
    FireItemDefinition(
      name: "Yew Mining Bonfire",
      value: 115,
      skillBonus: {SkillId.MINING: 34},
      duration: Duration(minutes: 34),
      wood: ItemId.YEW_LOGS,
      reagent: ItemId.DRIED_RUSHES,
      description:
          "Yew logs burnt with dried rushes. +34 mining while it burns.",
      iconAsset: "assets/images/entities/yew_bonfire.png",
    ),
  ),
  YEW_BONFIRE_ALCHEMY(
    FireItemDefinition(
      name: "Yew Alchemy Bonfire",
      value: 115,
      skillBonus: {SkillId.ALCHEMY: 34},
      duration: Duration(minutes: 34),
      wood: ItemId.YEW_LOGS,
      reagent: ItemId.BONE_CORAL,
      description:
          "Yew logs burnt with bone coral. +34 alchemy while it burns.",
      iconAsset: "assets/images/entities/yew_bonfire.png",
    ),
  ),
  YEW_BONFIRE_EXPLORATION(
    FireItemDefinition(
      name: "Yew Exploration Bonfire",
      value: 115,
      skillBonus: {SkillId.EXPLORATION: 34},
      duration: Duration(minutes: 34),
      wood: ItemId.YEW_LOGS,
      reagent: ItemId.AMBERGRIS,
      description:
          "Yew logs burnt with ambergris. +34 exploration while it burns.",
      iconAsset: "assets/images/entities/yew_bonfire.png",
    ),
  ),
  MAGIC_BONFIRE_STAMINA(
    FireItemDefinition(
      name: "Magic Stamina Bonfire",
      value: 240,
      skillBonus: {SkillId.STAMINA: 55},
      duration: Duration(minutes: 55),
      wood: ItemId.MAGIC_LOGS,
      reagent: ItemId.DRY_TWIGS,
      description:
          "Magic logs burnt with dry twigs. +55 stamina while it burns.",
      iconAsset: "assets/images/entities/magic_bonfire.png",
    ),
  ),
  MAGIC_BONFIRE_DEFENCE(
    FireItemDefinition(
      name: "Magic Defence Bonfire",
      value: 240,
      skillBonus: {SkillId.DEFENCE: 55},
      duration: Duration(minutes: 55),
      wood: ItemId.MAGIC_LOGS,
      reagent: ItemId.TREE_BARK,
      description:
          "Magic logs burnt with tree bark. +55 defence while it burns.",
      iconAsset: "assets/images/entities/magic_bonfire.png",
    ),
  ),
  MAGIC_BONFIRE_RECOVERY(
    FireItemDefinition(
      name: "Magic Recovery Bonfire",
      value: 240,
      skillBonus: {SkillId.RECOVERY: 55},
      duration: Duration(minutes: 55),
      wood: ItemId.MAGIC_LOGS,
      reagent: ItemId.PINE_RESIN,
      description:
          "Magic logs burnt with pine resin. +55 recovery while it burns.",
      iconAsset: "assets/images/entities/magic_bonfire.png",
    ),
  ),
  MAGIC_BONFIRE_STRENGTH(
    FireItemDefinition(
      name: "Magic Strength Bonfire",
      value: 240,
      skillBonus: {SkillId.STRENGTH: 55},
      duration: Duration(minutes: 55),
      wood: ItemId.MAGIC_LOGS,
      reagent: ItemId.ACORN,
      description: "Magic logs burnt with acorns. +55 strength while it burns.",
      iconAsset: "assets/images/entities/magic_bonfire.png",
    ),
  ),
  MAGIC_BONFIRE_ATTACK(
    FireItemDefinition(
      name: "Magic Attack Bonfire",
      value: 240,
      skillBonus: {SkillId.ATTACK: 55},
      duration: Duration(minutes: 55),
      wood: ItemId.MAGIC_LOGS,
      reagent: ItemId.OAK_GALL,
      description:
          "Magic logs burnt with oak galls. +55 attack while it burns.",
      iconAsset: "assets/images/entities/magic_bonfire.png",
    ),
  ),
  MAGIC_BONFIRE_SPEED(
    FireItemDefinition(
      name: "Magic Speed Bonfire",
      value: 240,
      skillBonus: {SkillId.SPEED: 55},
      duration: Duration(minutes: 55),
      wood: ItemId.MAGIC_LOGS,
      reagent: ItemId.DRY_LEAVES,
      description:
          "Magic logs burnt with dry leaves. +55 speed while it burns.",
      iconAsset: "assets/images/entities/magic_bonfire.png",
    ),
  ),
  MAGIC_BONFIRE_HITPOINTS(
    FireItemDefinition(
      name: "Magic Hitpoints Bonfire",
      value: 240,
      skillBonus: {SkillId.HITPOINTS: 55},
      duration: Duration(minutes: 55),
      wood: ItemId.MAGIC_LOGS,
      reagent: ItemId.OAK_SAP,
      description:
          "Magic logs burnt with oak sap. +55 hitpoints while it burns.",
      iconAsset: "assets/images/entities/magic_bonfire.png",
    ),
  ),
  MAGIC_BONFIRE_FISHING(
    FireItemDefinition(
      name: "Magic Fishing Bonfire",
      value: 240,
      skillBonus: {SkillId.FISHING: 55},
      duration: Duration(minutes: 55),
      wood: ItemId.MAGIC_LOGS,
      reagent: ItemId.CATTAIL_FLUFF,
      description:
          "Magic logs burnt with cattail fluff. +55 fishing while it burns.",
      iconAsset: "assets/images/entities/magic_bonfire.png",
    ),
  ),
  MAGIC_BONFIRE_COOKING(
    FireItemDefinition(
      name: "Magic Cooking Bonfire",
      value: 240,
      skillBonus: {SkillId.COOKING: 55},
      duration: Duration(minutes: 55),
      wood: ItemId.MAGIC_LOGS,
      reagent: ItemId.DRIED_REEDS,
      description:
          "Magic logs burnt with dried reeds. +55 cooking while it burns.",
      iconAsset: "assets/images/entities/magic_bonfire.png",
    ),
  ),
  MAGIC_BONFIRE_WOODCUTTING(
    FireItemDefinition(
      name: "Magic Woodcutting Bonfire",
      value: 240,
      skillBonus: {SkillId.WOODCUTTING: 55},
      duration: Duration(minutes: 55),
      wood: ItemId.MAGIC_LOGS,
      reagent: ItemId.RIVER_DRIFTWOOD,
      description:
          "Magic logs burnt with river driftwood. +55 woodcutting while it burns.",
      iconAsset: "assets/images/entities/magic_bonfire.png",
    ),
  ),
  MAGIC_BONFIRE_HERBALISM(
    FireItemDefinition(
      name: "Magic Herbalism Bonfire",
      value: 240,
      skillBonus: {SkillId.HERBALISM: 55},
      duration: Duration(minutes: 55),
      wood: ItemId.MAGIC_LOGS,
      reagent: ItemId.PEAT_CLOD,
      description:
          "Magic logs burnt with a peat clod. +55 herbalism while it burns.",
      iconAsset: "assets/images/entities/magic_bonfire.png",
    ),
  ),
  MAGIC_BONFIRE_MINING(
    FireItemDefinition(
      name: "Magic Mining Bonfire",
      value: 240,
      skillBonus: {SkillId.MINING: 55},
      duration: Duration(minutes: 55),
      wood: ItemId.MAGIC_LOGS,
      reagent: ItemId.DRIED_RUSHES,
      description:
          "Magic logs burnt with dried rushes. +55 mining while it burns.",
      iconAsset: "assets/images/entities/magic_bonfire.png",
    ),
  ),
  MAGIC_BONFIRE_ALCHEMY(
    FireItemDefinition(
      name: "Magic Alchemy Bonfire",
      value: 240,
      skillBonus: {SkillId.ALCHEMY: 55},
      duration: Duration(minutes: 55),
      wood: ItemId.MAGIC_LOGS,
      reagent: ItemId.BONE_CORAL,
      description:
          "Magic logs burnt with bone coral. +55 alchemy while it burns.",
      iconAsset: "assets/images/entities/magic_bonfire.png",
    ),
  ),
  MAGIC_BONFIRE_EXPLORATION(
    FireItemDefinition(
      name: "Magic Exploration Bonfire",
      value: 240,
      skillBonus: {SkillId.EXPLORATION: 55},
      duration: Duration(minutes: 55),
      wood: ItemId.MAGIC_LOGS,
      reagent: ItemId.AMBERGRIS,
      description:
          "Magic logs burnt with ambergris. +55 exploration while it burns.",
      iconAsset: "assets/images/entities/magic_bonfire.png",
    ),
  ),

  // ── ARMOR · HELMET ─────────────────────────────────────────────
  // tier ascending
  ROUGH_LEATHER_COIF(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Rough Leather Coif",
      value: 50,
      materialId: EquipmentMaterialId.ROUGH_LEATHER,
      iconAsset: "assets/icons/items/light_leather_coif.png",
    ),
  ),
  TANNED_LEATHER_COIF(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Tanned Leather Coif",
      value: 100,
      materialId: EquipmentMaterialId.TANNED_LEATHER,
      iconAsset: "assets/icons/items/medium_leather_coif.png",
    ),
  ),
  THICK_LEATHER_COIF(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Thick Leather Coif",
      value: 200,
      materialId: EquipmentMaterialId.THICK_LEATHER,
      iconAsset: "assets/icons/items/heavy_leather_coif.png",
    ),
  ),
  RUGGED_LEATHER_COIF(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Rugged Leather Coif",
      value: 400,
      materialId: EquipmentMaterialId.RUGGED_LEATHER,
      iconAsset: "assets/icons/items/light_dragonhide_coif.png",
    ),
  ),
  HARDENED_LEATHER_COIF(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Hardened Leather Coif",
      value: 800,
      materialId: EquipmentMaterialId.HARDENED_LEATHER,
      iconAsset: "assets/icons/items/medium_dragonhide_coif.png",
    ),
  ),
  WILDHIDE_COIF(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Wildhide Coif",
      value: 1600,
      materialId: EquipmentMaterialId.WILDHIDE,
      iconAsset: "assets/icons/items/heavy_dragonhide_coif.png",
    ),
  ),
  ANCIENT_HIDE_COIF(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Ancient Hide Coif",
      value: 3200,
      materialId: EquipmentMaterialId.ANCIENT_HIDE,
      iconAsset: "assets/icons/items/light_demonhide_coif.png",
    ),
  ),
  PRIMAL_HIDE_COIF(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Primal Hide Coif",
      value: 6400,
      materialId: EquipmentMaterialId.PRIMAL_HIDE,
      iconAsset: "assets/icons/items/medium_demonhide_coif.png",
    ),
  ),
  MYTHIC_HIDE_COIF(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Mythic Hide Coif",
      value: 12800,
      materialId: EquipmentMaterialId.MYTHIC_HIDE,
      iconAsset: "assets/icons/items/heavy_demonhide_coif.png",
    ),
  ),
  COPPER_HELMET(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Copper Helmet",
      value: 15,
      materialId: EquipmentMaterialId.COPPER,
      iconAsset: "assets/icons/items/copper_helmet.png",
    ),
  ),
  IRON_HELMET(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Iron Helmet",
      value: 30,
      materialId: EquipmentMaterialId.IRON,
      iconAsset: "assets/icons/items/iron_helmet.png",
    ),
  ),
  STEEL_HELMET(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Steel Helmet",
      value: 60,
      materialId: EquipmentMaterialId.STEEL,
      iconAsset: "assets/icons/items/steel_helmet.png",
    ),
  ),
  MITHRIL_HELMET(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Mithril Helmet",
      value: 120,
      materialId: EquipmentMaterialId.MITHRIL,
      iconAsset: "assets/icons/items/mithril_helmet.png",
    ),
  ),
  ADAMANT_HELMET(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Adamant Helmet",
      value: 240,
      materialId: EquipmentMaterialId.ADAMANT,
      iconAsset: "assets/icons/items/adamant_helmet.png",
    ),
  ),
  RUNE_HELMET(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Rune Helmet",
      value: 480,
      materialId: EquipmentMaterialId.RUNE,
      iconAsset: "assets/icons/items/rune_helmet.png",
    ),
  ),
  DRAGON_HELMET(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Dragon Helmet",
      value: 960,
      materialId: EquipmentMaterialId.DRAGON,
      iconAsset: "assets/icons/items/dragon_helmet.png",
    ),
  ),

  // ── ARMOUR · SHOULDER ───────────────────────────────────────────
  // tier ascending
  ROUGH_LEATHER_SPAULDERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Rough Leather Spaulders",
      value: 100,
      materialId: EquipmentMaterialId.ROUGH_LEATHER,
      iconAsset: "assets/icons/items/light_leather_spaulders.png",
    ),
  ),
  TANNED_LEATHER_SPAULDERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Tanned Leather Spaulders",
      value: 200,
      materialId: EquipmentMaterialId.TANNED_LEATHER,
      iconAsset: "assets/icons/items/medium_leather_spaulders.png",
    ),
  ),
  THICK_LEATHER_SPAULDERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Thick Leather Spaulders",
      value: 400,
      materialId: EquipmentMaterialId.THICK_LEATHER,
      iconAsset: "assets/icons/items/heavy_leather_spaulders.png",
    ),
  ),
  RUGGED_LEATHER_SPAULDERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Rugged Leather Spaulders",
      value: 800,
      materialId: EquipmentMaterialId.RUGGED_LEATHER,
      iconAsset: "assets/icons/items/light_dragonhide_spaulders.png",
    ),
  ),
  HARDENED_LEATHER_SPAULDERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Hardened Leather Spaulders",
      value: 1600,
      materialId: EquipmentMaterialId.HARDENED_LEATHER,
      iconAsset: "assets/icons/items/medium_dragonhide_spaulders.png",
    ),
  ),
  WILDHIDE_SPAULDERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Wildhide Spaulders",
      value: 3200,
      materialId: EquipmentMaterialId.WILDHIDE,
      iconAsset: "assets/icons/items/heavy_dragonhide_spaulders.png",
    ),
  ),
  ANCIENT_HIDE_SPAULDERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Ancient Hide Spaulders",
      value: 6400,
      materialId: EquipmentMaterialId.ANCIENT_HIDE,
      iconAsset: "assets/icons/items/light_demonhide_spaulders.png",
    ),
  ),
  PRIMAL_HIDE_SPAULDERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Primal Hide Spaulders",
      value: 12800,
      materialId: EquipmentMaterialId.PRIMAL_HIDE,
      iconAsset: "assets/icons/items/medium_demonhide_spaulders.png",
    ),
  ),
  MYTHIC_HIDE_SPAULDERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Mythic Hide Spaulders",
      value: 25600,
      materialId: EquipmentMaterialId.MYTHIC_HIDE,
      iconAsset: "assets/icons/items/heavy_demonhide_spaulders.png",
    ),
  ),
  COPPER_PAULDRONS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Copper Pauldrons",
      value: 20,
      materialId: EquipmentMaterialId.COPPER,
      iconAsset: "assets/icons/items/copper_pauldrons.png",
    ),
  ),
  IRON_PAULDRONS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Iron Pauldrons",
      value: 40,
      materialId: EquipmentMaterialId.IRON,
      iconAsset: "assets/icons/items/iron_pauldrons.png",
    ),
  ),
  STEEL_PAULDRONS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Steel Pauldrons",
      value: 80,
      materialId: EquipmentMaterialId.STEEL,
      iconAsset: "assets/icons/items/steel_pauldrons.png",
    ),
  ),
  MITHRIL_PAULDRONS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Mithril Pauldrons",
      value: 160,
      materialId: EquipmentMaterialId.MITHRIL,
      iconAsset: "assets/icons/items/mithril_pauldrons.png",
    ),
  ),
  ADAMANT_PAULDRONS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Adamant Pauldrons",
      value: 320,
      materialId: EquipmentMaterialId.ADAMANT,
      iconAsset: "assets/icons/items/adamant_pauldrons.png",
    ),
  ),
  RUNE_PAULDRONS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Rune Pauldrons",
      value: 640,
      materialId: EquipmentMaterialId.RUNE,
      iconAsset: "assets/icons/items/rune_pauldrons.png",
    ),
  ),
  DRAGON_PAULDRONS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Dragon Pauldrons",
      value: 1280,
      materialId: EquipmentMaterialId.DRAGON,
      iconAsset: "assets/icons/items/dragon_pauldrons.png",
    ),
  ),

  // ── ARMOUR · CHESTPLATE ─────────────────────────────────────────
  // tier ascending
  ROUGH_LEATHER_CHEST(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Rough Leather Jerkin",
      value: 150,
      materialId: EquipmentMaterialId.ROUGH_LEATHER,
      iconAsset: "assets/icons/items/light_leather_chest.png",
    ),
  ),
  TANNED_LEATHER_CHEST(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Tanned Leather Jerkin",
      value: 300,
      materialId: EquipmentMaterialId.TANNED_LEATHER,
      iconAsset: "assets/icons/items/medium_leather_chest.png",
    ),
  ),
  THICK_LEATHER_CHEST(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Thick Leather Jerkin",
      value: 600,
      materialId: EquipmentMaterialId.THICK_LEATHER,
      iconAsset: "assets/icons/items/heavy_leather_chest.png",
    ),
  ),
  RUGGED_LEATHER_CHEST(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Rugged Leather Jerkin",
      value: 1200,
      materialId: EquipmentMaterialId.RUGGED_LEATHER,
      iconAsset: "assets/icons/items/light_dragonhide_chest.png",
    ),
  ),
  HARDENED_LEATHER_CHEST(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Hardened Leather Jerkin",
      value: 2400,
      materialId: EquipmentMaterialId.HARDENED_LEATHER,
      iconAsset: "assets/icons/items/medium_dragonhide_chest.png",
    ),
  ),
  WILDHIDE_CHEST(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Wildhide Jerkin",
      value: 4800,
      materialId: EquipmentMaterialId.WILDHIDE,
      iconAsset: "assets/icons/items/heavy_dragonhide_chest.png",
    ),
  ),
  ANCIENT_HIDE_CHEST(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Ancient Hide Jerkin",
      value: 9600,
      materialId: EquipmentMaterialId.ANCIENT_HIDE,
      iconAsset: "assets/icons/items/light_demonhide_chest.png",
    ),
  ),
  PRIMAL_HIDE_CHEST(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Primal Hide Jerkin",
      value: 19200,
      materialId: EquipmentMaterialId.PRIMAL_HIDE,
      iconAsset: "assets/icons/items/medium_demonhide_chest.png",
    ),
  ),
  MYTHIC_HIDE_CHEST(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Mythic Hide Jerkin",
      value: 38400,
      materialId: EquipmentMaterialId.MYTHIC_HIDE,
      iconAsset: "assets/icons/items/heavy_demonhide_chest.png",
    ),
  ),
  COPPER_CHESTPLATE(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Copper Chestplate",
      value: 25,
      materialId: EquipmentMaterialId.COPPER,
      iconAsset: "assets/icons/items/copper_chestplate.png",
    ),
  ),
  IRON_CHESTPLATE(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Iron Chestplate",
      value: 50,
      materialId: EquipmentMaterialId.IRON,
      iconAsset: "assets/icons/items/iron_chestplate.png",
    ),
  ),
  STEEL_CHESTPLATE(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Steel Chestplate",
      value: 100,
      materialId: EquipmentMaterialId.STEEL,
      iconAsset: "assets/icons/items/steel_chestplate.png",
    ),
  ),
  MITHRIL_CHESTPLATE(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Mithril Chestplate",
      value: 200,
      materialId: EquipmentMaterialId.MITHRIL,
      iconAsset: "assets/icons/items/mithril_chestplate.png",
    ),
  ),
  ADAMANT_CHESTPLATE(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Adamant Chestplate",
      value: 400,
      materialId: EquipmentMaterialId.ADAMANT,
      iconAsset: "assets/icons/items/adamant_chestplate.png",
    ),
  ),
  RUNE_CHESTPLATE(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Rune Chestplate",
      value: 800,
      materialId: EquipmentMaterialId.RUNE,
      iconAsset: "assets/icons/items/rune_chestplate.png",
    ),
  ),
  DRAGON_CHESTPLATE(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Dragon Chestplate",
      value: 1600,
      materialId: EquipmentMaterialId.DRAGON,
      iconAsset: "assets/icons/items/dragon_chestplate.png",
    ),
  ),

  // ── ARMOR · WAIST ───────────────────────────────────────────────
  // tier ascending
  ROUGH_LEATHER_BELT(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WAIST,
      name: "Rough Leather Belt",
      value: 100,
      materialId: EquipmentMaterialId.ROUGH_LEATHER,
      iconAsset: "assets/icons/items/light_leather_belt.png",
    ),
  ),
  TANNED_LEATHER_BELT(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WAIST,
      name: "Tanned Leather Belt",
      value: 200,
      materialId: EquipmentMaterialId.TANNED_LEATHER,
      iconAsset: "assets/icons/items/medium_leather_belt.png",
    ),
  ),
  THICK_LEATHER_BELT(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WAIST,
      name: "Thick Leather Belt",
      value: 400,
      materialId: EquipmentMaterialId.THICK_LEATHER,
      iconAsset: "assets/icons/items/heavy_leather_belt.png",
    ),
  ),
  RUGGED_LEATHER_BELT(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WAIST,
      name: "Rugged Leather Belt",
      value: 800,
      materialId: EquipmentMaterialId.RUGGED_LEATHER,
      iconAsset: "assets/icons/items/light_dragonhide_belt.png",
    ),
  ),
  HARDENED_LEATHER_BELT(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WAIST,
      name: "Hardened Leather Belt",
      value: 1600,
      materialId: EquipmentMaterialId.HARDENED_LEATHER,
      iconAsset: "assets/icons/items/medium_dragonhide_belt.png",
    ),
  ),
  WILDHIDE_BELT(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WAIST,
      name: "Wildhide Belt",
      value: 3200,
      materialId: EquipmentMaterialId.WILDHIDE,
      iconAsset: "assets/icons/items/heavy_dragonhide_belt.png",
    ),
  ),
  ANCIENT_HIDE_BELT(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WAIST,
      name: "Ancient Hide Belt",
      value: 6400,
      materialId: EquipmentMaterialId.ANCIENT_HIDE,
      iconAsset: "assets/icons/items/light_demonhide_belt.png",
    ),
  ),
  PRIMAL_HIDE_BELT(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WAIST,
      name: "Primal Hide Belt",
      value: 12800,
      materialId: EquipmentMaterialId.PRIMAL_HIDE,
      iconAsset: "assets/icons/items/medium_demonhide_belt.png",
    ),
  ),
  MYTHIC_HIDE_BELT(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WAIST,
      name: "Mythic Hide Belt",
      value: 25600,
      materialId: EquipmentMaterialId.MYTHIC_HIDE,
      iconAsset: "assets/icons/items/heavy_demonhide_belt.png",
    ),
  ),
  COPPER_BELT(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WAIST,
      name: "Copper Belt",
      value: 10,
      materialId: EquipmentMaterialId.COPPER,
      iconAsset: "assets/icons/items/copper_belt.png",
    ),
  ),
  IRON_BELT(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WAIST,
      name: "Iron Belt",
      value: 20,
      materialId: EquipmentMaterialId.IRON,
      iconAsset: "assets/icons/items/iron_belt.png",
    ),
  ),
  STEEL_BELT(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WAIST,
      name: "Steel Belt",
      value: 40,
      materialId: EquipmentMaterialId.STEEL,
      iconAsset: "assets/icons/items/steel_belt.png",
    ),
  ),
  MITHRIL_BELT(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WAIST,
      name: "Mithril Belt",
      value: 80,
      materialId: EquipmentMaterialId.MITHRIL,
      iconAsset: "assets/icons/items/mithril_belt.png",
    ),
  ),
  ADAMANT_BELT(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WAIST,
      name: "Adamant Belt",
      value: 160,
      materialId: EquipmentMaterialId.ADAMANT,
      iconAsset: "assets/icons/items/adamant_belt.png",
    ),
  ),
  RUNE_BELT(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WAIST,
      name: "Rune Belt",
      value: 320,
      materialId: EquipmentMaterialId.RUNE,
      iconAsset: "assets/icons/items/rune_belt.png",
    ),
  ),
  DRAGON_BELT(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WAIST,
      name: "Dragon Belt",
      value: 640,
      materialId: EquipmentMaterialId.DRAGON,
      iconAsset: "assets/icons/items/dragon_belt.png",
    ),
  ),

  // ── ARMOR · WRIST ───────────────────────────────────────────────
  // tier ascending
  ROUGH_LEATHER_BRACERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WRIST,
      name: "Rough Leather Bracers",
      value: 100,
      materialId: EquipmentMaterialId.ROUGH_LEATHER,
      iconAsset: "assets/icons/items/light_leather_bracers.png",
    ),
  ),
  TANNED_LEATHER_BRACERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WRIST,
      name: "Tanned Leather Bracers",
      value: 200,
      materialId: EquipmentMaterialId.TANNED_LEATHER,
      iconAsset: "assets/icons/items/medium_leather_bracers.png",
    ),
  ),
  THICK_LEATHER_BRACERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WRIST,
      name: "Thick Leather Bracers",
      value: 400,
      materialId: EquipmentMaterialId.THICK_LEATHER,
      iconAsset: "assets/icons/items/heavy_leather_bracers.png",
    ),
  ),
  RUGGED_LEATHER_BRACERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WRIST,
      name: "Rugged Leather Bracers",
      value: 800,
      materialId: EquipmentMaterialId.RUGGED_LEATHER,
      iconAsset: "assets/icons/items/light_dragonhide_bracers.png",
    ),
  ),
  HARDENED_LEATHER_BRACERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WRIST,
      name: "Hardened Leather Bracers",
      value: 1600,
      materialId: EquipmentMaterialId.HARDENED_LEATHER,
      iconAsset: "assets/icons/items/medium_dragonhide_bracers.png",
    ),
  ),
  WILDHIDE_BRACERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WRIST,
      name: "Wildhide Bracers",
      value: 3200,
      materialId: EquipmentMaterialId.WILDHIDE,
      iconAsset: "assets/icons/items/heavy_dragonhide_bracers.png",
    ),
  ),
  ANCIENT_HIDE_BRACERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WRIST,
      name: "Ancient Hide Bracers",
      value: 6400,
      materialId: EquipmentMaterialId.ANCIENT_HIDE,
      iconAsset: "assets/icons/items/light_demonhide_bracers.png",
    ),
  ),
  PRIMAL_HIDE_BRACERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WRIST,
      name: "Primal Hide Bracers",
      value: 12800,
      materialId: EquipmentMaterialId.PRIMAL_HIDE,
      iconAsset: "assets/icons/items/medium_demonhide_bracers.png",
    ),
  ),
  MYTHIC_HIDE_BRACERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WRIST,
      name: "Mythic Hide Bracers",
      value: 25600,
      materialId: EquipmentMaterialId.MYTHIC_HIDE,
      iconAsset: "assets/icons/items/heavy_demonhide_bracers.png",
    ),
  ),
  COPPER_BRACERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WRIST,
      name: "Copper Bracers",
      value: 10,
      materialId: EquipmentMaterialId.COPPER,
      iconAsset: "assets/icons/items/copper_bracers.png",
    ),
  ),
  IRON_BRACERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WRIST,
      name: "Iron Bracers",
      value: 20,
      materialId: EquipmentMaterialId.IRON,
      iconAsset: "assets/icons/items/iron_bracers.png",
    ),
  ),
  STEEL_BRACERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WRIST,
      name: "Steel Bracers",
      value: 40,
      materialId: EquipmentMaterialId.STEEL,
      iconAsset: "assets/icons/items/steel_bracers.png",
    ),
  ),
  MITHRIL_BRACERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WRIST,
      name: "Mithril Bracers",
      value: 80,
      materialId: EquipmentMaterialId.MITHRIL,
      iconAsset: "assets/icons/items/mithril_bracers.png",
    ),
  ),
  ADAMANT_BRACERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WRIST,
      name: "Adamant Bracers",
      value: 160,
      materialId: EquipmentMaterialId.ADAMANT,
      iconAsset: "assets/icons/items/adamant_bracers.png",
    ),
  ),
  RUNE_BRACERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WRIST,
      name: "Rune Bracers",
      value: 320,
      materialId: EquipmentMaterialId.RUNE,
      iconAsset: "assets/icons/items/rune_bracers.png",
    ),
  ),
  DRAGON_BRACERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WRIST,
      name: "Dragon Bracers",
      value: 640,
      materialId: EquipmentMaterialId.DRAGON,
      iconAsset: "assets/icons/items/dragon_bracers.png",
    ),
  ),
  BRACERS_OF_THE_WOLF(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WRIST,
      name: "Bracers of the Wolf",
      value: 100,
      quality: Rarity.COMMON,
      fibTier: 1,
      statWeights: {SkillId.ATTACK: 1, SkillId.DEFENCE: 1},
      iconAsset: "assets/icons/items/bracers_of_the_wolf.png",
      ungated: true,
    ),
  ),

  // ── ARMOUR · BACK ───────────────────────────────────────────────
  // the stitched leather cloaks, tier ascending
  ROUGH_LEATHER_CLOAK(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Rough Leather Cloak",
      value: 50,
      materialId: EquipmentMaterialId.ROUGH_LEATHER,
      iconAsset: "assets/icons/items/rough_leather_cloak.png",
    ),
  ),
  TANNED_LEATHER_CLOAK(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Tanned Leather Cloak",
      value: 100,
      materialId: EquipmentMaterialId.TANNED_LEATHER,
      iconAsset: "assets/icons/items/tanned_leather_cloak.png",
    ),
  ),
  THICK_LEATHER_CLOAK(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Thick Leather Cloak",
      value: 200,
      materialId: EquipmentMaterialId.THICK_LEATHER,
      iconAsset: "assets/icons/items/thick_leather_cloak.png",
    ),
  ),
  RUGGED_LEATHER_CLOAK(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Rugged Leather Cloak",
      value: 400,
      materialId: EquipmentMaterialId.RUGGED_LEATHER,
      iconAsset: "assets/icons/items/rugged_leather_cloak.png",
    ),
  ),
  HARDENED_LEATHER_CLOAK(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Hardened Leather Cloak",
      value: 800,
      materialId: EquipmentMaterialId.HARDENED_LEATHER,
      iconAsset: "assets/icons/items/hardened_leather_cloak.png",
    ),
  ),
  WILDHIDE_CLOAK(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Wildhide Cloak",
      value: 1600,
      materialId: EquipmentMaterialId.WILDHIDE,
      iconAsset: "assets/icons/items/wildhide_cloak.png",
    ),
  ),
  ANCIENT_HIDE_CLOAK(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Ancient Hide Cloak",
      value: 3200,
      materialId: EquipmentMaterialId.ANCIENT_HIDE,
      iconAsset: "assets/icons/items/ancient_hide_cloak.png",
    ),
  ),
  PRIMAL_HIDE_CLOAK(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Primal Hide Cloak",
      value: 6400,
      materialId: EquipmentMaterialId.PRIMAL_HIDE,
      iconAsset: "assets/icons/items/primal_hide_cloak.png",
    ),
  ),
  MYTHIC_HIDE_CLOAK(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Mythic Hide Cloak",
      value: 12800,
      materialId: EquipmentMaterialId.MYTHIC_HIDE,
      iconAsset: "assets/icons/items/mythic_hide_cloak.png",
    ),
  ),
  // tier ascending
  WOOL_CLOAK(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Wool Cloak",
      value: 60,
      fibTier: 0,
      statWeights: {SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STAMINA,
        SkillId.RECOVERY,
        SkillId.STAMINA,
        SkillId.STAMINA,
      ],
      iconAsset: "assets/icons/items/wool_cloak.png",
      ungated: true,
    ),
  ),
  LINEN_CAPE(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Linen Cape",
      value: 120,
      fibTier: 2,
      statWeights: {SkillId.DEFENCE: 3},
      iconAsset: "assets/icons/items/linen_cape.png",
      ungated: true,
    ),
  ),

  // ── ARMOUR · SKILLING GEAR ──────────────────────────────────────
  // A set per gathering and crafting skill, and one for exploration, a
  // piece in each of six slots, at five tiers. Every piece pours its whole
  // rung into its one skill — +2,
  // +3, +5, +8, +13 a common piece — and asks for 1, 20, 40, 60 or 80 in it
  // (see SkillingGearTier). By skill, then tier, then slot.
  //
  // The Fisher's set comes only out of sunken caches, each tier from the
  // caches of the waters at its level (see sunkenCacheRolls)
  BASIC_FISHERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Basic Fisher's Hat",
      value: 800,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_fishers_hat.png",
    ),
  ),
  BASIC_FISHERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Basic Fisher's Tunic",
      value: 800,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_fishers_tunic.png",
    ),
  ),
  BASIC_FISHERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Basic Fisher's Pants",
      value: 800,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_fishers_pants.png",
    ),
  ),
  BASIC_FISHERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Basic Fisher's Gloves",
      value: 800,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_fishers_gloves.png",
    ),
  ),
  BASIC_FISHERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Basic Fisher's Boots",
      value: 800,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_fishers_boots.png",
    ),
  ),
  BASIC_FISHERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Basic Fisher's Cloak",
      value: 800,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_fishers_cloak.png",
    ),
  ),
  NOVICE_FISHERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Novice Fisher's Hat",
      value: 1600,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_fishers_hat.png",
    ),
  ),
  NOVICE_FISHERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Novice Fisher's Tunic",
      value: 1600,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_fishers_tunic.png",
    ),
  ),
  NOVICE_FISHERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Novice Fisher's Pants",
      value: 1600,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_fishers_pants.png",
    ),
  ),
  NOVICE_FISHERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Novice Fisher's Gloves",
      value: 1600,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_fishers_gloves.png",
    ),
  ),
  NOVICE_FISHERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Novice Fisher's Boots",
      value: 1600,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_fishers_boots.png",
    ),
  ),
  NOVICE_FISHERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Novice Fisher's Cloak",
      value: 1600,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_fishers_cloak.png",
    ),
  ),
  APPRENTICE_FISHERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Apprentice Fisher's Hat",
      value: 3200,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_fishers_hat.png",
    ),
  ),
  APPRENTICE_FISHERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Apprentice Fisher's Tunic",
      value: 3200,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_fishers_tunic.png",
    ),
  ),
  APPRENTICE_FISHERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Apprentice Fisher's Pants",
      value: 3200,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_fishers_pants.png",
    ),
  ),
  APPRENTICE_FISHERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Apprentice Fisher's Gloves",
      value: 3200,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_fishers_gloves.png",
    ),
  ),
  APPRENTICE_FISHERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Apprentice Fisher's Boots",
      value: 3200,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_fishers_boots.png",
    ),
  ),
  APPRENTICE_FISHERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Apprentice Fisher's Cloak",
      value: 3200,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_fishers_cloak.png",
    ),
  ),
  ADVANCED_FISHERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Advanced Fisher's Hat",
      value: 6400,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_fishers_hat.png",
    ),
  ),
  ADVANCED_FISHERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Advanced Fisher's Tunic",
      value: 6400,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_fishers_tunic.png",
    ),
  ),
  ADVANCED_FISHERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Advanced Fisher's Pants",
      value: 6400,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_fishers_pants.png",
    ),
  ),
  ADVANCED_FISHERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Advanced Fisher's Gloves",
      value: 6400,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_fishers_gloves.png",
    ),
  ),
  ADVANCED_FISHERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Advanced Fisher's Boots",
      value: 6400,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_fishers_boots.png",
    ),
  ),
  ADVANCED_FISHERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Advanced Fisher's Cloak",
      value: 6400,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_fishers_cloak.png",
    ),
  ),
  MASTER_FISHERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Master Fisher's Hat",
      value: 12800,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_fishers_hat.png",
    ),
  ),
  MASTER_FISHERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Master Fisher's Tunic",
      value: 12800,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_fishers_tunic.png",
    ),
  ),
  MASTER_FISHERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Master Fisher's Pants",
      value: 12800,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_fishers_pants.png",
    ),
  ),
  MASTER_FISHERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Master Fisher's Gloves",
      value: 12800,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_fishers_gloves.png",
    ),
  ),
  MASTER_FISHERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Master Fisher's Boots",
      value: 12800,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_fishers_boots.png",
    ),
  ),
  MASTER_FISHERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Master Fisher's Cloak",
      value: 12800,
      skill: SkillId.FISHING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_fishers_cloak.png",
    ),
  ),
  BASIC_MINERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Basic Miner's Hat",
      value: 800,
      skill: SkillId.MINING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_miners_hat.png",
    ),
  ),
  BASIC_MINERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Basic Miner's Tunic",
      value: 800,
      skill: SkillId.MINING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_miners_tunic.png",
    ),
  ),
  BASIC_MINERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Basic Miner's Pants",
      value: 800,
      skill: SkillId.MINING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_miners_pants.png",
    ),
  ),
  BASIC_MINERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Basic Miner's Gloves",
      value: 800,
      skill: SkillId.MINING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_miners_gloves.png",
    ),
  ),
  BASIC_MINERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Basic Miner's Boots",
      value: 800,
      skill: SkillId.MINING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_miners_boots.png",
    ),
  ),
  BASIC_MINERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Basic Miner's Cloak",
      value: 800,
      skill: SkillId.MINING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_miners_cloak.png",
    ),
  ),
  NOVICE_MINERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Novice Miner's Hat",
      value: 1600,
      skill: SkillId.MINING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_miners_hat.png",
    ),
  ),
  NOVICE_MINERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Novice Miner's Tunic",
      value: 1600,
      skill: SkillId.MINING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_miners_tunic.png",
    ),
  ),
  NOVICE_MINERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Novice Miner's Pants",
      value: 1600,
      skill: SkillId.MINING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_miners_pants.png",
    ),
  ),
  NOVICE_MINERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Novice Miner's Gloves",
      value: 1600,
      skill: SkillId.MINING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_miners_gloves.png",
    ),
  ),
  NOVICE_MINERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Novice Miner's Boots",
      value: 1600,
      skill: SkillId.MINING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_miners_boots.png",
    ),
  ),
  NOVICE_MINERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Novice Miner's Cloak",
      value: 1600,
      skill: SkillId.MINING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_miners_cloak.png",
    ),
  ),
  APPRENTICE_MINERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Apprentice Miner's Hat",
      value: 3200,
      skill: SkillId.MINING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_miners_hat.png",
    ),
  ),
  APPRENTICE_MINERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Apprentice Miner's Tunic",
      value: 3200,
      skill: SkillId.MINING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_miners_tunic.png",
    ),
  ),
  APPRENTICE_MINERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Apprentice Miner's Pants",
      value: 3200,
      skill: SkillId.MINING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_miners_pants.png",
    ),
  ),
  APPRENTICE_MINERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Apprentice Miner's Gloves",
      value: 3200,
      skill: SkillId.MINING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_miners_gloves.png",
    ),
  ),
  APPRENTICE_MINERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Apprentice Miner's Boots",
      value: 3200,
      skill: SkillId.MINING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_miners_boots.png",
    ),
  ),
  APPRENTICE_MINERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Apprentice Miner's Cloak",
      value: 3200,
      skill: SkillId.MINING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_miners_cloak.png",
    ),
  ),
  ADVANCED_MINERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Advanced Miner's Hat",
      value: 6400,
      skill: SkillId.MINING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_miners_hat.png",
    ),
  ),
  ADVANCED_MINERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Advanced Miner's Tunic",
      value: 6400,
      skill: SkillId.MINING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_miners_tunic.png",
    ),
  ),
  ADVANCED_MINERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Advanced Miner's Pants",
      value: 6400,
      skill: SkillId.MINING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_miners_pants.png",
    ),
  ),
  ADVANCED_MINERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Advanced Miner's Gloves",
      value: 6400,
      skill: SkillId.MINING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_miners_gloves.png",
    ),
  ),
  ADVANCED_MINERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Advanced Miner's Boots",
      value: 6400,
      skill: SkillId.MINING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_miners_boots.png",
    ),
  ),
  ADVANCED_MINERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Advanced Miner's Cloak",
      value: 6400,
      skill: SkillId.MINING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_miners_cloak.png",
    ),
  ),
  MASTER_MINERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Master Miner's Hat",
      value: 12800,
      skill: SkillId.MINING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_miners_hat.png",
    ),
  ),
  MASTER_MINERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Master Miner's Tunic",
      value: 12800,
      skill: SkillId.MINING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_miners_tunic.png",
    ),
  ),
  MASTER_MINERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Master Miner's Pants",
      value: 12800,
      skill: SkillId.MINING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_miners_pants.png",
    ),
  ),
  MASTER_MINERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Master Miner's Gloves",
      value: 12800,
      skill: SkillId.MINING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_miners_gloves.png",
    ),
  ),
  MASTER_MINERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Master Miner's Boots",
      value: 12800,
      skill: SkillId.MINING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_miners_boots.png",
    ),
  ),
  MASTER_MINERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Master Miner's Cloak",
      value: 12800,
      skill: SkillId.MINING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_miners_cloak.png",
    ),
  ),
  BASIC_WOODCUTTERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Basic Woodcutter's Hat",
      value: 800,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_woodcutters_hat.png",
    ),
  ),
  BASIC_WOODCUTTERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Basic Woodcutter's Tunic",
      value: 800,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_woodcutters_tunic.png",
    ),
  ),
  BASIC_WOODCUTTERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Basic Woodcutter's Pants",
      value: 800,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_woodcutters_pants.png",
    ),
  ),
  BASIC_WOODCUTTERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Basic Woodcutter's Gloves",
      value: 800,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_woodcutters_gloves.png",
    ),
  ),
  BASIC_WOODCUTTERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Basic Woodcutter's Boots",
      value: 800,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_woodcutters_boots.png",
    ),
  ),
  BASIC_WOODCUTTERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Basic Woodcutter's Cloak",
      value: 800,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_woodcutters_cloak.png",
    ),
  ),
  NOVICE_WOODCUTTERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Novice Woodcutter's Hat",
      value: 1600,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_woodcutters_hat.png",
    ),
  ),
  NOVICE_WOODCUTTERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Novice Woodcutter's Tunic",
      value: 1600,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_woodcutters_tunic.png",
    ),
  ),
  NOVICE_WOODCUTTERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Novice Woodcutter's Pants",
      value: 1600,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_woodcutters_pants.png",
    ),
  ),
  NOVICE_WOODCUTTERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Novice Woodcutter's Gloves",
      value: 1600,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_woodcutters_gloves.png",
    ),
  ),
  NOVICE_WOODCUTTERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Novice Woodcutter's Boots",
      value: 1600,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_woodcutters_boots.png",
    ),
  ),
  NOVICE_WOODCUTTERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Novice Woodcutter's Cloak",
      value: 1600,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_woodcutters_cloak.png",
    ),
  ),
  APPRENTICE_WOODCUTTERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Apprentice Woodcutter's Hat",
      value: 3200,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_woodcutters_hat.png",
    ),
  ),
  APPRENTICE_WOODCUTTERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Apprentice Woodcutter's Tunic",
      value: 3200,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_woodcutters_tunic.png",
    ),
  ),
  APPRENTICE_WOODCUTTERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Apprentice Woodcutter's Pants",
      value: 3200,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_woodcutters_pants.png",
    ),
  ),
  APPRENTICE_WOODCUTTERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Apprentice Woodcutter's Gloves",
      value: 3200,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_woodcutters_gloves.png",
    ),
  ),
  APPRENTICE_WOODCUTTERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Apprentice Woodcutter's Boots",
      value: 3200,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_woodcutters_boots.png",
    ),
  ),
  APPRENTICE_WOODCUTTERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Apprentice Woodcutter's Cloak",
      value: 3200,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_woodcutters_cloak.png",
    ),
  ),
  ADVANCED_WOODCUTTERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Advanced Woodcutter's Hat",
      value: 6400,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_woodcutters_hat.png",
    ),
  ),
  ADVANCED_WOODCUTTERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Advanced Woodcutter's Tunic",
      value: 6400,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_woodcutters_tunic.png",
    ),
  ),
  ADVANCED_WOODCUTTERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Advanced Woodcutter's Pants",
      value: 6400,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_woodcutters_pants.png",
    ),
  ),
  ADVANCED_WOODCUTTERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Advanced Woodcutter's Gloves",
      value: 6400,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_woodcutters_gloves.png",
    ),
  ),
  ADVANCED_WOODCUTTERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Advanced Woodcutter's Boots",
      value: 6400,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_woodcutters_boots.png",
    ),
  ),
  ADVANCED_WOODCUTTERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Advanced Woodcutter's Cloak",
      value: 6400,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_woodcutters_cloak.png",
    ),
  ),
  MASTER_WOODCUTTERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Master Woodcutter's Hat",
      value: 12800,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_woodcutters_hat.png",
    ),
  ),
  MASTER_WOODCUTTERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Master Woodcutter's Tunic",
      value: 12800,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_woodcutters_tunic.png",
    ),
  ),
  MASTER_WOODCUTTERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Master Woodcutter's Pants",
      value: 12800,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_woodcutters_pants.png",
    ),
  ),
  MASTER_WOODCUTTERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Master Woodcutter's Gloves",
      value: 12800,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_woodcutters_gloves.png",
    ),
  ),
  MASTER_WOODCUTTERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Master Woodcutter's Boots",
      value: 12800,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_woodcutters_boots.png",
    ),
  ),
  MASTER_WOODCUTTERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Master Woodcutter's Cloak",
      value: 12800,
      skill: SkillId.WOODCUTTING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_woodcutters_cloak.png",
    ),
  ),
  BASIC_HERBALISTS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Basic Herbalist's Hat",
      value: 800,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_herbalists_hat.png",
    ),
  ),
  BASIC_HERBALISTS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Basic Herbalist's Tunic",
      value: 800,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_herbalists_tunic.png",
    ),
  ),
  BASIC_HERBALISTS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Basic Herbalist's Pants",
      value: 800,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_herbalists_pants.png",
    ),
  ),
  BASIC_HERBALISTS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Basic Herbalist's Gloves",
      value: 800,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_herbalists_gloves.png",
    ),
  ),
  BASIC_HERBALISTS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Basic Herbalist's Boots",
      value: 800,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_herbalists_boots.png",
    ),
  ),
  BASIC_HERBALISTS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Basic Herbalist's Cloak",
      value: 800,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_herbalists_cloak.png",
    ),
  ),
  NOVICE_HERBALISTS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Novice Herbalist's Hat",
      value: 1600,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_herbalists_hat.png",
    ),
  ),
  NOVICE_HERBALISTS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Novice Herbalist's Tunic",
      value: 1600,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_herbalists_tunic.png",
    ),
  ),
  NOVICE_HERBALISTS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Novice Herbalist's Pants",
      value: 1600,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_herbalists_pants.png",
    ),
  ),
  NOVICE_HERBALISTS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Novice Herbalist's Gloves",
      value: 1600,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_herbalists_gloves.png",
    ),
  ),
  NOVICE_HERBALISTS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Novice Herbalist's Boots",
      value: 1600,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_herbalists_boots.png",
    ),
  ),
  NOVICE_HERBALISTS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Novice Herbalist's Cloak",
      value: 1600,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_herbalists_cloak.png",
    ),
  ),
  APPRENTICE_HERBALISTS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Apprentice Herbalist's Hat",
      value: 3200,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_herbalists_hat.png",
    ),
  ),
  APPRENTICE_HERBALISTS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Apprentice Herbalist's Tunic",
      value: 3200,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_herbalists_tunic.png",
    ),
  ),
  APPRENTICE_HERBALISTS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Apprentice Herbalist's Pants",
      value: 3200,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_herbalists_pants.png",
    ),
  ),
  APPRENTICE_HERBALISTS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Apprentice Herbalist's Gloves",
      value: 3200,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_herbalists_gloves.png",
    ),
  ),
  APPRENTICE_HERBALISTS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Apprentice Herbalist's Boots",
      value: 3200,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_herbalists_boots.png",
    ),
  ),
  APPRENTICE_HERBALISTS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Apprentice Herbalist's Cloak",
      value: 3200,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_herbalists_cloak.png",
    ),
  ),
  ADVANCED_HERBALISTS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Advanced Herbalist's Hat",
      value: 6400,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_herbalists_hat.png",
    ),
  ),
  ADVANCED_HERBALISTS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Advanced Herbalist's Tunic",
      value: 6400,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_herbalists_tunic.png",
    ),
  ),
  ADVANCED_HERBALISTS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Advanced Herbalist's Pants",
      value: 6400,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_herbalists_pants.png",
    ),
  ),
  ADVANCED_HERBALISTS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Advanced Herbalist's Gloves",
      value: 6400,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_herbalists_gloves.png",
    ),
  ),
  ADVANCED_HERBALISTS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Advanced Herbalist's Boots",
      value: 6400,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_herbalists_boots.png",
    ),
  ),
  ADVANCED_HERBALISTS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Advanced Herbalist's Cloak",
      value: 6400,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_herbalists_cloak.png",
    ),
  ),
  MASTER_HERBALISTS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Master Herbalist's Hat",
      value: 12800,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_herbalists_hat.png",
    ),
  ),
  MASTER_HERBALISTS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Master Herbalist's Tunic",
      value: 12800,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_herbalists_tunic.png",
    ),
  ),
  MASTER_HERBALISTS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Master Herbalist's Pants",
      value: 12800,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_herbalists_pants.png",
    ),
  ),
  MASTER_HERBALISTS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Master Herbalist's Gloves",
      value: 12800,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_herbalists_gloves.png",
    ),
  ),
  MASTER_HERBALISTS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Master Herbalist's Boots",
      value: 12800,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_herbalists_boots.png",
    ),
  ),
  MASTER_HERBALISTS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Master Herbalist's Cloak",
      value: 12800,
      skill: SkillId.HERBALISM,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_herbalists_cloak.png",
    ),
  ),
  BASIC_FIREMAKERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Basic Firemaker's Hat",
      value: 800,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_firemakers_hat.png",
    ),
  ),
  BASIC_FIREMAKERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Basic Firemaker's Tunic",
      value: 800,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_firemakers_tunic.png",
    ),
  ),
  BASIC_FIREMAKERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Basic Firemaker's Pants",
      value: 800,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_firemakers_pants.png",
    ),
  ),
  BASIC_FIREMAKERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Basic Firemaker's Gloves",
      value: 800,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_firemakers_gloves.png",
    ),
  ),
  BASIC_FIREMAKERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Basic Firemaker's Boots",
      value: 800,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_firemakers_boots.png",
    ),
  ),
  BASIC_FIREMAKERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Basic Firemaker's Cloak",
      value: 800,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_firemakers_cloak.png",
    ),
  ),
  NOVICE_FIREMAKERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Novice Firemaker's Hat",
      value: 1600,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_firemakers_hat.png",
    ),
  ),
  NOVICE_FIREMAKERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Novice Firemaker's Tunic",
      value: 1600,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_firemakers_tunic.png",
    ),
  ),
  NOVICE_FIREMAKERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Novice Firemaker's Pants",
      value: 1600,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_firemakers_pants.png",
    ),
  ),
  NOVICE_FIREMAKERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Novice Firemaker's Gloves",
      value: 1600,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_firemakers_gloves.png",
    ),
  ),
  NOVICE_FIREMAKERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Novice Firemaker's Boots",
      value: 1600,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_firemakers_boots.png",
    ),
  ),
  NOVICE_FIREMAKERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Novice Firemaker's Cloak",
      value: 1600,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_firemakers_cloak.png",
    ),
  ),
  APPRENTICE_FIREMAKERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Apprentice Firemaker's Hat",
      value: 3200,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_firemakers_hat.png",
    ),
  ),
  APPRENTICE_FIREMAKERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Apprentice Firemaker's Tunic",
      value: 3200,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_firemakers_tunic.png",
    ),
  ),
  APPRENTICE_FIREMAKERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Apprentice Firemaker's Pants",
      value: 3200,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_firemakers_pants.png",
    ),
  ),
  APPRENTICE_FIREMAKERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Apprentice Firemaker's Gloves",
      value: 3200,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_firemakers_gloves.png",
    ),
  ),
  APPRENTICE_FIREMAKERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Apprentice Firemaker's Boots",
      value: 3200,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_firemakers_boots.png",
    ),
  ),
  APPRENTICE_FIREMAKERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Apprentice Firemaker's Cloak",
      value: 3200,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_firemakers_cloak.png",
    ),
  ),
  ADVANCED_FIREMAKERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Advanced Firemaker's Hat",
      value: 6400,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_firemakers_hat.png",
    ),
  ),
  ADVANCED_FIREMAKERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Advanced Firemaker's Tunic",
      value: 6400,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_firemakers_tunic.png",
    ),
  ),
  ADVANCED_FIREMAKERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Advanced Firemaker's Pants",
      value: 6400,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_firemakers_pants.png",
    ),
  ),
  ADVANCED_FIREMAKERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Advanced Firemaker's Gloves",
      value: 6400,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_firemakers_gloves.png",
    ),
  ),
  ADVANCED_FIREMAKERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Advanced Firemaker's Boots",
      value: 6400,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_firemakers_boots.png",
    ),
  ),
  ADVANCED_FIREMAKERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Advanced Firemaker's Cloak",
      value: 6400,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_firemakers_cloak.png",
    ),
  ),
  MASTER_FIREMAKERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Master Firemaker's Hat",
      value: 12800,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_firemakers_hat.png",
    ),
  ),
  MASTER_FIREMAKERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Master Firemaker's Tunic",
      value: 12800,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_firemakers_tunic.png",
    ),
  ),
  MASTER_FIREMAKERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Master Firemaker's Pants",
      value: 12800,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_firemakers_pants.png",
    ),
  ),
  MASTER_FIREMAKERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Master Firemaker's Gloves",
      value: 12800,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_firemakers_gloves.png",
    ),
  ),
  MASTER_FIREMAKERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Master Firemaker's Boots",
      value: 12800,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_firemakers_boots.png",
    ),
  ),
  MASTER_FIREMAKERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Master Firemaker's Cloak",
      value: 12800,
      skill: SkillId.FIREMAKING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_firemakers_cloak.png",
    ),
  ),
  BASIC_COOKS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Basic Cook's Hat",
      value: 800,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_cooks_hat.png",
    ),
  ),
  BASIC_COOKS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Basic Cook's Tunic",
      value: 800,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_cooks_tunic.png",
    ),
  ),
  BASIC_COOKS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Basic Cook's Pants",
      value: 800,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_cooks_pants.png",
    ),
  ),
  BASIC_COOKS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Basic Cook's Gloves",
      value: 800,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_cooks_gloves.png",
    ),
  ),
  BASIC_COOKS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Basic Cook's Boots",
      value: 800,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_cooks_boots.png",
    ),
  ),
  BASIC_COOKS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Basic Cook's Cloak",
      value: 800,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_cooks_cloak.png",
    ),
  ),
  NOVICE_COOKS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Novice Cook's Hat",
      value: 1600,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_cooks_hat.png",
    ),
  ),
  NOVICE_COOKS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Novice Cook's Tunic",
      value: 1600,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_cooks_tunic.png",
    ),
  ),
  NOVICE_COOKS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Novice Cook's Pants",
      value: 1600,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_cooks_pants.png",
    ),
  ),
  NOVICE_COOKS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Novice Cook's Gloves",
      value: 1600,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_cooks_gloves.png",
    ),
  ),
  NOVICE_COOKS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Novice Cook's Boots",
      value: 1600,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_cooks_boots.png",
    ),
  ),
  NOVICE_COOKS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Novice Cook's Cloak",
      value: 1600,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_cooks_cloak.png",
    ),
  ),
  APPRENTICE_COOKS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Apprentice Cook's Hat",
      value: 3200,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_cooks_hat.png",
    ),
  ),
  APPRENTICE_COOKS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Apprentice Cook's Tunic",
      value: 3200,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_cooks_tunic.png",
    ),
  ),
  APPRENTICE_COOKS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Apprentice Cook's Pants",
      value: 3200,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_cooks_pants.png",
    ),
  ),
  APPRENTICE_COOKS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Apprentice Cook's Gloves",
      value: 3200,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_cooks_gloves.png",
    ),
  ),
  APPRENTICE_COOKS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Apprentice Cook's Boots",
      value: 3200,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_cooks_boots.png",
    ),
  ),
  APPRENTICE_COOKS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Apprentice Cook's Cloak",
      value: 3200,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_cooks_cloak.png",
    ),
  ),
  ADVANCED_COOKS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Advanced Cook's Hat",
      value: 6400,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_cooks_hat.png",
    ),
  ),
  ADVANCED_COOKS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Advanced Cook's Tunic",
      value: 6400,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_cooks_tunic.png",
    ),
  ),
  ADVANCED_COOKS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Advanced Cook's Pants",
      value: 6400,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_cooks_pants.png",
    ),
  ),
  ADVANCED_COOKS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Advanced Cook's Gloves",
      value: 6400,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_cooks_gloves.png",
    ),
  ),
  ADVANCED_COOKS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Advanced Cook's Boots",
      value: 6400,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_cooks_boots.png",
    ),
  ),
  ADVANCED_COOKS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Advanced Cook's Cloak",
      value: 6400,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_cooks_cloak.png",
    ),
  ),
  MASTER_COOKS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Master Cook's Hat",
      value: 12800,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_cooks_hat.png",
    ),
  ),
  MASTER_COOKS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Master Cook's Tunic",
      value: 12800,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_cooks_tunic.png",
    ),
  ),
  MASTER_COOKS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Master Cook's Pants",
      value: 12800,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_cooks_pants.png",
    ),
  ),
  MASTER_COOKS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Master Cook's Gloves",
      value: 12800,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_cooks_gloves.png",
    ),
  ),
  MASTER_COOKS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Master Cook's Boots",
      value: 12800,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_cooks_boots.png",
    ),
  ),
  MASTER_COOKS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Master Cook's Cloak",
      value: 12800,
      skill: SkillId.COOKING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_cooks_cloak.png",
    ),
  ),
  BASIC_BLACKSMITHS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Basic Blacksmith's Hat",
      value: 800,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_blacksmiths_hat.png",
    ),
  ),
  BASIC_BLACKSMITHS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Basic Blacksmith's Tunic",
      value: 800,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_blacksmiths_tunic.png",
    ),
  ),
  BASIC_BLACKSMITHS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Basic Blacksmith's Pants",
      value: 800,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_blacksmiths_pants.png",
    ),
  ),
  BASIC_BLACKSMITHS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Basic Blacksmith's Gloves",
      value: 800,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_blacksmiths_gloves.png",
    ),
  ),
  BASIC_BLACKSMITHS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Basic Blacksmith's Boots",
      value: 800,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_blacksmiths_boots.png",
    ),
  ),
  BASIC_BLACKSMITHS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Basic Blacksmith's Cloak",
      value: 800,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_blacksmiths_cloak.png",
    ),
  ),
  NOVICE_BLACKSMITHS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Novice Blacksmith's Hat",
      value: 1600,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_blacksmiths_hat.png",
    ),
  ),
  NOVICE_BLACKSMITHS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Novice Blacksmith's Tunic",
      value: 1600,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_blacksmiths_tunic.png",
    ),
  ),
  NOVICE_BLACKSMITHS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Novice Blacksmith's Pants",
      value: 1600,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_blacksmiths_pants.png",
    ),
  ),
  NOVICE_BLACKSMITHS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Novice Blacksmith's Gloves",
      value: 1600,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_blacksmiths_gloves.png",
    ),
  ),
  NOVICE_BLACKSMITHS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Novice Blacksmith's Boots",
      value: 1600,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_blacksmiths_boots.png",
    ),
  ),
  NOVICE_BLACKSMITHS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Novice Blacksmith's Cloak",
      value: 1600,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_blacksmiths_cloak.png",
    ),
  ),
  APPRENTICE_BLACKSMITHS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Apprentice Blacksmith's Hat",
      value: 3200,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_blacksmiths_hat.png",
    ),
  ),
  APPRENTICE_BLACKSMITHS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Apprentice Blacksmith's Tunic",
      value: 3200,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_blacksmiths_tunic.png",
    ),
  ),
  APPRENTICE_BLACKSMITHS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Apprentice Blacksmith's Pants",
      value: 3200,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_blacksmiths_pants.png",
    ),
  ),
  APPRENTICE_BLACKSMITHS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Apprentice Blacksmith's Gloves",
      value: 3200,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_blacksmiths_gloves.png",
    ),
  ),
  APPRENTICE_BLACKSMITHS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Apprentice Blacksmith's Boots",
      value: 3200,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_blacksmiths_boots.png",
    ),
  ),
  APPRENTICE_BLACKSMITHS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Apprentice Blacksmith's Cloak",
      value: 3200,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_blacksmiths_cloak.png",
    ),
  ),
  ADVANCED_BLACKSMITHS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Advanced Blacksmith's Hat",
      value: 6400,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_blacksmiths_hat.png",
    ),
  ),
  ADVANCED_BLACKSMITHS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Advanced Blacksmith's Tunic",
      value: 6400,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_blacksmiths_tunic.png",
    ),
  ),
  ADVANCED_BLACKSMITHS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Advanced Blacksmith's Pants",
      value: 6400,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_blacksmiths_pants.png",
    ),
  ),
  ADVANCED_BLACKSMITHS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Advanced Blacksmith's Gloves",
      value: 6400,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_blacksmiths_gloves.png",
    ),
  ),
  ADVANCED_BLACKSMITHS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Advanced Blacksmith's Boots",
      value: 6400,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_blacksmiths_boots.png",
    ),
  ),
  ADVANCED_BLACKSMITHS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Advanced Blacksmith's Cloak",
      value: 6400,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_blacksmiths_cloak.png",
    ),
  ),
  MASTER_BLACKSMITHS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Master Blacksmith's Hat",
      value: 12800,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_blacksmiths_hat.png",
    ),
  ),
  MASTER_BLACKSMITHS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Master Blacksmith's Tunic",
      value: 12800,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_blacksmiths_tunic.png",
    ),
  ),
  MASTER_BLACKSMITHS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Master Blacksmith's Pants",
      value: 12800,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_blacksmiths_pants.png",
    ),
  ),
  MASTER_BLACKSMITHS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Master Blacksmith's Gloves",
      value: 12800,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_blacksmiths_gloves.png",
    ),
  ),
  MASTER_BLACKSMITHS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Master Blacksmith's Boots",
      value: 12800,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_blacksmiths_boots.png",
    ),
  ),
  MASTER_BLACKSMITHS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Master Blacksmith's Cloak",
      value: 12800,
      skill: SkillId.BLACKSMITHING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_blacksmiths_cloak.png",
    ),
  ),
  BASIC_ENCHANTERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Basic Enchanter's Hat",
      value: 800,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_enchanters_hat.png",
    ),
  ),
  BASIC_ENCHANTERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Basic Enchanter's Tunic",
      value: 800,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_enchanters_tunic.png",
    ),
  ),
  BASIC_ENCHANTERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Basic Enchanter's Pants",
      value: 800,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_enchanters_pants.png",
    ),
  ),
  BASIC_ENCHANTERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Basic Enchanter's Gloves",
      value: 800,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_enchanters_gloves.png",
    ),
  ),
  BASIC_ENCHANTERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Basic Enchanter's Boots",
      value: 800,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_enchanters_boots.png",
    ),
  ),
  BASIC_ENCHANTERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Basic Enchanter's Cloak",
      value: 800,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_enchanters_cloak.png",
    ),
  ),
  NOVICE_ENCHANTERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Novice Enchanter's Hat",
      value: 1600,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_enchanters_hat.png",
    ),
  ),
  NOVICE_ENCHANTERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Novice Enchanter's Tunic",
      value: 1600,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_enchanters_tunic.png",
    ),
  ),
  NOVICE_ENCHANTERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Novice Enchanter's Pants",
      value: 1600,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_enchanters_pants.png",
    ),
  ),
  NOVICE_ENCHANTERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Novice Enchanter's Gloves",
      value: 1600,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_enchanters_gloves.png",
    ),
  ),
  NOVICE_ENCHANTERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Novice Enchanter's Boots",
      value: 1600,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_enchanters_boots.png",
    ),
  ),
  NOVICE_ENCHANTERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Novice Enchanter's Cloak",
      value: 1600,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_enchanters_cloak.png",
    ),
  ),
  APPRENTICE_ENCHANTERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Apprentice Enchanter's Hat",
      value: 3200,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_enchanters_hat.png",
    ),
  ),
  APPRENTICE_ENCHANTERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Apprentice Enchanter's Tunic",
      value: 3200,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_enchanters_tunic.png",
    ),
  ),
  APPRENTICE_ENCHANTERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Apprentice Enchanter's Pants",
      value: 3200,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_enchanters_pants.png",
    ),
  ),
  APPRENTICE_ENCHANTERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Apprentice Enchanter's Gloves",
      value: 3200,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_enchanters_gloves.png",
    ),
  ),
  APPRENTICE_ENCHANTERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Apprentice Enchanter's Boots",
      value: 3200,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_enchanters_boots.png",
    ),
  ),
  APPRENTICE_ENCHANTERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Apprentice Enchanter's Cloak",
      value: 3200,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_enchanters_cloak.png",
    ),
  ),
  ADVANCED_ENCHANTERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Advanced Enchanter's Hat",
      value: 6400,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_enchanters_hat.png",
    ),
  ),
  ADVANCED_ENCHANTERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Advanced Enchanter's Tunic",
      value: 6400,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_enchanters_tunic.png",
    ),
  ),
  ADVANCED_ENCHANTERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Advanced Enchanter's Pants",
      value: 6400,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_enchanters_pants.png",
    ),
  ),
  ADVANCED_ENCHANTERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Advanced Enchanter's Gloves",
      value: 6400,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_enchanters_gloves.png",
    ),
  ),
  ADVANCED_ENCHANTERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Advanced Enchanter's Boots",
      value: 6400,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_enchanters_boots.png",
    ),
  ),
  ADVANCED_ENCHANTERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Advanced Enchanter's Cloak",
      value: 6400,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_enchanters_cloak.png",
    ),
  ),
  MASTER_ENCHANTERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Master Enchanter's Hat",
      value: 12800,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_enchanters_hat.png",
    ),
  ),
  MASTER_ENCHANTERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Master Enchanter's Tunic",
      value: 12800,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_enchanters_tunic.png",
    ),
  ),
  MASTER_ENCHANTERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Master Enchanter's Pants",
      value: 12800,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_enchanters_pants.png",
    ),
  ),
  MASTER_ENCHANTERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Master Enchanter's Gloves",
      value: 12800,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_enchanters_gloves.png",
    ),
  ),
  MASTER_ENCHANTERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Master Enchanter's Boots",
      value: 12800,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_enchanters_boots.png",
    ),
  ),
  MASTER_ENCHANTERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Master Enchanter's Cloak",
      value: 12800,
      skill: SkillId.ENCHANTING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_enchanters_cloak.png",
    ),
  ),
  BASIC_JEWELERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Basic Jeweler's Hat",
      value: 800,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_jewelers_hat.png",
    ),
  ),
  BASIC_JEWELERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Basic Jeweler's Tunic",
      value: 800,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_jewelers_tunic.png",
    ),
  ),
  BASIC_JEWELERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Basic Jeweler's Pants",
      value: 800,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_jewelers_pants.png",
    ),
  ),
  BASIC_JEWELERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Basic Jeweler's Gloves",
      value: 800,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_jewelers_gloves.png",
    ),
  ),
  BASIC_JEWELERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Basic Jeweler's Boots",
      value: 800,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_jewelers_boots.png",
    ),
  ),
  BASIC_JEWELERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Basic Jeweler's Cloak",
      value: 800,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_jewelers_cloak.png",
    ),
  ),
  NOVICE_JEWELERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Novice Jeweler's Hat",
      value: 1600,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_jewelers_hat.png",
    ),
  ),
  NOVICE_JEWELERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Novice Jeweler's Tunic",
      value: 1600,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_jewelers_tunic.png",
    ),
  ),
  NOVICE_JEWELERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Novice Jeweler's Pants",
      value: 1600,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_jewelers_pants.png",
    ),
  ),
  NOVICE_JEWELERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Novice Jeweler's Gloves",
      value: 1600,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_jewelers_gloves.png",
    ),
  ),
  NOVICE_JEWELERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Novice Jeweler's Boots",
      value: 1600,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_jewelers_boots.png",
    ),
  ),
  NOVICE_JEWELERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Novice Jeweler's Cloak",
      value: 1600,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_jewelers_cloak.png",
    ),
  ),
  APPRENTICE_JEWELERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Apprentice Jeweler's Hat",
      value: 3200,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_jewelers_hat.png",
    ),
  ),
  APPRENTICE_JEWELERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Apprentice Jeweler's Tunic",
      value: 3200,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_jewelers_tunic.png",
    ),
  ),
  APPRENTICE_JEWELERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Apprentice Jeweler's Pants",
      value: 3200,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_jewelers_pants.png",
    ),
  ),
  APPRENTICE_JEWELERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Apprentice Jeweler's Gloves",
      value: 3200,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_jewelers_gloves.png",
    ),
  ),
  APPRENTICE_JEWELERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Apprentice Jeweler's Boots",
      value: 3200,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_jewelers_boots.png",
    ),
  ),
  APPRENTICE_JEWELERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Apprentice Jeweler's Cloak",
      value: 3200,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_jewelers_cloak.png",
    ),
  ),
  ADVANCED_JEWELERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Advanced Jeweler's Hat",
      value: 6400,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_jewelers_hat.png",
    ),
  ),
  ADVANCED_JEWELERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Advanced Jeweler's Tunic",
      value: 6400,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_jewelers_tunic.png",
    ),
  ),
  ADVANCED_JEWELERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Advanced Jeweler's Pants",
      value: 6400,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_jewelers_pants.png",
    ),
  ),
  ADVANCED_JEWELERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Advanced Jeweler's Gloves",
      value: 6400,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_jewelers_gloves.png",
    ),
  ),
  ADVANCED_JEWELERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Advanced Jeweler's Boots",
      value: 6400,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_jewelers_boots.png",
    ),
  ),
  ADVANCED_JEWELERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Advanced Jeweler's Cloak",
      value: 6400,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_jewelers_cloak.png",
    ),
  ),
  MASTER_JEWELERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Master Jeweler's Hat",
      value: 12800,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_jewelers_hat.png",
    ),
  ),
  MASTER_JEWELERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Master Jeweler's Tunic",
      value: 12800,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_jewelers_tunic.png",
    ),
  ),
  MASTER_JEWELERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Master Jeweler's Pants",
      value: 12800,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_jewelers_pants.png",
    ),
  ),
  MASTER_JEWELERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Master Jeweler's Gloves",
      value: 12800,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_jewelers_gloves.png",
    ),
  ),
  MASTER_JEWELERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Master Jeweler's Boots",
      value: 12800,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_jewelers_boots.png",
    ),
  ),
  MASTER_JEWELERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Master Jeweler's Cloak",
      value: 12800,
      skill: SkillId.JEWELCRAFTING,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_jewelers_cloak.png",
    ),
  ),
  BASIC_ALCHEMISTS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Basic Alchemist's Hat",
      value: 800,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_alchemists_hat.png",
    ),
  ),
  BASIC_ALCHEMISTS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Basic Alchemist's Tunic",
      value: 800,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_alchemists_tunic.png",
    ),
  ),
  BASIC_ALCHEMISTS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Basic Alchemist's Pants",
      value: 800,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_alchemists_pants.png",
    ),
  ),
  BASIC_ALCHEMISTS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Basic Alchemist's Gloves",
      value: 800,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_alchemists_gloves.png",
    ),
  ),
  BASIC_ALCHEMISTS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Basic Alchemist's Boots",
      value: 800,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_alchemists_boots.png",
    ),
  ),
  BASIC_ALCHEMISTS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Basic Alchemist's Cloak",
      value: 800,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_alchemists_cloak.png",
    ),
  ),
  NOVICE_ALCHEMISTS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Novice Alchemist's Hat",
      value: 1600,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_alchemists_hat.png",
    ),
  ),
  NOVICE_ALCHEMISTS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Novice Alchemist's Tunic",
      value: 1600,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_alchemists_tunic.png",
    ),
  ),
  NOVICE_ALCHEMISTS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Novice Alchemist's Pants",
      value: 1600,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_alchemists_pants.png",
    ),
  ),
  NOVICE_ALCHEMISTS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Novice Alchemist's Gloves",
      value: 1600,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_alchemists_gloves.png",
    ),
  ),
  NOVICE_ALCHEMISTS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Novice Alchemist's Boots",
      value: 1600,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_alchemists_boots.png",
    ),
  ),
  NOVICE_ALCHEMISTS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Novice Alchemist's Cloak",
      value: 1600,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_alchemists_cloak.png",
    ),
  ),
  APPRENTICE_ALCHEMISTS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Apprentice Alchemist's Hat",
      value: 3200,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_alchemists_hat.png",
    ),
  ),
  APPRENTICE_ALCHEMISTS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Apprentice Alchemist's Tunic",
      value: 3200,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_alchemists_tunic.png",
    ),
  ),
  APPRENTICE_ALCHEMISTS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Apprentice Alchemist's Pants",
      value: 3200,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_alchemists_pants.png",
    ),
  ),
  APPRENTICE_ALCHEMISTS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Apprentice Alchemist's Gloves",
      value: 3200,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_alchemists_gloves.png",
    ),
  ),
  APPRENTICE_ALCHEMISTS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Apprentice Alchemist's Boots",
      value: 3200,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_alchemists_boots.png",
    ),
  ),
  APPRENTICE_ALCHEMISTS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Apprentice Alchemist's Cloak",
      value: 3200,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_alchemists_cloak.png",
    ),
  ),
  ADVANCED_ALCHEMISTS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Advanced Alchemist's Hat",
      value: 6400,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_alchemists_hat.png",
    ),
  ),
  ADVANCED_ALCHEMISTS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Advanced Alchemist's Tunic",
      value: 6400,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_alchemists_tunic.png",
    ),
  ),
  ADVANCED_ALCHEMISTS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Advanced Alchemist's Pants",
      value: 6400,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_alchemists_pants.png",
    ),
  ),
  ADVANCED_ALCHEMISTS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Advanced Alchemist's Gloves",
      value: 6400,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_alchemists_gloves.png",
    ),
  ),
  ADVANCED_ALCHEMISTS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Advanced Alchemist's Boots",
      value: 6400,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_alchemists_boots.png",
    ),
  ),
  ADVANCED_ALCHEMISTS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Advanced Alchemist's Cloak",
      value: 6400,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_alchemists_cloak.png",
    ),
  ),
  MASTER_ALCHEMISTS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Master Alchemist's Hat",
      value: 12800,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_alchemists_hat.png",
    ),
  ),
  MASTER_ALCHEMISTS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Master Alchemist's Tunic",
      value: 12800,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_alchemists_tunic.png",
    ),
  ),
  MASTER_ALCHEMISTS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Master Alchemist's Pants",
      value: 12800,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_alchemists_pants.png",
    ),
  ),
  MASTER_ALCHEMISTS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Master Alchemist's Gloves",
      value: 12800,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_alchemists_gloves.png",
    ),
  ),
  MASTER_ALCHEMISTS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Master Alchemist's Boots",
      value: 12800,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_alchemists_boots.png",
    ),
  ),
  MASTER_ALCHEMISTS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Master Alchemist's Cloak",
      value: 12800,
      skill: SkillId.ALCHEMY,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_alchemists_cloak.png",
    ),
  ),
  BASIC_EXPLORERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Basic Explorer's Hat",
      value: 800,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_explorers_hat.png",
    ),
  ),
  BASIC_EXPLORERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Basic Explorer's Tunic",
      value: 800,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_explorers_tunic.png",
    ),
  ),
  BASIC_EXPLORERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Basic Explorer's Pants",
      value: 800,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_explorers_pants.png",
    ),
  ),
  BASIC_EXPLORERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Basic Explorer's Gloves",
      value: 800,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_explorers_gloves.png",
    ),
  ),
  BASIC_EXPLORERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Basic Explorer's Boots",
      value: 800,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_explorers_boots.png",
    ),
  ),
  BASIC_EXPLORERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Basic Explorer's Cloak",
      value: 800,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.BASIC,
      iconAsset: "assets/icons/items/basic_explorers_cloak.png",
    ),
  ),
  NOVICE_EXPLORERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Novice Explorer's Hat",
      value: 1600,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_explorers_hat.png",
    ),
  ),
  NOVICE_EXPLORERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Novice Explorer's Tunic",
      value: 1600,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_explorers_tunic.png",
    ),
  ),
  NOVICE_EXPLORERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Novice Explorer's Pants",
      value: 1600,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_explorers_pants.png",
    ),
  ),
  NOVICE_EXPLORERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Novice Explorer's Gloves",
      value: 1600,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_explorers_gloves.png",
    ),
  ),
  NOVICE_EXPLORERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Novice Explorer's Boots",
      value: 1600,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_explorers_boots.png",
    ),
  ),
  NOVICE_EXPLORERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Novice Explorer's Cloak",
      value: 1600,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.NOVICE,
      iconAsset: "assets/icons/items/novice_explorers_cloak.png",
    ),
  ),
  APPRENTICE_EXPLORERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Apprentice Explorer's Hat",
      value: 3200,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_explorers_hat.png",
    ),
  ),
  APPRENTICE_EXPLORERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Apprentice Explorer's Tunic",
      value: 3200,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_explorers_tunic.png",
    ),
  ),
  APPRENTICE_EXPLORERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Apprentice Explorer's Pants",
      value: 3200,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_explorers_pants.png",
    ),
  ),
  APPRENTICE_EXPLORERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Apprentice Explorer's Gloves",
      value: 3200,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_explorers_gloves.png",
    ),
  ),
  APPRENTICE_EXPLORERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Apprentice Explorer's Boots",
      value: 3200,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_explorers_boots.png",
    ),
  ),
  APPRENTICE_EXPLORERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Apprentice Explorer's Cloak",
      value: 3200,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.APPRENTICE,
      iconAsset: "assets/icons/items/apprentice_explorers_cloak.png",
    ),
  ),
  ADVANCED_EXPLORERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Advanced Explorer's Hat",
      value: 6400,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_explorers_hat.png",
    ),
  ),
  ADVANCED_EXPLORERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Advanced Explorer's Tunic",
      value: 6400,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_explorers_tunic.png",
    ),
  ),
  ADVANCED_EXPLORERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Advanced Explorer's Pants",
      value: 6400,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_explorers_pants.png",
    ),
  ),
  ADVANCED_EXPLORERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Advanced Explorer's Gloves",
      value: 6400,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_explorers_gloves.png",
    ),
  ),
  ADVANCED_EXPLORERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Advanced Explorer's Boots",
      value: 6400,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_explorers_boots.png",
    ),
  ),
  ADVANCED_EXPLORERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Advanced Explorer's Cloak",
      value: 6400,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.ADVANCED,
      iconAsset: "assets/icons/items/advanced_explorers_cloak.png",
    ),
  ),
  MASTER_EXPLORERS_HAT(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Master Explorer's Hat",
      value: 12800,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_explorers_hat.png",
    ),
  ),
  MASTER_EXPLORERS_TUNIC(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Master Explorer's Tunic",
      value: 12800,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_explorers_tunic.png",
    ),
  ),
  MASTER_EXPLORERS_PANTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Master Explorer's Pants",
      value: 12800,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_explorers_pants.png",
    ),
  ),
  MASTER_EXPLORERS_GLOVES(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Master Explorer's Gloves",
      value: 12800,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_explorers_gloves.png",
    ),
  ),
  MASTER_EXPLORERS_BOOTS(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Master Explorer's Boots",
      value: 12800,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_explorers_boots.png",
    ),
  ),
  MASTER_EXPLORERS_CLOAK(
    SkillingGearDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Master Explorer's Cloak",
      value: 12800,
      skill: SkillId.EXPLORATION,
      tier: SkillingGearTier.MASTER,
      iconAsset: "assets/icons/items/master_explorers_cloak.png",
    ),
  ),

  // ── ARMOUR · LEGS ───────────────────────────────────────────────
  // tier ascending
  ROUGH_LEATHER_PANTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Rough Leather Pants",
      value: 100,
      materialId: EquipmentMaterialId.ROUGH_LEATHER,
      iconAsset: "assets/icons/items/light_leather_pants.png",
    ),
  ),
  TANNED_LEATHER_PANTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Tanned Leather Pants",
      value: 200,
      materialId: EquipmentMaterialId.TANNED_LEATHER,
      iconAsset: "assets/icons/items/medium_leather_pants.png",
    ),
  ),
  THICK_LEATHER_PANTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Thick Leather Pants",
      value: 400,
      materialId: EquipmentMaterialId.THICK_LEATHER,
      iconAsset: "assets/icons/items/heavy_leather_pants.png",
    ),
  ),
  RUGGED_LEATHER_PANTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Rugged Leather Pants",
      value: 800,
      materialId: EquipmentMaterialId.RUGGED_LEATHER,
      iconAsset: "assets/icons/items/light_dragonhide_pants.png",
    ),
  ),
  HARDENED_LEATHER_PANTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Hardened Leather Pants",
      value: 1600,
      materialId: EquipmentMaterialId.HARDENED_LEATHER,
      iconAsset: "assets/icons/items/medium_dragonhide_pants.png",
    ),
  ),
  WILDHIDE_PANTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Wildhide Pants",
      value: 3200,
      materialId: EquipmentMaterialId.WILDHIDE,
      iconAsset: "assets/icons/items/heavy_dragonhide_pants.png",
    ),
  ),
  ANCIENT_HIDE_PANTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Ancient Hide Pants",
      value: 6400,
      materialId: EquipmentMaterialId.ANCIENT_HIDE,
      iconAsset: "assets/icons/items/light_demonhide_pants.png",
    ),
  ),
  PRIMAL_HIDE_PANTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Primal Hide Pants",
      value: 12800,
      materialId: EquipmentMaterialId.PRIMAL_HIDE,
      iconAsset: "assets/icons/items/medium_demonhide_pants.png",
    ),
  ),
  MYTHIC_HIDE_PANTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Mythic Hide Pants",
      value: 25600,
      materialId: EquipmentMaterialId.MYTHIC_HIDE,
      iconAsset: "assets/icons/items/heavy_demonhide_pants.png",
    ),
  ),
  COPPER_LEGS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Copper Leggings",
      value: 20,
      materialId: EquipmentMaterialId.COPPER,
      iconAsset: "assets/icons/items/copper_legs.png",
    ),
  ),
  IRON_LEGS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Iron Leggings",
      value: 40,
      materialId: EquipmentMaterialId.IRON,
      iconAsset: "assets/icons/items/iron_legs.png",
    ),
  ),
  STEEL_LEGS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Steel Leggings",
      value: 80,
      materialId: EquipmentMaterialId.STEEL,
      iconAsset: "assets/icons/items/steel_legs.png",
    ),
  ),
  MITHRIL_LEGS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Mithril Leggings",
      value: 160,
      materialId: EquipmentMaterialId.MITHRIL,
      iconAsset: "assets/icons/items/mithril_legs.png",
    ),
  ),
  ADAMANT_LEGS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Adamant Leggings",
      value: 320,
      materialId: EquipmentMaterialId.ADAMANT,
      iconAsset: "assets/icons/items/adamant_legs.png",
    ),
  ),
  RUNE_LEGS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Rune Leggings",
      value: 640,
      materialId: EquipmentMaterialId.RUNE,
      iconAsset: "assets/icons/items/rune_legs.png",
    ),
  ),
  DRAGON_LEGS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Dragon Leggings",
      value: 1280,
      materialId: EquipmentMaterialId.DRAGON,
      iconAsset: "assets/icons/items/dragon_legs.png",
    ),
  ),

  // ── ARMOUR · BOOTS ──────────────────────────────────────────────
  // tier ascending
  ROUGH_LEATHER_BOOTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Rough Leather Boots",
      value: 50,
      materialId: EquipmentMaterialId.ROUGH_LEATHER,
      iconAsset: "assets/icons/items/light_leather_boots.png",
    ),
  ),
  TANNED_LEATHER_BOOTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Tanned Leather Boots",
      value: 100,
      materialId: EquipmentMaterialId.TANNED_LEATHER,
      iconAsset: "assets/icons/items/medium_leather_boots.png",
    ),
  ),
  THICK_LEATHER_BOOTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Thick Leather Boots",
      value: 200,
      materialId: EquipmentMaterialId.THICK_LEATHER,
      iconAsset: "assets/icons/items/heavy_leather_boots.png",
    ),
  ),
  RUGGED_LEATHER_BOOTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Rugged Leather Boots",
      value: 400,
      materialId: EquipmentMaterialId.RUGGED_LEATHER,
      iconAsset: "assets/icons/items/light_dragonhide_boots.png",
    ),
  ),
  HARDENED_LEATHER_BOOTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Hardened Leather Boots",
      value: 800,
      materialId: EquipmentMaterialId.HARDENED_LEATHER,
      iconAsset: "assets/icons/items/medium_dragonhide_boots.png",
    ),
  ),
  WILDHIDE_BOOTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Wildhide Boots",
      value: 1600,
      materialId: EquipmentMaterialId.WILDHIDE,
      iconAsset: "assets/icons/items/heavy_dragonhide_boots.png",
    ),
  ),
  ANCIENT_HIDE_BOOTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Ancient Hide Boots",
      value: 3200,
      materialId: EquipmentMaterialId.ANCIENT_HIDE,
      iconAsset: "assets/icons/items/light_demonhide_boots.png",
    ),
  ),
  PRIMAL_HIDE_BOOTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Primal Hide Boots",
      value: 6400,
      materialId: EquipmentMaterialId.PRIMAL_HIDE,
      iconAsset: "assets/icons/items/medium_demonhide_boots.png",
    ),
  ),
  MYTHIC_HIDE_BOOTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Mythic Hide Boots",
      value: 12800,
      materialId: EquipmentMaterialId.MYTHIC_HIDE,
      iconAsset: "assets/icons/items/heavy_demonhide_boots.png",
    ),
  ),
  COPPER_BOOTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Copper Boots",
      value: 10,
      materialId: EquipmentMaterialId.COPPER,
      iconAsset: "assets/icons/items/copper_boots.png",
    ),
  ),
  IRON_BOOTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Iron Boots",
      value: 20,
      materialId: EquipmentMaterialId.IRON,
      iconAsset: "assets/icons/items/iron_boots.png",
    ),
  ),
  STEEL_BOOTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Steel Boots",
      value: 40,
      materialId: EquipmentMaterialId.STEEL,
      iconAsset: "assets/icons/items/steel_boots.png",
    ),
  ),
  MITHRIL_BOOTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Mithril Boots",
      value: 80,
      materialId: EquipmentMaterialId.MITHRIL,
      iconAsset: "assets/icons/items/mithril_boots.png",
    ),
  ),
  ADAMANT_BOOTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Adamant Boots",
      value: 160,
      materialId: EquipmentMaterialId.ADAMANT,
      iconAsset: "assets/icons/items/adamant_boots.png",
    ),
  ),
  RUNE_BOOTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Rune Boots",
      value: 320,
      materialId: EquipmentMaterialId.RUNE,
      iconAsset: "assets/icons/items/rune_boots.png",
    ),
  ),
  DRAGON_BOOTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Dragon Boots",
      value: 640,
      materialId: EquipmentMaterialId.DRAGON,
      iconAsset: "assets/icons/items/dragon_boots.png",
    ),
  ),

  // ── ARMOUR · GLOVES ─────────────────────────────────────────────
  // tier ascending
  ROUGH_LEATHER_GLOVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Rough Leather Gloves",
      value: 50,
      materialId: EquipmentMaterialId.ROUGH_LEATHER,
      iconAsset: "assets/icons/items/light_leather_gloves.png",
    ),
  ),
  TANNED_LEATHER_GLOVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Tanned Leather Gloves",
      value: 100,
      materialId: EquipmentMaterialId.TANNED_LEATHER,
      iconAsset: "assets/icons/items/medium_leather_gloves.png",
    ),
  ),
  // ── DUNGEON LOOT STANDARD ───────────────────────────────────────
  // design/DUNGEON_LOOT_STANDARD_DRAFT.md: per dungeon a helm, chest and
  // legs off the bosses, shoulders and a weapon or offhand off the chest,
  // and a flavor piece per boss. Not dropped by anything yet.
  // Grainery
  ROOSTER_CREST_CAP(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Rooster Crest Cap",
      value: 60,
      fibTier: 0,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STAMINA,
        SkillId.STAMINA,
        SkillId.RECOVERY,
        SkillId.STAMINA,
      ],
      description:
          "A felt cap with a red comb stitched on top. Big Red would not miss it.",
      iconAsset: "assets/icons/items/rooster_crest_cap.png",
    ),
  ),
  COWHIDE_JERKIN(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Cowhide Jerkin",
      value: 90,
      fibTier: 0,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STAMINA,
        SkillId.RECOVERY,
        SkillId.STAMINA,
        SkillId.STAMINA,
      ],
      description: "Tanned in the stalls and cut roomy. It smells of hay.",
      iconAsset: "assets/icons/items/cowhide_jerkin.png",
    ),
  ),
  SCARECROW_LEGGINGS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Scarecrow Leggings",
      value: 80,
      fibTier: 0,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STAMINA,
        SkillId.STAMINA,
        SkillId.STAMINA,
        SkillId.RECOVERY,
      ],
      description: "Patched trousers stuffed with straw at the knees.",
      iconAsset: "assets/icons/items/scarecrow_leggings.png",
    ),
  ),
  HAYBALE_PAULDRONS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Haybale Pauldrons",
      value: 70,
      fibTier: 0,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STAMINA,
        SkillId.STAMINA,
        SkillId.RECOVERY,
        SkillId.STAMINA,
      ],
      description: "Bound hay, tight enough to turn a blow.",
      iconAsset: "assets/icons/items/haybale_pauldrons.png",
    ),
  ),
  // Wolf Den
  WOLF_DEN_MANTLE(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Wolf Den Mantle",
      value: 220,
      materialId: EquipmentMaterialId.ROUGH_LEATHER,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
      ],
      description: "A pelt thrown over the shoulders, ears still on.",
      iconAsset: "assets/icons/items/wolf_den_mantle.png",
    ),
  ),
  DEN_FANG(
    WeaponItemDefinition(
      name: "Den Fang",
      value: 220,
      weaponType: WeaponTypeId.DAGGER,
      materialId: EquipmentMaterialId.COPPER,
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.RECOVERY,
        SkillId.SPEED,
        SkillId.STAMINA,
      ],
      description: "A wolf fang ground to an edge and set in a bone grip.",
      iconAsset: "assets/icons/items/den_fang.png",
    ),
  ),
  // Reedmaze
  CROAKERS_HIDE_VEST(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Croaker's Hide Vest",
      value: 180,
      fibTier: 2,
      statWeights: {SkillId.ATTACK: 1, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
      ],
      description:
          "Toad hide, stiff with bog salt. Damp however long it dries.",
      iconAsset: "assets/icons/items/croakers_hide_vest.png",
    ),
  ),
  SNAPJAW_GREAVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Snapjaw Greaves",
      value: 150,
      fibTier: 2,
      statWeights: {SkillId.ATTACK: 1, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
        SkillId.STAMINA,
      ],
      description: "Turtle plates riveted to waxed cloth.",
      iconAsset: "assets/icons/items/snapjaw_greaves.png",
    ),
  ),
  TURTLESHELL_CLOAK(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Turtleshell Cloak",
      value: 120,
      fibTier: 2,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STAMINA,
        SkillId.RECOVERY,
        SkillId.STAMINA,
        SkillId.STRENGTH,
      ],
      description: "Overlapping shell plates on a reed-cord backing.",
      iconAsset: "assets/icons/items/turtleshell_cloak.png",
    ),
  ),
  // Spider Den
  WEAVERS_HOOD(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Weaver's Hood",
      value: 120,
      fibTier: 2,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
      ],
      description: "Silk wound into a hood that never quite stops moving.",
      iconAsset: "assets/icons/items/weavers_hood.png",
    ),
  ),
  COCOONMAIL(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Cocoonmail",
      value: 180,
      fibTier: 2,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.RECOVERY,
        SkillId.SPEED,
        SkillId.STAMINA,
      ],
      description: "Layered cocoon silk, pressed flat and surprisingly hard.",
      iconAsset: "assets/icons/items/cocoonmail.png",
    ),
  ),
  VENOMFANG_DAGGER(
    WeaponItemDefinition(
      name: "Venomfang Dagger",
      value: 130,
      weaponType: WeaponTypeId.DAGGER,
      fibTier: 2,
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
        SkillId.RECOVERY,
      ],
      description: "A spider fang with a groove worn down its length.",
      iconAsset: "assets/icons/items/venomfang_dagger.png",
    ),
  ),
  // Silt Warrens
  WALLOWHIDE_HAUBERK(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Wallowhide Hauberk",
      value: 180,
      fibTier: 2,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
      ],
      description: "Bull hide, cured in mud and pegged flat.",
      iconAsset: "assets/icons/items/wallowhide_hauberk.png",
    ),
  ),
  MUDMAW_HIDE_LEGGINGS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Mudmaw Hide Leggings",
      value: 150,
      fibTier: 2,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
        SkillId.STAMINA,
      ],
      description:
          "Scaled hide, cut from something that had to be dragged out of the channel.",
      iconAsset: "assets/icons/items/mudmaw_hide_leggings.png",
    ),
  ),
  MUDFLAT_PAULDRONS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Mudflat Pauldrons",
      value: 130,
      fibTier: 2,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description: "Baked clay plates over a leather yoke.",
      iconAsset: "assets/icons/items/mudflat_pauldrons.png",
    ),
  ),
  CROCSKIN_CLOAK(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Crocskin Cloak",
      value: 120,
      fibTier: 2,
      statWeights: {SkillId.ATTACK: 1, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.RECOVERY,
        SkillId.STAMINA,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
      ],
      description: "A crocodile hide with the scutes still on.",
      iconAsset: "assets/icons/items/crocskin_cloak.png",
    ),
  ),
  // Drowned Fen
  CROWQUILL_CROWN(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Crowquill Crown",
      value: 120,
      fibTier: 2,
      statWeights: {SkillId.ATTACK: 1, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
      ],
      description: "Black quills fanned around a leather band.",
      iconAsset: "assets/icons/items/crowquill_crown.png",
    ),
  ),
  // the Fenmaw Bloom's core piece: the Crowquill Crown's stats, which it
  // replaced on the Drowned Fen's first floor
  THORNPETAL_CIRCLET(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Thornpetal Circlet",
      value: 120,
      fibTier: 3,
      statWeights: {SkillId.ATTACK: 1, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
      ],
      description: "Hooked red petals ringed tight, never quite closed.",
      iconAsset: "assets/icons/items/thornpetal_circlet.png",
    ),
  ),
  // the Mossheart Colossus's core piece: the Murkjaw Legguards' stats,
  // which it replaced on the Drowned Fen's last floor
  MOSSBOUND_LEGGUARDS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Mossbound Legguards",
      value: 150,
      fibTier: 3,
      statWeights: {SkillId.ATTACK: 1, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
        SkillId.STAMINA,
      ],
      description: "Stone plates grown over with living moss.",
      iconAsset: "assets/icons/items/mossbound_legguards.png",
    ),
  ),
  // the Mossheart Colossus's flavor piece: the Murkjaw Fang Charm's stats
  MOSSHEART_CHARM(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.NECK,
      name: "Mossheart Charm",
      value: 120,
      fibTier: 3,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description: "A green-veined stone from a colossus's chest, still warm.",
      iconAsset: "assets/icons/items/mossheart_charm.png",
    ),
  ),
  MURKJAW_LEGGUARDS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Murkjaw Legguards",
      value: 150,
      fibTier: 3,
      statWeights: {SkillId.ATTACK: 1, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
        SkillId.STAMINA,
      ],
      description:
          "Overlapping scales from the matriarch, smelling of the nest.",
      iconAsset: "assets/icons/items/murkjaw_legguards.png",
    ),
  ),
  FENREAVER(
    WeaponItemDefinition(
      name: "Fenreaver",
      value: 130,
      weaponType: WeaponTypeId.SWORD,
      fibTier: 3,
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description: "A long curved blade of reed-steel, always damp.",
      iconAsset: "assets/icons/items/fenreaver.png",
    ),
  ),
  OOZE_SLICK_GLOVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Ooze-Slick Gloves",
      value: 120,
      fibTier: 3,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STAMINA,
      ],
      description: "Gloves dipped in something that never dries.",
      iconAsset: "assets/icons/items/ooze_slick_gloves.png",
    ),
  ),
  MURKJAW_FANG_CHARM(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.NECK,
      name: "Murkjaw Fang Charm",
      value: 120,
      fibTier: 3,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description: "A matriarch's fang on a cord.",
      iconAsset: "assets/icons/items/murkjaw_fang_charm.png",
    ),
  ),
  // Brinedeep Caves
  BRINECRUSHER_HELM(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Brinecrusher Helm",
      value: 300,
      fibTier: 3,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
      ],
      description: "A crab shell hollowed out and fitted with a strap.",
      iconAsset: "assets/icons/items/brinecrusher_helm.png",
    ),
  ),
  LEVIATHAN_SCALE_GREAVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Leviathan Scale Greaves",
      value: 380,
      fibTier: 3,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
        SkillId.STAMINA,
      ],
      description: "Scales the size of a palm, laced onto a hide backing.",
      iconAsset: "assets/icons/items/leviathan_scale_greaves.png",
    ),
  ),
  CORALPLATE_PAULDRONS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Coralplate Pauldrons",
      value: 330,
      fibTier: 3,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description: "Living coral, long since dead and shaped to the shoulder.",
      iconAsset: "assets/icons/items/coralplate_pauldrons.png",
    ),
  ),
  LEVIATHAN_TOOTH_RING(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FINGER,
      name: "Leviathan Tooth Ring",
      value: 300,
      fibTier: 3,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description: "A tooth, drilled and polished into a heavy band.",
      iconAsset: "assets/icons/items/leviathan_tooth_ring.png",
    ),
  ),
  // Tempest Reach
  SABERTOOTH_HIDE_JERKIN(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Sabertooth Hide Jerkin",
      value: 270,
      fibTier: 4,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
      ],
      description:
          "Spotted hide, tough as boiled leather and a good deal quieter.",
      iconAsset: "assets/icons/items/sabertooth_hide_jerkin.png",
    ),
  ),
  STORMCALLER_PAULDRONS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Stormcaller Pauldrons",
      value: 200,
      fibTier: 4,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.RECOVERY,
        SkillId.SPEED,
        SkillId.STAMINA,
      ],
      description: "Fused sand glass over a leather yoke. Crackles in dry air.",
      iconAsset: "assets/icons/items/stormcaller_pauldrons.png",
    ),
  ),
  WARLORDS_COLLAR(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.NECK,
      name: "Warlord's Collar",
      value: 180,
      fibTier: 4,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.RECOVERY,
      ],
      description: "A spiked iron collar, taken off a warlord.",
      iconAsset: "assets/icons/items/warlords_collar.png",
    ),
  ),
  // Haunted Ruins
  GRAVEKEEPERS_COWL(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Gravekeeper's Cowl",
      value: 180,
      fibTier: 4,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
      ],
      description: "A grey hood that keeps the cold in.",
      iconAsset: "assets/icons/items/gravekeepers_cowl.png",
    ),
  ),
  WRAITHCLOTH_ROBE(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Wraithcloth Robe",
      value: 270,
      fibTier: 4,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
        SkillId.STAMINA,
      ],
      description:
          "Cloth that was woven to be worn by something that was not there.",
      iconAsset: "assets/icons/items/wraithcloth_robe.png",
    ),
  ),
  OSSUARY_GREAVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Ossuary Greaves",
      value: 220,
      fibTier: 4,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description: "Bone plates strung on grave-cloth.",
      iconAsset: "assets/icons/items/ossuary_greaves.png",
    ),
  ),
  // Old Sorrow Mine
  PROSPECTORS_HARDHAT(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Prospector's Hardhat",
      value: 300,
      fibTier: 4,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
      ],
      description:
          "Boiled leather, a lamp bracket, and a dent where something fell.",
      iconAsset: "assets/icons/items/prospectors_hardhat.png",
    ),
  ),
  DUSKWING_JERKIN(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Duskwing Jerkin",
      value: 450,
      fibTier: 4,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
        SkillId.STAMINA,
      ],
      description: "Bat leather, light and warm. It rustles when you walk.",
      iconAsset: "assets/icons/items/duskwing_jerkin.png",
    ),
  ),
  BORER_SHELL_GREAVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Borer Shell Greaves",
      value: 380,
      fibTier: 4,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description:
          "Chitin plates, still faintly ridged where the borer chewed.",
      iconAsset: "assets/icons/items/borer_shell_greaves.png",
    ),
  ),
  BORER_SHELL_BOOTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Borer-Shell Boots",
      value: 300,
      fibTier: 3,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STAMINA,
      ],
      description: "Hobnailed boots with chitin toecaps.",
      iconAsset: "assets/icons/items/borer_shell_boots.png",
    ),
  ),
  // The Redwall Eyrie
  GAZEGLASS_HELM(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Gazeglass Helm",
      value: 300,
      fibTier: 5,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
      ],
      description: "Glass-green scales set around a blank visor.",
      iconAsset: "assets/icons/items/gazeglass_helm.png",
    ),
  ),
  EAGLE_PINION_PAULDRONS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Eagle-Pinion Pauldrons",
      value: 330,
      fibTier: 5,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
        SkillId.STAMINA,
      ],
      description: "Pinions as long as a forearm, folded over the shoulder.",
      iconAsset: "assets/icons/items/eagle_pinion_pauldrons.png",
    ),
  ),
  GAZEGLASS_PENDANT(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.NECK,
      name: "Gazeglass Pendant",
      value: 300,
      fibTier: 5,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description: "A shard of stonegaze glass. It follows you with the eye.",
      iconAsset: "assets/icons/items/gazeglass_pendant.png",
    ),
  ),
  CHIMERA_CLAW_BOOTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Chimera Claw Boots",
      value: 300,
      fibTier: 5,
      statWeights: {SkillId.ATTACK: 1, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STAMINA,
      ],
      description: "Boots with a chimera claw lashed to each heel.",
      iconAsset: "assets/icons/items/chimera_claw_boots.png",
    ),
  ),
  // Gaunt Tor
  HILLSTONE_PAULDRONS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Hillstone Pauldrons",
      value: 330,
      fibTier: 5,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
      ],
      description: "Slabs of hillstone, bored through and strapped.",
      iconAsset: "assets/icons/items/hillstone_pauldrons.png",
    ),
  ),
  GIANTBONE_BRACERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WRIST,
      name: "Giantbone Bracers",
      value: 300,
      fibTier: 5,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description: "Halved giant ribs, bound with sinew.",
      iconAsset: "assets/icons/items/giantbone_bracers.png",
    ),
  ),
  // Spinehold Caverns
  SENTINELS_PLATE(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Sentinel's Plate",
      value: 1280,
      fibTier: 6,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
      ],
      description:
          "Riveted steel, still bright where the sentinel never moved.",
      iconAsset: "assets/icons/items/sentinels_plate.png",
    ),
  ),
  DRAKESCALE_GREAVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Drakescale Greaves",
      value: 1060,
      fibTier: 6,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.RECOVERY,
        SkillId.SPEED,
        SkillId.STAMINA,
      ],
      description: "Drake scales over a quilted lining.",
      iconAsset: "assets/icons/items/drakescale_greaves.png",
    ),
  ),
  RIDGEWATCH_PAULDRONS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Ridgewatch Pauldrons",
      value: 940,
      fibTier: 6,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
        SkillId.RECOVERY,
      ],
      description: "Ridge-forged plate, edged for the long walk down.",
      iconAsset: "assets/icons/items/ridgewatch_pauldrons.png",
    ),
  ),
  // The Ashen Vaults
  WYVERN_SKULL_HELM(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Wyvern Skull Helm",
      value: 850,
      fibTier: 6,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
      ],
      description: "A wyvern skull, hollowed and lined.",
      iconAsset: "assets/icons/items/wyvern_skull_helm.png",
    ),
  ),
  RIDGEHEART_GREAVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Ridgeheart Greaves",
      value: 1060,
      fibTier: 6,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
        SkillId.STAMINA,
      ],
      description: "Cooled slag plates, still warm to the touch.",
      iconAsset: "assets/icons/items/ridgeheart_greaves.png",
    ),
  ),
  EMBERFORGED_BULWARK(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.OFFHAND,
      name: "Emberforged Bulwark",
      value: 1020,
      fibTier: 6,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description:
          "A shield that came out of the furnace heart and never entirely cooled.",
      iconAsset: "assets/icons/items/emberforged_bulwark.png",
    ),
  ),
  // Hoarfrost Hollow
  YETI_HIDE_HELM(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Yeti Hide Helm",
      value: 1700,
      fibTier: 7,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
      ],
      description: "A hood of white fur over a ring of horn.",
      iconAsset: "assets/icons/items/yeti_hide_helm.png",
    ),
  ),
  FROSTGIANT_CUIRASS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Frostgiant Cuirass",
      value: 2550,
      fibTier: 7,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
        SkillId.STAMINA,
      ],
      description: "Giant-sized plate cut down, frost still in the seams.",
      iconAsset: "assets/icons/items/frostgiant_cuirass.png",
    ),
  ),
  WYRMSCALE_GREAVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Wyrmscale Greaves",
      value: 2120,
      fibTier: 7,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description: "Pale scales that stay cold in a forge.",
      iconAsset: "assets/icons/items/wyrmscale_greaves.png",
    ),
  ),
  RIMEPLATE_PAULDRONS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Rimeplate Pauldrons",
      value: 1870,
      fibTier: 7,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
      ],
      description: "Ice-hard plate edged with rime.",
      iconAsset: "assets/icons/items/rimeplate_pauldrons.png",
    ),
  ),
  FROSTBITE_GREATSWORD(
    WeaponItemDefinition(
      name: "Frostbite Greatsword",
      value: 2040,
      weaponType: WeaponTypeId.GREATSWORD,
      fibTier: 7,
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
        SkillId.STAMINA,
      ],
      description: "A blade that takes the heat from the hand holding it.",
      iconAsset: "assets/icons/items/frostbite_greatsword.png",
    ),
  ),
  YETI_CLAW_CHARM(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.NECK,
      name: "Yeti Claw Charm",
      value: 1700,
      fibTier: 7,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description: "A yeti claw on a thong, still rimed.",
      iconAsset: "assets/icons/items/yeti_claw_charm.png",
    ),
  ),
  FROSTGIANT_BOOTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Frostgiant Boots",
      value: 1700,
      fibTier: 7,
      statWeights: {SkillId.ATTACK: 1, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STAMINA,
      ],
      description: "Oversized boots, stuffed with moss for the fit.",
      iconAsset: "assets/icons/items/frostgiant_boots.png",
    ),
  ),
  WYRMSCALE_GAUNTLETS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Wyrmscale Gauntlets",
      value: 1700,
      fibTier: 7,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
        SkillId.STAMINA,
      ],
      description: "Gauntlets of frost wyrm scale.",
      iconAsset: "assets/icons/items/wyrmscale_gauntlets.png",
    ),
  ),
  // Thunderhall
  ROCFEATHER_HELM(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Rocfeather Helm",
      value: 1700,
      fibTier: 7,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
      ],
      description: "A helm crowned with a single roc primary.",
      iconAsset: "assets/icons/items/rocfeather_helm.png",
    ),
  ),
  STORMFEATHER_CUIRASS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Stormfeather Cuirass",
      value: 2550,
      fibTier: 7,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.RECOVERY,
        SkillId.SPEED,
        SkillId.STAMINA,
      ],
      description:
          "Overlapped feathers, stiff as slate and crackling at the edges.",
      iconAsset: "assets/icons/items/stormfeather_cuirass.png",
    ),
  ),
  STORMGIANT_GREAVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Stormgiant Greaves",
      value: 2120,
      fibTier: 7,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
        SkillId.RECOVERY,
      ],
      description: "Greaves hammered from a lightning-struck anvil.",
      iconAsset: "assets/icons/items/stormgiant_greaves.png",
    ),
  ),
  THUNDERHALL_PAULDRONS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Thunderhall Pauldrons",
      value: 1870,
      fibTier: 7,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
      ],
      description: "Plate that hums a half-step below the thunder.",
      iconAsset: "assets/icons/items/thunderhall_pauldrons.png",
    ),
  ),
  STORMSPIKE(
    WeaponItemDefinition(
      name: "Stormspike",
      value: 1870,
      weaponType: WeaponTypeId.DAGGER,
      fibTier: 7,
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.RECOVERY,
        SkillId.SPEED,
        SkillId.STAMINA,
      ],
      description: "A needle of fused lightning glass.",
      iconAsset: "assets/icons/items/stormspike.png",
    ),
  ),
  ROCPLUME_CLOAK(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Rocplume Cloak",
      value: 1700,
      fibTier: 7,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description: "Roc plumes sewn into a cloak that never lies flat.",
      iconAsset: "assets/icons/items/rocplume_cloak.png",
    ),
  ),
  THUNDERBIRD_TALON_GAUNTLETS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Thunderbird Talon Gauntlets",
      value: 1700,
      fibTier: 7,
      statWeights: {SkillId.ATTACK: 1, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
        SkillId.STAMINA,
      ],
      description: "Gauntlets tipped with thunderbird talons.",
      iconAsset: "assets/icons/items/thunderbird_talon_gauntlets.png",
    ),
  ),
  STORMGIANT_BOOTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Stormgiant Boots",
      value: 1700,
      fibTier: 7,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STAMINA,
      ],
      description: "Giant-cut boots that rattle with every step.",
      iconAsset: "assets/icons/items/stormgiant_boots.png",
    ),
  ),
  // The Caldera
  IMP_HORN_HELM(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Imp-Horn Helm",
      value: 1700,
      fibTier: 7,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
      ],
      description: "A helm with two black horns, still warm.",
      iconAsset: "assets/icons/items/imp_horn_helm.png",
    ),
  ),
  HELLPLATE_CUIRASS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Hellplate Cuirass",
      value: 2550,
      fibTier: 7,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
        SkillId.STAMINA,
      ],
      description: "Black plate that has seen the other side of the furnace.",
      iconAsset: "assets/icons/items/hellplate_cuirass.png",
    ),
  ),
  DRAGONSCALE_GREAVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Dragonscale Greaves",
      value: 2120,
      fibTier: 7,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description: "Scales the dragon shed on the lava lake shore.",
      iconAsset: "assets/icons/items/dragonscale_greaves.png",
    ),
  ),
  CINDERPLATE_PAULDRONS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Cinderplate Pauldrons",
      value: 1870,
      fibTier: 7,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
      ],
      description: "Plate crusted with cooled cinder.",
      iconAsset: "assets/icons/items/cinderplate_pauldrons.png",
    ),
  ),
  DRAGONWARD_BULWARK(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.OFFHAND,
      name: "Dragonward Bulwark",
      value: 2040,
      fibTier: 7,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
        SkillId.STAMINA,
      ],
      description: "A shield cut from a single dragon scale.",
      iconAsset: "assets/icons/items/dragonward_bulwark.png",
    ),
  ),
  EMBER_SIGNET(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FINGER,
      name: "Ember Signet",
      value: 1700,
      fibTier: 7,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description: "A signet ring with a coal that never goes out.",
      iconAsset: "assets/icons/items/ember_signet.png",
    ),
  ),
  DEMONHIDE_BRACERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WRIST,
      name: "Demonhide Bracers",
      value: 1700,
      fibTier: 7,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STAMINA,
      ],
      description: "Demon hide, cured over cinders.",
      iconAsset: "assets/icons/items/demonhide_bracers.png",
    ),
  ),
  DRAGONCLAW_GAUNTLETS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Dragonclaw Gauntlets",
      value: 1700,
      fibTier: 7,
      statWeights: {SkillId.ATTACK: 1, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
        SkillId.STAMINA,
      ],
      description: "Gauntlets with a dragon claw on each finger.",
      iconAsset: "assets/icons/items/dragonclaw_gauntlets.png",
    ),
  ),
  // The Redwall Eyrie, the fourth boss's extra
  MATRIARCHS_BROOCH(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.NECK,
      name: "Matriarch's Brooch",
      value: 300,
      fibTier: 5,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description:
          "A tail feather pinned in gold. Redwing wore it on her breast.",
      iconAsset: "assets/icons/items/matriarchs_brooch.png",
    ),
  ),
  // ── ARMOUR · WOLF DEN SET ──────────────────────────────────────
  // Heavy leather split with speed: the combat stat always leads, speed
  // rides second. The minors drop off the den's bosses, the majors from its chest.
  WOLF_DEN_HELM(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Wolf Den Helm",
      value: 200,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.RECOVERY,
        SkillId.SPEED,
        SkillId.STAMINA,
      ],
      materialId: EquipmentMaterialId.ROUGH_LEATHER,
      iconAsset: "assets/icons/items/heavy_leather_coif.png",
    ),
  ),
  WOLF_DEN_CLOAK(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Wolf Den Cloak",
      value: 200,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
        SkillId.RECOVERY,
      ],
      materialId: EquipmentMaterialId.ROUGH_LEATHER,
      iconAsset: "assets/icons/items/wool_cloak.png",
    ),
  ),
  WOLF_DEN_GLOVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Wolf Den Gloves",
      value: 200,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
      ],
      materialId: EquipmentMaterialId.ROUGH_LEATHER,
      iconAsset: "assets/icons/items/heavy_leather_gloves.png",
    ),
  ),
  WOLF_DEN_BOOTS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Wolf Den Boots",
      value: 200,
      statWeights: {SkillId.ATTACK: 1, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
      ],
      materialId: EquipmentMaterialId.ROUGH_LEATHER,
      iconAsset: "assets/icons/items/heavy_leather_boots.png",
    ),
  ),
  WOLF_DEN_CHESTGUARD(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Wolf Den Chestguard",
      value: 600,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.RECOVERY,
        SkillId.SPEED,
      ],
      materialId: EquipmentMaterialId.ROUGH_LEATHER,
      iconAsset: "assets/icons/items/heavy_leather_chest.png",
    ),
  ),
  WOLF_DEN_LEGGUARDS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Wolf Den Legguards",
      value: 400,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
        SkillId.STAMINA,
      ],
      materialId: EquipmentMaterialId.ROUGH_LEATHER,
      iconAsset: "assets/icons/items/heavy_leather_pants.png",
    ),
  ),
  // Hides off the den's bosses and chest, on the slots the helm-to-boots set
  // leaves bare: heavy leather with one point of a stat on top.
  BEAR_HIDE_BRACERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WRIST,
      name: "Bear Hide Bracers",
      value: 200,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
        SkillId.STAMINA,
      ],
      materialId: EquipmentMaterialId.ROUGH_LEATHER,
      description: "Cave bear hide, cured stiff and laced to the elbow.",
      iconAsset: "assets/icons/items/heavy_leather_bracers.png",
    ),
  ),
  WOLF_HIDE_BRACERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WRIST,
      name: "Wolf Hide Bracers",
      value: 200,
      statWeights: {SkillId.ATTACK: 3, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
        SkillId.SPEED,
      ],
      materialId: EquipmentMaterialId.THICK_LEATHER,
      description: "Alpha wolf hide, supple enough to run in.",
      iconAsset: "assets/icons/items/heavy_leather_bracers.png",
    ),
  ),
  WOLF_HIDE_BELT(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WAIST,
      name: "Wolf Hide Belt",
      value: 200,
      statWeights: {SkillId.ATTACK: 1, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.RECOVERY,
        SkillId.SPEED,
        SkillId.STAMINA,
      ],
      materialId: EquipmentMaterialId.ROUGH_LEATHER,
      description: "A strip of wolf hide, pulled tight for the chase.",
      iconAsset: "assets/icons/items/heavy_leather_belt.png",
    ),
  ),
  THICK_LEATHER_GLOVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Thick Leather Gloves",
      value: 200,
      materialId: EquipmentMaterialId.THICK_LEATHER,
      iconAsset: "assets/icons/items/heavy_leather_gloves.png",
    ),
  ),
  RUGGED_LEATHER_GLOVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Rugged Leather Gloves",
      value: 400,
      materialId: EquipmentMaterialId.RUGGED_LEATHER,
      iconAsset: "assets/icons/items/light_dragonhide_gloves.png",
    ),
  ),
  HARDENED_LEATHER_GLOVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Hardened Leather Gloves",
      value: 800,
      materialId: EquipmentMaterialId.HARDENED_LEATHER,
      iconAsset: "assets/icons/items/medium_dragonhide_gloves.png",
    ),
  ),
  WILDHIDE_GLOVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Wildhide Gloves",
      value: 1600,
      materialId: EquipmentMaterialId.WILDHIDE,
      iconAsset: "assets/icons/items/heavy_dragonhide_gloves.png",
    ),
  ),
  ANCIENT_HIDE_GLOVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Ancient Hide Gloves",
      value: 3200,
      materialId: EquipmentMaterialId.ANCIENT_HIDE,
      iconAsset: "assets/icons/items/light_demonhide_gloves.png",
    ),
  ),
  PRIMAL_HIDE_GLOVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Primal Hide Gloves",
      value: 6400,
      materialId: EquipmentMaterialId.PRIMAL_HIDE,
      iconAsset: "assets/icons/items/medium_demonhide_gloves.png",
    ),
  ),
  MYTHIC_HIDE_GLOVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Mythic Hide Gloves",
      value: 12800,
      materialId: EquipmentMaterialId.MYTHIC_HIDE,
      iconAsset: "assets/icons/items/heavy_demonhide_gloves.png",
    ),
  ),
  COPPER_GLOVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Copper Gloves",
      value: 10,
      materialId: EquipmentMaterialId.COPPER,
      iconAsset: "assets/icons/items/copper_gloves.png",
    ),
  ),
  IRON_GLOVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Iron Gloves",
      value: 20,
      materialId: EquipmentMaterialId.IRON,
      iconAsset: "assets/icons/items/iron_gloves.png",
    ),
  ),
  STEEL_GLOVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Steel Gloves",
      value: 40,
      materialId: EquipmentMaterialId.STEEL,
      iconAsset: "assets/icons/items/steel_gloves.png",
    ),
  ),
  MITHRIL_GLOVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Mithril Gloves",
      value: 80,
      materialId: EquipmentMaterialId.MITHRIL,
      iconAsset: "assets/icons/items/mithril_gloves.png",
    ),
  ),
  ADAMANT_GLOVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Adamant Gloves",
      value: 160,
      materialId: EquipmentMaterialId.ADAMANT,
      iconAsset: "assets/icons/items/adamant_gloves.png",
    ),
  ),
  RUNE_GLOVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Rune Gloves",
      value: 320,
      materialId: EquipmentMaterialId.RUNE,
      iconAsset: "assets/icons/items/rune_gloves.png",
    ),
  ),
  DRAGON_GLOVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Dragon Gloves",
      value: 640,
      materialId: EquipmentMaterialId.DRAGON,
      iconAsset: "assets/icons/items/dragon_gloves.png",
    ),
  ),

  // ── ARMOUR · SHIELD ─────────────────────────────────────────────
  // tier ascending
  // Below the metal ladder: a rung under copper, dropped by the Rotwood
  // Scarecrow rather than smithed. Defence only, like the metal shields.
  WOOD_SHIELD(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.OFFHAND,
      name: "Wood Shield",
      value: 8,
      fibTier: 0,
      statWeights: {SkillId.DEFENCE: 3, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STAMINA,
        SkillId.STAMINA,
        SkillId.RECOVERY,
        SkillId.STAMINA,
      ],
      iconAsset: "assets/icons/items/wood_shield.png",
    ),
  ),
  COPPER_SHIELD(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.OFFHAND,
      name: "Copper Shield",
      value: 15,
      materialId: EquipmentMaterialId.COPPER,
      iconAsset: "assets/icons/items/copper_shield.png",
    ),
  ),
  IRON_SHIELD(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.OFFHAND,
      name: "Iron Shield",
      value: 30,
      materialId: EquipmentMaterialId.IRON,
      iconAsset: "assets/icons/items/iron_shield.png",
    ),
  ),
  STEEL_SHIELD(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.OFFHAND,
      name: "Steel Shield",
      value: 60,
      materialId: EquipmentMaterialId.STEEL,
      iconAsset: "assets/icons/items/steel_shield.png",
    ),
  ),
  MITHRIL_SHIELD(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.OFFHAND,
      name: "Mithril Shield",
      value: 120,
      materialId: EquipmentMaterialId.MITHRIL,
      iconAsset: "assets/icons/items/mithril_shield.png",
    ),
  ),
  ADAMANT_SHIELD(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.OFFHAND,
      name: "Adamant Shield",
      value: 240,
      materialId: EquipmentMaterialId.ADAMANT,
      iconAsset: "assets/icons/items/adamant_shield.png",
    ),
  ),
  RUNE_SHIELD(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.OFFHAND,
      name: "Rune Shield",
      value: 480,
      materialId: EquipmentMaterialId.RUNE,
      iconAsset: "assets/icons/items/rune_shield.png",
    ),
  ),
  DRAGON_SHIELD(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.OFFHAND,
      name: "Dragon Shield",
      value: 960,
      materialId: EquipmentMaterialId.DRAGON,
      iconAsset: "assets/icons/items/dragon_shield.png",
    ),
  ),
  // ── WEAPONS & TOOLS · 2H Swords ────────────────────────────────────
  // tier ascending
  COPPER_GREATSWORD(
    WeaponItemDefinition(
      name: "Copper Greatsword",
      value: 30,
      materialId: EquipmentMaterialId.COPPER,
      weaponType: WeaponTypeId.GREATSWORD,
      iconAsset: "assets/icons/items/copper_greatsword.png",
    ),
  ),
  IRON_GREATSWORD(
    WeaponItemDefinition(
      name: "Iron Greatsword",
      value: 60,
      materialId: EquipmentMaterialId.IRON,
      weaponType: WeaponTypeId.GREATSWORD,
      iconAsset: "assets/icons/items/iron_greatsword.png",
    ),
  ),
  STEEL_GREATSWORD(
    WeaponItemDefinition(
      name: "Steel Greatsword",
      value: 120,
      materialId: EquipmentMaterialId.STEEL,
      weaponType: WeaponTypeId.GREATSWORD,
      iconAsset: "assets/icons/items/steel_greatsword.png",
    ),
  ),
  MITHRIL_GREATSWORD(
    WeaponItemDefinition(
      name: "Mithril Greatsword",
      value: 240,
      materialId: EquipmentMaterialId.MITHRIL,
      weaponType: WeaponTypeId.GREATSWORD,
      iconAsset: "assets/icons/items/mithril_greatsword.png",
    ),
  ),
  BLACK_GREATSWORD(
    WeaponItemDefinition(
      name: "Black Greatsword",
      value: 240,
      materialId: EquipmentMaterialId.STEEL,
      weaponType: WeaponTypeId.GREATSWORD,
      description: "Mithril's equal, blackened and cold to hold.",
      iconAsset: "assets/icons/items/black_greatsword.png",
    ),
  ),
  ADAMANT_GREATSWORD(
    WeaponItemDefinition(
      name: "Adamant Greatsword",
      value: 480,
      materialId: EquipmentMaterialId.ADAMANT,
      weaponType: WeaponTypeId.GREATSWORD,
      iconAsset: "assets/icons/items/adamant_greatsword.png",
    ),
  ),
  RUNE_GREATSWORD(
    WeaponItemDefinition(
      name: "Rune Greatsword",
      value: 960,
      materialId: EquipmentMaterialId.RUNE,
      weaponType: WeaponTypeId.GREATSWORD,
      iconAsset: "assets/icons/items/rune_greatsword.png",
    ),
  ),
  DRAGON_GREATSWORD(
    WeaponItemDefinition(
      name: "Dragon Greatsword",
      value: 1920,
      materialId: EquipmentMaterialId.DRAGON,
      weaponType: WeaponTypeId.GREATSWORD,
      iconAsset: "assets/icons/items/dragon_greatsword.png",
    ),
  ),
  // ── WEAPONS & TOOLS · 1H Swords ────────────────────────────────────
  // tier ascending
  COPPER_SWORD(
    WeaponItemDefinition(
      name: "Copper Sword",
      value: 20,
      materialId: EquipmentMaterialId.COPPER,
      weaponType: WeaponTypeId.SWORD,
      iconAsset: "assets/icons/items/copper_sword.png",
    ),
  ),
  IRON_SWORD(
    WeaponItemDefinition(
      name: "Iron Sword",
      value: 40,
      materialId: EquipmentMaterialId.IRON,
      weaponType: WeaponTypeId.SWORD,
      iconAsset: "assets/icons/items/iron_sword.png",
    ),
  ),
  STEEL_SWORD(
    WeaponItemDefinition(
      name: "Steel Sword",
      value: 80,
      materialId: EquipmentMaterialId.STEEL,
      weaponType: WeaponTypeId.SWORD,
      iconAsset: "assets/icons/items/steel_sword.png",
    ),
  ),
  MITHRIL_SWORD(
    WeaponItemDefinition(
      name: "Mithril Sword",
      value: 160,
      materialId: EquipmentMaterialId.MITHRIL,
      weaponType: WeaponTypeId.SWORD,
      iconAsset: "assets/icons/items/mithril_sword.png",
    ),
  ),
  BLACK_SWORD(
    WeaponItemDefinition(
      name: "Black Sword",
      value: 160,
      materialId: EquipmentMaterialId.STEEL,
      weaponType: WeaponTypeId.SWORD,
      description: "Mithril's equal, blackened and cold to hold.",
      iconAsset: "assets/icons/items/black_sword.png",
    ),
  ),
  ADAMANT_SWORD(
    WeaponItemDefinition(
      name: "Adamant Sword",
      value: 320,
      materialId: EquipmentMaterialId.ADAMANT,
      weaponType: WeaponTypeId.SWORD,
      iconAsset: "assets/icons/items/adamant_sword.png",
    ),
  ),
  RUNE_SWORD(
    WeaponItemDefinition(
      name: "Rune Sword",
      value: 640,
      materialId: EquipmentMaterialId.RUNE,
      weaponType: WeaponTypeId.SWORD,
      iconAsset: "assets/icons/items/rune_sword.png",
    ),
  ),
  DRAGON_SWORD(
    WeaponItemDefinition(
      name: "Dragon Sword",
      value: 1280,
      materialId: EquipmentMaterialId.DRAGON,
      weaponType: WeaponTypeId.SWORD,
      iconAsset: "assets/icons/items/dragon_sword.png",
    ),
  ),
  // ── WEAPONS & TOOLS · DAGGER ────────────────────────────────────
  // tier ascending
  COPPER_DAGGER(
    WeaponItemDefinition(
      name: "Copper Dagger",
      value: 10,
      materialId: EquipmentMaterialId.COPPER,
      weaponType: WeaponTypeId.DAGGER,
      iconAsset: "assets/icons/items/copper_dagger.png",
    ),
  ),
  IRON_DAGGER(
    WeaponItemDefinition(
      name: "Iron Dagger",
      value: 25,
      materialId: EquipmentMaterialId.IRON,
      weaponType: WeaponTypeId.DAGGER,
      iconAsset: "assets/icons/items/iron_dagger.png",
    ),
  ),
  FISHBONE_DAGGER(
    WeaponItemDefinition(
      name: "Fishbone Dagger",
      value: 25,
      weaponType: WeaponTypeId.DAGGER,
      fibTier: 2,
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
      ],
      iconAsset: "assets/icons/items/fishbone_dagger.png",
    ),
  ),
  STEEL_DAGGER(
    WeaponItemDefinition(
      name: "Steel Dagger",
      value: 60,
      materialId: EquipmentMaterialId.STEEL,
      weaponType: WeaponTypeId.DAGGER,
      iconAsset: "assets/icons/items/steel_dagger.png",
    ),
  ),
  MITHRIL_DAGGER(
    WeaponItemDefinition(
      name: "Mithril Dagger",
      value: 150,
      materialId: EquipmentMaterialId.MITHRIL,
      weaponType: WeaponTypeId.DAGGER,
      iconAsset: "assets/icons/items/mithril_dagger.png",
    ),
  ),
  BLACK_DAGGER(
    WeaponItemDefinition(
      name: "Black Dagger",
      value: 150,
      materialId: EquipmentMaterialId.STEEL,
      weaponType: WeaponTypeId.DAGGER,
      description: "Mithril's equal, blackened and cold to hold.",
      iconAsset: "assets/icons/items/black_dagger.png",
    ),
  ),
  ADAMANT_DAGGER(
    WeaponItemDefinition(
      name: "Adamant Dagger",
      value: 300,
      materialId: EquipmentMaterialId.ADAMANT,
      weaponType: WeaponTypeId.DAGGER,
      iconAsset: "assets/icons/items/adamant_dagger.png",
    ),
  ),
  RUNE_DAGGER(
    WeaponItemDefinition(
      name: "Rune Dagger",
      value: 600,
      materialId: EquipmentMaterialId.RUNE,
      weaponType: WeaponTypeId.DAGGER,
      iconAsset: "assets/icons/items/rune_dagger.png",
    ),
  ),
  DRAGON_DAGGER(
    WeaponItemDefinition(
      name: "Dragon Dagger",
      value: 1200,
      materialId: EquipmentMaterialId.DRAGON,
      weaponType: WeaponTypeId.DAGGER,
      iconAsset: "assets/icons/items/dragon_dagger.png",
    ),
  ),

  // ── WEAPONS & TOOLS · AXE ───────────────────────────────────────
  // tier ascending
  STONE_AXE(
    WeaponItemDefinition(
      name: "Stone Axe",
      value: 1,
      weaponType: WeaponTypeId.AXE,
      fibTier: -1,
      iconAsset: "assets/icons/items/stone_axe.png",
    ),
  ),
  COPPER_AXE(
    WeaponItemDefinition(
      name: "Copper Axe",
      value: 10,
      materialId: EquipmentMaterialId.COPPER,
      weaponType: WeaponTypeId.AXE,
      iconAsset: "assets/icons/items/copper_axe.png",
    ),
  ),
  IRON_AXE(
    WeaponItemDefinition(
      name: "Iron Axe",
      value: 25,
      materialId: EquipmentMaterialId.IRON,
      weaponType: WeaponTypeId.AXE,
      iconAsset: "assets/icons/items/iron_axe.png",
    ),
  ),
  STEEL_AXE(
    WeaponItemDefinition(
      name: "Steel Axe",
      value: 60,
      materialId: EquipmentMaterialId.STEEL,
      weaponType: WeaponTypeId.AXE,
      iconAsset: "assets/icons/items/steel_axe.png",
    ),
  ),
  MITHRIL_AXE(
    WeaponItemDefinition(
      name: "Mithril Axe",
      value: 150,
      materialId: EquipmentMaterialId.MITHRIL,
      weaponType: WeaponTypeId.AXE,
      iconAsset: "assets/icons/items/mithril_axe.png",
    ),
  ),
  ADAMANT_AXE(
    WeaponItemDefinition(
      name: "Adamant Axe",
      value: 300,
      materialId: EquipmentMaterialId.ADAMANT,
      weaponType: WeaponTypeId.AXE,
      iconAsset: "assets/icons/items/adamant_axe.png",
    ),
  ),
  RUNE_AXE(
    WeaponItemDefinition(
      name: "Rune Axe",
      value: 600,
      materialId: EquipmentMaterialId.RUNE,
      weaponType: WeaponTypeId.AXE,
      iconAsset: "assets/icons/items/rune_axe.png",
    ),
  ),
  DRAGON_AXE(
    WeaponItemDefinition(
      name: "Dragon Axe",
      value: 1200,
      materialId: EquipmentMaterialId.DRAGON,
      weaponType: WeaponTypeId.AXE,
      iconAsset: "assets/icons/items/dragon_axe.png",
    ),
  ),

  // ── WEAPONS & TOOLS · PICKAXE ───────────────────────────────────
  // tier ascending
  STONE_PICKAXE(
    WeaponItemDefinition(
      name: "Stone Pickaxe",
      value: 1,
      weaponType: WeaponTypeId.PICKAXE,
      fibTier: -1,
      iconAsset: "assets/icons/items/stone_pickaxe.png",
    ),
  ),
  COPPER_PICKAXE(
    WeaponItemDefinition(
      name: "Copper Pickaxe",
      value: 10,
      materialId: EquipmentMaterialId.COPPER,
      weaponType: WeaponTypeId.PICKAXE,
      iconAsset: "assets/icons/items/copper_pickaxe.png",
    ),
  ),
  IRON_PICKAXE(
    WeaponItemDefinition(
      name: "Iron Pickaxe",
      value: 25,
      materialId: EquipmentMaterialId.IRON,
      weaponType: WeaponTypeId.PICKAXE,
      iconAsset: "assets/icons/items/iron_pickaxe.png",
    ),
  ),
  STEEL_PICKAXE(
    WeaponItemDefinition(
      name: "Steel Pickaxe",
      value: 60,
      materialId: EquipmentMaterialId.STEEL,
      weaponType: WeaponTypeId.PICKAXE,
      iconAsset: "assets/icons/items/steel_pickaxe.png",
    ),
  ),
  MITHRIL_PICKAXE(
    WeaponItemDefinition(
      name: "Mithril Pickaxe",
      value: 150,
      materialId: EquipmentMaterialId.MITHRIL,
      weaponType: WeaponTypeId.PICKAXE,
      iconAsset: "assets/icons/items/mithril_pickaxe.png",
    ),
  ),
  ADAMANT_PICKAXE(
    WeaponItemDefinition(
      name: "Adamant Pickaxe",
      value: 300,
      materialId: EquipmentMaterialId.ADAMANT,
      weaponType: WeaponTypeId.PICKAXE,
      iconAsset: "assets/icons/items/adamant_pickaxe.png",
    ),
  ),
  RUNE_PICKAXE(
    WeaponItemDefinition(
      name: "Rune Pickaxe",
      value: 600,
      materialId: EquipmentMaterialId.RUNE,
      weaponType: WeaponTypeId.PICKAXE,
      iconAsset: "assets/icons/items/rune_pickaxe.png",
    ),
  ),
  DRAGON_PICKAXE(
    WeaponItemDefinition(
      name: "Dragon Pickaxe",
      value: 1200,
      materialId: EquipmentMaterialId.DRAGON,
      weaponType: WeaponTypeId.PICKAXE,
      iconAsset: "assets/icons/items/dragon_pickaxe.png",
    ),
  ),

  // ── WEAPONS & TOOLS · COMPASS ───────────────────────────────────
  // tier ascending. Exploration's tool: forged at the anvil beside the
  // pickaxe, one per metal
  COPPER_COMPASS(
    WeaponItemDefinition(
      name: "Copper Compass",
      value: 10,
      materialId: EquipmentMaterialId.COPPER,
      weaponType: WeaponTypeId.COMPASS,
      iconAsset: "assets/icons/items/copper_compass.png",
    ),
  ),
  IRON_COMPASS(
    WeaponItemDefinition(
      name: "Iron Compass",
      value: 25,
      materialId: EquipmentMaterialId.IRON,
      weaponType: WeaponTypeId.COMPASS,
      iconAsset: "assets/icons/items/iron_compass.png",
    ),
  ),
  STEEL_COMPASS(
    WeaponItemDefinition(
      name: "Steel Compass",
      value: 60,
      materialId: EquipmentMaterialId.STEEL,
      weaponType: WeaponTypeId.COMPASS,
      iconAsset: "assets/icons/items/steel_compass.png",
    ),
  ),
  MITHRIL_COMPASS(
    WeaponItemDefinition(
      name: "Mithril Compass",
      value: 150,
      materialId: EquipmentMaterialId.MITHRIL,
      weaponType: WeaponTypeId.COMPASS,
      iconAsset: "assets/icons/items/mithril_compass.png",
    ),
  ),
  ADAMANT_COMPASS(
    WeaponItemDefinition(
      name: "Adamant Compass",
      value: 300,
      materialId: EquipmentMaterialId.ADAMANT,
      weaponType: WeaponTypeId.COMPASS,
      iconAsset: "assets/icons/items/adamant_compass.png",
    ),
  ),
  RUNE_COMPASS(
    WeaponItemDefinition(
      name: "Rune Compass",
      value: 600,
      materialId: EquipmentMaterialId.RUNE,
      weaponType: WeaponTypeId.COMPASS,
      iconAsset: "assets/icons/items/rune_compass.png",
    ),
  ),
  DRAGON_COMPASS(
    WeaponItemDefinition(
      name: "Dragon Compass",
      value: 1200,
      materialId: EquipmentMaterialId.DRAGON,
      weaponType: WeaponTypeId.COMPASS,
      iconAsset: "assets/icons/items/dragon_compass.png",
    ),
  ),

  // ── WEAPONS & TOOLS · SICKLE ────────────────────────────────────
  // tier ascending
  COPPER_SICKLE(
    WeaponItemDefinition(
      name: "Copper Sickle",
      value: 10,
      materialId: EquipmentMaterialId.COPPER,
      weaponType: WeaponTypeId.SICKLE,
      iconAsset: "assets/icons/items/copper_sickle.png",
    ),
  ),
  IRON_SICKLE(
    WeaponItemDefinition(
      name: "Iron Sickle",
      value: 25,
      materialId: EquipmentMaterialId.IRON,
      weaponType: WeaponTypeId.SICKLE,
      iconAsset: "assets/icons/items/iron_sickle.png",
    ),
  ),
  STEEL_SICKLE(
    WeaponItemDefinition(
      name: "Steel Sickle",
      value: 60,
      materialId: EquipmentMaterialId.STEEL,
      weaponType: WeaponTypeId.SICKLE,
      iconAsset: "assets/icons/items/steel_sickle.png",
    ),
  ),
  MITHRIL_SICKLE(
    WeaponItemDefinition(
      name: "Mithril Sickle",
      value: 150,
      materialId: EquipmentMaterialId.MITHRIL,
      weaponType: WeaponTypeId.SICKLE,
      iconAsset: "assets/icons/items/mithril_sickle.png",
    ),
  ),
  ADAMANT_SICKLE(
    WeaponItemDefinition(
      name: "Adamant Sickle",
      value: 300,
      materialId: EquipmentMaterialId.ADAMANT,
      weaponType: WeaponTypeId.SICKLE,
      iconAsset: "assets/icons/items/adamant_sickle.png",
    ),
  ),
  RUNE_SICKLE(
    WeaponItemDefinition(
      name: "Rune Sickle",
      value: 600,
      materialId: EquipmentMaterialId.RUNE,
      weaponType: WeaponTypeId.SICKLE,
      iconAsset: "assets/icons/items/rune_sickle.png",
    ),
  ),
  DRAGON_SICKLE(
    WeaponItemDefinition(
      name: "Dragon Sickle",
      value: 1200,
      materialId: EquipmentMaterialId.DRAGON,
      weaponType: WeaponTypeId.SICKLE,
      iconAsset: "assets/icons/items/dragon_sickle.png",
    ),
  ),

  // ── WEAPONS & TOOLS · FISHING ROD ───────────────────────────────
  // tier ascending
  SIMPLE_FISHING_ROD(
    WeaponItemDefinition(
      name: "Simple Fishing Rod",
      value: 1,
      weaponType: WeaponTypeId.FISHING_ROD,
      fibTier: 0,
      iconAsset: "assets/icons/items/simple_fishing_rod.png",
    ),
  ),
  COPPER_FISHING_ROD(
    WeaponItemDefinition(
      name: "Copper Fishing Rod",
      value: 10,
      materialId: EquipmentMaterialId.COPPER,
      weaponType: WeaponTypeId.FISHING_ROD,
      iconAsset: "assets/icons/items/simple_fishing_rod.png",
    ),
  ),
  IRON_FISHING_ROD(
    WeaponItemDefinition(
      name: "Iron Fishing Rod",
      value: 25,
      materialId: EquipmentMaterialId.IRON,
      weaponType: WeaponTypeId.FISHING_ROD,
      iconAsset: "assets/icons/items/simple_fishing_rod.png",
    ),
  ),
  STEEL_FISHING_ROD(
    WeaponItemDefinition(
      name: "Steel Fishing Rod",
      value: 60,
      materialId: EquipmentMaterialId.STEEL,
      weaponType: WeaponTypeId.FISHING_ROD,
      iconAsset: "assets/icons/items/simple_fishing_rod.png",
    ),
  ),
  MITHRIL_FISHING_ROD(
    WeaponItemDefinition(
      name: "Mithril Fishing Rod",
      value: 150,
      materialId: EquipmentMaterialId.MITHRIL,
      weaponType: WeaponTypeId.FISHING_ROD,
      iconAsset: "assets/icons/items/simple_fishing_rod.png",
    ),
  ),
  ADAMANT_FISHING_ROD(
    WeaponItemDefinition(
      name: "Adamant Fishing Rod",
      value: 300,
      materialId: EquipmentMaterialId.ADAMANT,
      weaponType: WeaponTypeId.FISHING_ROD,
      iconAsset: "assets/icons/items/simple_fishing_rod.png",
    ),
  ),
  RUNE_FISHING_ROD(
    WeaponItemDefinition(
      name: "Rune Fishing Rod",
      value: 600,
      materialId: EquipmentMaterialId.RUNE,
      weaponType: WeaponTypeId.FISHING_ROD,
      iconAsset: "assets/icons/items/simple_fishing_rod.png",
    ),
  ),
  DRAGON_FISHING_ROD(
    WeaponItemDefinition(
      name: "Dragon Fishing Rod",
      value: 1200,
      materialId: EquipmentMaterialId.DRAGON,
      weaponType: WeaponTypeId.FISHING_ROD,
      iconAsset: "assets/icons/items/simple_fishing_rod.png",
    ),
  ),

  // ── WEAPONS & TOOLS · ODDITIES ──────────────────────────────────
  // tier ascending

  // ── BOSS UNIQUES ────────────────────────────────────────────────
  // by source dungeon

  CHICKEN_CHARM(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.NECK,
      name: "Chicken Charm",
      value: 150,
      fibTier: 0,
      statWeights: {SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
      ],
      iconAsset: "assets/icons/items/chicken_charm.png",
    ),
  ),
  REDCAP_RING(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FINGER,
      name: "Redcap Ring",
      value: 150,
      fibTier: 0,
      statWeights: {SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
        SkillId.STRENGTH,
      ],
      description: "A band of hardened fungus, warm to the touch.",
      iconAsset: "assets/icons/items/redcap_ring.png",
    ),
  ),
  MOOD_RING(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FINGER,
      name: "Mood Ring",
      value: 150,
      fibTier: 0,
      statWeights: {SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STAMINA,
        SkillId.RECOVERY,
        SkillId.STAMINA,
        SkillId.RECOVERY,
      ],
      iconAsset: "assets/icons/items/mood_ring.png",
    ),
  ),
  GOD_RING(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FINGER,
      name: "God Ring",
      value: 1,
      description: "Dev item: +1000 to every stat.",
      statWeights: {
        SkillId.STAMINA: 1,
        SkillId.SPEED: 1,
        SkillId.STRENGTH: 1,
        SkillId.RECOVERY: 1,
        SkillId.EXPLORATION: 1,
        SkillId.HITPOINTS: 1,
        SkillId.ATTACK: 1,
        SkillId.RANGED: 1,
        SkillId.MAGIC: 1,
        SkillId.DEFENCE: 1,
        SkillId.WOODCUTTING: 1,
        SkillId.MINING: 1,
        SkillId.FISHING: 1,
        SkillId.HERBALISM: 1,
        SkillId.FIREMAKING: 1,
        SkillId.LEATHERWORKING: 1,
        SkillId.BLACKSMITHING: 1,
        SkillId.TAILORING: 1,
        SkillId.ENCHANTING: 1,
        SkillId.JEWELCRAFTING: 1,
        SkillId.FLETCHING: 1,
        SkillId.COOKING: 1,
        SkillId.ALCHEMY: 1,
      },
      fixedStats: {
        SkillId.STAMINA: 1000,
        SkillId.SPEED: 1000,
        SkillId.STRENGTH: 1000,
        SkillId.RECOVERY: 1000,
        SkillId.EXPLORATION: 1000,
        SkillId.HITPOINTS: 1000,
        SkillId.ATTACK: 1000,
        SkillId.RANGED: 1000,
        SkillId.MAGIC: 1000,
        SkillId.DEFENCE: 1000,
        SkillId.WOODCUTTING: 1000,
        SkillId.MINING: 1000,
        SkillId.FISHING: 1000,
        SkillId.HERBALISM: 1000,
        SkillId.FIREMAKING: 1000,
        SkillId.LEATHERWORKING: 1000,
        SkillId.BLACKSMITHING: 1000,
        SkillId.TAILORING: 1000,
        SkillId.ENCHANTING: 1000,
        SkillId.JEWELCRAFTING: 1000,
        SkillId.FLETCHING: 1000,
        SkillId.COOKING: 1000,
        SkillId.ALCHEMY: 1000,
      },
      iconAsset: "assets/icons/items/mood_ring.png",
    ),
  ),
  PITCHFORK(
    WeaponItemDefinition(
      name: "Pitchfork",
      value: 30,
      weaponType: WeaponTypeId.PITCHFORK,
      fibTier: 0,
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
      ],
      iconAsset: "assets/icons/items/pitchfork.png",
    ),
  ),

  GOBLIN_CROWN(
    EquipmentItemDefinition(
      quality: Rarity.LEGENDARY,
      armorSlot: ArmorSlots.HEAD,
      name: "Goblin Crown",
      value: 150,
      fibTier: 5,
      statWeights: {SkillId.DEFENCE: 12, SkillId.ATTACK: 4},
      catalogSecondaries: [
        SkillId.STAMINA,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
        SkillId.STRENGTH,
      ],
      iconAsset: "assets/icons/items/goblin_crown.png",
    ),
  ),
  GOBLIN_SCEPTER(
    WeaponItemDefinition(
      name: "Goblin Scepter",
      value: 150,
      weaponType: WeaponTypeId.SCEPTER,
      fibTier: 5,
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description: "The Queen's rod of office, still warm.",
      iconAsset: "assets/icons/items/goblin_scepter.png",
    ),
  ),
  SPIDER_SILK_NECKLACE(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.NECK,
      name: "Spider Silk Necklace",
      value: 120,
      fibTier: 3,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
        SkillId.RECOVERY,
      ],
      iconAsset: "assets/icons/items/spider_silk_necklace.png",
    ),
  ),
  WEBBED_CLOAK(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Webbed Cloak",
      value: 100,
      fibTier: 2,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.RECOVERY,
        SkillId.STAMINA,
        SkillId.RECOVERY,
        SkillId.SPEED,
      ],
      description: "Layer on layer of spider webbing, light and tough.",
      iconAsset: "assets/icons/items/webbed_cloak.png",
    ),
  ),
  // Spider Den's speed trim: a bracer off the first boss and a shoulder
  // piece off the last, in the cloak's weave.
  WEBBED_BRACERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WRIST,
      name: "Webbed Bracers",
      value: 100,
      fibTier: 2,
      statWeights: {SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
      ],
      description: "Webbing wound tight about the wrist, light as thread.",
      iconAsset: "assets/icons/items/heavy_leather_bracers.png",
    ),
  ),
  BROODMOTHERS_MANTLE(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Broodmother's Mantle",
      value: 120,
      fibTier: 2,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
        SkillId.RECOVERY,
      ],
      description: "Silk spun over the shoulders of a thousand hatchlings.",
      iconAsset: "assets/icons/items/iron_pauldrons.png",
    ),
  ),
  VENOMFANG_RING(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FINGER,
      name: "Venomfang Ring",
      value: 100,
      fibTier: 2,
      statWeights: {SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.STRENGTH,
      ],
      description: "A spider's fang set in silk-wound bone.",
      iconAsset: "assets/icons/items/venomfang_ring.png",
    ),
  ),

  // Drowned Fen: Spider Den's three pieces at the same strength - two
  // trim pieces at fib 4 off the first two bosses, an epic major at fib 5
  // off the last - on the slots Spider Den leaves empty.
  CROWQUILL_BRACERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WRIST,
      name: "Crowquill Bracers",
      value: 100,
      fibTier: 2,
      statWeights: {SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
      ],
      description: "Black quills bound edge-on along the forearm.",
      iconAsset: "assets/icons/items/crowquill_bracers.png",
    ),
  ),
  // the Fenmaw Bloom's flavor piece: the Crowquill Bracers' stats
  SNARETENDRIL_BRACERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WRIST,
      name: "Snaretendril Bracers",
      value: 100,
      fibTier: 2,
      statWeights: {SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
      ],
      description: "Living tendrils that cinch tighter with every strike.",
      iconAsset: "assets/icons/items/snaretendril_bracers.png",
    ),
  ),
  OOZE_SLICK_BELT(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WAIST,
      name: "Ooze-Slick Belt",
      value: 100,
      fibTier: 3,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
      ],
      description: "Hardened slime, cinched tight. Blows slide off it.",
      iconAsset: "assets/icons/items/ooze_slick_belt.png",
    ),
  ),
  MURKJAW_PAULDRONS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Murkjaw Pauldrons",
      value: 120,
      fibTier: 3,
      statWeights: {SkillId.ATTACK: 1, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
      ],
      description: "The Matriarch's scaled shoulders, still heavy with bog.",
      iconAsset: "assets/icons/items/murkjaw_pauldrons.png",
    ),
  ),
  // Tempest Reach: a rung past the Drowned Fen. The first two bosses each
  // drop a fib 5 armour trim and a weapon at rune damage; Tempest drops a
  // fib 6 major and a weapon at dragon damage. A weapon's fibLevel is its
  // material rung plus its shape's offset, so the sword and scepter sit one
  // higher than the dagger to land on the same rung of damage.
  WARLORDS_CLEAVER(
    WeaponItemDefinition(
      name: "Warlord's Cleaver",
      value: 150,
      weaponType: WeaponTypeId.SWORD,
      fibTier: 4,
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.STAMINA,
      ],
      description: "A notched slab of steel that has ended a lot of raids.",
      iconAsset: "assets/icons/items/warlords_cleaver.png",
    ),
  ),
  WARLORDS_WARHELM(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Warlord's Warhelm",
      value: 130,
      fibTier: 4,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.RECOVERY,
        SkillId.SPEED,
        SkillId.STAMINA,
      ],
      description: "A horned iron helm, dented from the inside out.",
      iconAsset: "assets/icons/items/warlords_warhelm.png",
    ),
  ),
  ALPHAS_FANG(
    WeaponItemDefinition(
      name: "Alpha's Fang",
      value: 150,
      weaponType: WeaponTypeId.DAGGER,
      fibTier: 4,
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.SPEED,
        SkillId.SPEED,
        SkillId.STAMINA,
      ],
      description: "The Alpha's own fang, bound to a bone grip.",
      iconAsset: "assets/icons/items/alphas_fang.png",
    ),
  ),
  ALPHAS_MANTLE(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Alpha's Mantle",
      value: 130,
      fibTier: 4,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.RECOVERY,
        SkillId.SPEED,
        SkillId.STAMINA,
      ],
      description: "A sabertooth pelt worn the way it wore it.",
      iconAsset: "assets/icons/items/alphas_mantle.png",
    ),
  ),
  STORMCALLERS_SCEPTER(
    WeaponItemDefinition(
      name: "Stormcaller's Scepter",
      value: 200,
      weaponType: WeaponTypeId.SCEPTER,
      fibTier: 4,
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.RECOVERY,
        SkillId.SPEED,
        SkillId.SPEED,
      ],
      description: "A rod of fused sand that hums before a strike.",
      iconAsset: "assets/icons/items/stormcallers_scepter.png",
    ),
  ),
  GALEWRAP_GAUNTLETS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Galewrap Gauntlets",
      value: 180,
      fibTier: 4,
      statWeights: {SkillId.DEFENCE: 8, SkillId.ATTACK: 4},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.SPEED,
        SkillId.RECOVERY,
        SkillId.SPEED,
      ],
      description: "Strips of storm-cloth that never quite stop moving.",
      iconAsset: "assets/icons/items/galewrap_gauntlets.png",
    ),
  ),
  // The Reedmaze (Reedwater Vale), tier 2: a speed charm and a strength
  // shield on the neck and offhand, the slots the Wolf Den leaves bare.
  CROAKERS_CHARM(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.NECK,
      name: "Croaker's Charm",
      value: 100,
      fibTier: 2,
      statWeights: {SkillId.ATTACK: 1, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
        SkillId.RECOVERY,
      ],
      description: "A polished toad stone on a reed cord. It hums in rain.",
      iconAsset: "assets/icons/items/croakers_charm.png",
    ),
  ),
  SNAPJAW_SHELL(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.OFFHAND,
      name: "Snapjaw Shell",
      value: 110,
      fibTier: 2,
      statWeights: {SkillId.ATTACK: 1, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.STAMINA,
      ],
      description: "Old Snapjaw's shell, strapped for the arm. Still mossy.",
      iconAsset: "assets/icons/items/snapjaw_shell.png",
    ),
  ),
  // The Silt Warrens (Mudmouth Delta), tier 3: the Spider Den's and the
  // Drowned Fen's sibling. Two trims at fib 3 off the first two bosses and
  // the tier's first unique weapon off the last, on the hands, feet and
  // sword hand those two leave empty.
  MUDCLAW_GRIPS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Mudclaw Grips",
      value: 100,
      fibTier: 2,
      statWeights: {SkillId.ATTACK: 3, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
        SkillId.STAMINA,
      ],
      description: "Crab-shell plates over the knuckles, quick to close.",
      iconAsset: "assets/icons/items/mudclaw_grips.png",
    ),
  ),
  WALLOWHIDE_TREADS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Wallowhide Treads",
      value: 100,
      fibTier: 2,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
        SkillId.STAMINA,
      ],
      description: "Hippo hide an inch thick. Nothing sinks in them.",
      iconAsset: "assets/icons/items/wallowhide_treads.png",
    ),
  ),
  MUDMAW_JAWBLADE(
    WeaponItemDefinition(
      name: "Mudmaw Jawblade",
      value: 140,
      weaponType: WeaponTypeId.SWORD,
      fibTier: 2,
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
      ],
      description: "A blade set with Mudmaw's teeth. It grows another.",
      iconAsset: "assets/icons/items/mudmaw_jawblade.png",
    ),
  ),
  // Brinedeep Caves (Saltwind Coast), Tempest Reach's sibling: the first
  // two bosses each drop a fib 4 trim and a tier-4 weapon, the Leviathan a
  // tier-4 major and weapon, a rung under the Tempest's pair since the
  // coast's bosses stop at level 89. Speed and strength lead here, the two
  // the ladder was missing at tier 4.
  BRINECRUSHER_CLAW(
    WeaponItemDefinition(
      name: "Brinecrusher's Claw",
      value: 150,
      weaponType: WeaponTypeId.GREATSWORD,
      fibTier: 3,
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
      ],
      description: "A crusher claw the size of a door, hafted on driftwood.",
      iconAsset: "assets/icons/items/brinecrushers_claw.png",
    ),
  ),
  BRINECLAW_BRACERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WRIST,
      name: "Brineclaw Bracers",
      value: 130,
      fibTier: 3,
      statWeights: {SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
      ],
      description: "Barnacled shell cuffs. They bite back.",
      iconAsset: "assets/icons/items/brineclaw_bracers.png",
    ),
  ),
  TIDECALLERS_SCEPTER(
    WeaponItemDefinition(
      name: "Tidecaller's Scepter",
      value: 150,
      weaponType: WeaponTypeId.SCEPTER,
      fibTier: 5,
      catalogSecondaries: [
        SkillId.RECOVERY,
        SkillId.STAMINA,
        SkillId.RECOVERY,
        SkillId.SPEED,
      ],
      description: "Coral grown around a pearl. The tide leans toward it.",
      iconAsset: "assets/icons/items/tidecallers_scepter.png",
    ),
  ),
  SALTSCALE_SANDALS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Saltscale Sandals",
      value: 130,
      fibTier: 3,
      statWeights: {SkillId.ATTACK: 1, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
        SkillId.RECOVERY,
      ],
      description: "Naga scale over cork. They never slip on wet stone.",
      iconAsset: "assets/icons/items/saltscale_sandals.png",
    ),
  ),
  LEVIATHANS_FANG(
    WeaponItemDefinition(
      name: "Leviathan's Fang",
      value: 200,
      weaponType: WeaponTypeId.DAGGER,
      fibTier: 5,
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
        SkillId.SPEED,
      ],
      description: "Salt-white and as long as a forearm.",
      iconAsset: "assets/icons/items/leviathans_fang.png",
    ),
  ),
  LEVIATHAN_GIRDLE(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WAIST,
      name: "Leviathan Girdle",
      value: 180,
      fibTier: 5,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description: "A band of serpent scale that tightens when you brace.",
      iconAsset: "assets/icons/items/leviathan_girdle.png",
    ),
  ),
  // Haunted Ruins (Mistgrave Hollow), the third dungeon at Tempest Reach's
  // tier: tier-4 pieces off the Gravekeeper (a chest piece and a ring) and
  // the Shrouded Wraith (a greatsword and a rosary), tier-5 off the Abbot
  // (an Attack-led offhand and pauldrons, the Attack leads tier 5 lacked).
  GRAVEKEEPERS_GREATCOAT(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Gravekeeper's Greatcoat",
      value: 150,
      fibTier: 4,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.RECOVERY,
      ],
      description:
          "Oilcloth gone green with grave-damp. It has kept off a century of rain.",
      iconAsset: "assets/icons/items/gravekeepers_greatcoat.png",
    ),
  ),
  GRAVEKEEPERS_KEYRING(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FINGER,
      name: "Gravekeeper's Keyring",
      value: 130,
      fibTier: 4,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description: "Iron keys to every crypt in the hollow, worn on one ring.",
      iconAsset: "assets/icons/items/gravekeepers_keyring.png",
    ),
  ),
  SHROUDREAVER(
    WeaponItemDefinition(
      name: "Shroudreaver",
      value: 150,
      weaponType: WeaponTypeId.GREATSWORD,
      fibTier: 4,
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
        SkillId.STAMINA,
      ],
      description:
          "A long grey blade. It weighs less than the cloth wound round it.",
      iconAsset: "assets/icons/items/shroudreaver.png",
    ),
  ),
  WEEPING_ROSARY(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.NECK,
      name: "Weeping Rosary",
      value: 130,
      fibTier: 4,
      statWeights: {SkillId.ATTACK: 3, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.RECOVERY,
        SkillId.SPEED,
        SkillId.RECOVERY,
        SkillId.STAMINA,
      ],
      description: "Bone beads, always damp. Counting them steadies the hand.",
      iconAsset: "assets/icons/items/weeping_rosary.png",
    ),
  ),
  ABBOTS_GRIMOIRE(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.OFFHAND,
      name: "Abbot's Grimoire",
      value: 200,
      fibTier: 4,
      statWeights: {SkillId.ATTACK: 3, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
        SkillId.STAMINA,
      ],
      description:
          "The Abbot's own book of hours, rewritten in a hand that never tires.",
      iconAsset: "assets/icons/items/abbots_grimoire.png",
    ),
  ),
  OSSUARY_PAULDRONS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Ossuary Pauldrons",
      value: 180,
      fibTier: 4,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
      ],
      description: "Skulls of the brothers, lacquered black and laced on.",
      iconAsset: "assets/icons/items/ossuary_pauldrons.png",
    ),
  ),
  // Old Sorrow Mine (Copperdust Flats), the fourth dungeon at Tempest
  // Reach's tier, a boss on every floor: tier-4 trims off the Packrat King
  // (a Speed ring) and the Duskwing Matriarch (Recovery cuffs), a Strength
  // dagger and the tier's only shoulder piece off the Borer, and tier 5 off
  // the Lode Golem (the tier's only greatsword, and a Stamina offhand).
  PACKRATS_TRINKET(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FINGER,
      name: "Packrat's Trinket",
      value: 130,
      fibTier: 3,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
        SkillId.RECOVERY,
      ],
      description:
          "A gold band off some long-dead miner's finger, gnawed smooth on one side.",
      iconAsset: "assets/icons/items/packrats_trinket.png",
    ),
  ),
  DUSKWING_CUFFS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WRIST,
      name: "Duskwing Cuffs",
      value: 130,
      fibTier: 3,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.RECOVERY,
        SkillId.SPEED,
        SkillId.RECOVERY,
        SkillId.STAMINA,
      ],
      description:
          "Leathery wing-membrane stretched over wire. They drink a little from every cut.",
      iconAsset: "assets/icons/items/duskwing_cuffs.png",
    ),
  ),
  BORERS_MANDIBLE(
    WeaponItemDefinition(
      name: "Borer's Mandible",
      value: 150,
      weaponType: WeaponTypeId.DAGGER,
      fibTier: 5,
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description:
          "One hooked jaw of the thing that dug the deep tunnels. It still bites through stone.",
      iconAsset: "assets/icons/items/borers_mandible.png",
    ),
  ),
  BORERS_SHELL_PAULDRONS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Borer's Shell Pauldrons",
      value: 180,
      fibTier: 4,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
        SkillId.STAMINA,
      ],
      description:
          "Two ringed plates of the Borer's hide, scored by a lifetime of rock.",
      iconAsset: "assets/icons/items/borers_shell_pauldrons.png",
    ),
  ),
  LODESTONE_MAUL(
    WeaponItemDefinition(
      name: "Lodestone Maul",
      value: 200,
      weaponType: WeaponTypeId.GREATSWORD,
      fibTier: 4,
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description:
          "A fist of the Lode Golem on an iron haft. Loose nails leap to it.",
      iconAsset: "assets/icons/items/lodestone_maul.png",
    ),
  ),
  HEART_OF_THE_LODE(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.OFFHAND,
      name: "Heart of the Lode",
      value: 200,
      fibTier: 4,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.RECOVERY,
      ],
      description:
          "A gold nugget the size of a skull. It is warm, and it beats, slowly.",
      iconAsset: "assets/icons/items/heart_of_the_lode.png",
    ),
  ),
  // ── dungeon chest and camp uniques ──────────────────────────────
  // See design/DUNGEON_LOOT_GUIDE.md: one boss owns each, and a chest's
  // exclusive takes a slot its bosses leave open.
  FARMHAND_GLOVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Farmhand's Gloves",
      value: 40,
      fibTier: 0,
      statWeights: {SkillId.ATTACK: 1, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.STAMINA,
      ],
      description: "Cracked from a season of pitching hay.",
      iconAsset: "assets/icons/items/farmhands_gloves.png",
    ),
  ),
  SERGEANTS_SHIV(
    WeaponItemDefinition(
      name: "Sergeant's Shiv",
      value: 60,
      weaponType: WeaponTypeId.DAGGER,
      fibTier: 0,
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
      ],
      description: "Short, ugly and quick. The sergeant's favourite argument.",
      iconAsset: "assets/icons/items/sergeants_shiv.png",
    ),
  ),
  WARBAND_BELT(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WAIST,
      name: "Warband Belt",
      value: 60,
      fibTier: 0,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
      ],
      description: "Hung with the trophies of a dozen raids.",
      iconAsset: "assets/icons/items/warband_belt.png",
    ),
  ),
  CAMP_BANNER_CLOAK(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Camp Banner Cloak",
      value: 60,
      fibTier: 0,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.RECOVERY,
        SkillId.STAMINA,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
      ],
      description:
          "The goblin camp's banner, worn as a cloak by whoever took it.",
      iconAsset: "assets/icons/items/camp_banner_cloak.png",
    ),
  ),
  BROODSILK_LEGGINGS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Broodsilk Leggings",
      value: 160,
      fibTier: 2,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
        SkillId.SPEED,
      ],
      description: "Woven from the Broodmother's own silk. They never snag.",
      iconAsset: "assets/icons/items/broodsilk_leggings.png",
    ),
  ),
  MURKHIDE_CUIRASS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Murkhide Cuirass",
      value: 160,
      fibTier: 2,
      statWeights: {SkillId.ATTACK: 1, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STAMINA,
        SkillId.STRENGTH,
      ],
      description: "Murkjaw hide, cured black in the fen's own water.",
      iconAsset: "assets/icons/items/murkhide_cuirass.png",
    ),
  ),
  STORMHIDE_LEGS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Stormhide Legs",
      value: 220,
      fibTier: 4,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
        SkillId.RECOVERY,
      ],
      description: "Sabertooth hide stitched with wind-mote thread.",
      iconAsset: "assets/icons/items/stormhide_legs.png",
    ),
  ),
  QUEENS_TRAIN(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Queen's Train",
      value: 260,
      fibTier: 5,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.RECOVERY,
        SkillId.SPEED,
        SkillId.STAMINA,
      ],
      description: "The Goblin Queen's trailing cloak, lighter than it looks.",
      iconAsset: "assets/icons/items/queens_train.png",
    ),
  ),
  // the Wellspring Elemental's pieces: the Reedmaze's helm, and a flavor
  // piece on the wrist
  RIVERMIST_HELM(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Rivermist Helm",
      value: 150,
      fibTier: 2,
      statWeights: {SkillId.ATTACK: 1, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description:
          "Cold to the touch, and beaded with a mist that never lifts.",
      iconAsset: "assets/icons/items/rivermist_helm.png",
    ),
  ),
  EDDYGLASS_CUFFS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WRIST,
      name: "Eddyglass Cuffs",
      value: 100,
      fibTier: 2,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.RECOVERY,
        SkillId.STAMINA,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
      ],
      description: "Two rings of river-glass with water turning slowly inside.",
      iconAsset: "assets/icons/items/eddyglass_cuffs.png",
    ),
  ),
  RIVERCANE_MANTLE(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Rivercane Mantle",
      value: 120,
      fibTier: 2,
      statWeights: {SkillId.ATTACK: 1, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.STAMINA,
      ],
      description: "Split cane lashed in layers. Light, and it holds a blow.",
      iconAsset: "assets/icons/items/rivercane_mantle.png",
    ),
  ),
  SILTSCALE_COIF(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Siltscale Coif",
      value: 160,
      fibTier: 2,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
        SkillId.STAMINA,
      ],
      description: "Crocodile scutes sewn on oiled leather, set with silt.",
      iconAsset: "assets/icons/items/siltscale_coif.png",
    ),
  ),
  PEARLSCALE_CUIRASS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Pearlscale Cuirass",
      value: 220,
      fibTier: 3,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description: "Serpent scale backed with nacre. It shines underwater.",
      iconAsset: "assets/icons/items/pearlscale_cuirass.png",
    ),
  ),
  // the Haunted Ruins' chest exclusive, on the hands: the one slot no
  // tier-4 dungeon fills (the Galewrap Gauntlets are a tier up)
  RELIQUARY_GAUNTLETS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Reliquary Gauntlets",
      value: 160,
      fibTier: 4,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
        SkillId.RECOVERY,
      ],
      description:
          "Silver-capped knuckles, each set with a saint's finger bone.",
      iconAsset: "assets/icons/items/reliquary_gauntlets.png",
    ),
  ),
  // Old Sorrow Mine's chest exclusives: a duster on the back (the tier's
  // back piece, the Alpha's Mantle, leads Speed; this one Stamina) and a
  // Strength-led nugget on the neck (the Weeping Rosary leads Recovery)
  PROSPECTORS_DUSTER(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Prospector's Duster",
      value: 160,
      fibTier: 4,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STAMINA,
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.RECOVERY,
      ],
      description:
          "A long canvas coat, red with the flats' dust. It kept one man alive a long time out there.",
      iconAsset: "assets/icons/items/prospectors_duster.png",
    ),
  ),
  MOTHER_LODE_NUGGET(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.NECK,
      name: "Mother Lode Nugget",
      value: 160,
      fibTier: 4,
      statWeights: {SkillId.ATTACK: 3, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description:
          "The first nugget out of the Mother Lode, on a rawhide thong. Old Sorrow was named the week after.",
      iconAsset: "assets/icons/items/mother_lode_nugget.png",
    ),
  ),

  // The Redwall Eyrie (Redwall Bluffs), the fifth dungeon at the late band,
  // four level-233 bosses: tier 5 off Old Stonegaze (a Speed dagger and a
  // Strength ring), the Ledge Warden (Stamina greaves) and the Arch
  // Chimera (a Recovery scepter), and tier 6 off Redwing (a Speed greatsword
  // and a Stamina crest). The chest adds a Strength cloak and a Speed cuirass
  BASILISK_FANG(
    WeaponItemDefinition(
      name: "Basilisk Fang",
      value: 300,
      weaponType: WeaponTypeId.DAGGER,
      fibTier: 5,
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
        SkillId.RECOVERY,
      ],
      description:
          "A fang as long as a forearm, still wet at the tip. The thing that grew it never blinked.",
      iconAsset: "assets/icons/items/basilisk_fang.png",
    ),
  ),
  GAZEGLASS_RING(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FINGER,
      name: "Gazeglass Ring",
      value: 300,
      fibTier: 5,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description:
          "A band set with a grey eye of glass. It never looks away from what it is pointed at.",
      iconAsset: "assets/icons/items/gazeglass_ring.png",
    ),
  ),
  LEDGEWALKER_GREAVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Ledgewalker Greaves",
      value: 320,
      fibTier: 5,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
        SkillId.STAMINA,
      ],
      description:
          "Stone-plated greaves, worn smooth where the Warden's feet found every ledge.",
      iconAsset: "assets/icons/items/ledgewalker_greaves.png",
    ),
  ),
  CHIMERAS_HORN(
    WeaponItemDefinition(
      name: "Chimera's Horn",
      value: 320,
      weaponType: WeaponTypeId.SCEPTER,
      fibTier: 5,
      catalogSecondaries: [
        SkillId.RECOVERY,
        SkillId.STAMINA,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
      ],
      description:
          "The goat's horn off the Arch Chimera, still warm at the root. It mends what it touches.",
      iconAsset: "assets/icons/items/chimeras_horn.png",
    ),
  ),
  REDWINGS_TALON(
    WeaponItemDefinition(
      name: "Redwing's Talon",
      value: 800,
      weaponType: WeaponTypeId.GREATSWORD,
      fibTier: 5,
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description:
          "One talon of the Eyrie's matriarch, long as a man. It cuts the wind before the wind arrives.",
      iconAsset: "assets/icons/items/redwings_talon.png",
    ),
  ),
  REDWINGS_CREST(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Redwing's Crest",
      value: 800,
      fibTier: 5,
      statWeights: {SkillId.ATTACK: 3, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.RECOVERY,
      ],
      description:
          "Red crest-feathers laced onto a skull of cliff stone. It sits the head very still.",
      iconAsset: "assets/icons/items/redwings_crest.png",
    ),
  ),
  EYRIE_WINDCLOAK(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Eyrie Windcloak",
      value: 320,
      fibTier: 5,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description:
          "Pinions sewn on a hide, and a hem that never quite lies still.",
      iconAsset: "assets/icons/items/eyrie_windcloak.png",
    ),
  ),
  REDWALL_CUIRASS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Redwall Cuirass",
      value: 340,
      fibTier: 5,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description:
          "Plates the colour of the cliffs, cut from the wall itself and lined with feather.",
      iconAsset: "assets/icons/items/redwall_cuirass.png",
    ),
  ),

  // ── Spinehold Caverns (tier 6) ──────────────────────────────────
  // The Bridge Troll's treads (Speed) and belt (Recovery, for the
  // regeneration), the Sentinel's shield and gorget (Stamina and Strength),
  // the Drake's greatsword and ring (Strength), and the chest's helm
  TROLLHIDE_TREADS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Troll-Hide Treads",
      value: 800,
      fibTier: 6,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
      ],
      description:
          "Boots cut from a troll's heel. They never quite stop moving, even off the foot.",
      iconAsset: "assets/icons/items/trollhide_treads.png",
    ),
  ),
  TOLLKEEPERS_BELT(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WAIST,
      name: "Tollkeeper's Belt",
      value: 800,
      fibTier: 6,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.RECOVERY,
        SkillId.STAMINA,
        SkillId.RECOVERY,
        SkillId.RECOVERY,
      ],
      description:
          "A belt of knotted sinew and toll-coins. Whatever it hangs from knits back together.",
      iconAsset: "assets/icons/items/tollkeepers_belt.png",
    ),
  ),
  SENTINELS_BULWARK(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.OFFHAND,
      name: "Sentinel's Bulwark",
      value: 1000,
      fibTier: 6,
      statWeights: {SkillId.DEFENCE: 3, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STAMINA,
      ],
      description:
          "A tower shield off a steel guardian that never left its post. The dents are the arch's.",
      iconAsset: "assets/icons/items/sentinels_bulwark.png",
    ),
  ),
  SENTINELS_GORGET(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.NECK,
      name: "Sentinel's Gorget",
      value: 900,
      fibTier: 6,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
      ],
      description:
          "A steel collar still warm from the guardian's furnace heart.",
      iconAsset: "assets/icons/items/sentinels_gorget.png",
    ),
  ),
  DRAKEFANG_GREATSWORD(
    WeaponItemDefinition(
      name: "Drakefang Greatsword",
      value: 1000,
      weaponType: WeaponTypeId.GREATSWORD,
      fibTier: 6,
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
      ],
      description:
          "A fang as long as a man, hafted in iron. The Greyspine Drake lost it to nothing smaller than a mountain.",
      iconAsset: "assets/icons/items/drakefang_greatsword.png",
    ),
  ),
  WYRMCREST_RING(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FINGER,
      name: "Wyrmcrest Ring",
      value: 800,
      fibTier: 6,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STRENGTH,
        SkillId.STRENGTH,
      ],
      description:
          "A band cut from the ridge of the drake's crest. It tightens when you swing.",
      iconAsset: "assets/icons/items/wyrmcrest_ring.png",
    ),
  ),
  // The chest's exclusive: an Attack helm, the slot no boss covers
  ARCHWARDENS_HELM(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Archwarden's Helm",
      value: 900,
      fibTier: 6,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
      ],
      description:
          "The keystone-grey helm of whoever held the arch before the troll. It still looks down the road.",
      iconAsset: "assets/icons/items/archwardens_helm.png",
    ),
  ),

  // ── The Ashen Vaults (tier 6) ───────────────────────────────────
  // The Ash Wyvern's Speed dagger and cloak, the Slag Warden's Strength
  // bracers and Stamina pauldrons, the Heart of the Ridge's Strength
  // gauntlets, and the chest's Speed hauberk and pendant. The Warden's
  // pauldrons and the Heart's gauntlets stand where a shield and a ring
  // would, because Spinehold's Bulwark and Wyrmcrest Ring hold those.
  CINDERFANG(
    WeaponItemDefinition(
      name: "Cinderfang",
      value: 800,
      weaponType: WeaponTypeId.DAGGER,
      fibTier: 6,
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.SPEED,
        SkillId.RECOVERY,
        SkillId.SPEED,
      ],
      description:
          "A wyvern's tail-barb, glowing at the tip. It strikes before the hand has finished moving.",
      iconAsset: "assets/icons/items/cinderfang.png",
    ),
  ),
  WYVERNWING_CLOAK(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Wyvernwing Cloak",
      value: 800,
      fibTier: 6,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
        SkillId.RECOVERY,
      ],
      description:
          "Wing membrane, ash-grey and singed at the hem. It catches the wind of every step.",
      iconAsset: "assets/icons/items/wyvernwing_cloak.png",
    ),
  ),
  SLAGPLATE_BRACERS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WRIST,
      name: "Slagplate Bracers",
      value: 800,
      fibTier: 6,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
      ],
      description:
          "Cooled slag, hammered flat around a warden's forearms. They still hold the furnace's weight.",
      iconAsset: "assets/icons/items/slagplate_bracers.png",
    ),
  ),
  SLAGPLATE_PAULDRONS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.SHOULDER,
      name: "Slagplate Pauldrons",
      value: 900,
      fibTier: 6,
      statWeights: {SkillId.DEFENCE: 3, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description:
          "Shoulder-plates run off the vault's own slag. The warden carried the whole hall on them.",
      iconAsset: "assets/icons/items/slagplate_pauldrons.png",
    ),
  ),
  RIDGEHEART_GAUNTLETS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Ridgeheart Gauntlets",
      value: 800,
      fibTier: 6,
      statWeights: {SkillId.ATTACK: 1, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
        SkillId.STAMINA,
      ],
      description:
          "Gloves of ember-cracked stone off the ridge's heart. They close like a fist around anything.",
      iconAsset: "assets/icons/items/ridgeheart_gauntlets.png",
    ),
  ),
  // The chest's exclusives: a Speed chest piece and a Speed neck piece
  ASHWEAVE_HAUBERK(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Ashweave Hauberk",
      value: 900,
      fibTier: 6,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
      ],
      description:
          "Mail woven from vault-ash and wire, light as soot. Nothing in the vaults could keep up with the one who wore it.",
      iconAsset: "assets/icons/items/ashweave_hauberk.png",
    ),
  ),
  EMBERGLASS_PENDANT(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.NECK,
      name: "Emberglass Pendant",
      value: 900,
      fibTier: 6,
      statWeights: {SkillId.ATTACK: 3, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.RECOVERY,
        SkillId.SPEED,
        SkillId.STAMINA,
      ],
      description:
          "A drop of glass fused in the furnace, a coal still turning inside it.",
      iconAsset: "assets/icons/items/emberglass_pendant.png",
    ),
  ),

  // ── Gaunt Tor (tier 6) ──────────────────────────────────────────
  // Thunderhorn's Speed helm, the Cairnwarden's Strength greaves and Speed
  // signet, the Hill King's Strength cudgel and girdle, and the chest's
  // Strength cuirass and Recovery mantle. Each stands on a slot and lead no
  // other tier-6 unique holds.
  THUNDERHORN_HELM(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Thunderhorn Helm",
      value: 800,
      fibTier: 5,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description:
          "A ram patriarch's curled horn, hollowed and hung with iron. It lowers the head before the blow lands.",
      iconAsset: "assets/icons/items/thunderhorn_helm.png",
    ),
  ),
  CAIRNSTONE_GREAVES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.LEGS,
      name: "Cairnstone Greaves",
      value: 900,
      fibTier: 5,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
      ],
      description:
          "Leg-plates of cairn rock, stacked and bound. Every stone a climber ever left on the tor sits in them.",
      iconAsset: "assets/icons/items/cairnstone_greaves.png",
    ),
  ),
  CAIRNWARDENS_SIGNET(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FINGER,
      name: "Cairnwarden's Signet",
      value: 800,
      fibTier: 5,
      statWeights: {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.RECOVERY,
        SkillId.SPEED,
        SkillId.STAMINA,
      ],
      description:
          "A ring of iron-red stone that was the warden's heart-core. It hums while you move.",
      iconAsset: "assets/icons/items/cairnwardens_signet.png",
    ),
  ),
  HILL_KINGS_CUDGEL(
    WeaponItemDefinition(
      name: "Hill King's Cudgel",
      value: 900,
      weaponType: WeaponTypeId.SWORD,
      fibTier: 5,
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
      ],
      description:
          "A whole stripped ironroot, banded in steel. It was a walking stick to the giant who carried it.",
      iconAsset: "assets/icons/items/hill_kings_cudgel.png",
    ),
  ),
  GIANTBONE_GIRDLE(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.WAIST,
      name: "Giantbone Girdle",
      value: 800,
      fibTier: 5,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.RECOVERY,
      ],
      description:
          "A belt of giant's ribs, lashed with troll sinew. It holds a heavier man up.",
      iconAsset: "assets/icons/items/giantbone_girdle.png",
    ),
  ),
  // The chest's exclusives: a Strength cuirass and a Recovery mantle
  IRONROOT_CUIRASS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.CHEST,
      name: "Ironroot Cuirass",
      value: 900,
      fibTier: 5,
      statWeights: {SkillId.DEFENCE: 2, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
      ],
      description:
          "Red-iron plates over ironroot bark. The hills wear it as armour of their own.",
      iconAsset: "assets/icons/items/ironroot_cuirass.png",
    ),
  ),
  RAMHIDE_MANTLE(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Ramhide Mantle",
      value: 800,
      fibTier: 5,
      statWeights: {SkillId.DEFENCE: 3, SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.RECOVERY,
        SkillId.STAMINA,
        SkillId.RECOVERY,
        SkillId.STAMINA,
      ],
      description:
          "A ram's fleece, thick as a rug and smelling of scree. Nothing keeps you down in it for long.",
      iconAsset: "assets/icons/items/ramhide_mantle.png",
    ),
  ),

  // ── ARMOUR · TATTERED CLOTH ────────────────────────────────────
  // Grave-rags off the dark forest's zombies: pure attack, and a low rung
  // whatever the slot — a rare drop worth wearing early, not a set to chase.
  TATTERED_HOOD(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HEAD,
      name: "Tattered Hood",
      value: 20,
      fibTier: 2,
      statWeights: {SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.RECOVERY,
        SkillId.STAMINA,
        SkillId.RECOVERY,
        SkillId.RECOVERY,
      ],
      iconAsset: "assets/icons/items/tattered_hood.png",
    ),
  ),
  TATTERED_CLOAK(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.BACK,
      name: "Tattered Cloak",
      value: 20,
      fibTier: 2,
      statWeights: {SkillId.ATTACK: 1, SkillId.DEFENCE: 1},
      catalogSecondaries: [
        SkillId.STAMINA,
        SkillId.RECOVERY,
        SkillId.STAMINA,
        SkillId.STAMINA,
      ],
      iconAsset: "assets/icons/items/tattered_cloak.png",
    ),
  ),
  TATTERED_WRAPS(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.HANDS,
      name: "Tattered Wraps",
      value: 20,
      fibTier: 2,
      statWeights: {SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.STRENGTH,
        SkillId.STAMINA,
        SkillId.STRENGTH,
        SkillId.STRENGTH,
      ],
      iconAsset: "assets/icons/items/tattered_wraps.png",
    ),
  ),
  TATTERED_SHOES(
    EquipmentItemDefinition(
      armorSlot: ArmorSlots.FEET,
      name: "Tattered Shoes",
      value: 20,
      fibTier: 2,
      statWeights: {SkillId.ATTACK: 1},
      catalogSecondaries: [
        SkillId.SPEED,
        SkillId.STAMINA,
        SkillId.SPEED,
        SkillId.SPEED,
      ],
      iconAsset: "assets/icons/items/tattered_shoes.png",
    ),
  ),

  // ── SCOUTING MAPS ───────────────────────────────────────────────
  // by zone; which zone each reveals is [ScoutingMaps.zoneFor]
  SCOUTING_MAP_SOUTHWOOD_FOREST(
    ScoutingMapItemDefinition(
      name: "Scouting Map of Southwood Forest",
      value: 400,
      description:
          "A hand-drawn survey of Southwood Forest. "
          "${ScoutingMapItemDefinition.commonUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
    ),
  ),
  SCOUTING_MAP_DARKWOOD_FOREST(
    ScoutingMapItemDefinition(
      name: "Scouting Map of Darkwood Forest",
      value: 600,
      description:
          "A hand-drawn survey of Darkwood Forest. "
          "${ScoutingMapItemDefinition.commonUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
    ),
  ),
  SCOUTING_MAP_FOREST_MINE(
    ScoutingMapItemDefinition(
      name: "Scouting Map of Forest Mine",
      value: 800,
      description:
          "A hand-drawn survey of Forest Mine. "
          "${ScoutingMapItemDefinition.commonUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
    ),
  ),

  // sold at the Farmer's Stall; also fished out of the zone's sunken caches
  SCOUTING_MAP_TUTORIAL_FARM(
    ScoutingMapItemDefinition(
      name: "Scouting Map of Southglen Meadow",
      value: 200,
      description:
          "A hand-drawn survey of Southglen Meadow. "
          "${ScoutingMapItemDefinition.commonUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
    ),
  ),
  SCOUTING_MAP_SWAMP(
    ScoutingMapItemDefinition(
      name: "Scouting Map of Blackmire Swamp",
      value: 900,
      description:
          "A hand-drawn survey of Blackmire Swamp. "
          "${ScoutingMapItemDefinition.commonUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
    ),
  ),
  SCOUTING_MAP_MAPLEWATER_LAKE(
    ScoutingMapItemDefinition(
      name: "Scouting Map of Maplewater Lake",
      value: 1200,
      description:
          "A hand-drawn survey of Maplewater Lake. "
          "${ScoutingMapItemDefinition.commonUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
    ),
  ),

  // the rarer maps, one ladder per mapped zone; only that zone's hidden
  // cache holds them (see hidden_cache_loot.dart)
  SCOUTING_MAP_TUTORIAL_FARM_UNCOMMON(
    ScoutingMapItemDefinition(
      name: "Detailed Map of Southglen Meadow",
      value: 1200,
      description:
          "A careful survey of Southglen Meadow. "
          "${ScoutingMapItemDefinition.uncommonUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
      quality: Rarity.UNCOMMON,
    ),
  ),
  SCOUTING_MAP_SOUTHWOOD_FOREST_UNCOMMON(
    ScoutingMapItemDefinition(
      name: "Detailed Map of Southwood Forest",
      value: 2400,
      description:
          "A careful survey of Southwood Forest. "
          "${ScoutingMapItemDefinition.uncommonUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
      quality: Rarity.UNCOMMON,
    ),
  ),
  SCOUTING_MAP_DARKWOOD_FOREST_UNCOMMON(
    ScoutingMapItemDefinition(
      name: "Detailed Map of Darkwood Forest",
      value: 3600,
      description:
          "A careful survey of Darkwood Forest. "
          "${ScoutingMapItemDefinition.uncommonUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
      quality: Rarity.UNCOMMON,
    ),
  ),
  SCOUTING_MAP_FOREST_MINE_UNCOMMON(
    ScoutingMapItemDefinition(
      name: "Detailed Map of Forest Mine",
      value: 4800,
      description:
          "A careful survey of Forest Mine. "
          "${ScoutingMapItemDefinition.uncommonUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
      quality: Rarity.UNCOMMON,
    ),
  ),
  SCOUTING_MAP_SWAMP_UNCOMMON(
    ScoutingMapItemDefinition(
      name: "Detailed Map of Blackmire Swamp",
      value: 5400,
      description:
          "A careful survey of Blackmire Swamp. "
          "${ScoutingMapItemDefinition.uncommonUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
      quality: Rarity.UNCOMMON,
    ),
  ),
  SCOUTING_MAP_MAPLEWATER_LAKE_UNCOMMON(
    ScoutingMapItemDefinition(
      name: "Detailed Map of Maplewater Lake",
      value: 7200,
      description:
          "A careful survey of Maplewater Lake. "
          "${ScoutingMapItemDefinition.uncommonUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
      quality: Rarity.UNCOMMON,
    ),
  ),
  SCOUTING_MAP_TUTORIAL_FARM_RARE(
    ScoutingMapItemDefinition(
      name: "Surveyor's Map of Southglen Meadow",
      value: 2400,
      description:
          "A surveyor's measured map of Southglen Meadow. "
          "${ScoutingMapItemDefinition.rareUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
      quality: Rarity.RARE,
    ),
  ),
  SCOUTING_MAP_SOUTHWOOD_FOREST_RARE(
    ScoutingMapItemDefinition(
      name: "Surveyor's Map of Southwood Forest",
      value: 4800,
      description:
          "A surveyor's measured map of Southwood Forest. "
          "${ScoutingMapItemDefinition.rareUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
      quality: Rarity.RARE,
    ),
  ),
  SCOUTING_MAP_DARKWOOD_FOREST_RARE(
    ScoutingMapItemDefinition(
      name: "Surveyor's Map of Darkwood Forest",
      value: 7200,
      description:
          "A surveyor's measured map of Darkwood Forest. "
          "${ScoutingMapItemDefinition.rareUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
      quality: Rarity.RARE,
    ),
  ),
  SCOUTING_MAP_FOREST_MINE_RARE(
    ScoutingMapItemDefinition(
      name: "Surveyor's Map of Forest Mine",
      value: 9600,
      description:
          "A surveyor's measured map of Forest Mine. "
          "${ScoutingMapItemDefinition.rareUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
      quality: Rarity.RARE,
    ),
  ),
  SCOUTING_MAP_SWAMP_RARE(
    ScoutingMapItemDefinition(
      name: "Surveyor's Map of Blackmire Swamp",
      value: 10800,
      description:
          "A surveyor's measured map of Blackmire Swamp. "
          "${ScoutingMapItemDefinition.rareUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
      quality: Rarity.RARE,
    ),
  ),
  SCOUTING_MAP_MAPLEWATER_LAKE_RARE(
    ScoutingMapItemDefinition(
      name: "Surveyor's Map of Maplewater Lake",
      value: 14400,
      description:
          "A surveyor's measured map of Maplewater Lake. "
          "${ScoutingMapItemDefinition.rareUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
      quality: Rarity.RARE,
    ),
  ),
  SCOUTING_MAP_TUTORIAL_FARM_EPIC(
    ScoutingMapItemDefinition(
      name: "Cartographer's Chart of Southglen Meadow",
      value: 9600,
      description:
          "A cartographer's full chart of Southglen Meadow. "
          "${ScoutingMapItemDefinition.epicUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
      quality: Rarity.EPIC,
    ),
  ),
  SCOUTING_MAP_SOUTHWOOD_FOREST_EPIC(
    ScoutingMapItemDefinition(
      name: "Cartographer's Chart of Southwood Forest",
      value: 19200,
      description:
          "A cartographer's full chart of Southwood Forest. "
          "${ScoutingMapItemDefinition.epicUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
      quality: Rarity.EPIC,
    ),
  ),
  SCOUTING_MAP_DARKWOOD_FOREST_EPIC(
    ScoutingMapItemDefinition(
      name: "Cartographer's Chart of Darkwood Forest",
      value: 28800,
      description:
          "A cartographer's full chart of Darkwood Forest. "
          "${ScoutingMapItemDefinition.epicUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
      quality: Rarity.EPIC,
    ),
  ),
  SCOUTING_MAP_FOREST_MINE_EPIC(
    ScoutingMapItemDefinition(
      name: "Cartographer's Chart of Forest Mine",
      value: 38400,
      description:
          "A cartographer's full chart of Forest Mine. "
          "${ScoutingMapItemDefinition.epicUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
      quality: Rarity.EPIC,
    ),
  ),
  SCOUTING_MAP_SWAMP_EPIC(
    ScoutingMapItemDefinition(
      name: "Cartographer's Chart of Blackmire Swamp",
      value: 43200,
      description:
          "A cartographer's full chart of Blackmire Swamp. "
          "${ScoutingMapItemDefinition.epicUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
      quality: Rarity.EPIC,
    ),
  ),
  SCOUTING_MAP_MAPLEWATER_LAKE_EPIC(
    ScoutingMapItemDefinition(
      name: "Cartographer's Chart of Maplewater Lake",
      value: 57600,
      description:
          "A cartographer's full chart of Maplewater Lake. "
          "${ScoutingMapItemDefinition.epicUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
      quality: Rarity.EPIC,
    ),
  ),
  SCOUTING_MAP_TUTORIAL_FARM_LEGENDARY(
    ScoutingMapItemDefinition(
      name: "Atlas of Southglen Meadow",
      value: 28800,
      description:
          "A bound atlas of every trail in Southglen Meadow. "
          "${ScoutingMapItemDefinition.legendaryUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
      quality: Rarity.LEGENDARY,
    ),
  ),
  SCOUTING_MAP_SOUTHWOOD_FOREST_LEGENDARY(
    ScoutingMapItemDefinition(
      name: "Atlas of Southwood Forest",
      value: 57600,
      description:
          "A bound atlas of every trail in Southwood Forest. "
          "${ScoutingMapItemDefinition.legendaryUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
      quality: Rarity.LEGENDARY,
    ),
  ),
  SCOUTING_MAP_DARKWOOD_FOREST_LEGENDARY(
    ScoutingMapItemDefinition(
      name: "Atlas of Darkwood Forest",
      value: 86400,
      description:
          "A bound atlas of every trail in Darkwood Forest. "
          "${ScoutingMapItemDefinition.legendaryUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
      quality: Rarity.LEGENDARY,
    ),
  ),
  SCOUTING_MAP_FOREST_MINE_LEGENDARY(
    ScoutingMapItemDefinition(
      name: "Atlas of Forest Mine",
      value: 115200,
      description:
          "A bound atlas of every trail in Forest Mine. "
          "${ScoutingMapItemDefinition.legendaryUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
      quality: Rarity.LEGENDARY,
    ),
  ),
  SCOUTING_MAP_SWAMP_LEGENDARY(
    ScoutingMapItemDefinition(
      name: "Atlas of Blackmire Swamp",
      value: 129600,
      description:
          "A bound atlas of every trail in Blackmire Swamp. "
          "${ScoutingMapItemDefinition.legendaryUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
      quality: Rarity.LEGENDARY,
    ),
  ),
  SCOUTING_MAP_MAPLEWATER_LAKE_LEGENDARY(
    ScoutingMapItemDefinition(
      name: "Atlas of Maplewater Lake",
      value: 172800,
      description:
          "A bound atlas of every trail in Maplewater Lake. "
          "${ScoutingMapItemDefinition.legendaryUseText}",
      iconAsset: "assets/icons/items/scouting_map.png",
      quality: Rarity.LEGENDARY,
    ),
  ),

  // ── DUNGEON KEYS ────────────────────────────────────────────────
  // by dungeon
  GOBLIN_QUEEN_KEY(
    ItemDefinition(
      name: "Goblin Queen Key",
      value: 0,
      iconAsset: "assets/icons/items/goblin_queen_key.png",
    ),
  ),

  // ── ZONE DUNGEON KEYS ───────────────────────────────────────────
  // one per zone dungeon, dropped once by one monster in the zone; the
  // drop opens the dungeon (ZoneDefinition.dungeonKey). Kept as a keepsake.
  GRAINERY_KEY(
    ItemDefinition(
      name: "Grainery Key",
      value: 0,
      description: "Dropped by a Rotwood Scarecrow. It opened the Grainery.",
      iconAsset: "assets/icons/items/goblin_queen_key.png",
      quality: Rarity.RARE,
    ),
  ),
  WOLF_DEN_KEY(
    ItemDefinition(
      name: "Wolf Den Key",
      value: 0,
      description: "Dropped by a Forest Wolf. It opened the Wolf Den.",
      iconAsset: "assets/icons/items/goblin_queen_key.png",
      quality: Rarity.RARE,
    ),
  ),
  REEDMAZE_KEY(
    ItemDefinition(
      name: "Reedmaze Key",
      value: 0,
      description: "Dropped by a Snapping Turtle. It opened The Reedmaze.",
      iconAsset: "assets/icons/items/goblin_queen_key.png",
      quality: Rarity.RARE,
    ),
  ),
  SILT_WARRENS_KEY(
    ItemDefinition(
      name: "Silt Warrens Key",
      value: 0,
      description: "Dropped by a Crocodile. It opened The Silt Warrens.",
      iconAsset: "assets/icons/items/goblin_queen_key.png",
      quality: Rarity.RARE,
    ),
  ),
  BRINEDEEP_CAVES_KEY(
    ItemDefinition(
      name: "Brinedeep Caves Key",
      value: 0,
      description: "Dropped by a Sea Serpent. It opened the Brinedeep Caves.",
      iconAsset: "assets/icons/items/goblin_queen_key.png",
      quality: Rarity.RARE,
    ),
  ),
  SPIDER_DEN_KEY(
    ItemDefinition(
      name: "Spider Den Key",
      value: 0,
      description: "Dropped by a Zombie. It opened the Spider Den.",
      iconAsset: "assets/icons/items/goblin_queen_key.png",
      quality: Rarity.RARE,
    ),
  ),
  DROWNED_FEN_KEY(
    ItemDefinition(
      name: "Drowned Fen Key",
      value: 0,
      description: "Dropped by a Moss Golem. It opened the Drowned Fen.",
      iconAsset: "assets/icons/items/goblin_queen_key.png",
      quality: Rarity.RARE,
    ),
  ),
  TEMPEST_REACH_KEY(
    ItemDefinition(
      name: "Tempest Reach Key",
      value: 0,
      description: "Dropped by a Sabertooth. It opened the Tempest Reach.",
      iconAsset: "assets/icons/items/goblin_queen_key.png",
      quality: Rarity.RARE,
    ),
  ),
  OLD_SORROW_MINE_KEY(
    ItemDefinition(
      name: "Old Sorrow Mine Key",
      value: 0,
      description: "Dropped by a Giant Scorpion. It opened the Old Sorrow Mine.",
      iconAsset: "assets/icons/items/goblin_queen_key.png",
      quality: Rarity.RARE,
    ),
  ),
  HAUNTED_RUINS_KEY(
    ItemDefinition(
      name: "Haunted Ruins Key",
      value: 0,
      description: "Dropped by a Wailing Banshee. It opened the Haunted Ruins.",
      iconAsset: "assets/icons/items/goblin_queen_key.png",
      quality: Rarity.RARE,
    ),
  ),
  GAUNT_TOR_KEY(
    ItemDefinition(
      name: "Gaunt Tor Key",
      value: 0,
      description: "Dropped by a Hill Giant. It opened the Gaunt Tor.",
      iconAsset: "assets/icons/items/goblin_queen_key.png",
      quality: Rarity.RARE,
    ),
  ),
  REDWALL_EYRIE_KEY(
    ItemDefinition(
      name: "Redwall Eyrie Key",
      value: 0,
      description: "Dropped by a Roc Fledgling. It opened The Redwall Eyrie.",
      iconAsset: "assets/icons/items/goblin_queen_key.png",
      quality: Rarity.RARE,
    ),
  ),
  SPINEHOLD_CAVERNS_KEY(
    ItemDefinition(
      name: "Spinehold Caverns Key",
      value: 0,
      description: "Dropped by a Ogre. It opened the Spinehold Caverns.",
      iconAsset: "assets/icons/items/goblin_queen_key.png",
      quality: Rarity.RARE,
    ),
  ),
  ASHEN_VAULTS_KEY(
    ItemDefinition(
      name: "Ashen Vaults Key",
      value: 0,
      description: "Dropped by a Fire Elemental. It opened The Ashen Vaults.",
      iconAsset: "assets/icons/items/goblin_queen_key.png",
      quality: Rarity.RARE,
    ),
  ),
  HOARFROST_HOLLOW_KEY(
    ItemDefinition(
      name: "Hoarfrost Hollow Key",
      value: 0,
      description: "Dropped by a Yeti. It opened the Hoarfrost Hollow.",
      iconAsset: "assets/icons/items/goblin_queen_key.png",
      quality: Rarity.RARE,
    ),
  ),
  THUNDERHALL_KEY(
    ItemDefinition(
      name: "Thunderhall Key",
      value: 0,
      description: "Dropped by a Roc. It opened the Thunderhall.",
      iconAsset: "assets/icons/items/goblin_queen_key.png",
      quality: Rarity.RARE,
    ),
  ),
  THE_CALDERA_KEY(
    ItemDefinition(
      name: "Caldera Key",
      value: 0,
      description: "Dropped by a Drake. It opened The Caldera.",
      iconAsset: "assets/icons/items/goblin_queen_key.png",
      quality: Rarity.RARE,
    ),
  );

  const ItemId(this.definition);

  /// The design-time template for this item: name, value, icon, and whatever
  /// its subtype adds. Never mutate it.
  final ItemDefinition definition;

  /// A fresh, mutable runtime instance of this item.
  Item build() => definition.toItem(this);

  String? get iconAsset => definition.iconAsset;

  /// Ids that were renamed, keyed by the name a save written before the
  /// rename still holds. A rename is only safe with its old name here —
  /// every save decode goes through [byName], which falls back to this.
  static const Map<String, ItemId> renamed = {
    'FISHERMANS_BOOTS': BASIC_FISHERS_BOOTS,
    'FISHERMANS_HAT': BASIC_FISHERS_HAT,
    'FISHERMANS_TUNIC': BASIC_FISHERS_TUNIC,
    'FISHERMANS_PANTS': BASIC_FISHERS_PANTS,
    'FISHERMANS_GLOVES': BASIC_FISHERS_GLOVES,
    'FISHERMANS_CLOAK': BASIC_FISHERS_CLOAK,
    // the magic potions lived a day on the ladder before Magic was dropped
    // (it is not a skill); a brewed one comes back as its tier's
    // Exploration potion, the other half of the same Ichor
    'MINOR_MAGIC_POTION': MINOR_EXPLORATION_POTION,
    'MAGIC_POTION': EXPLORATION_POTION,
    'SUPER_MAGIC_POTION': EXPLORERS_POTION,
    'GREATER_MAGIC_POTION': GREATER_EXPLORATION_POTION,
    'GRAND_MAGIC_POTION': GRAND_EXPLORATION_POTION,
    'SUPREME_MAGIC_POTION': SUPREME_EXPLORATION_POTION,
    // the leather tiers were renamed (Light Leather became Rough Leather,
    // and so on up to Heavy Demonhide → Mythic Hide); a saved piece comes
    // back as its renamed self, rolls and all
    'LIGHT_LEATHER_COIF': ROUGH_LEATHER_COIF,
    'LIGHT_LEATHER_SPAULDERS': ROUGH_LEATHER_SPAULDERS,
    'LIGHT_LETHER_CHEST': ROUGH_LEATHER_CHEST,
    'LIGHT_LEATHER_BELT': ROUGH_LEATHER_BELT,
    'LIGHT_LEATHER_BRACERS': ROUGH_LEATHER_BRACERS,
    'LIGHT_LEATHER_PANTS': ROUGH_LEATHER_PANTS,
    'LIGHT_LEATHER_BOOTS': ROUGH_LEATHER_BOOTS,
    'LIGHT_LEATHER_GLOVES': ROUGH_LEATHER_GLOVES,
    'MEDIUM_LEATHER_COIF': TANNED_LEATHER_COIF,
    'MEDIUM_LEATHER_SPAULDERS': TANNED_LEATHER_SPAULDERS,
    'MEDIUM_LEATHER_CHEST': TANNED_LEATHER_CHEST,
    'MEDIUM_LEATHER_BELT': TANNED_LEATHER_BELT,
    'MEDIUM_LEATHER_BRACERS': TANNED_LEATHER_BRACERS,
    'MEDIUM_LEATHER_PANTS': TANNED_LEATHER_PANTS,
    'MEDIUM_LEATHER_BOOTS': TANNED_LEATHER_BOOTS,
    'MEDIUM_LEATHER_GLOVES': TANNED_LEATHER_GLOVES,
    'HEAVY_LEATHER_COIF': THICK_LEATHER_COIF,
    'HEAVY_LEATHER_SPAULDERS': THICK_LEATHER_SPAULDERS,
    'HEAVY_LEATHER_CHEST': THICK_LEATHER_CHEST,
    'HEAVY_LEATHER_BELT': THICK_LEATHER_BELT,
    'HEAVY_LEATHER_BRACERS': THICK_LEATHER_BRACERS,
    'HEAVY_LEATHER_PANTS': THICK_LEATHER_PANTS,
    'HEAVY_LEATHER_BOOTS': THICK_LEATHER_BOOTS,
    'HEAVY_LEATHER_GLOVES': THICK_LEATHER_GLOVES,
    'LIGHT_DRAGONHIDE_COIF': RUGGED_LEATHER_COIF,
    'LIGHT_DRAGONHIDE_SPAULDERS': RUGGED_LEATHER_SPAULDERS,
    'LIGHT_DRAGONHIDE_CHEST': RUGGED_LEATHER_CHEST,
    'LIGHT_DRAGONHIDE_BELT': RUGGED_LEATHER_BELT,
    'LIGHT_DRAGONHIDE_BRACERS': RUGGED_LEATHER_BRACERS,
    'LIGHT_DRAGONHIDE_PANTS': RUGGED_LEATHER_PANTS,
    'LIGHT_DRAGONHIDE_BOOTS': RUGGED_LEATHER_BOOTS,
    'LIGHT_DRAGONHIDE_GLOVES': RUGGED_LEATHER_GLOVES,
    'MEDIUM_DRAGONHIDE_COIF': HARDENED_LEATHER_COIF,
    'MEDIUM_DRAGONHIDE_SPAULDERS': HARDENED_LEATHER_SPAULDERS,
    'MEDIUM_DRAGONHIDE_CHEST': HARDENED_LEATHER_CHEST,
    'MEDIUM_DRAGONHIDE_BELT': HARDENED_LEATHER_BELT,
    'MEDIUM_DRAGONHIDE_BRACERS': HARDENED_LEATHER_BRACERS,
    'MEDIUM_DRAGONHIDE_PANTS': HARDENED_LEATHER_PANTS,
    'MEDIUM_DRAGONHIDE_BOOTS': HARDENED_LEATHER_BOOTS,
    'MEDIUM_DRAGONHIDE_GLOVES': HARDENED_LEATHER_GLOVES,
    'HEAVY_DRAGONHIDE_COIF': WILDHIDE_COIF,
    'HEAVY_DRAGONHIDE_SPAULDERS': WILDHIDE_SPAULDERS,
    'HEAVY_DRAGONHIDE_CHEST': WILDHIDE_CHEST,
    'HEAVY_DRAGONHIDE_BELT': WILDHIDE_BELT,
    'HEAVY_DRAGONHIDE_BRACERS': WILDHIDE_BRACERS,
    'HEAVY_DRAGONHIDE_PANTS': WILDHIDE_PANTS,
    'HEAVY_DRAGONHIDE_BOOTS': WILDHIDE_BOOTS,
    'HEAVY_DRAGONHIDE_GLOVES': WILDHIDE_GLOVES,
    'LIGHT_DEMONHIDE_COIF': ANCIENT_HIDE_COIF,
    'LIGHT_DEMONHIDE_SPAULDERS': ANCIENT_HIDE_SPAULDERS,
    'LIGHT_DEMONHIDE_CHEST': ANCIENT_HIDE_CHEST,
    'LIGHT_DEMONHIDE_BELT': ANCIENT_HIDE_BELT,
    'LIGHT_DEMONHIDE_BRACERS': ANCIENT_HIDE_BRACERS,
    'LIGHT_DEMONHIDE_PANTS': ANCIENT_HIDE_PANTS,
    'LIGHT_DEMONHIDE_BOOTS': ANCIENT_HIDE_BOOTS,
    'LIGHT_DEMONHIDE_GLOVES': ANCIENT_HIDE_GLOVES,
    'MEDIUM_DEMONHIDE_COIF': PRIMAL_HIDE_COIF,
    'MEDIUM_DEMONHIDE_SPAULDERS': PRIMAL_HIDE_SPAULDERS,
    'MEDIUM_DEMONHIDE_CHEST': PRIMAL_HIDE_CHEST,
    'MEDIUM_DEMONHIDE_BELT': PRIMAL_HIDE_BELT,
    'MEDIUM_DEMONHIDE_BRACERS': PRIMAL_HIDE_BRACERS,
    'MEDIUM_DEMONHIDE_PANTS': PRIMAL_HIDE_PANTS,
    'MEDIUM_DEMONHIDE_BOOTS': PRIMAL_HIDE_BOOTS,
    'MEDIUM_DEMONHIDE_GLOVES': PRIMAL_HIDE_GLOVES,
    'HEAVY_DEMONHIDE_COIF': MYTHIC_HIDE_COIF,
    'HEAVY_DEMONHIDE_SPAULDERS': MYTHIC_HIDE_SPAULDERS,
    'HEAVY_DEMONHIDE_CHEST': MYTHIC_HIDE_CHEST,
    'HEAVY_DEMONHIDE_BELT': MYTHIC_HIDE_BELT,
    'HEAVY_DEMONHIDE_BRACERS': MYTHIC_HIDE_BRACERS,
    'HEAVY_DEMONHIDE_PANTS': MYTHIC_HIDE_PANTS,
    'HEAVY_DEMONHIDE_BOOTS': MYTHIC_HIDE_BOOTS,
    'HEAVY_DEMONHIDE_GLOVES': MYTHIC_HIDE_GLOVES,
  };

  static final Map<String, ItemId> _byName = values.asNameMap();

  /// The item a saved [name] refers to, following [renamed]; null when it
  /// names nothing, so a retired id can be skipped rather than thrown on.
  static ItemId? byName(String name) => _byName[name] ?? renamed[name];

  /// Icon lookup for [EnumImageProviderLookup], which keys on the id's Type
  /// and so hands back a `dynamic`.
  static ImageProvider? providerFor(dynamic id) {
    if (id is! ItemId) return null;
    final asset = id.iconAsset;
    return asset != null ? AssetImage(asset) : null;
  }
}

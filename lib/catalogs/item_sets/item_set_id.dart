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
  // ── DUNGEON SETS · each dungeon's uniques but its weapon or offhand ──
  // Named after the DungeonId they come from (item_set_test pairs them by
  // name). No bonus of their own: each is worth a minor piece of its tier,
  // weighted like its pieces (ItemSetDefinition.minorPieceBonus).
  GRAINERY(
    ItemSetDefinition(
      name: "Grainery Set",
      pieces: [
        ItemId.CHICKEN_CHARM,
        ItemId.MOOD_RING,
        ItemId.SCARECROW_LEGGINGS,
        ItemId.HAYBALE_PAULDRONS,
      ],
    ),
  ),
  WOLF_DEN(
    ItemSetDefinition(
      name: "Wolf Den Set",
      pieces: [
        ItemId.BEAR_HIDE_BRACERS,
        ItemId.WOLF_DEN_CHESTGUARD,
        ItemId.REDCAP_RING,
        ItemId.WOLF_DEN_MANTLE,
      ],
    ),
  ),
  GOBLIN_CAMP(
    ItemSetDefinition(
      name: "Goblin Camp Set",
      pieces: [ItemId.WARBAND_BELT, ItemId.CAMP_BANNER_CLOAK],
    ),
  ),
  REEDMAZE(
    ItemSetDefinition(
      name: "Reedmaze Set",
      pieces: [
        ItemId.CROAKERS_CHARM,
        ItemId.TURTLESHELL_CLOAK,
        ItemId.RIVERMIST_HELM,
      ],
    ),
  ),
  SPIDER_DEN(
    ItemSetDefinition(
      name: "Spider Den Set",
      pieces: [
        ItemId.WEBBED_CLOAK,
        ItemId.COCOONMAIL,
        ItemId.BROODSILK_LEGGINGS,
      ],
    ),
  ),
  SILT_WARRENS(
    ItemSetDefinition(
      name: "Silt Warrens Set",
      pieces: [
        ItemId.MUDCLAW_GRIPS,
        ItemId.WALLOWHIDE_TREADS,
        ItemId.CROCSKIN_CLOAK,
      ],
    ),
  ),
  DROWNED_FEN(
    ItemSetDefinition(
      name: "Drowned Fen Set",
      pieces: [
        ItemId.THORNPETAL_CIRCLET,
        ItemId.OOZE_SLICK_GLOVES,
        ItemId.MOSSBOUND_LEGGUARDS,
        ItemId.MURKJAW_PAULDRONS,
      ],
    ),
  ),
  BRINEDEEP_CAVES(
    ItemSetDefinition(
      name: "Brinedeep Set",
      pieces: [
        ItemId.BRINECRUSHER_HELM,
        ItemId.SALTSCALE_SANDALS,
        ItemId.LEVIATHAN_SCALE_GREAVES,
      ],
    ),
  ),
  OLD_SORROW_MINE(
    ItemSetDefinition(
      name: "Old Sorrow Set",
      pieces: [
        ItemId.PROSPECTORS_HARDHAT,
        ItemId.DUSKWING_JERKIN,
        ItemId.BORER_SHELL_GREAVES,
        ItemId.MOTHER_LODE_NUGGET,
      ],
    ),
  ),
  TEMPEST_REACH(
    ItemSetDefinition(
      name: "Tempest Reach Set",
      pieces: [
        ItemId.WARLORDS_WARHELM,
        ItemId.ALPHAS_MANTLE,
        ItemId.GALEWRAP_GAUNTLETS,
        ItemId.STORMCALLER_PAULDRONS,
      ],
    ),
  ),
  HAUNTED_RUINS(
    ItemSetDefinition(
      name: "Haunted Ruins Set",
      pieces: [
        ItemId.GRAVEKEEPERS_COWL,
        ItemId.WEEPING_ROSARY,
        ItemId.OSSUARY_GREAVES,
      ],
    ),
  ),
  GOBLIN_QUEEN_LAIR(
    ItemSetDefinition(
      name: "Goblin Queen's Set",
      pieces: [ItemId.GOBLIN_CROWN, ItemId.QUEENS_TRAIN],
    ),
  ),
  GAUNT_TOR(
    ItemSetDefinition(
      name: "Gaunt Tor Set",
      pieces: [
        ItemId.THUNDERHORN_HELM,
        ItemId.IRONROOT_CUIRASS,
        ItemId.GIANTBONE_BRACERS,
      ],
    ),
  ),
  REDWALL_EYRIE(
    ItemSetDefinition(
      name: "Redwall Eyrie Set",
      pieces: [
        ItemId.GAZEGLASS_PENDANT,
        ItemId.EYRIE_WINDCLOAK,
        ItemId.LEDGEWALKER_GREAVES,
        ItemId.REDWINGS_CREST,
        ItemId.EAGLE_PINION_PAULDRONS,
      ],
    ),
  ),
  SPINEHOLD_CAVERNS(
    ItemSetDefinition(
      name: "Spinehold Set",
      pieces: [
        ItemId.TROLLHIDE_TREADS,
        ItemId.SENTINELS_PLATE,
        ItemId.DRAKESCALE_GREAVES,
      ],
    ),
  ),
  ASHEN_VAULTS(
    ItemSetDefinition(
      name: "Ashen Vaults Set",
      pieces: [
        ItemId.WYVERN_SKULL_HELM,
        ItemId.ASHWEAVE_HAUBERK,
        ItemId.RIDGEHEART_GREAVES,
      ],
    ),
  ),
  HOARFROST_HOLLOW(
    ItemSetDefinition(
      name: "Hoarfrost Set",
      pieces: [
        ItemId.YETI_CLAW_CHARM,
        ItemId.FROSTGIANT_CUIRASS,
        ItemId.WYRMSCALE_GREAVES,
        ItemId.RIMEPLATE_PAULDRONS,
      ],
    ),
  ),
  THUNDERHALL(
    ItemSetDefinition(
      name: "Thunderhall Set",
      pieces: [
        ItemId.ROCPLUME_CLOAK,
        ItemId.THUNDERBIRD_TALON_GAUNTLETS,
        ItemId.STORMGIANT_BOOTS,
      ],
    ),
  ),
  THE_CALDERA(
    ItemSetDefinition(
      name: "Caldera Set",
      pieces: [
        ItemId.EMBER_SIGNET,
        ItemId.DEMONHIDE_BRACERS,
        ItemId.DRAGONSCALE_GREAVES,
        ItemId.CINDERPLATE_PAULDRONS,
      ],
    ),
  ),
  // ── SKILLING SETS ───────────────────────────────────────────────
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

import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/systems/encounter_system.dart';
import 'package:rpg/widgets/item_stack_tile.dart';

/// Every monster is common, and making them so moved no number.
///
/// Monsters used to carry a rarity of their own (an uncommon scarecrow, a
/// legendary goblin queen) that only colored their portrait border. They
/// are all common now. [_pinned] is every combat entity's level, attack,
/// defence, hitpoints and swing interval (ms) as computed *before* the
/// change; the test holds the catalog to it, so the change is shown to be
/// purely cosmetic. Kill xp is `xpPerDamage × hitpoints`, so pinning
/// hitpoints pins it too.
///
/// A deliberate retune of a monster updates its row here.
void main() {
  final monsters = [
    for (final id in EntityId.values)
      if (id.definition case final CombatEntityDefinition def) (id, def),
  ];

  test('every monster is common and draws no rarity border', () {
    for (final (id, def) in monsters) {
      expect(def.rarity, Rarity.COMMON, reason: id.name);
      expect(id.build().rarity, Rarity.COMMON, reason: id.name);
      expect(entityBorderColor(def.rarity), isNull, reason: id.name);
      // and a copy cannot be talked into one
      expect(
        def.copyWith(rarity: Rarity.LEGENDARY).rarity,
        Rarity.COMMON,
        reason: id.name,
      );
    }
  });

  test('every monster keeps the stats it had while it had a rarity', () {
    final missing = [
      for (final (id, _) in monsters)
        if (!_pinned.containsKey(id.name)) id.name,
    ];
    expect(missing, isEmpty, reason: 'new monster: add its row to _pinned');

    for (final (id, def) in monsters) {
      final row = _pinned[id.name]!;
      expect(
        [
          def.level,
          def.attack,
          def.defence,
          def.hitpoints,
          (def.attackInterval * 1000).round(),
        ],
        row,
        reason: '${id.name}: [level, attack, defence, hitpoints, ms]',
      );
      expect(
        EncounterSystem.xpPerDamage * def.hitpoints,
        EncounterSystem.xpPerDamage * row[3],
        reason: '${id.name} kill xp',
      );
    }
  });
}

/// [level, attack, defence, hitpoints, attack interval ms], captured from
/// the catalog before monsters lost their rarities (2026-12-08).
const Map<String, List<int>> _pinned = {
  'CHICKEN': [3, 5, 3, 5, 2000],
  'COW': [5, 6, 6, 9, 2000],
  'COW_BOSS': [13, 16, 16, 230, 2000],
  'GIANT_RAT': [8, 12, 7, 14, 1500],
  'ROTWOOD_SCARECROW': [8, 2, 12, 29, 2500],
  'ROTWOOD_SCARECROW_BOSS': [13, 4, 20, 470, 2500],
  'ROTWOOD_SCARECROW_1': [21, 6, 32, 76, 2500],
  'GIANT_SPIDER': [13, 12, 12, 47, 1500],
  'GIANT_SPIDER_UNCOMMON': [21, 19, 19, 76, 1500],
  'THICKET_WEAVER': [55, 50, 50, 1980, 1500],
  'FOREST_WOLF': [8, 12, 7, 14, 1000],
  'FOREST_WOLF_UNCOMMON': [13, 20, 12, 23, 1000],
  'FOREST_WOLF_RARE': [21, 32, 19, 38, 1000],
  'DEN_ALPHA_WOLF': [21, 32, 19, 380, 1000],
  'GIANT_BAT': [21, 50, 6, 19, 1000],
  'GIANT_BAT_UNCOMMON': [34, 82, 10, 31, 1000],
  'SLIME': [34, 10, 10, 245, 2500],
  'GROTTO_BAT': [8, 19, 2, 7, 1000],
  'GROTTO_SLIME': [13, 4, 4, 94, 2500],
  'CARRION_CROW': [34, 82, 10, 31, 1000],
  'MURDER_KING': [55, 132, 17, 500, 1000],
  // added after the change: Reedwater's boar and water elementals
  'RIVER_BOAR': [21, 25, 25, 38, 2000],
  'MINOR_WATER_ELEMENTAL': [13, 12, 12, 47, 2000],
  'WELLSPRING_ELEMENTAL': [34, 31, 31, 1220, 2000],
  // added after the change: the swamp's carnivorous plant and its boss
  'MIRE_FLYTRAP': [55, 66, 66, 99, 2000],
  'FENMAW_BLOOM': [89, 107, 107, 1600, 2000],
  // and the moss golem that replaced the Murkjaw Matriarch
  'MOSSHEART_COLOSSUS': [89, 27, 134, 3200, 3000],
  'GOBLIN': [5, 9, 3, 9, 2000],
  'GOBLIN_UNCOMMON': [8, 14, 5, 14, 2000],
  'GOBLIN_RARE': [13, 23, 8, 23, 2000],
  'GOBLIN_EPIC': [21, 38, 13, 38, 2000],
  'GOBLIN_LEGENDARY': [34, 61, 20, 61, 2000],
  'BEAR': [8, 5, 10, 29, 2500],
  'BEAR_UNCOMMON': [13, 8, 16, 47, 2500],
  'CAVE_BEAR': [21, 13, 25, 760, 2500],
  'MUDLURC': [34, 61, 20, 61, 1000],
  'MUDLURC_WARRIOR': [55, 99, 33, 99, 1000],
  'FUNGAL_MONSTER': [55, 17, 132, 50, 2500],
  'FUNGAL_MONSTER_UNCOMMON': [89, 27, 214, 80, 2500],
  'GROTTO_FUNGAL_MONSTER': [21, 6, 50, 190, 2500],
  'OOZE': [55, 17, 17, 396, 2500],
  'PRIMORDIAL_OOZE': [89, 27, 27, 6410, 2500],
  'MURKJAW': [55, 33, 66, 198, 2500],
  'MURKJAW_MATRIARCH': [89, 53, 107, 3200, 2500],
  'KOBOLD': [34, 51, 31, 61, 1500],
  'SKELETON': [21, 19, 19, 76, 2000],
  'SKELETON_UNCOMMON': [34, 31, 31, 122, 2000],
  'ZOMBIE': [34, 10, 10, 245, 2500],
  'ZOMBIE_UNCOMMON': [55, 17, 17, 396, 2500],
  'THICKET_ZOMBIE': [55, 17, 17, 3960, 2500],
  'HARPY': [55, 132, 17, 50, 1000],
  'ROCK_RAM': [55, 83, 50, 99, 2000],
  'NAGA': [55, 83, 50, 99, 1500],
  'GIANT_SCORPION': [89, 107, 107, 160, 1500],
  'IMP': [89, 214, 27, 80, 1000],
  'ORC': [55, 66, 66, 99, 2000],
  'ORC_UNCOMMON': [89, 107, 107, 160, 2000],
  'RATTLESNAKE': [55, 132, 17, 50, 1000],
  'SABERTOOTH': [89, 134, 80, 160, 1500],
  'SABERTOOTH_ALPHA': [144, 216, 130, 2590, 1500],
  'CENTAUR': [89, 80, 80, 320, 1500],
  'DUST_DEVIL': [89, 160, 53, 160, 1500],
  'WRAITH': [89, 160, 53, 160, 1500],
  'BANSHEE': [144, 346, 43, 130, 1500],
  'TROLL': [144, 86, 173, 518, 2500],
  'MINOTAUR': [144, 173, 173, 259, 2000],
  'BASILISK': [144, 130, 130, 518, 2000],
  'DARK_WIZARD': [144, 259, 86, 259, 2000],
  'GARGOYLE': [144, 43, 346, 130, 2500],
  'CLIFF_CHIMERA': [144, 43, 346, 130, 2500],
  'MOSS_GOLEM': [89, 27, 134, 320, 3000],
  'HILL_GIANT': [233, 280, 280, 419, 2500],
  'EARTH_ELEMENTAL': [233, 70, 559, 210, 2500],
  'EARTH_ELEMENTAL_UNCOMMON': [144, 43, 346, 130, 2500],
  'OGRE': [233, 280, 280, 419, 2500],
  'STONE_GOLEM': [233, 70, 350, 839, 3000],
  'GRIFFIN': [233, 350, 210, 419, 1500],
  'ROC_FLEDGLING': [233, 350, 210, 419, 1500],
  'FIRE_ELEMENTAL': [233, 559, 70, 210, 1500],
  'WATER_ELEMENTAL': [233, 210, 210, 839, 2000],
  'YETI': [377, 226, 452, 1357, 2500],
  'IRON_GOLEM': [377, 113, 566, 1357, 3000],
  'STEEL_GOLEM': [377, 113, 905, 339, 3000],
  'LICH': [377, 679, 226, 679, 2000],
  'CLOUD_GIANT': [377, 452, 452, 679, 2500],
  'ROC': [377, 566, 339, 679, 1500],
  'WYVERN': [377, 566, 339, 679, 1500],
  'DRAKE': [377, 339, 339, 1357, 2000],
  'KRAKEN': [610, 183, 915, 2196, 3000],
  'DRAGON': [610, 549, 549, 2196, 3000],
  'LESSER_DEMON': [610, 915, 549, 1098, 2000],
  'GREATER_DEMON': [610, 732, 732, 1098, 2500],
  'RIVER_TOAD': [13, 8, 16, 47, 2000],
  'WATER_STRIDER': [13, 31, 4, 12, 1000],
  'MUDLURC_FISHER': [21, 38, 13, 38, 1000],
  'SNAPPING_TURTLE': [34, 10, 82, 31, 2500],
  'MUD_CRAB': [21, 6, 6, 151, 2500],
  'MIRE_HIPPO': [34, 20, 41, 122, 2500],
  'CROCODILE': [55, 33, 66, 198, 2500],
  'SHORE_CRAB': [34, 10, 10, 245, 2500],
  'TIDAL_ELEMENTAL': [55, 50, 50, 198, 2000],
  'SEA_SERPENT': [89, 134, 80, 160, 1500],
  'ALBATROSS': [34, 82, 10, 31, 1500],
  'OLD_CROAKER': [34, 20, 41, 1220, 2000],
  'OLD_SNAPJAW': [34, 10, 82, 310, 2500],
  'OLD_MUDCLAW': [55, 17, 17, 3960, 2500],
  'WALLOW_BULL': [55, 33, 66, 1980, 2500],
  'MUDMAW': [55, 33, 66, 1980, 2500],
  'BRINECRUSHER': [89, 27, 27, 6410, 2500],
  'NAGA_TIDECALLER': [89, 134, 80, 1600, 1500],
  'LEVIATHAN': [89, 134, 80, 1600, 1500],
  'FIELD_RAT': [1, 1, 1, 4, 2000],
  'BIG_RED': [13, 20, 12, 230, 2000],
  'GOBLIN_SCOUT': [3, 5, 3, 5, 2000],
  'GOBLIN_SEARGENT': [8, 12, 7, 140, 2000],
  'SPIDER_BROODMOTHER': [55, 33, 66, 1980, 2500],
  'GOBLIN_QUEEN': [233, 140, 280, 8390, 2500],
  'ORC_WARLORD': [144, 43, 216, 5180, 2500],
  'TEMPEST': [144, 259, 86, 2590, 1000],
  'ELDER_ROC': [377, 566, 339, 679, 1500],
  'BRIDGE_TROLL': [377, 226, 452, 13570, 2500],
  'STEEL_SENTINEL': [377, 113, 905, 3390, 3000],
  'GREYSPINE_DRAKE': [377, 339, 339, 13570, 2000],
  'ASH_WYVERN': [377, 566, 339, 6790, 1500],
  'SLAG_WARDEN': [377, 113, 566, 13570, 3000],
  'HEART_OF_THE_RIDGE': [377, 905, 113, 3390, 1500],
  'THUNDERHORN': [233, 350, 210, 4190, 2000],
  'THE_CAIRNWARDEN': [233, 70, 559, 2100, 2500],
  'THE_HILL_KING': [233, 280, 280, 4190, 2500],
  'YETI_PATRIARCH': [610, 366, 732, 21960, 2500],
  'FROST_GIANT': [610, 183, 915, 21960, 3000],
  'FROST_WYRM': [610, 732, 732, 10980, 2500],
  'ROC_BROODMOTHER': [610, 915, 549, 10980, 1500],
  'THUNDERBIRD': [610, 1464, 183, 5490, 1500],
  'STORM_GIANT': [610, 732, 732, 10980, 2500],
  'CALDERA_LESSER_DEMON': [610, 915, 549, 10980, 2000],
  'CALDERA_GREATER_DEMON': [610, 732, 732, 10980, 2500],
  'CALDERA_DRAGON': [610, 549, 549, 21960, 3000],
  'RESTLESS_SKELETON': [55, 50, 50, 198, 2000],
  'GRAVE_GHOUL': [89, 27, 27, 641, 2500],
  'WAILING_BANSHEE': [89, 214, 27, 80, 1500],
  'MIST_WRAITH': [89, 160, 53, 160, 1500],
  'FALLEN_MONK': [89, 160, 53, 160, 2000],
  'THE_GRAVEKEEPER': [144, 130, 130, 5180, 2000],
  'THE_WEEPING_ABBESS': [144, 346, 43, 1300, 1500],
  'THE_SHROUDED_WRAITH': [144, 259, 86, 2590, 1500],
  'THE_UNDYING_ABBOT': [144, 259, 86, 2590, 2000],
  'GIANT_PACKRAT': [55, 83, 50, 99, 1500],
  'TUNNEL_BAT': [55, 132, 17, 50, 1000],
  'ROCK_CRAWLER': [89, 53, 107, 320, 2000],
  'MINE_GOLEM': [89, 27, 134, 320, 3000],
  'GEM_CRAWLER': [89, 27, 214, 80, 2500],
  'PACKRAT_KING': [144, 216, 130, 2590, 1500],
  'DUSKWING_MATRIARCH': [144, 346, 43, 1300, 1000],
  'THE_BORER': [144, 173, 173, 2590, 2500],
  'LODE_GOLEM': [144, 43, 216, 5180, 3000],
  'OLD_STONEGAZE': [233, 210, 210, 8390, 2000],
  'LEDGE_WARDEN': [233, 70, 350, 8390, 3000],
  'ARCH_CHIMERA': [233, 70, 559, 2100, 2500],
  'REDWING_MATRIARCH': [233, 350, 210, 4190, 1500],
};

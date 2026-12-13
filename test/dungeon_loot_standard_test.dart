import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/dungeons/dungeons.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/rarity.dart';
import 'package:rpg/data/item_drop_type.dart';
import 'package:rpg/services/weighted_drop_table_service.dart';
import 'package:rpg/catalogs/items/definition/equipment_item_definition.dart';
import 'package:rpg/catalogs/items/definition/weapon_item_definition.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/data/equipment_data.dart';
import 'package:rpg/data/skill_data.dart';

/// The standardized dungeon loot: design/DUNGEON_LOOT_STANDARD_DRAFT.md.
/// These are the item definitions only; nothing drops them yet. Every
/// dungeon's five core pieces (helm, chest, legs, shoulder, weapon or
/// offhand) share one focus, and its flavor pieces sit in distinct
/// off-core slots, spread evenly across the dungeons.

enum Lead { attack, defence, balanced }

class Kit {
  final String name;
  final Lead lead;
  final SkillId lean;

  /// The core pieces in slot order: helm, chest, legs, shoulder, then the
  /// weapon or offhand. The Reedmaze's helm comes third: its Wellspring
  /// floor was added after the other two, and floors keep their place in a
  /// save.
  final List<ItemId> core;
  final List<ItemId> flavor;
  const Kit(this.name, this.lead, this.lean, this.core, this.flavor);
}

const kits = <Kit>[
  Kit(
    'Grainery',
    Lead.defence,
    SkillId.STAMINA,
    [
      ItemId.ROOSTER_CREST_CAP,
      ItemId.COWHIDE_JERKIN,
      ItemId.SCARECROW_LEGGINGS,
      ItemId.HAYBALE_PAULDRONS,
      ItemId.WOOD_SHIELD,
    ],
    [ItemId.CHICKEN_CHARM, ItemId.MOOD_RING, ItemId.FARMHAND_GLOVES],
  ),
  Kit(
    'Wolf Den',
    Lead.attack,
    SkillId.SPEED,
    [
      ItemId.WOLF_DEN_HELM,
      ItemId.WOLF_DEN_CHESTGUARD,
      ItemId.WOLF_DEN_LEGGUARDS,
      ItemId.WOLF_DEN_MANTLE,
      ItemId.DEN_FANG,
    ],
    [ItemId.BEAR_HIDE_BRACERS, ItemId.WOLF_DEN_BOOTS, ItemId.REDCAP_RING],
  ),
  Kit(
    'The Reedmaze',
    Lead.balanced,
    SkillId.STRENGTH,
    [
      ItemId.CROAKERS_HIDE_VEST,
      ItemId.SNAPJAW_GREAVES,
      ItemId.RIVERMIST_HELM,
      ItemId.RIVERCANE_MANTLE,
      ItemId.SNAPJAW_SHELL,
    ],
    [ItemId.CROAKERS_CHARM, ItemId.TURTLESHELL_CLOAK, ItemId.EDDYGLASS_CUFFS],
  ),
  Kit(
    'Spider Den',
    Lead.attack,
    SkillId.SPEED,
    [
      ItemId.WEAVERS_HOOD,
      ItemId.COCOONMAIL,
      ItemId.BROODSILK_LEGGINGS,
      ItemId.BROODMOTHERS_MANTLE,
      ItemId.VENOMFANG_DAGGER,
    ],
    [ItemId.WEBBED_CLOAK, ItemId.VENOMFANG_RING, ItemId.WEBBED_BRACERS],
  ),
  Kit(
    'The Silt Warrens',
    Lead.defence,
    SkillId.STRENGTH,
    [
      ItemId.SILTSCALE_COIF,
      ItemId.WALLOWHIDE_HAUBERK,
      ItemId.MUDMAW_HIDE_LEGGINGS,
      ItemId.MUDFLAT_PAULDRONS,
      ItemId.MUDMAW_JAWBLADE,
    ],
    [ItemId.MUDCLAW_GRIPS, ItemId.WALLOWHIDE_TREADS, ItemId.CROCSKIN_CLOAK],
  ),
  Kit(
    'Drowned Fen',
    Lead.balanced,
    SkillId.STRENGTH,
    [
      ItemId.THORNPETAL_CIRCLET,
      ItemId.MURKHIDE_CUIRASS,
      ItemId.MOSSBOUND_LEGGUARDS,
      ItemId.MURKJAW_PAULDRONS,
      ItemId.FENREAVER,
    ],
    [
      ItemId.SNARETENDRIL_BRACERS,
      ItemId.OOZE_SLICK_GLOVES,
      ItemId.MOSSHEART_CHARM,
    ],
  ),
  Kit(
    'Brinedeep Caves',
    Lead.attack,
    SkillId.STRENGTH,
    [
      ItemId.BRINECRUSHER_HELM,
      ItemId.PEARLSCALE_CUIRASS,
      ItemId.LEVIATHAN_SCALE_GREAVES,
      ItemId.CORALPLATE_PAULDRONS,
      ItemId.BRINECRUSHER_CLAW,
    ],
    [
      ItemId.BRINECLAW_BRACERS,
      ItemId.SALTSCALE_SANDALS,
      ItemId.LEVIATHAN_TOOTH_RING,
    ],
  ),
  Kit(
    'Tempest Reach',
    Lead.attack,
    SkillId.SPEED,
    [
      ItemId.WARLORDS_WARHELM,
      ItemId.SABERTOOTH_HIDE_JERKIN,
      ItemId.STORMHIDE_LEGS,
      ItemId.STORMCALLER_PAULDRONS,
      ItemId.STORMCALLERS_SCEPTER,
    ],
    [ItemId.WARLORDS_COLLAR, ItemId.ALPHAS_MANTLE, ItemId.GALEWRAP_GAUNTLETS],
  ),
  Kit(
    'Haunted Ruins',
    Lead.attack,
    SkillId.STRENGTH,
    [
      ItemId.GRAVEKEEPERS_COWL,
      ItemId.WRAITHCLOTH_ROBE,
      ItemId.OSSUARY_GREAVES,
      ItemId.OSSUARY_PAULDRONS,
      ItemId.SHROUDREAVER,
    ],
    [
      ItemId.GRAVEKEEPERS_KEYRING,
      ItemId.WEEPING_ROSARY,
      ItemId.RELIQUARY_GAUNTLETS,
    ],
  ),
  Kit(
    'Old Sorrow Mine',
    Lead.defence,
    SkillId.STRENGTH,
    [
      ItemId.PROSPECTORS_HARDHAT,
      ItemId.DUSKWING_JERKIN,
      ItemId.BORER_SHELL_GREAVES,
      ItemId.BORERS_SHELL_PAULDRONS,
      ItemId.LODESTONE_MAUL,
    ],
    [ItemId.PACKRATS_TRINKET, ItemId.DUSKWING_CUFFS, ItemId.BORER_SHELL_BOOTS],
  ),
  Kit(
    'The Redwall Eyrie',
    Lead.attack,
    SkillId.STRENGTH,
    [
      ItemId.GAZEGLASS_HELM,
      ItemId.REDWALL_CUIRASS,
      ItemId.LEDGEWALKER_GREAVES,
      ItemId.EAGLE_PINION_PAULDRONS,
      ItemId.REDWINGS_TALON,
    ],
    [
      ItemId.GAZEGLASS_PENDANT,
      ItemId.EYRIE_WINDCLOAK,
      ItemId.CHIMERA_CLAW_BOOTS,
    ],
  ),
  Kit(
    'Gaunt Tor',
    Lead.defence,
    SkillId.STRENGTH,
    [
      ItemId.THUNDERHORN_HELM,
      ItemId.IRONROOT_CUIRASS,
      ItemId.CAIRNSTONE_GREAVES,
      ItemId.HILLSTONE_PAULDRONS,
      ItemId.HILL_KINGS_CUDGEL,
    ],
    [
      ItemId.RAMHIDE_MANTLE,
      ItemId.CAIRNWARDENS_SIGNET,
      ItemId.GIANTBONE_BRACERS,
    ],
  ),
  Kit(
    'Spinehold Caverns',
    Lead.attack,
    SkillId.SPEED,
    [
      ItemId.ARCHWARDENS_HELM,
      ItemId.SENTINELS_PLATE,
      ItemId.DRAKESCALE_GREAVES,
      ItemId.RIDGEWATCH_PAULDRONS,
      ItemId.DRAKEFANG_GREATSWORD,
    ],
    [ItemId.TROLLHIDE_TREADS, ItemId.SENTINELS_GORGET, ItemId.WYRMCREST_RING],
  ),
  Kit(
    'The Ashen Vaults',
    Lead.defence,
    SkillId.STRENGTH,
    [
      ItemId.WYVERN_SKULL_HELM,
      ItemId.ASHWEAVE_HAUBERK,
      ItemId.RIDGEHEART_GREAVES,
      ItemId.SLAGPLATE_PAULDRONS,
      ItemId.EMBERFORGED_BULWARK,
    ],
    [
      ItemId.WYVERNWING_CLOAK,
      ItemId.SLAGPLATE_BRACERS,
      ItemId.RIDGEHEART_GAUNTLETS,
    ],
  ),
  Kit(
    'Hoarfrost Hollow',
    Lead.attack,
    SkillId.STRENGTH,
    [
      ItemId.YETI_HIDE_HELM,
      ItemId.FROSTGIANT_CUIRASS,
      ItemId.WYRMSCALE_GREAVES,
      ItemId.RIMEPLATE_PAULDRONS,
      ItemId.FROSTBITE_GREATSWORD,
    ],
    [
      ItemId.YETI_CLAW_CHARM,
      ItemId.FROSTGIANT_BOOTS,
      ItemId.WYRMSCALE_GAUNTLETS,
    ],
  ),
  Kit(
    'Thunderhall',
    Lead.attack,
    SkillId.SPEED,
    [
      ItemId.ROCFEATHER_HELM,
      ItemId.STORMFEATHER_CUIRASS,
      ItemId.STORMGIANT_GREAVES,
      ItemId.THUNDERHALL_PAULDRONS,
      ItemId.STORMSPIKE,
    ],
    [
      ItemId.ROCPLUME_CLOAK,
      ItemId.THUNDERBIRD_TALON_GAUNTLETS,
      ItemId.STORMGIANT_BOOTS,
    ],
  ),
  Kit(
    'The Caldera',
    Lead.defence,
    SkillId.STRENGTH,
    [
      ItemId.IMP_HORN_HELM,
      ItemId.HELLPLATE_CUIRASS,
      ItemId.DRAGONSCALE_GREAVES,
      ItemId.CINDERPLATE_PAULDRONS,
      ItemId.DRAGONWARD_BULWARK,
    ],
    [
      ItemId.EMBER_SIGNET,
      ItemId.DEMONHIDE_BRACERS,
      ItemId.DRAGONCLAW_GAUNTLETS,
    ],
  ),
];

/// Where each kit drops: its dungeon, the lower boss rarity (the higher is the
/// next step up) and the chest's rarity. Bosses drop the two rarities below
/// the chest, except where the chest sits at the bosses' own top.
const drops = <String, (DungeonId, Rarity, Rarity)>{
  'Grainery': (DungeonId.GRAINERY, Rarity.COMMON, Rarity.UNCOMMON),
  'Wolf Den': (DungeonId.WOLF_DEN, Rarity.COMMON, Rarity.UNCOMMON),
  'The Reedmaze': (DungeonId.REEDMAZE, Rarity.COMMON, Rarity.UNCOMMON),
  'Spider Den': (DungeonId.SPIDER_DEN, Rarity.UNCOMMON, Rarity.RARE),
  'The Silt Warrens': (DungeonId.SILT_WARRENS, Rarity.UNCOMMON, Rarity.RARE),
  'Drowned Fen': (DungeonId.DROWNED_FEN, Rarity.UNCOMMON, Rarity.RARE),
  'Brinedeep Caves': (DungeonId.BRINEDEEP_CAVES, Rarity.UNCOMMON, Rarity.RARE),
  'Tempest Reach': (DungeonId.TEMPEST_REACH, Rarity.UNCOMMON, Rarity.RARE),
  'Haunted Ruins': (DungeonId.HAUNTED_RUINS, Rarity.UNCOMMON, Rarity.RARE),
  'Old Sorrow Mine': (DungeonId.OLD_SORROW_MINE, Rarity.UNCOMMON, Rarity.RARE),
  'The Redwall Eyrie': (DungeonId.REDWALL_EYRIE, Rarity.UNCOMMON, Rarity.EPIC),
  'Gaunt Tor': (DungeonId.GAUNT_TOR, Rarity.UNCOMMON, Rarity.EPIC),
  'Spinehold Caverns': (
    DungeonId.SPINEHOLD_CAVERNS,
    Rarity.UNCOMMON,
    Rarity.EPIC,
  ),
  'The Ashen Vaults': (DungeonId.ASHEN_VAULTS, Rarity.UNCOMMON, Rarity.EPIC),
  'Hoarfrost Hollow': (
    DungeonId.HOARFROST_HOLLOW,
    Rarity.UNCOMMON,
    Rarity.EPIC,
  ),
  'Thunderhall': (DungeonId.THUNDERHALL, Rarity.UNCOMMON, Rarity.EPIC),
  'The Caldera': (DungeonId.THE_CALDERA, Rarity.UNCOMMON, Rarity.EPIC),
};

Map<ItemId, Set<Rarity>> gearIn(Iterable<DropRoll> rolls) {
  final out = <ItemId, Set<Rarity>>{};
  for (final roll in rolls) {
    for (final line in roll.entries.flattened) {
      if (line.id.definition is! EquipmentItemDefinition) continue;
      (out[line.id] ??= {}).add(line.rarity);
    }
  }
  return out;
}

EquipmentItemDefinition defOf(ItemId id) =>
    id.definition as EquipmentItemDefinition;

void main() {
  test('every dungeon\'s core pieces fill helm, chest, legs, shoulder and a '
      'weapon or offhand in order', () {
    final wrong = <String>[];
    for (final kit in kits) {
      final slots = kit.core.map((id) => defOf(id).armorSlot).toList();
      final want = kit.name == 'The Reedmaze'
          ? [
              ArmorSlots.CHEST,
              ArmorSlots.LEGS,
              ArmorSlots.HEAD,
              ArmorSlots.SHOULDER,
            ]
          : [
              ArmorSlots.HEAD,
              ArmorSlots.CHEST,
              ArmorSlots.LEGS,
              ArmorSlots.SHOULDER,
            ];
      if (slots.length != want.length + 1) {
        wrong.add('${kit.name}: ${slots.length} core pieces');
        continue;
      }
      for (var i = 0; i < want.length; i++) {
        if (slots[i] != want[i]) wrong.add('${kit.name}: ${kit.core[i].name}');
      }
      final last = slots.last;
      if (last != ArmorSlots.OFFHAND &&
          last != ArmorSlots.WEAPON_1H &&
          last != ArmorSlots.WEAPON_2H) {
        wrong.add('${kit.name}: ${kit.core.last.name} is not a weapon');
      }
    }
    expect(wrong, isEmpty);
  });

  test('the core pieces share one stat focus: the lead and the lean', () {
    final wrong = <String>[];
    for (final kit in kits) {
      for (final id in kit.core) {
        final def = defOf(id);
        final secondaries = def.catalogSecondaries;
        if (secondaries == null || secondaries.length != 4) {
          wrong.add('${id.name} has no four secondaries');
          continue;
        }
        if (secondaries.first != kit.lean) {
          wrong.add('${id.name} leans ${secondaries.first.name}');
        }
        if (secondaries.contains(SkillId.STRENGTH) &&
            secondaries.contains(SkillId.SPEED)) {
          wrong.add('${id.name} carries both strength and speed');
        }
        // a fighting weapon carries plain Attack beside its damage, whatever
        // its dungeon's lead; only armour (and a hybrid shape) leans
        if (def is WeaponItemDefinition &&
            def.statWeights.keys.every((k) => k == SkillId.ATTACK)) {
          continue;
        }
        final a = def.statWeights[SkillId.ATTACK] ?? 0;
        final d = def.statWeights[SkillId.DEFENCE] ?? 0;
        final ok = switch (kit.lead) {
          Lead.attack => a > d,
          Lead.defence => d > a,
          Lead.balanced => a == d,
        };
        if (!ok) wrong.add('${id.name} weights ${def.statWeights}');
      }
    }
    expect(wrong, isEmpty);
  });

  test('a dungeon\'s core pieces sit on one tier, give or take the slot', () {
    final wrong = <String>[];
    for (final kit in kits) {
      final tiers = {for (final id in kit.core) defOf(id).fibTier};
      if (tiers.length > 2) wrong.add('${kit.name}: tiers $tiers');
    }
    expect(wrong, isEmpty);
  });

  test('flavor pieces sit in distinct off-core slots, never the waist', () {
    const offCore = {
      ArmorSlots.NECK,
      ArmorSlots.BACK,
      ArmorSlots.WRIST,
      ArmorSlots.HANDS,
      ArmorSlots.FEET,
      ArmorSlots.FINGER,
    };
    final wrong = <String>[];
    for (final kit in kits) {
      final slots = [for (final id in kit.flavor) defOf(id).armorSlot];
      for (var i = 0; i < slots.length; i++) {
        if (!offCore.contains(slots[i])) {
          wrong.add('${kit.name}: ${kit.flavor[i].name} is ${slots[i].name}');
        }
      }
      if (slots.toSet().length != slots.length) {
        wrong.add('${kit.name} repeats a flavor slot');
      }
    }
    expect(wrong, isEmpty);
  });

  test('the six flavor slots are spread evenly across the dungeons', () {
    final counts = <ArmorSlots, int>{};
    for (final kit in kits) {
      for (final id in kit.flavor) {
        counts.update(defOf(id).armorSlot, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    expect(counts.length, 6);
    final most = counts.values.reduce((a, b) => a > b ? a : b);
    final least = counts.values.reduce((a, b) => a < b ? a : b);
    expect(most - least, lessThanOrEqualTo(1), reason: '$counts');
  });

  test('each boss drops its core piece and its flavor piece at the band pair, '
      'and the chest drops the rest', () {
    final wrong = <String>[];
    for (final kit in kits) {
      final (dungeon, low, chest) = drops[kit.name]!;
      final def = dungeon.definition;
      final n = kit.flavor.length;
      final high = Rarity.values[low.index + 1];
      for (var i = 0; i < n; i++) {
        final boss =
            def.entries[i].entities.last.entityId.definition
                as CombatEntityDefinition;
        // the dungeon's own extras (a fourth boss, the Cave Bear's Wolf
        // Den Cloak) are not in the kit
        final gear = gearIn(boss.extraBonusDrops)
          ..remove(ItemId.WOLF_DEN_CLOAK);
        final want = {kit.core[i], kit.flavor[i]};
        if (gear.keys.toSet().length != want.length ||
            !gear.keys.toSet().containsAll(want)) {
          wrong.add(
            '${kit.name} boss $i drops ${gear.keys.map((k) => k.name)}',
          );
        }
        for (final MapEntry(key: id, value: r) in gear.entries) {
          if (r.length != 2 || !r.containsAll({low, high})) {
            wrong.add('${kit.name} ${id.name} drops at $r');
          }
        }
      }
      final inChest = gearIn(def.chestRolls);
      final exclusives = kit.core.skip(n).toSet();
      final below = Rarity.values[chest.index - 1];
      for (final id in exclusives) {
        if (inChest[id] == null ||
            inChest[id]!.length != 2 ||
            !inChest[id]!.containsAll({below, chest})) {
          wrong.add('${kit.name} chest exclusive ${id.name}: ${inChest[id]}');
        }
      }
      for (final id in [...kit.core.take(n), ...kit.flavor]) {
        if (inChest[id]?.length != 1 || !inChest[id]!.contains(chest)) {
          wrong.add('${kit.name} chest re-roll ${id.name}: ${inChest[id]}');
        }
      }
      // everything dropped is listed, and nothing else is
      final dropped = {
        ...inChest.keys,
        for (final e in def.entries)
          for (final ref in e.entities)
            if (ref.entityId.definition case final CombatEntityDefinition c)
              ...gearIn(c.extraBonusDrops).keys,
      };
      for (final id in [...kit.core, ...kit.flavor]) {
        if (!def.uniques.contains(id))
          wrong.add('${kit.name} omits ${id.name}');
      }
      for (final id in def.uniques) {
        if (!dropped.contains(id) && !'$id'.contains('WOLF_HIDE_BELT')) {
          wrong.add('${kit.name} lists ${id.name} but never drops it');
        }
      }
    }
    expect(wrong, isEmpty);
  });

  test('no piece is listed twice', () {
    final seen = <ItemId>{};
    for (final kit in kits) {
      for (final id in [...kit.core, ...kit.flavor]) {
        expect(seen.add(id), isTrue, reason: '${id.name} appears twice');
      }
    }
  });
}

import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/dungeons/dungeons.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/rarity.dart';
import 'package:rpg/data/equipment_data.dart';
import 'package:rpg/data/item_drop_type.dart';
import 'package:rpg/data/skill_data.dart';

// The Wolf Den set is light leather turned to speed: its bosses stand under
// rung 7, so it sits on tier 0 (test/monster_drop_rung_test.dart), with the
// same rung and the same budget as the hide it is cut from, split speed-first rather than
// attack and defence evenly. Each den boss owns two pieces; the chest owns
// the body pieces. See design/DUNGEON_LOOT_GUIDE.md.
void main() {
  // light leather has no chest piece, so the chestguard is held to the
  // pants: the same +1 slot offset, so the same rung and budget
  final light = {
    ArmorSlots.HEAD: ItemId.ROUGH_LEATHER_COIF,
    ArmorSlots.BACK: ItemId.ROUGH_LEATHER_COIF,
    ArmorSlots.HANDS: ItemId.ROUGH_LEATHER_GLOVES,
    ArmorSlots.FEET: ItemId.ROUGH_LEATHER_BOOTS,
    ArmorSlots.CHEST: ItemId.ROUGH_LEATHER_PANTS,
    ArmorSlots.LEGS: ItemId.ROUGH_LEATHER_PANTS,
  };
  const set = [
    ItemId.WOLF_DEN_HELM,
    ItemId.WOLF_DEN_CLOAK,
    ItemId.WOLF_DEN_GLOVES,
    ItemId.WOLF_DEN_BOOTS,
    ItemId.WOLF_DEN_CHESTGUARD,
    ItemId.WOLF_DEN_LEGGUARDS,
  ];

  EquipmentItemDefinition gear(ItemId id) =>
      id.definition as EquipmentItemDefinition;
  int total(Map<SkillId, int> stats) => stats.values.fold(0, (a, b) => a + b);

  Map<ItemId, Set<Rarity>> bonusGear(EntityId id) {
    final out = <ItemId, Set<Rarity>>{};
    for (final roll in (id.definition as CombatEntityDefinition).bonusDrops) {
      for (final e in roll.entries.flattened) {
        if (e.id.definition is EquipmentItemDefinition) {
          (out[e.id] ??= {}).add(e.rarity);
        }
      }
    }
    return out;
  }

  test('each piece is worth its light counterpart, leaning on speed', () {
    for (final id in set) {
      final def = gear(id);
      final base = gear(light[def.armorSlot]!);
      expect(def.materialId, EquipmentMaterialId.ROUGH_LEATHER);
      expect(def.fibLevel, base.fibLevel, reason: id.name);
      expect(def.bonusStats, isNull, reason: id.name);
      for (final rarity in Rarity.values) {
        expect(
          total(def.statsAt(rarity)),
          total(base.statsAt(rarity)),
          reason: '${id.name} at ${rarity.name}',
        );
      }
      // a wolf's piece: combat primaries, and speed the first secondary
      expect(
        def.statWeights.keys.toSet(),
        everyElement(isIn({SkillId.ATTACK, SkillId.DEFENCE})),
        reason: id.name,
      );
      expect(def.catalogSecondaries!.first, SkillId.SPEED, reason: id.name);
    }
    expect(gear(ItemId.WOLF_DEN_CHESTGUARD).statWeights, {
      SkillId.ATTACK: 2,
      SkillId.DEFENCE: 1,
    });
  });

  test('the chest still hauls the forest in bulk', () {
    final bulk = [
      for (final r in DungeonId.WOLF_DEN.definition.chestRolls)
        for (final e in r.entries.flattened)
          if (e.id.definition is! EquipmentItemDefinition) e,
    ];
    expect(
      bulk.map((e) => e.id),
      containsAll([
        ItemId.LOGS,
        ItemId.OAK_LOGS,
        ItemId.IRON_ORE,
        ItemId.IRON_BAR,
        ItemId.MEADOWSWEET,
        ItemId.STURDY_FANG,
      ]),
    );
    for (final e in bulk) {
      expect(e.lowCount, 20, reason: e.id.name);
      expect(e.highCount, 80, reason: e.id.name);
    }
  });

  test('the Cave Bear drops its helm, bracers and the den\'s cloak', () {
    final gear = bonusGear(EntityId.CAVE_BEAR);
    expect(gear.keys.toSet(), {
      ItemId.WOLF_DEN_HELM,
      ItemId.BEAR_HIDE_BRACERS,
      ItemId.WOLF_DEN_CLOAK,
    });
    for (final rarities in gear.values) {
      expect(rarities, {Rarity.COMMON, Rarity.UNCOMMON});
    }
  });

  test('the pieces no boss owns fall to the den\'s own wolves and bears', () {
    expect(
      bonusGear(EntityId.FOREST_WOLF_UNCOMMON).keys,
      contains(ItemId.WOLF_DEN_CLOAK),
    );
    expect(
      bonusGear(EntityId.BEAR_UNCOMMON).keys,
      contains(ItemId.WOLF_HIDE_BELT),
    );
  });

  test('the grotto boss hauls bulk herbs and logs, and a ring', () {
    final boss =
        EntityId.GROTTO_FUNGAL_MONSTER.definition as CombatEntityDefinition;
    // its written haul; the class lines, junk and its 2–4 Sturdy Ichor
    // (reagentDrop) come on top
    // kept to the forest's own tier
    expect(boss.baseItemDrops.map((e) => e.id), {
      ItemId.MEADOWSWEET,
      ItemId.DUSKTHORN,
      ItemId.OAK_LOGS,
    });
    for (final e in boss.baseItemDrops) {
      expect(e.lowCount, 10, reason: e.id.name);
      expect(e.highCount, 30, reason: e.id.name);
    }
    final ring = gear(ItemId.REDCAP_RING);
    // the monster-rung rule: a rung 0–6 boss drops tier-0 gear
    expect(ring.fibLevel, 0);
    // an attack ring whose secondaries lean strength, recovery riding along
    expect(ring.statWeights, {SkillId.ATTACK: 1});
    expect(ring.catalogSecondaries, [
      SkillId.STRENGTH,
      SkillId.RECOVERY,
      SkillId.STRENGTH,
      SkillId.STRENGTH,
    ]);
  });
}

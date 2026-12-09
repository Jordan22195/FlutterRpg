import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/dungeons/dungeons.dart';
import 'package:rpg/catalogs/entities/combat_archetype.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/data/item_drop_type.dart';

/// Hides are generic by tier: every beast drops the hide its rung reaches,
/// on every kill, and a dungeon boss drops a tier higher. People drop none.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final combat = [
    for (final id in EntityId.values)
      if (id.definition is CombatEntityDefinition)
        (id, id.definition as CombatEntityDefinition),
  ];

  const legacy = {
    ItemId.COW_HIDE,
    ItemId.ANIMAL_PELT,
    ItemId.WOLF_PELT,
    ItemId.BEAR_HIDE,
    ItemId.MURKJAW_HIDE,
    ItemId.HIPPO_HIDE,
    ItemId.CROCODILE_HIDE,
    ItemId.SERPENT_SCALE,
    ItemId.SABERTOOTH_PELT,
  };

  test('a regular drops rung − 6, a boss rung − 5', () {
    expect(LeatherTier.forRung(3, boss: false), LeatherTier.ROUGH);
    expect(LeatherTier.forRung(7, boss: false), LeatherTier.TANNED);
    expect(LeatherTier.forRung(8, boss: false), LeatherTier.THICK);
    expect(LeatherTier.forRung(8, boss: true), LeatherTier.RUGGED);
    // only a boss reaches the top
    expect(LeatherTier.forRung(13, boss: false), LeatherTier.PRIMAL);
    expect(LeatherTier.forRung(13, boss: true), LeatherTier.MYTHIC);
  });

  test('every beast drops its hide on every kill', () {
    for (final (id, def) in combat) {
      final drop = def.hideDrop;
      if (!def.archetype.dropsHide) {
        expect(drop, isNull, reason: id.name);
        continue;
      }
      expect(drop, isNotNull, reason: id.name);
      expect(drop!.chance, 1.0, reason: id.name);
      final entry = drop.entries.single;
      expect(
        entry.id,
        LeatherTier.forRung(def.fibLevel, boss: def.isDungeonBoss).hide,
        reason: id.name,
      );
      // a monster may set its own count (Bo drops a pile)
      expect(
        entry.lowCount,
        def.hideLowCount ?? (def.isDungeonBoss ? 2 : 1),
        reason: id.name,
      );
      expect(
        entry.highCount,
        def.hideHighCount ?? (def.isDungeonBoss ? 4 : 1),
        reason: id.name,
      );
      expect(
        def.rolledBonusDrops.any(
          (r) => r.chance == 1.0 && r.entries.any((e) => e.id == entry.id),
        ),
        isTrue,
        reason: id.name,
      );
    }
  });

  test('the beasts are flagged and the people are not', () {
    for (final a in [
      cow,
      wolf,
      bear,
      murkjaw,
      mireHippo,
      rockRam,
      crocodile,
      sabertooth,
      seaSerpent,
      riverToad,
      snappingTurtle,
      basilisk,
      cliffChimera,
      drake,
      wyvern,
      frostWyrm,
      dragon,
    ]) {
      expect(a.dropsHide, isTrue, reason: a.iconAsset);
    }
    expect(orc.dropsHide, isFalse);
    expect(troll.dropsHide, isFalse);
  });

  test('nothing drops a legacy hide any more', () {
    for (final (id, def) in combat) {
      final ids = {
        for (final d in def.itemDrops.flattened) d.id,
        for (final roll in def.rolledBonusDrops)
          for (final d in roll.entries.flattened) d.id,
      };
      expect(ids.intersection(legacy), isEmpty, reason: id.name);
    }
    for (final dungeon in DungeonId.values) {
      for (final roll in dungeon.definition.chestRolls) {
        final ids = {for (final d in roll.entries.flattened) d.id};
        expect(ids.intersection(legacy), isEmpty, reason: dungeon.name);
      }
    }
  });

  test('Reedwater Vale has beasts to skin', () {
    // the vale's roster: River Toad (rung 5) and Snapping Turtle (rung 7)
    expect(
      (EntityId.RIVER_TOAD.definition as CombatEntityDefinition)
          .hideDrop!
          .entries
          .single
          .id,
      ItemId.THIN_HIDE,
    );
    expect(
      (EntityId.SNAPPING_TURTLE.definition as CombatEntityDefinition)
          .hideDrop!
          .entries
          .single
          .id,
      ItemId.COARSE_HIDE,
    );
    for (final boss in [EntityId.OLD_CROAKER, EntityId.OLD_SNAPJAW]) {
      expect(
        (boss.definition as CombatEntityDefinition).hideDrop!.entries.single.id,
        ItemId.THICK_HIDE,
        reason: boss.name,
      );
    }
  });

  test('every tier has a beast to hunt it from', () {
    final sources = <LeatherTier, List<String>>{};
    for (final (id, def) in combat) {
      if (!def.archetype.dropsHide) continue;
      final tier = LeatherTier.forRung(def.fibLevel, boss: def.isDungeonBoss);
      (sources[tier] ??= []).add(id.name);
    }
    for (final tier in LeatherTier.values) {
      expect(sources[tier], isNotEmpty, reason: '${tier.name} has no source');
    }
  });
}

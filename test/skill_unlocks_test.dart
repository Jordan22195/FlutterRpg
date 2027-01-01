import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/data/skill_unlocks.dart';
import 'package:rpg/game_session.dart';

// the skill detail screen's unlocks card
void main() {
  final catalogs = GameSessionFactory().catalog1();
  List<SkillUnlock> rows(SkillId s) => unlocksForSkill(s, catalogs);

  test('every mining and woodcutting node is listed, gated or not', () {
    final mining = rows(SkillId.MINING).where((r) => r.category == 'Gathering');
    expect(
      mining.expand((r) => r.icons),
      containsAll([EntityId.COPPER, EntityId.MITHRIL_VEIN]),
    );
    expect(mining.every((r) => r.levelRequirement >= 1), isTrue);

    final wood = rows(
      SkillId.WOODCUTTING,
    ).where((r) => r.category == 'Gathering');
    expect(
      wood.expand((r) => r.icons),
      containsAll([EntityId.TREE, EntityId.MAPLE_TREE]),
    );
  });

  test('a tree, vein, water or herb opens and reads at its own level', () {
    const levels = {
      EntityId.TREE: 1,
      EntityId.OAK_TREE: 10,
      EntityId.WILLOW_TREE: 20,
      EntityId.BOG_TREE: 20,
      EntityId.MAPLE_TREE: 30,
      EntityId.YEW_TREE: 45,
      EntityId.MAGIC_TREE: 60,
      EntityId.COPPER: 1,
      EntityId.IRON: 10,
      EntityId.GOLD_VEIN: 20,
      EntityId.COAL_VEIN: 20,
      EntityId.MITHRIL_VEIN: 40,
      EntityId.GEM_VEIN: 40,
      EntityId.ADAMANTITE_VEIN: 55,
      EntityId.RUNITE_VEIN: 70,
      EntityId.DRAGONITE_VEIN: 85,
      EntityId.OCEAN: 80,
      EntityId.BLOODROOT: 55,
      EntityId.EMBERROOT: 89,
    };
    const gathering = {
      SkillId.WOODCUTTING,
      SkillId.MINING,
      SkillId.FISHING,
      SkillId.HERBALISM,
    };
    for (final id in EntityId.values) {
      final def = id.definition;
      if (def is! EncounterEntityDefinition) continue;
      if (!gathering.contains(def.entityType)) continue;
      expect(def.requiredLevel, greaterThan(0), reason: def.name);
      expect(def.displayLevel, def.requiredLevel, reason: def.name);
      // hard enough on the level it opens to want gear for
      expect(
        def.defence,
        greaterThanOrEqualTo(def.requiredLevel),
        reason: def.name,
      );
      if (levels[id] case final level?) {
        expect(def.requiredLevel, level, reason: def.name);
      }
    }
    final rows = unlocksForSkill(SkillId.MINING, catalogs);
    expect(
      rows
          .firstWhere((r) => r.icons.contains(EntityId.ADAMANTITE_VEIN))
          .levelRequirement,
      55,
    );
  });

  test('gear sets are listed at the level that gates them', () {
    final fishing = rows(SkillId.FISHING).where((r) => r.category == 'Gear');
    final novice = fishing.firstWhere((r) => r.name == 'Novice set');
    expect(novice.levelRequirement, 20);
    expect(novice.icons.length, greaterThan(1));
    expect(novice.icons.every((i) => i is ItemId), isTrue);
  });

  test('rows are sorted by level and gear rows carry icons', () {
    for (final skill in SkillId.values) {
      final r = rows(skill);
      for (var i = 1; i < r.length; i++) {
        expect(
          r[i].levelRequirement,
          greaterThanOrEqualTo(r[i - 1].levelRequirement),
        );
      }
      for (final row in r.where((x) => x.category == 'Gear')) {
        expect(row.icons, isNotEmpty);
      }
    }
  });

  test('only the path and gear unlocks remain for attack and exploration', () {
    expect(
      rows(SkillId.ATTACK).map((r) => r.category).toSet(),
      everyElement(equals('Gear')),
    );
    // exploration opens no zone itself any more: it finds the road there
    expect(rows(SkillId.EXPLORATION).map((r) => r.category).toSet(), {
      'Path',
      'Gear',
    });
    final paths = {
      for (final r in rows(SkillId.EXPLORATION))
        if (r.category == 'Path') r.name: r.levelRequirement,
    };
    expect(
      paths['Path to Southwood Forest'],
      ZoneId.SOUTHWOOD_FOREST.definition.explorationLevel,
    );
    expect(
      paths['Path to Forest Mine'],
      ZoneId.FOREST_MINE.definition.explorationLevel,
    );
    // the starting zone is never a find
    expect(paths.containsKey('Path to Southglen Meadow'), isFalse);
  });

  test('fishing lists fish and gear, not spots', () {
    final fishing = rows(SkillId.FISHING);
    expect(fishing.map((r) => r.category).toSet(), {'Fish', 'Gear'});
    final carp = fishing.firstWhere((r) => r.name == 'Carp');
    expect(carp.levelRequirement, 5);
    expect(carp.icons, [ItemId.CARP]);
  });

  test('cooked food shows its icon and what it heals', () {
    final chicken = rows(
      SkillId.COOKING,
    ).firstWhere((r) => r.name == 'Cooked Chicken');
    expect(chicken.icons, [ItemId.COOKED_CHICKEN]);
    expect(chicken.detail, startsWith('Heals '));
  });

  test('crafting recipes carry the icon of what they make', () {
    for (final skill in [
      SkillId.BLACKSMITHING,
      SkillId.JEWELCRAFTING,
      SkillId.ALCHEMY,
    ]) {
      final recipes = rows(skill).where((r) => r.category == 'Recipe');
      expect(recipes, isNotEmpty);
      expect(
        recipes.every((r) => r.icons.length == 1),
        isTrue,
        reason: '$skill',
      );
    }
  });
}

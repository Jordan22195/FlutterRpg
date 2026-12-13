import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/dungeons/dungeons.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/recipes/data/alchemy_recipes.dart';
import 'package:rpg/data/skill_data.dart';

// Blackmire Swamp's dungeon and the super potions it feeds. The Drowned Fen
// is a step past the Spider Den on the level ladder, but its gear is the
// Spider Den's at the same strength, on slots the den leaves empty.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final fen = DungeonId.DROWNED_FEN.definition;
  int levelOf(EntityId id) => (id.definition as CombatEntityDefinition).level;

  group('Drowned Fen', () {
    test('is entered from Blackmire Swamp', () {
      final entrance =
          EntityId.DROWNED_FEN_ENTRANCE.definition as DungeonEntityDefinition;
      expect(entrance.dungeonId, DungeonId.DROWNED_FEN);
      expect(fen.type, DungeonType.ZONE);
    });

    test('runs three cards of twenty-five fights', () {
      expect(fen.entries.map((c) => c.name), [
        'Reedbank',
        'Ooze Pits',
        'Mossheart Mire',
      ]);
      for (final card in fen.entries) {
        final fights = card.entities.fold(0, (sum, e) => sum + e.count);
        expect(fights, 25, reason: card.name);
      }
    });

    test('its mobs run L34-55 and its bosses 55, 55, 89', () {
      final bosses = [for (final card in fen.entries) card.entities.last];
      expect(bosses.map((b) => b.entityId), [
        EntityId.FENMAW_BLOOM,
        EntityId.PRIMORDIAL_OOZE,
        EntityId.MOSSHEART_COLOSSUS,
      ]);
      expect(bosses.map((b) => levelOf(b.entityId)), [55, 55, 89]);
      for (final b in bosses) {
        expect(
          (b.entityId.definition as CombatEntityDefinition).isDungeonBoss,
          isTrue,
        );
      }

      for (final card in fen.entries) {
        for (final mob in card.entities.take(card.entities.length - 1)) {
          expect(
            levelOf(mob.entityId),
            inInclusiveRange(34, 55),
            reason: '${card.name}: ${mob.entityId.name}',
          );
        }
      }
    });
  });

  group('super potions', () {
    const supers = {
      ItemId.SUPER_RECOVERY_POTION: SkillId.RECOVERY,
      ItemId.SUPER_FISHING_POTION: SkillId.FISHING,
      ItemId.SUPER_STAMINA_POTION: SkillId.STAMINA,
      ItemId.SUPER_DEFENCE_POTION: SkillId.DEFENCE,
      ItemId.SUPER_SPEED_POTION: SkillId.SPEED,
      ItemId.SUPER_STRENGTH_POTION: SkillId.STRENGTH,
      ItemId.SUPER_ATTACK_POTION: SkillId.ATTACK,
    };

    test('give +13, the Fibonacci rung past the standard tier', () {
      for (final MapEntry(key: id, value: skill) in supers.entries) {
        final def = id.definition as BuffItemDefinition;
        expect(def.skillBonus, {skill: 13}, reason: id.name);
      }
    });

    test('are brewed from silt lily or mirecap and a thick part', () {
      for (final id in supers.keys) {
        // the attack potion is off the ladder: no recipe brews it now
        if (id == ItemId.SUPER_ATTACK_POTION) continue;
        final recipe = alchemyRecipes.singleWhere(
          (r) => r.output.any((o) => o.id == id),
        );
        expect(recipe.inputs, hasLength(2), reason: id.name);
        final herb = recipe.inputs.keys.firstWhere(
          (i) => i == ItemId.SILT_LILY || i == ItemId.MIRECAP,
        );
        final part = recipe.inputs.keys.singleWhere((i) => i != herb);
        expect(
          (part.definition as ReagentPartDefinition).grade,
          ReagentGrade.THICK,
          reason: id.name,
        );
      }
    });
  });
}

import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/recipes/recipes.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/player_data.dart';
import 'package:rpg/data/skill_data.dart';
import 'support/pacing_model.dart';

/// Holds the pacing model's arithmetic to the game: each rate it quotes is
/// played through a real offline settle and the xp compared. If this fails
/// after a rules change, tool/pacing_table.dart is printing fiction.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const seconds = 600;
  late PacingModel model;

  setUp(() => model = PacingModel());
  tearDown(() => model.dispose());

  /// Xp an hour [skill] really earns over a ten minute settle of whatever
  /// [start] sets running.
  double played(SkillId skill, void Function() start) {
    final save = model.save;
    final player = save.playerData;
    player.hitpoints = model.session.playerDataService.maxHitpoints(player);
    player.stamina = model.session.playerDataService.getMaxStamina(player);
    start();
    final before = player.skillData[skill]!.xp;
    final now = DateTime.now();
    player.lastActionTime = now.subtract(const Duration(seconds: seconds));
    model.session.offlineProgressSystem.settle(
      player,
      save.actionTimingData,
      now: now,
    );
    expect(save.actionTimingData.running, isTrue, reason: 'the loop stopped');
    model.session.actionTimingController.stop();
    return (player.skillData[skill]!.xp - before) * 3600 / seconds;
  }

  void work(EntityId id, Stance stance) {
    final save = model.save;
    final entity = id.build() as EncounterEntity..count = 1000000;
    save.worldData.zones[save.playerData.currentZoneId]!.discoveredEntities.add(
      entity,
    );
    save.playerData.currentEntityViewId = id;
    model.session.playerDataService.setStance(stance, save.playerData);
    expect(
      model.session.encounterController.startEncounterActionFor(entity),
      isTrue,
    );
  }

  Stance stanceIn(String how) =>
      Stance.values.firstWhere((s) => how.contains(s.name));

  for (final (skill, id, level) in [
    (SkillId.WOODCUTTING, EntityId.TREE, 40),
    (SkillId.WOODCUTTING, EntityId.MAGIC_TREE, 85),
    (SkillId.MINING, EntityId.COPPER, 40),
    (SkillId.MINING, EntityId.DRAGONITE_VEIN, 90),
    (SkillId.FISHING, EntityId.RIVER, 40),
    (SkillId.FISHING, EntityId.OCEAN, 90),
    (SkillId.HERBALISM, EntityId.REEDMINT, 40),
    (SkillId.HERBALISM, EntityId.EMBERROOT, 90),
  ]) {
    test('${id.name} at $level pays what the model says', () {
      model.setPeer(level);
      final quoted = model.workFor(id, skill)!;
      final real = played(skill, () {
        model.wearSkillingSet(skill);
        work(id, stanceIn(quoted.how));
      });
      expect(real, closeTo(quoted.xpPerHour, quoted.xpPerHour * 0.1));
    });
  }

  for (final (id, level) in [
    (EntityId.CHICKEN, 40),
    (EntityId.ZOMBIE, 40),
    (EntityId.GRAVE_GHOUL, 85),
  ]) {
    for (final skill in [SkillId.ATTACK, SkillId.DEFENCE]) {
      test('${id.name} at $level trains ${skill.name} as the model says', () {
        model.setPeer(level);
        final quoted = model.workFor(id, skill)!;
        // the model charges for making the food; here it is in the bag
        final fightOnly = quoted.xp / quoted.fightHours;
        final real = played(skill, () {
          model.equipWeapon(quoted.how.split(',').first.toUpperCase());
          model.save.inventoryData.itemMap[ItemId.COOKED_CHICKEN] = 1000000;
          model.save.playerData.equipmentData.equipedFood =
              ItemId.COOKED_CHICKEN;
          work(id, stanceIn(quoted.how));
        });
        expect(real, closeTo(fightOnly, fightOnly * 0.1));
      });
    }
  }

  test('smithing pays what the model says', () {
    model.setPeer(40);
    const id = 'smelt_copper_bar';
    final recipe = RecipeCatalog().recipeById(id);
    final real = played(SkillId.BLACKSMITHING, () {
      recipe.inputs.forEach(
        (item, _) => model.save.inventoryData.itemMap[item] = 1000000,
      );
      expect(
        model.session.craftingController.startCraftingActionFor(
          id,
          EntityId.ANVIL,
        ),
        isTrue,
      );
    });
    final quoted = recipe.xp / model.benchHours();
    expect(real, closeTo(quoted, quoted * 0.1));
  });

  test('exploring pays what the model says', () {
    model.setPeer(5);
    final quoted = model.exploreRate()!;
    expect(quoted.zone, ZoneId.TUTORIAL_FARM);
    model.setPeer(5);
    final real = played(
      SkillId.EXPLORATION,
      model.session.worldController.startExplore,
    );
    // the player levels a little over the window, and the selected node is
    // not always the best one
    expect(real, closeTo(quoted.xpPerHour, quoted.xpPerHour * 0.3));
  });
}

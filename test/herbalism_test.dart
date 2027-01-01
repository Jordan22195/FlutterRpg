import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/data/player_data.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/services/encounter_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  GameSession buildSession() {
    final factory = GameSessionFactory();
    final catalogs = factory.catalog1();
    final save = factory.newGame(catalogs);
    return factory.create(
      save: save,
      catalogs: catalogs,
      vsync: const TestVSync(),
    );
  }

  test('picking an herb yields up to 6 herbs, xp, and uses the plant up', () {
    final session = buildSession();
    final save = session.saveGameData;
    // far enough ahead that a pick of none is one in a billion
    final skill = save.playerData.skillData[SkillId.HERBALISM]!;
    skill.xp = skill.xpTable[99];

    session.explorationService.addEntityToCurrentZone(
      EntityId.GUAM,
      3,
      save.playerData,
      save.worldData,
    );
    final herb =
        session.explorationService.getEntity(
              EntityId.GUAM,
              save.playerData.currentZoneId,
              save.worldData,
            )
            as EncounterEntity;

    session.encounterService.setEncounterEntity(save.encounterData, herb);

    final xpBefore = save.playerData.skillData[SkillId.HERBALISM]!.xp;
    final result = session.encounterSystem.executeHerbalismAction(
      playerState: save.playerData,
      encounter: save.encounterData,
      worldState: save.worldData,
      playerInventory: save.inventoryData,
    );

    final gathered = result.items.single;
    expect(gathered.id, ItemId.GUAM_LEAF);
    expect(gathered.count, inInclusiveRange(1, EncounterService.herbTries));
    expect(
      session.inventoryService.getItemCount(
        save.inventoryData,
        ItemId.GUAM_LEAF,
      ),
      gathered.count,
    );

    // one pick, one herb gone from the patch of 3
    expect(herb.count, 2);

    expect(
      save.playerData.skillData[SkillId.HERBALISM]!.xp,
      greaterThan(xpBefore),
    );

    session.dispose();
  });

  test('a depleted herb node stays in the zone, marked empty', () {
    // picking a patch dry does not take it off the map. The node stays at
    // count 0 and the encounter screen draws it depleted, so the player can
    // see they have cleared it rather than watching it vanish mid-action.
    // (EncounterSystem still carries the removal call it used to make, dead
    // and commented out, next to the branch that now does nothing.)
    final session = buildSession();
    final save = session.saveGameData;

    session.explorationService.addEntityToCurrentZone(
      EntityId.GUAM,
      1,
      save.playerData,
      save.worldData,
    );
    final herb =
        session.explorationService.getEntity(
              EntityId.GUAM,
              save.playerData.currentZoneId,
              save.worldData,
            )
            as EncounterEntity;
    session.encounterService.setEncounterEntity(save.encounterData, herb);

    session.encounterSystem.executeHerbalismAction(
      playerState: save.playerData,
      encounter: save.encounterData,
      worldState: save.worldData,
      playerInventory: save.inventoryData,
    );

    expect(herb.count, 0);

    // still there, and still the same instance the encounter is pointing at
    final stillThere = session.explorationService.getEntity(
      EntityId.GUAM,
      save.playerData.currentZoneId,
      save.worldData,
    );
    expect(stillThere.id, EntityId.GUAM);
    expect(identical(stillThere, herb), isTrue);
    expect(
      session.explorationService
          .getCurrentZoneEntities(save.playerData, save.worldData)
          .map((e) => e.id),
      contains(EntityId.GUAM),
    );

    // and a depleted node is not something the player can act on again
    expect((stillThere as EncounterEntity).count, 0);

    session.dispose();
  });

  test('herbs above the herbalism level cannot be picked', () {
    final session = buildSession();
    final save = session.saveGameData;

    session.explorationService.addEntityToCurrentZone(
      EntityId.TORSTOL,
      3,
      save.playerData,
      save.worldData,
    );
    final herb =
        session.explorationService.getEntity(
              EntityId.TORSTOL,
              save.playerData.currentZoneId,
              save.worldData,
            )
            as EncounterEntity;

    expect(session.encounterSystem.requiredLevelFor(EntityId.TORSTOL), 75);
    expect(
      session.encounterSystem.meetsLevelRequirement(
        save.playerData,
        EntityId.TORSTOL,
      ),
      isFalse,
    );

    // the action refuses to start on a locked herb
    expect(session.encounterController.startEncounterActionFor(herb), isFalse);

    // and a forced tick gathers nothing
    session.encounterService.setEncounterEntity(save.encounterData, herb);
    final result = session.encounterSystem.executeHerbalismAction(
      playerState: save.playerData,
      encounter: save.encounterData,
      worldState: save.worldData,
      playerInventory: save.inventoryData,
    );
    expect(result.items, isEmpty);
    expect(herb.count, 3);

    session.dispose();
  });

  test('a pick of none uses the plant up, and pays nothing', () {
    final session = buildSession();
    final save = session.saveGameData;
    // level enough to pick it, and nowhere near good enough to: the stat is
    // the level alone, against the hardest herb there is
    final skill = save.playerData.skillData[SkillId.HERBALISM]!;
    skill.xp = skill.xpTable[89];
    const plants = 200;
    final herb = EntityId.EMBERROOT.build() as EncounterEntity..count = plants;
    session.encounterService.setEncounterEntity(save.encounterData, herb);

    var none = 0;
    for (var i = 0; i < plants; i++) {
      final before = skill.xp;
      final result = session.encounterSystem.executeHerbalismAction(
        playerState: save.playerData,
        encounter: save.encounterData,
        worldState: save.worldData,
        playerInventory: save.inventoryData,
      );
      expect(result.actionsPerformed, 1);
      expect(herb.count, plants - i - 1);
      if (result.damageDone > 0) continue;
      none++;
      expect(result.items, isEmpty);
      expect(skill.xp, before);
    }
    expect(none, greaterThan(0));
    session.dispose();
  });

  test('a pick gives 0-6: 2.5 at equal numbers, more the further ahead', () {
    final session = buildSession();
    final service = session.encounterService;
    final rng = Random(42);
    const samples = 4000;
    double averageOf(int herbalism, int defence) {
      var total = 0;
      for (var i = 0; i < samples; i++) {
        final got = service.rollHerbYield(
          herbalismStat: herbalism,
          defence: defence,
          rng: rng,
        );
        expect(got, inInclusiveRange(0, 6));
        total += got;
      }
      return total / samples;
    }

    for (final level in [1, 30, 98]) {
      expect(service.meanHerbYield(level, level), closeTo(2.5, 1e-9));
      expect(averageOf(level, level), closeTo(2.5, .1));
    }
    expect(averageOf(1, 75), lessThan(.1));
    expect(averageOf(99, 1), greaterThan(5.9));
    expect(averageOf(60, 30), closeTo(service.meanHerbYield(60, 30), .1));
    session.dispose();
  });

  test('picks settled one at a time are not rounded away', () {
    final session = buildSession();
    final save = session.saveGameData;
    final skill = save.playerData.skillData[SkillId.HERBALISM]!;
    skill.xp = skill.xpTable[89];
    const picks = 3000;
    final herb = EntityId.EMBERROOT.build() as EncounterEntity..count = picks;
    session.encounterService.setEncounterEntity(save.encounterData, herb);
    final mean = session.worldController.entityDetails(herb).expectedYield;
    expect(mean, lessThan(1));

    var haul = 0;
    for (var i = 0; i < picks; i++) {
      // held at the level it started, so every pick has the same odds
      skill.xp = skill.xpTable[89];
      haul += session.encounterSystem
          .executeHerbalismAction(
            playerState: save.playerData,
            encounter: save.encounterData,
            worldState: save.worldData,
            playerInventory: save.inventoryData,
            offline: true,
          )
          .damageDone;
    }
    expect(haul / picks, closeTo(mean, .06));
    session.dispose();
  });

  test('saves with the old FORAGING skill load as HERBALISM', () {
    final session = buildSession();
    final save = session.saveGameData;
    save.playerData.skillData[SkillId.HERBALISM]!.xp = 1234;

    final json = save.playerData.toJson();
    final skillJson = json['skillData'] as Map<String, dynamic>;
    skillJson['FORAGING'] = skillJson.remove('HERBALISM');

    final loaded = PlayerData.fromJson(json);
    expect(loaded.skillData[SkillId.HERBALISM]!.xp, 1234);

    session.dispose();
  });
}

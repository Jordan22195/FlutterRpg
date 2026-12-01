import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/data/explore_target.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/systems/exploration_system.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('explore finds hit both inventories and clear on activity swap', () {
    // item finds are off in the game; this keeps the code they run on
    // honest in the meantime
    ExplorationSystem.itemFindsEnabled = true;
    addTearDown(() => ExplorationSystem.itemFindsEnabled = false);

    final factory = GameSessionFactory();
    final catalogs = factory.catalog1();
    final save = factory.newGame(catalogs);
    final session = factory.create(
      save: save,
      catalogs: catalogs,
      vsync: const TestVSync(),
    );
    final world = session.worldController;
    final inventory = save.inventoryData;

    // the mine is the zone with an item table to find things in — the
    // starting meadow's is a lone NULL "found nothing" filler. Which zone
    // holds what is tuning, so the gate is read off the catalog rather
    // than restated here
    const zone = ZoneId.FOREST_MINE;
    final table = zone.definition.discoverableItems
        .where((e) => e.id != ItemId.NULL)
        .toList();
    expect(
      table,
      isNotEmpty,
      reason:
          '${zone.name} lost its item table; point this at a zone '
          'whose discoverableItems still hold something',
    );
    save.playerData.currentZoneId = zone;
    final skill = save.playerData.skillData[SkillId.EXPLORATION]!;
    skill.xp =
        skill.xpTable[table
            .map((e) => e.unlockLevel)
            .reduce((a, b) => a < b ? a : b)];

    world.startExplore();
    for (var i = 0; i < 300; i++) {
      world.doExplore(1);
    }

    final finds = world.viewedZoneItems();
    expect(
      finds,
      isNotEmpty,
      reason: 'an unlocked find should turn up within 300 rolls',
    );
    for (final stack in finds) {
      expect(
        inventory.itemMap[stack.id],
        stack.count,
        reason: 'player inventory mirrors the explore find list',
      );
    }

    // another activity takes over the action loop
    session.actionTimingController.stop();
    session.actionTimingController.bindOnFireFunction(
      (_, {offline = false, at, span}) {},
    );
    session.actionTimingController.start();
    expect(world.viewedZoneItems(), isEmpty);

    // the next explore session starts from an empty find list, but the
    // player keeps everything they already picked up
    world.startExplore();
    expect(world.viewedZoneItems(), isEmpty);
    expect(inventory.itemMap, isNotEmpty);

    // pausing and resuming the same session keeps the finds on screen
    world.doExplore(1);
    final resumed = world.viewedZoneItems();
    world.stopExplore();
    world.startExplore();
    expect(world.viewedZoneItems().length, resumed.length);
  });

  test('with item finds off, exploring turns up no items', () {
    // the game's default: exploring finds entities only
    expect(ExplorationSystem.itemFindsEnabled, isFalse);

    final factory = GameSessionFactory();
    final catalogs = factory.catalog1();
    final save = factory.newGame(catalogs);
    final session = factory.create(
      save: save,
      catalogs: catalogs,
      vsync: const TestVSync(),
    );
    final world = session.worldController;
    save.playerData.currentZoneId = ZoneId.FOREST_MINE;
    final skill = save.playerData.skillData[SkillId.EXPLORATION]!;
    skill.xp = skill.xpTable.last;

    world.startExplore();
    // finding the zone turns up nothing; a survey (once every node is
    // found) pays its entities' drops, which is not an item find, so the
    // check stops there
    var explores = 0;
    for (; explores < 300; explores++) {
      world.doExplore(1);
      final surveyed = world.lastExploreResult!.events.any(
        (e) => e.kind == ExploreTargetKind.survey,
      );
      if (surveyed) break;
      expect(world.viewedZoneItems(), isEmpty);
      expect(save.inventoryData.itemMap, isEmpty);
    }
    expect(explores, greaterThan(20));
  });
}

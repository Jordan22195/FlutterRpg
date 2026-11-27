import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/player_data.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/data/world_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/services/path_discovery_service.dart';

// Zones are found, not unlocked: exploring a zone turns up paths to its
// neighbours, a town's signpost lists its roads, and only a road the player
// has opened can be walked.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final defaultChance = PathDiscoveryService.pathFindChance;
  final defaultPity = PathDiscoveryService.pathPityExplores;
  tearDown(() {
    PathDiscoveryService.pathFindChance = defaultChance;
    PathDiscoveryService.pathPityExplores = defaultPity;
  });

  GameSession buildSession([SaveGameData? from]) {
    final factory = GameSessionFactory();
    final catalogs = factory.catalog1();
    return factory.create(
      save: from ?? factory.newGame(catalogs),
      catalogs: catalogs,
      vsync: const TestVSync(),
    );
  }

  void setLevel(PlayerData player, SkillId skill, int level) {
    final data = player.skillData[skill]!;
    data.xp = data.xpTable[level];
  }

  void explore(GameSession session, {int times = 1, bool offline = false}) {
    final save = session.saveGameData;
    session.explorationSystem.explore(
      playerState: save.playerData,
      worldState: save.worldData,
      playerInventory: save.inventoryData,
      numTimesToExplore: times,
      offline: offline,
    );
  }

  test('a new player knows only the meadow, and no road', () {
    final session = buildSession();
    final world = session.worldController;
    final save = session.saveGameData;

    expect(save.worldData.discoveredRoads, isEmpty);
    expect(world.isZoneKnown(ZoneId.TUTORIAL_FARM), isTrue);
    expect(world.isZoneKnown(ZoneId.SOUTHWOOD_FOREST), isFalse);
    expect(world.travelEdges(), isEmpty);
    session.dispose();
  });

  test('a path is not there to find below its discovery level', () {
    PathDiscoveryService.pathFindChance = 1;
    final session = buildSession();
    final save = session.saveGameData;
    // the road to the forest wants Exploration 5
    expect(
      ZoneTravelGraph.discoveryLevelOf(
        ZoneId.TUTORIAL_FARM,
        ZoneId.SOUTHWOOD_FOREST,
      ),
      5,
    );

    explore(session, times: 50);
    final farm = save.worldData.zones[ZoneId.TUTORIAL_FARM]!;
    // fifty explores can level the player past 5, so check the level first
    final level = session.explorationSystem.explorationLevel(save.playerData);
    if (level < 5) {
      expect(farm.pendingPaths, isEmpty);
    }

    setLevel(save.playerData, SkillId.EXPLORATION, 5);
    explore(session);
    expect(farm.pendingPaths, [ZoneId.SOUTHWOOD_FOREST]);
    session.dispose();
  });

  test('the pity forces a path on the twentieth explore', () {
    PathDiscoveryService.pathFindChance = 0;
    final session = buildSession();
    final save = session.saveGameData;
    setLevel(save.playerData, SkillId.EXPLORATION, 5);
    final farm = save.worldData.zones[ZoneId.TUTORIAL_FARM]!;

    for (var i = 0; i < 19; i++) {
      explore(session);
    }
    expect(farm.pendingPaths, isEmpty);
    expect(farm.pathPity, 19);

    explore(session);
    expect(farm.pendingPaths, [ZoneId.SOUTHWOOD_FOREST]);
    expect(farm.pathPity, 0);
    session.dispose();
  });

  test('an offline batch turns up at most one path', () {
    PathDiscoveryService.pathFindChance = 1;
    final session = buildSession();
    final save = session.saveGameData;
    setLevel(save.playerData, SkillId.EXPLORATION, 50);
    save.worldData.discoverRoad(ZoneId.TUTORIAL_FARM, ZoneId.SOUTHWOOD_FOREST);
    save.playerData.currentZoneId = ZoneId.SOUTHWOOD_FOREST;
    final forest = save.worldData.zones[ZoneId.SOUTHWOOD_FOREST]!;

    explore(session, times: 500, offline: true);
    // two roads out are there to find; the batch leaves the second for the
    // next one, so each reveal is still seen. cheapest first: the haven
    expect(forest.pendingPaths, [ZoneId.SOUTH_HAVEN]);
    explore(session, times: 500, offline: true);
    expect(forest.pendingPaths, [ZoneId.SOUTH_HAVEN, ZoneId.REEDWATER_VALE]);
    // and nothing more, once every road out is found or waiting
    explore(session, times: 500, offline: true);
    expect(forest.pendingPaths, hasLength(2));
    session.dispose();
  });

  test('opening a path opens the road both ways and the zone to travel', () {
    PathDiscoveryService.pathFindChance = 1;
    final session = buildSession();
    final world = session.worldController;
    final save = session.saveGameData;
    setLevel(save.playerData, SkillId.EXPLORATION, 5);
    explore(session);

    expect(world.openablePaths(ZoneId.TUTORIAL_FARM), [
      ZoneId.SOUTHWOOD_FOREST,
    ]);
    expect(world.canTravelTo(ZoneId.SOUTHWOOD_FOREST), isFalse);

    expect(
      world.openPath(ZoneId.TUTORIAL_FARM, ZoneId.SOUTHWOOD_FOREST),
      isTrue,
    );
    expect(world.openablePaths(ZoneId.TUTORIAL_FARM), isEmpty);
    expect(world.isZoneKnown(ZoneId.SOUTHWOOD_FOREST), isTrue);
    expect(
      save.worldData.isRoadKnown(ZoneId.SOUTHWOOD_FOREST, ZoneId.TUTORIAL_FARM),
      isTrue,
    );
    expect(world.canTravelTo(ZoneId.SOUTHWOOD_FOREST), isTrue);
    expect(world.travelToZone(ZoneId.SOUTHWOOD_FOREST), isTrue);
    // and the way home is the same road
    expect(world.canTravelTo(ZoneId.TUTORIAL_FARM), isTrue);

    // a path can't be opened twice, nor one that was never found
    expect(
      world.openPath(ZoneId.TUTORIAL_FARM, ZoneId.SOUTHWOOD_FOREST),
      isFalse,
    );
    expect(
      world.openPath(ZoneId.SOUTHWOOD_FOREST, ZoneId.REEDWATER_VALE),
      isFalse,
    );
    session.dispose();
  });

  test('a found zone with a skill gate is on the map but stays shut', () {
    final session = buildSession();
    final world = session.worldController;
    final save = session.saveGameData;
    save.worldData
      ..discoverRoad(ZoneId.TUTORIAL_FARM, ZoneId.SOUTHWOOD_FOREST)
      ..discoverRoad(ZoneId.SOUTHWOOD_FOREST, ZoneId.SOUTH_HAVEN)
      ..discoverRoad(ZoneId.SOUTH_HAVEN, ZoneId.FOREST_MINE);

    expect(world.isZoneKnown(ZoneId.FOREST_MINE), isTrue);
    expect(world.canTravelTo(ZoneId.FOREST_MINE), isFalse);
    setLevel(save.playerData, SkillId.MINING, 5);
    expect(world.canTravelTo(ZoneId.FOREST_MINE), isTrue);
    session.dispose();
  });

  test('a route runs only over found roads, never through an unfound zone', () {
    final session = buildSession();
    final world = session.worldController;
    final save = session.saveGameData;
    save.worldData
      ..discoverRoad(ZoneId.TUTORIAL_FARM, ZoneId.SOUTHWOOD_FOREST)
      ..discoverRoad(ZoneId.REEDWATER_VALE, ZoneId.MUDMOUTH_DELTA);

    // the delta's road is known, but not the one into the vale
    expect(world.canReach(ZoneId.MUDMOUTH_DELTA), isFalse);
    expect(world.travelHopsTo(ZoneId.MUDMOUTH_DELTA), -1);

    save.worldData.discoverRoad(ZoneId.SOUTHWOOD_FOREST, ZoneId.REEDWATER_VALE);
    expect(world.travelPathTo(ZoneId.MUDMOUTH_DELTA), [
      ZoneId.TUTORIAL_FARM,
      ZoneId.SOUTHWOOD_FOREST,
      ZoneId.REEDWATER_VALE,
      ZoneId.MUDMOUTH_DELTA,
    ]);
    session.dispose();
  });

  test('a town reads its roads off a signpost, by level and without luck', () {
    PathDiscoveryService.pathFindChance = 0;
    final session = buildSession();
    final world = session.worldController;
    final save = session.saveGameData;
    save.worldData
      ..discoverRoad(ZoneId.TUTORIAL_FARM, ZoneId.SOUTHWOOD_FOREST)
      ..discoverRoad(ZoneId.SOUTHWOOD_FOREST, ZoneId.SOUTH_HAVEN);
    expect(PathDiscoveryService.usesSignpost(ZoneId.SOUTH_HAVEN), isTrue);

    setLevel(save.playerData, SkillId.EXPLORATION, 14);
    expect(world.openablePaths(ZoneId.SOUTH_HAVEN), isEmpty);

    // the mine's road at 15, the darkwood at 20, the swamp at 25
    setLevel(save.playerData, SkillId.EXPLORATION, 20);
    expect(world.openablePaths(ZoneId.SOUTH_HAVEN), [
      ZoneId.FOREST_MINE,
      ZoneId.DARKWOOD_FOREST,
    ]);
    expect(world.openPath(ZoneId.SOUTH_HAVEN, ZoneId.DARKWOOD_FOREST), isTrue);
    expect(world.openablePaths(ZoneId.SOUTH_HAVEN), [ZoneId.FOREST_MINE]);
    expect(world.zoneRoadCount(ZoneId.SOUTH_HAVEN), (known: 2, total: 4));
    session.dispose();
  });

  test('found paths, their pity and the known roads survive a save', () {
    PathDiscoveryService.pathFindChance = 0;
    final before = buildSession();
    final save = before.saveGameData;
    setLevel(save.playerData, SkillId.EXPLORATION, 5);
    save.worldData.discoverRoad(ZoneId.SOUTHWOOD_FOREST, ZoneId.SOUTH_HAVEN);
    for (var i = 0; i < 7; i++) {
      explore(before);
    }
    final farm = save.worldData.zones[ZoneId.TUTORIAL_FARM]!;
    farm.pendingPaths.add(ZoneId.SOUTHWOOD_FOREST);
    final pity = farm.pathPity;
    expect(pity, greaterThan(0));

    final raw = jsonDecode(jsonEncode(save.toJson()));
    final after = buildSession(
      SaveGameData.fromJson(Map<String, dynamic>.from(raw)),
    );
    final world = after.saveGameData.worldData;
    final back = world.zones[ZoneId.TUTORIAL_FARM]!;
    expect(back.pendingPaths, [ZoneId.SOUTHWOOD_FOREST]);
    expect(back.pathPity, pity);
    expect(
      world.isRoadKnown(ZoneId.SOUTH_HAVEN, ZoneId.SOUTHWOOD_FOREST),
      isTrue,
    );
    // a save that already has its roads is never migrated over
    expect(world.discoveredRoads, hasLength(1));
    before.dispose();
    after.dispose();
  });

  test('a save from before roads keeps every zone the old gates opened', () {
    final factory = GameSessionFactory();
    final old = factory.newGame(factory.catalog1());
    setLevel(old.playerData, SkillId.EXPLORATION, 25);

    final raw = Map<String, dynamic>.from(jsonDecode(jsonEncode(old.toJson())));
    final worldJson = Map<String, dynamic>.from(raw['worldData']);
    worldJson.remove('discoveredRoads');
    raw['worldData'] = worldJson;

    final session = buildSession(SaveGameData.fromJson(raw));
    final world = session.worldController;
    for (final open in [
      ZoneId.SOUTHWOOD_FOREST,
      ZoneId.SOUTH_HAVEN,
      ZoneId.REEDWATER_VALE,
      ZoneId.MUDMOUTH_DELTA,
      ZoneId.SALTWIND_COAST,
      ZoneId.FOREST_MINE,
      ZoneId.FOREST_MINE_DEPTHS,
      ZoneId.DARKWOOD_FOREST,
      ZoneId.SWAMP,
    ]) {
      expect(world.isZoneKnown(open), isTrue, reason: open.name);
    }
    // the lake is at 30 and the hollow at 35: still to be found
    expect(world.isZoneKnown(ZoneId.MAPLEWATER_LAKE), isFalse);
    expect(world.isZoneKnown(ZoneId.MISTGRAVE_HOLLOW), isFalse);
    expect(session.saveGameData.worldData.needsRoadMigration, isFalse);
    session.dispose();
  });

  test('every zone can be found, walking out from the meadow', () {
    // a road can be found from a zone that has something to explore, or off
    // a town's signpost; together they must reach every zone on the map
    const notWiredUp = {ZoneId.CHALLENGING_MOUNTAIN};
    final found = <ZoneId>{WorldData.startingZone};
    final queue = [WorldData.startingZone];
    while (queue.isNotEmpty) {
      final zone = queue.removeLast();
      for (final to in ZoneTravelGraph.neighbours(zone)) {
        if (found.add(to)) queue.add(to);
      }
    }
    for (final id in ZoneId.values) {
      if (id == ZoneId.NULL || notWiredUp.contains(id)) continue;
      if (ZoneTravelGraph.isFreeZone(id)) continue;
      expect(found, contains(id), reason: '${id.name} has no road to find');
    }
  });
}

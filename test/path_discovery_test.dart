import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/player_data.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/data/world_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/data/explore_target.dart';
import 'package:rpg/services/node_service.dart';
import 'package:rpg/services/path_discovery_service.dart';

// Zones are found, not unlocked: out in the wild a road is an explore
// target that opens once its hitpoints are spent (design/EXPLORATION_NODES.md
// §9), a town's signpost lists its roads, and only a road the player has
// opened can be walked.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final nodes = NodeService();

  /// The road target out of [from] to [to], at a level that reaches it.
  ExploreTarget roadTarget(WorldData world, ZoneId from, ZoneId to) => nodes
      .targets(world.zones[from]!, world, 999)
      .firstWhere((t) => t.path == to);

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

  test('a road is no target below its discovery level', () {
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
    final farm = save.worldData.zones[ZoneId.TUTORIAL_FARM]!;
    bool roadIn(int level) => nodes
        .targets(farm, save.worldData, level)
        .any((t) => t.path == ZoneId.SOUTHWOOD_FOREST);
    expect(roadIn(4), isFalse);
    expect(roadIn(5), isTrue);
    session.dispose();
  });

  test('roads jump the weakest-first queue', () {
    final session = buildSession();
    final save = session.saveGameData;
    setLevel(save.playerData, SkillId.EXPLORATION, 5);
    final target = session.explorationSystem.currentTarget(
      save.playerData,
      save.worldData,
      ZoneId.TUTORIAL_FARM,
    );
    expect(target?.kind, ExploreTargetKind.path);
    expect(target?.path, ZoneId.SOUTHWOOD_FOREST);
    session.dispose();
  });

  test('a road toward a harder zone is harder to find', () {
    expect(nodes.pathHp(25), greaterThan(nodes.pathHp(5)));
  });

  test('exploring opens a road deterministically, with no luck in it', () {
    final session = buildSession();
    final save = session.saveGameData;
    setLevel(save.playerData, SkillId.EXPLORATION, 50);
    save.worldData.discoverRoad(ZoneId.TUTORIAL_FARM, ZoneId.SOUTHWOOD_FOREST);
    save.playerData.currentZoneId = ZoneId.SOUTHWOOD_FOREST;

    // a long enough batch takes every road it reaches, cheapest first
    session.explorationSystem.explore(
      playerState: save.playerData,
      worldState: save.worldData,
      playerInventory: save.inventoryData,
      numTimesToExplore: 5000,
      offline: true,
    );
    for (final to in ZoneTravelGraph.neighbours(ZoneId.SOUTHWOOD_FOREST)) {
      if (ZoneTravelGraph.discoveryLevelOf(ZoneId.SOUTHWOOD_FOREST, to) > 50) {
        continue;
      }
      expect(
        save.worldData.isRoadKnown(ZoneId.SOUTHWOOD_FOREST, to),
        isTrue,
        reason: to.name,
      );
    }
    session.dispose();
  });

  test('bringing a road down opens it both ways and the zone to travel', () {
    final session = buildSession();
    final world = session.worldController;
    final save = session.saveGameData;
    setLevel(save.playerData, SkillId.EXPLORATION, 5);
    final farm = save.worldData.zones[ZoneId.TUTORIAL_FARM]!;
    final road = roadTarget(
      save.worldData,
      ZoneId.TUTORIAL_FARM,
      ZoneId.SOUTHWOOD_FOREST,
    );
    expect(world.canTravelTo(ZoneId.SOUTHWOOD_FOREST), isFalse);

    // short of its hitpoints, it stands, and the damage is kept
    nodes.applyDamage(farm, save.worldData, road, road.maxHp - 1, DateTime(0));
    expect(world.isZoneKnown(ZoneId.SOUTHWOOD_FOREST), isFalse);
    expect(farm.pathDamage[ZoneId.SOUTHWOOD_FOREST], road.maxHp - 1);

    final event = nodes.applyDamage(
      farm,
      save.worldData,
      roadTarget(save.worldData, ZoneId.TUTORIAL_FARM, ZoneId.SOUTHWOOD_FOREST),
      1,
      DateTime(0),
    );
    expect(event?.path, ZoneId.SOUTHWOOD_FOREST);
    expect(farm.pathDamage, isEmpty);
    expect(world.isZoneKnown(ZoneId.SOUTHWOOD_FOREST), isTrue);
    expect(
      save.worldData.isRoadKnown(ZoneId.SOUTHWOOD_FOREST, ZoneId.TUTORIAL_FARM),
      isTrue,
    );
    expect(world.canTravelTo(ZoneId.SOUTHWOOD_FOREST), isTrue);
    expect(world.travelToZone(ZoneId.SOUTHWOOD_FOREST), isTrue);
    // and the way home is the same road
    expect(world.canTravelTo(ZoneId.TUTORIAL_FARM), isTrue);

    // a road found is no target any more
    expect(
      nodes
          .targets(farm, save.worldData, 999)
          .where((t) => t.path == ZoneId.SOUTHWOOD_FOREST),
      isEmpty,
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

  test('damage toward a road and the known roads survive a save', () {
    final before = buildSession();
    final save = before.saveGameData;
    setLevel(save.playerData, SkillId.EXPLORATION, 5);
    save.worldData.discoverRoad(ZoneId.SOUTHWOOD_FOREST, ZoneId.SOUTH_HAVEN);
    final farm = save.worldData.zones[ZoneId.TUTORIAL_FARM]!;
    farm.pathDamage[ZoneId.SOUTHWOOD_FOREST] = 4;

    final raw = jsonDecode(jsonEncode(save.toJson()));
    final after = buildSession(
      SaveGameData.fromJson(Map<String, dynamic>.from(raw)),
    );
    final world = after.saveGameData.worldData;
    final back = world.zones[ZoneId.TUTORIAL_FARM]!;
    expect(back.pathDamage[ZoneId.SOUTHWOOD_FOREST], 4);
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

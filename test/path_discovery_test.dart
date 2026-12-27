import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/player_data.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/data/world_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/services/path_discovery_service.dart';
import 'support/explore_nodes.dart';

// Zones are found, not unlocked: out in the wild a road is never fought, it
// waits as a tile that opens once enough of the zone's nodes are found and
// the player's Exploration reaches it; a town's signpost lists its roads;
// and only a road the player has opened can be walked.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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

  /// Explores [zone] to [percent].
  void findNodes(WorldData world, ZoneId zone, int percent) {
    exploreZoneTo(world.zones[zone]!, percent);
  }

  test(
    'a zone\'s roads are spread over its explored percent, cheapest first',
    () {
      for (final from in ZoneId.values) {
        if (PathDiscoveryService.usesSignpost(from)) continue;
        final roads = ZoneTravelGraph.neighbours(from).toList();
        if (roads.isEmpty) continue;
        for (final to in roads) {
          final need = PathDiscoveryService.percentToOpen(from, to);
          expect(need, inInclusiveRange(1, 99), reason: '$from→$to');
          // a cheaper road never wants more nodes than a dearer one
          for (final other in roads) {
            if (ZoneTravelGraph.discoveryLevelOf(from, other) >
                ZoneTravelGraph.discoveryLevelOf(from, to)) {
              expect(
                PathDiscoveryService.percentToOpen(from, other),
                greaterThanOrEqualTo(need),
                reason: '$from: $to before $other',
              );
            }
          }
        }
      }
    },
  );

  test(
    'a road opens once the zone is explored far enough and the level reached',
    () {
      final session = buildSession();
      final world = session.worldController;
      final save = session.saveGameData;
      const from = ZoneId.TUTORIAL_FARM;
      const to = ZoneId.SOUTHWOOD_FOREST;
      final need = PathDiscoveryService.percentToOpen(from, to);
      // the road to the forest wants the forest's own level
      final level = to.definition.explorationLevel;
      expect(ZoneTravelGraph.discoveryLevelOf(from, to), level);

      setLevel(save.playerData, SkillId.EXPLORATION, level);
      findNodes(save.worldData, from, need - 1);
      expect(world.openablePaths(from), isNot(contains(to)));
      final shut = world.roadsToOpen(from).firstWhere((r) => r.to == to);
      expect((shut.found, shut.need, shut.open), (need - 1, need, false));
      expect(world.openPath(from, to), isFalse);

      findNodes(save.worldData, from, need);
      setLevel(save.playerData, SkillId.EXPLORATION, level - 1);
      expect(world.openablePaths(from), isNot(contains(to)));
      expect(
        world.roadsToOpen(from).firstWhere((r) => r.to == to).locked,
        true,
      );

      setLevel(save.playerData, SkillId.EXPLORATION, level);
      expect(world.openablePaths(from), contains(to));
      expect(world.roadsToOpen(from).firstWhere((r) => r.to == to).open, true);
      session.dispose();
    },
  );

  test('one road opens at 50%, two at 34% and 67%', () {
    int pct(ZoneId from, int rank, int roads) =>
        (100 * (rank + 1) / (roads + 1) - 1e-9).ceil();
    expect(pct(ZoneId.TUTORIAL_FARM, 0, 1), 50);
    expect(
      [pct(ZoneId.TUTORIAL_FARM, 0, 2), pct(ZoneId.TUTORIAL_FARM, 1, 2)],
      [34, 67],
    );
    for (final from in ZoneId.values) {
      final roads = ZoneTravelGraph.neighbours(from).toList()
        ..sort((a, b) {
          final byLevel = ZoneTravelGraph.discoveryLevelOf(
            from,
            a,
          ).compareTo(ZoneTravelGraph.discoveryLevelOf(from, b));
          return byLevel != 0 ? byLevel : a.index.compareTo(b.index);
        });
      for (final (i, to) in roads.indexed) {
        expect(
          PathDiscoveryService.percentToOpen(from, to),
          pct(from, i, roads.length),
          reason: '$from→$to',
        );
      }
    }
  });

  test('opening a road unlocks it both ways and plays the reveal', () {
    final session = buildSession();
    final world = session.worldController;
    final save = session.saveGameData;
    const from = ZoneId.TUTORIAL_FARM;
    const to = ZoneId.SOUTHWOOD_FOREST;
    setLevel(
      save.playerData,
      SkillId.EXPLORATION,
      to.definition.explorationLevel,
    );
    findNodes(
      save.worldData,
      from,
      PathDiscoveryService.percentToOpen(from, to),
    );
    expect(world.canTravelTo(to), isFalse);
    final sequence = world.pathRevealSequence;

    expect(world.openPath(from, to), isTrue);
    expect(world.pendingPathReveal, (from, to));
    expect(world.pathRevealSequence, sequence + 1);
    expect(world.isZoneKnown(to), isTrue);
    expect(save.worldData.isRoadKnown(to, from), isTrue);
    expect(world.canTravelTo(to), isTrue);
    expect(world.travelToZone(to), isTrue);
    // and the way home is the same road
    expect(world.canTravelTo(from), isTrue);

    // a road opened has no tile left, and opens no second time
    expect(world.roadsToOpen(from).where((r) => r.to == to), isEmpty);
    expect(world.openPath(from, to), isFalse);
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

    // the mine, the darkwood and the swamp all open at one level
    final level = ZoneId.FOREST_MINE.definition.explorationLevel;
    setLevel(save.playerData, SkillId.EXPLORATION, level - 1);
    expect(world.openablePaths(ZoneId.SOUTH_HAVEN), isEmpty);

    setLevel(save.playerData, SkillId.EXPLORATION, level);
    expect(
      world.openablePaths(ZoneId.SOUTH_HAVEN),
      unorderedEquals([
        ZoneId.FOREST_MINE,
        ZoneId.DARKWOOD_FOREST,
        ZoneId.SWAMP,
      ]),
    );
    expect(world.openPath(ZoneId.SOUTH_HAVEN, ZoneId.DARKWOOD_FOREST), isTrue);
    expect(
      world.openablePaths(ZoneId.SOUTH_HAVEN),
      unorderedEquals([ZoneId.FOREST_MINE, ZoneId.SWAMP]),
    );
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
    // the lake was at 30 and the hollow at 35: still to be found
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

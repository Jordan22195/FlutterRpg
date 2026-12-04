import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/controllers/world_controller.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/main.dart';
import 'package:rpg/screens/explore_screen.dart';
import 'package:rpg/screens/map_screen.dart';
import 'package:rpg/services/file_manager_service.dart';
import 'package:rpg/widgets/action_dock.dart';
import 'package:rpg/widgets/dock_travel_map.dart';
import 'support/world_roads.dart';

// The action dock shows the walk: while a trip runs (or is on offer to the
// zone on screen) the world map fills the dock's background, a token walks
// the route at the travel action's own progress, and the camera stays on it.

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  group('routeSpot', () {
    final path = ZoneTravelGraph.travelPath(
      ZoneId.TUTORIAL_FARM,
      ZoneId.SOUTH_HAVEN,
    );

    test('starts at home and ends at the destination', () {
      expect(path.length, greaterThan(2), reason: 'a multi-hop route');
      expect(routeSpot(path, 0)!.at, zoneNodeCenter(path.first));
      expect(routeSpot(path, 1)!.at, zoneNodeCenter(path.last));
      expect(routeSpot(path, 1)!.hop, path.length - 2);
    });

    test('shares the bar out between hops by their travel time', () {
      final times = [
        for (var i = 0; i < path.length - 1; i++)
          ZoneTravelGraph.edgeTravelTime(path[i], path[i + 1]).inMilliseconds,
      ];
      final total = times.fold<int>(0, (a, b) => a + b);

      // the end of the first hop is the first stop, whatever its length on
      // the map
      final firstStop = routeSpot(path, times.first / total)!;
      expect(firstStop.at, zoneNodeCenter(path[1]));

      // halfway through the first hop's time is halfway along its road
      final half = routeSpot(path, times.first / total / 2)!;
      final a = zoneNodeCenter(path[0])!;
      final b = zoneNodeCenter(path[1])!;
      expect((half.at - (a + b) / 2).distance, lessThan(0.001));
      expect(half.hop, 0);
      expect(
        (half.heading - (b - a) / (b - a).distance).distance,
        lessThan(1e-9),
      );
    });

    test('a zone off the map has no spot', () {
      expect(routeSpot(const [], 0.5), isNull);
    });
  });

  group('the dock map', () {
    // these cover the zone's action dock, which is off by default
    setUp(() => ExploreScreen.actionDockEnabled = true);
    tearDown(() => ExploreScreen.actionDockEnabled = false);

    late GameSession session;
    late WorldController world;

    Future<void> openZone(WidgetTester tester, ZoneId zone) async {
      await tester.tap(find.byKey(ValueKey('map-node-${zone.name}')));
      await settle(tester);
      await tester.tap(find.text('Enter'));
      await settle(tester);
    }

    Future<void> boot(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1000, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MyApp(rawSave: const {}, fileManagerService: FileManagerService()),
      );
      await settle(tester);
      session = Provider.of<GameSession>(
        tester.element(find.byType(MapScreen)),
        listen: false,
      );
      world = Provider.of<WorldController>(
        tester.element(find.byType(MapScreen)),
        listen: false,
      );
      discoverAllRoads(session.saveGameData.worldData);
      final player = session.saveGameData.playerData;
      player.skillData[SkillId.EXPLORATION]!.xp =
          player.skillData[SkillId.EXPLORATION]!.xpTable[10];
      await settle(tester);
    }

    Finder dockMap() => find.descendant(
      of: find.byType(ActionDock),
      matching: find.byType(DockTravelMap),
    );

    TravelTrailPainter trail(WidgetTester tester) =>
        tester.widget<CustomPaint>(find.byKey(kDockTravelMapKey)).painter!
            as TravelTrailPainter;

    testWidgets('stays a plain dock at home', (tester) async {
      await boot(tester);
      await openZone(tester, world.currentZoneId);

      expect(find.byType(ExploreScreen), findsOneWidget);
      expect(find.byType(ActionDock), findsOneWidget);
      expect(dockMap(), findsNothing);
    });

    double band(WidgetTester tester) =>
        tester.getSize(find.byKey(ActionDock.travelMapBandKey)).height;

    testWidgets('a trip on offer keeps the plain dock', (tester) async {
      await boot(tester);
      await openZone(tester, ZoneId.SOUTH_HAVEN);

      expect(dockMap(), findsNothing);
      expect(band(tester), 0);
    });

    testWidgets('setting off raises the map, arriving sinks it', (
      tester,
    ) async {
      await boot(tester);
      final home = world.currentZoneId;
      await openZone(tester, ZoneId.SOUTH_HAVEN);

      expect(world.startTravelTo(ZoneId.SOUTH_HAVEN), isTrue);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // on its way up: the map is in, the band partly open
      expect(dockMap(), findsOneWidget);
      expect(band(tester), greaterThan(0));
      expect(band(tester), lessThan(ActionDock.travelMapBand));
      expect(
        (trail(tester).token - zoneNodeCenter(home)!).distance,
        lessThan(30),
      );
      expect(trail(tester).dest, zoneNodeCenter(ZoneId.SOUTH_HAVEN));

      await tester.pump(ActionDock.travelMapRise);
      expect(band(tester), ActionDock.travelMapBand);

      world.cancelTravel();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(band(tester), lessThan(ActionDock.travelMapBand));
      await settle(tester);
      expect(dockMap(), findsNothing);
      expect(band(tester), 0);
    });

    testWidgets('the token walks the route at the trip\'s progress', (
      tester,
    ) async {
      await boot(tester);
      await openZone(tester, ZoneId.SOUTH_HAVEN);
      final path = world.travelPathTo(ZoneId.SOUTH_HAVEN);

      expect(world.startTravelTo(ZoneId.SOUTH_HAVEN), isTrue);
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      final progress = world.travelProgress();
      expect(progress, greaterThan(0));
      final expected = routeSpot(path, progress)!.at;
      // the token bobs a few map units as it walks
      expect((trail(tester).token - expected).distance, lessThan(3));
      expect(trail(tester).walked.first, zoneNodeCenter(path.first));
      expect(find.byKey(kDockTravelRecentreKey), findsNothing);

      world.cancelTravel();
      await settle(tester);
    });

    testWidgets('a drag looks around, and the camera comes back', (
      tester,
    ) async {
      await boot(tester);
      await openZone(tester, ZoneId.SOUTH_HAVEN);
      expect(world.startTravelTo(ZoneId.SOUTH_HAVEN), isTrue);
      await tester.pump();
      // the map has finished rising into the dock
      await tester.pump(ActionDock.travelMapRise);

      await tester.drag(dockMap(), const Offset(-600, 0));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(kDockTravelRecentreKey), findsOneWidget);

      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(kDockTravelRecentreKey), findsNothing);

      // and the chip brings it back without waiting
      await tester.drag(dockMap(), const Offset(-600, 0));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byKey(kDockTravelRecentreKey));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(kDockTravelRecentreKey), findsNothing);

      world.cancelTravel();
      await settle(tester);
    });
  });
}

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/ui_state.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/main.dart';
import 'package:rpg/screens/explore_screen.dart';
import 'package:rpg/services/file_manager_service.dart';
import 'package:rpg/services/node_service.dart';
import 'package:rpg/widgets/zone_entity_tile.dart';

import 'support/explore_nodes.dart';

/// A zone's farm pools regrow whether or not the player is there: regen is
/// lazy off each pool's clock, and every reader brings the pool's own zone
/// up to date, not only the zone the player stands in.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const farm = ZoneId.TUTORIAL_FARM;
  const away = ZoneId.SOUTHWOOD_FOREST;
  const cellar = NodeId.SOUTHGLEN_ROOT_CELLAR;
  const rat = EntityId.FIELD_RAT;
  final full = NodeService.discoveriesToFullRate.round();

  GameSession buildSession() {
    final factory = GameSessionFactory();
    final catalogs = factory.catalog1();
    return factory.create(
      save: factory.newGame(catalogs),
      catalogs: catalogs,
      vsync: const TestVSync(),
    );
  }

  group('away from the zone', () {
    test('a pool regrows and the encounter reads it there', () {
      final s = buildSession();
      final world = s.saveGameData.worldData;
      final player = s.saveGameData.playerData;
      final zone = world.zones[farm]!;
      final nodes = s.explorationSystem.nodeService;
      exploreNodeFully(zone, world, cellar, nodes: nodes, times: full);
      final pool = nodes.poolFor(zone, rat)!;
      pool.count = 0;
      final t0 = DateTime.now();
      zone.regenClocks[rat] = t0;
      player.currentZoneId = away;

      final period = nodes.typePeriod(zone, rat)!;
      final later = t0.add(period * 3);
      final status = s.encounterSystem.regenStatus(
        player,
        world,
        pool,
        now: later,
      );
      expect(status, isNotNull, reason: 'its own zone, not the player\'s');
      expect(status!.count, 3);
      expect(
        s.encounterSystem.regenDetails(player, world, pool, now: later),
        isNotNull,
      );
      expect(s.encounterSystem.waitsForRegen(player, world, pool), isTrue);
      s.dispose();
    });

    test('settling every zone leaves the player\'s own to the catch-up', () {
      final s = buildSession();
      final world = s.saveGameData.worldData;
      final nodes = s.explorationSystem.nodeService;
      final zone = world.zones[farm]!;
      exploreNodeFully(zone, world, cellar, nodes: nodes, times: full);
      final pool = nodes.poolFor(zone, rat)!;
      pool.count = 0;
      final t0 = DateTime.now();
      zone.regenClocks[rat] = t0;
      final period = nodes.typePeriod(zone, rat)!;

      nodes.settleAll(world, t0.add(period * 2), except: farm);
      expect(pool.count, 0, reason: 'the excepted zone is not touched');
      nodes.settleAll(world, t0.add(period * 2), except: away);
      expect(pool.count, 2);
      s.dispose();
    });
  });

  group('on screen', () {
    Future<void> settle(WidgetTester tester) async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 100));
    }

    /// Boots the app standing in Southwood, looking at Southglen on the
    /// map with its rats at full rate and [count] of them standing.
    Future<GameSession> boot(WidgetTester tester, {int count = 3}) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final factory = GameSessionFactory();
      final save = factory.newGame(factory.catalog1());
      final world = save.worldData;
      final zone = world.zones[farm]!;
      exploreNodeFully(zone, world, cellar, times: full);
      NodeService().poolFor(zone, rat)!.count = count;
      save.playerData.currentZoneId = away;
      save.uiState.tab = ShellTab.map;
      save.uiState.mapZone = farm;
      await tester.pumpWidget(
        MyApp(
          rawSave:
              jsonDecode(jsonEncode(save.toJson())) as Map<String, dynamic>,
          fileManagerService: FileManagerService(),
        ),
      );
      await settle(tester);
      return Provider.of<GameSession>(
        tester.element(find.byType(ExploreScreen)),
        listen: false,
      );
    }

    int shown(WidgetTester tester) => tester
        .widget<ZoneEntityTile>(find.byKey(ValueKey('farm-${rat.name}')))
        .count!;

    testWidgets('an idle zone screen counts up as the next one grows', (
      tester,
    ) async {
      final session = await boot(tester);
      final zone = session.saveGameData.worldData.zones[farm]!;
      final nodes = session.explorationSystem.nodeService;
      final before = shown(tester);
      final period = nodes.typePeriod(zone, rat)!;

      // the next one is due now: the screen is waiting on it, with nothing
      // running to redraw it
      zone.regenClocks[rat] = DateTime.now().subtract(period);
      await tester.pump(period + const Duration(seconds: 2));
      await tester.pump();
      expect(shown(tester), before + 1);
    });

    testWidgets('a pool opened from another zone wears its regrowth pill', (
      tester,
    ) async {
      await boot(tester, count: 1);
      final tile = find.byKey(ValueKey('farm-${rat.name}'));
      await tester.ensureVisible(tile);
      await tester.tap(tile);
      await settle(tester);
      // still standing in Southwood: the ring reads the pool's own zone, so
      // it shows the next one part grown rather than nothing at all
      final ring = find.byKey(const ValueKey('stage-count-regen'));
      expect(ring, findsOneWidget);
      expect(tester.getSemantics(ring).label, contains('next one +1 in'));
    });
  });
}

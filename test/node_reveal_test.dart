import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/controllers/action_queue_controller.dart';
import 'package:rpg/controllers/action_timing_controller.dart';
import 'package:rpg/controllers/buff_controller.dart';
import 'package:rpg/controllers/crafting_controller.dart';
import 'package:rpg/controllers/encounter_controller.dart';
import 'package:rpg/controllers/inventory_controller.dart';
import 'package:rpg/controllers/player_data_controller.dart';
import 'package:rpg/controllers/potion_controller.dart';
import 'package:rpg/controllers/world_controller.dart';
import 'package:rpg/data/explore_target.dart';
import 'package:rpg/data/node_reveal.dart';
import 'package:rpg/data/node_view.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/screens/explore_node_screen.dart';
import 'package:rpg/services/node_service.dart';
import 'package:rpg/widgets/node_reveal.dart';

void main() {
  final nodes = NodeService();

  /// A farmable node the catalog has, and a second of the same entity in
  /// the same zone when there is one.
  (NodeId, NodeId?) farmPair() {
    for (final n in NodeId.values) {
      if (NodeService.isDungeon(n) || n.definition.hidden) continue;
      if (nodes.fedBy(n).isEmpty) continue;
      for (final m in NodeId.inZone(n.definition.zone)) {
        if (m != n &&
            !NodeService.isDungeon(m) &&
            m.definition.entities.toSet().containsAll(nodes.fedBy(n))) {
          return (n, m);
        }
      }
    }
    return (NodeId.values.firstWhere((n) => nodes.fedBy(n).isNotEmpty), null);
  }

  group('the reveal read off a find', () {
    test('the first node of its entity opens a new farm', () {
      final (node, _) = farmPair();
      final entity = nodes.fedBy(node).first;
      final rate = nodes.rateOf(node, entity);
      final reveal = NodeReveal.fromEvent(
        NodeEvent(
          kind: ExploreTargetKind.discover,
          node: node,
          bonusXp: 40,
        ),
        farmsAfter: [
          FarmGroupView(
            pool: entity.build() as EncounterEntity,
            nodes: 1,
            regenPerMinute: rate,
          ),
        ],
      )!;
      expect(reveal.kind, NodeRevealKind.newFarm);
      expect(reveal.ribbon, 'NEW FARM');
      expect(reveal.count, 5);
      expect(reveal.name, node.definition.name);
      final farm = reveal.farms.firstWhere((f) => f.entity == entity);
      expect(farm.isNew, isTrue);
      expect(farm.line, startsWith('Unlocked'));
    });

    test('another node of a farmed entity shows its before and after', () {
      final (node, _) = farmPair();
      final entity = nodes.fedBy(node).first;
      final rate = nodes.rateOf(node, entity);
      final reveal = NodeReveal.fromEvent(
        NodeEvent(kind: ExploreTargetKind.discover, node: node),
        farmsAfter: [
          for (final e in nodes.fedBy(node))
            FarmGroupView(
              pool: e.build() as EncounterEntity,
              nodes: 2,
              regenPerMinute: nodes.rateOf(node, e) * 2,
            ),
        ],
      )!;
      expect(reveal.kind, NodeRevealKind.node);
      expect(reveal.ribbon, 'DISCOVERED');
      expect(reveal.count, 4);
      final farm = reveal.farms.firstWhere((f) => f.entity == entity);
      expect(farm.nodesBefore, 1);
      expect(farm.nodesAfter, 2);
      expect(farm.perMinuteBefore, closeTo(rate, 1e-9));
      expect(farm.perMinuteAfter, closeTo(rate * 2, 1e-9));
      expect(farm.line, contains('1 → 2 nodes'));
    });

    test('a hidden node is a secret, whatever it feeds', () {
      final hidden = NodeId.values.where(
        (n) => n.definition.hidden && !NodeService.isDungeon(n),
      );
      if (hidden.isEmpty) return; // no hidden node in the catalog yet
      final reveal = NodeReveal.fromEvent(
        NodeEvent(kind: ExploreTargetKind.discover, node: hidden.first),
        farmsAfter: const [],
      )!;
      expect(reveal.kind, NodeRevealKind.secret);
      expect(reveal.secret, isTrue);
      expect(reveal.ribbon, 'SECRET FOUND');
    });

    test('a road reveals the zone it leads to, as signposts', () {
      final to = ZoneId.values.firstWhere(
        (z) => z.definition.name.isNotEmpty,
      );
      final reveal = NodeReveal.fromEvent(
        NodeEvent(kind: ExploreTargetKind.path, path: to, bonusXp: 80),
        farmsAfter: const [],
      )!;
      expect(reveal.kind, NodeRevealKind.road);
      expect(reveal.name, to.definition.name);
      expect(reveal.herd, isEmpty);
      expect(reveal.count, 3);
    });

    test('the herd pops left to right and the tally follows the name', () {
      final (node, _) = farmPair();
      final reveal = NodeReveal.fromEvent(
        NodeEvent(kind: ExploreTargetKind.discover, node: node),
        farmsAfter: const [],
      )!;
      final t = NodeRevealTimeline(reveal);
      for (var i = 1; i < reveal.count; i++) {
        expect(t.popAt(i), greaterThan(t.popAt(i - 1)));
      }
      expect(t.nameStart, greaterThan(t.lastPop));
      expect(t.ribbonAt, t.nameStart + reveal.name.length * 40);
      expect(t.tallyAt, greaterThan(t.ribbonAt));
      expect(t.total, greaterThan(t.rowAt(t.rows - 1)));
    });
  });

  group('the herd and tally', () {
    Future<NodeRevealPlayer> pumpReveal(
      WidgetTester tester,
      NodeReveal reveal, {
      bool still = false,
    }) async {
      registerCatalogIconResolvers();
      late NodeRevealPlayer player;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: _Host(
              onPlayer: (p) => player = p,
              reveal: reveal,
              still: still,
            ),
          ),
        ),
      );
      await tester.pump();
      return player;
    }

    NodeReveal sample() {
      final (node, _) = farmPair();
      return NodeReveal.fromEvent(
        NodeEvent(kind: ExploreTargetKind.discover, node: node, bonusXp: 50),
        farmsAfter: const [],
      )!;
    }

    testWidgets('silhouettes pop, the name locks, the ribbon and tally land', (
      tester,
    ) async {
      final reveal = sample();
      final player = await pumpReveal(tester, reveal);
      final t = player.timeline!;
      final name = find.byKey(const ValueKey('node-reveal-name'));
      expect(tester.widget<Text>(name).data, '? ? ?');

      await tester.pump(Duration(milliseconds: t.ribbonAt + 400));
      expect(tester.widget<Text>(name).data, reveal.name);
      expect(find.text(reveal.ribbon), findsOneWidget);

      await tester.pump(Duration(milliseconds: t.total - t.ribbonAt));
      expect(find.text('+50'), findsOneWidget);
      for (final f in reveal.farms) {
        expect(find.text(f.line), findsOneWidget);
      }
      expect(player.playing, isFalse);
    });

    testWidgets('reduced motion lands on the end with nothing running', (
      tester,
    ) async {
      final player = await pumpReveal(tester, sample(), still: true);
      expect(player.controller.value, 1);
      expect(player.playing, isFalse);
      expect(find.text('+50'), findsOneWidget);
    });
  });

  group('on the explore screen', () {
    testWidgets(
      'a find on the picked rumour plays the herd, then hands the stage back',
      (tester) async {
        final factory = GameSessionFactory();
        final catalogs = factory.catalog1();
        final save = factory.newGame(catalogs);
        final session = factory.create(
          save: save,
          catalogs: catalogs,
          vsync: const TestVSync(),
        );
        registerCatalogIconResolvers();
        tester.view.physicalSize = const Size(1000, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final world = session.worldController;
        final zoneId = save.playerData.currentZoneId;
        final zone = save.worldData.zones[zoneId]!;
        final rumour = world
            .nodeViews(zoneId)
            .firstWhere(
              (v) =>
                  v.kind == NodeTileKind.rumour &&
                  !NodeService.isDungeon(v.node),
            )
            .node;

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<GameSession>.value(value: session),
              ChangeNotifierProvider<WorldController>.value(value: world),
              ChangeNotifierProvider<BuffController>.value(
                value: session.buffController,
              ),
              ChangeNotifierProvider<CraftingController>.value(
                value: session.craftingController,
              ),
              ChangeNotifierProvider<InventoryController>.value(
                value: session.inventoryController,
              ),
              ChangeNotifierProvider<ActionTimingController>.value(
                value: session.actionTimingController,
              ),
              ChangeNotifierProvider<PotionController>.value(
                value: session.potionController,
              ),
              ChangeNotifierProvider<ActionQueueController>.value(
                value: session.actionQueueController,
              ),
              ChangeNotifierProvider<PlayerDataController>.value(
                value: session.playerDataController,
              ),
              ChangeNotifierProvider<EncounterController>.value(
                value: session.encounterController,
              ),
            ],
            child: MaterialApp(
              home: Scaffold(body: ExploreNodeScreen(node: rumour)),
            ),
          ),
        );
        await tester.pump();
        expect(
          find.byKey(const ValueKey('explore-node-stage')),
          findsOneWidget,
        );

        world.exploreNode(rumour);
        // one hit short of found, so the next landed explore finds it
        final target = world.targetOn(zoneId, rumour)!;
        zone.nodes.putIfAbsent(rumour, NodeState.new).damage = target.maxHp - 1;
        for (var i = 0; i < 200; i++) {
          world.doExplore(1);
          if (world.lastExploreResult!.events.isNotEmpty) break;
        }
        expect(world.lastExploreResult!.events, isNotEmpty);
        await tester.pump();
        expect(find.byKey(const ValueKey('node-reveal-stage')), findsOneWidget);
        expect(find.byKey(const ValueKey('node-reveal-tally')), findsOneWidget);

        // exploring runs on under the reveal
        final seq = world.exploreSequence;
        world.doExplore(1);
        expect(world.exploreSequence, seq + 1);

        await tester.pump(const Duration(seconds: 6));
        await tester.pump();
        expect(find.byKey(const ValueKey('node-reveal-stage')), findsNothing);
        expect(
          find.byKey(const ValueKey('explore-node-stage')),
          findsOneWidget,
        );
        // the tally stays for the rest of the visit
        expect(find.byKey(const ValueKey('node-reveal-tally')), findsOneWidget);

        world.stopExplore();
        await tester.pumpWidget(const SizedBox());
        session.dispose();
      },
    );
  });
}

/// Plays [reveal] on mount, with the herd on a stage-sized box and the
/// tally under it.
class _Host extends StatefulWidget {
  const _Host({
    required this.onPlayer,
    required this.reveal,
    required this.still,
  });

  final ValueChanged<NodeRevealPlayer> onPlayer;
  final NodeReveal reveal;
  final bool still;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> with SingleTickerProviderStateMixin {
  late final NodeRevealPlayer _player = NodeRevealPlayer(vsync: this);

  @override
  void initState() {
    super.initState();
    widget.onPlayer(_player);
    _player.play(widget.reveal, still: widget.still);
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox(width: 340, height: 164, child: NodeRevealHerd(player: _player)),
      NodeRevealTally(player: _player),
    ],
  );
}

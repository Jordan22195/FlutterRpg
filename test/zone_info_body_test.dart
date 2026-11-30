import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/controllers/world_controller.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/data/zone_details.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/services/weighted_drop_table_service.dart';
import 'package:rpg/systems/exploration_system.dart';
import 'package:rpg/utilities/image_resolver.dart';
import 'package:rpg/widgets/zone_info_body.dart';

// Boots a real session and renders the actual ZoneInfoBody through the
// provider tree, so the numbers on screen come from the live exploration
// math rather than a fixture.
//
// Which monsters and items a zone holds is tuning, and it has moved before:
// every roster claim below is read off the catalog or off the details the
// widget itself renders from. What is pinned is the *rendering* — that a
// locked row shows its unlock level and no odds, that an unlocked one shows
// its share, that a find row carries its count range and no xp.
void main() {
  Future<GameSession> pumpZoneDetail(
    WidgetTester tester, {
    required int explorationLevel,
    ZoneId zoneId = ZoneId.TUTORIAL_FARM,
  }) async {
    final factory = GameSessionFactory();
    final catalogs = factory.catalog1();
    final save = factory.newGame(catalogs);
    final session = factory.create(
      save: save,
      catalogs: catalogs,
      vsync: const TestVSync(),
    );

    // icon resolvers so IconRenderer doesn't throw
    registerCatalogIconResolvers();
    EnumImageProviderLookup.register<SkillId>(SkillController.imageProviderFor);

    final skill = save.playerData.skillData[SkillId.EXPLORATION]!;
    skill.xp = skill.xpTable[explorationLevel];

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<WorldController>.value(
            value: session.worldController,
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(12),
              children: [ZoneInfoBody(zoneId: zoneId)],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    return session;
  }

  /// Whole numbers render without their ".0", the way the widget writes them.
  String trim(double value) {
    final rounded = value.toStringAsFixed(1);
    return rounded.endsWith('.0')
        ? rounded.substring(0, rounded.length - 2)
        : rounded;
  }

  /// An entity row's column: how many nodes it stands in. A cache, which
  /// is no node, and an item read as odds.
  String odds(ZoneDiscovery d) => d.id is EntityId && d.minCount > 0
      ? '${d.minCount} ${d.minCount == 1 ? 'node' : 'nodes'}'
      : '${(d.chance * 100).toStringAsFixed(d.chance < 0.01 ? 2 : 1)}%';

  /// The row's title: a find that rolls a stack carries its range inline,
  /// as "Coins  5-50". Locked or not — the range is part of the name.
  String label(ZoneDiscovery d) =>
      d.hasCountRange ? '${d.name}  ${d.minCount}-${d.maxCount}' : d.name;

  ZoneDetails detailsOf(GameSession session, ZoneId zoneId) => session
      .explorationSystem
      .buildZoneDetails(session.saveGameData.playerData, zoneId);

  /// Stands [ids] in [zoneId], as if exploring had found them.
  Future<void> discover(
    WidgetTester tester,
    GameSession session,
    Iterable<EntityId> ids, {
    ZoneId zoneId = ZoneId.TUTORIAL_FARM,
  }) async {
    final zone = session.saveGameData.worldData.zones[zoneId]!;
    for (final id in ids) {
      zone.discoveredEntities.add(id.build());
    }
    session.worldController.refresh();
    await tester.pump();
  }

  Finder row(Enum id) => find.byKey(ValueKey('info-row-${id.name}'));
  Finder inRow(Enum id, Finder f) => find.descendant(of: row(id), matching: f);

  testWidgets('three stat tiles say what one explore is worth here', (
    tester,
  ) async {
    final session = await pumpZoneDetail(tester, explorationLevel: 1);

    // how much of the zone's nodes and roads are found: none yet
    final total =
        NodeId.inZone(ZoneId.TUTORIAL_FARM).length +
        ZoneTravelGraph.neighbours(ZoneId.TUTORIAL_FARM).length;
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('info-finds')),
        matching: find.text('0 / $total'),
      ),
      findsOneWidget,
    );
    expect(find.text('nodes found'), findsOneWidget);
    // the xp pool is a tuning number, so read it off the catalog
    final pool = trim(ZoneId.TUTORIAL_FARM.definition.xpPerExplore.toDouble());
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('info-xp')),
        matching: find.text('$pool xp'),
      ),
      findsOneWidget,
    );
    expect(find.text('per explore'), findsOneWidget);
    expect(find.text('explores / hr'), findsOneWidget);

    session.dispose();
  });

  testWidgets('one list: found, then still to find, then locked', (
    tester,
  ) async {
    final session = await pumpZoneDetail(tester, explorationLevel: 1);
    final details = detailsOf(session, ZoneId.TUTORIAL_FARM);
    final open = details.entities.where((d) => !d.locked).toList();
    final locked = details.entities.where((d) => d.locked).toList();
    expect(open.length, greaterThan(1), reason: 'the meadow opens too little');
    expect(locked, isNotEmpty, reason: 'the meadow gates nothing');

    // find one of the open ones
    final found = open.first;
    await discover(tester, session, [found.id as EntityId]);

    // the pond and the dungeon are always there, so they count as found;
    // the meadow's one road is among the discoveries, not yet found
    expect(
      find.text('DISCOVERIES · 3 / ${details.entities.length + 3}'),
      findsOneWidget,
    );
    expect(inRow(EntityId.TRANQUIL_POND, find.text('FISHING')), findsOne);
    expect(find.text('nodes · xp'), findsOneWidget);

    double top(ZoneDiscovery d) => tester.getTopLeft(row(d.id)).dy;
    final unfoundOpen = open.skip(1).toList();
    for (final d in unfoundOpen) {
      expect(top(found), lessThan(top(d)), reason: d.name);
      for (final l in locked) {
        expect(top(d), lessThan(top(l)), reason: '${d.name} / ${l.name}');
      }
    }

    // found: named, with its odds and xp
    expect(inRow(found.id, find.text(found.name)), findsOneWidget);
    expect(inRow(found.id, find.text(odds(found))), findsOneWidget);
    expect(inRow(found.id, find.text('${trim(found.xp)} xp')), findsOneWidget);
    expect(
      inRow(found.id, find.byKey(const ValueKey('info-silhouette'))),
      findsNothing,
    );

    // still to find: a silhouette and "? ? ?" over its kind, with odds
    for (final d in unfoundOpen) {
      expect(inRow(d.id, find.text(d.name)), findsNothing, reason: d.name);
      expect(inRow(d.id, find.text('? ? ?')), findsOneWidget, reason: d.name);
      expect(
        inRow(d.id, find.byKey(const ValueKey('info-silhouette'))),
        findsOneWidget,
      );
      expect(inRow(d.id, find.text(odds(d))), findsOneWidget, reason: d.name);
    }

    // locked: hidden the same way, with the level that opens it in place
    // of any odds
    for (final d in locked) {
      expect(inRow(d.id, find.text('? ? ?')), findsOneWidget, reason: d.name);
      expect(
        inRow(d.id, find.text('Exploration ${d.unlockLevel}')),
        findsOneWidget,
      );
      expect(inRow(d.id, find.byIcon(Icons.lock_outline)), findsOneWidget);
      expect(inRow(d.id, find.textContaining('%')), findsNothing);
      expect(d.chance, 0);
    }

    session.dispose();
  });

  testWidgets('an unfound row says what kind of thing it is', (tester) async {
    final session = await pumpZoneDetail(tester, explorationLevel: 21);

    expect(inRow(EntityId.CHICKEN, find.text('Creature')), findsOneWidget);
    expect(inRow(EntityId.MEADOWSWEET, find.text('Herbalism')), findsOneWidget);
    expect(inRow(EntityId.COPPER, find.text('Mining')), findsOneWidget);
    expect(inRow(EntityId.HIDDEN_CACHE, find.text('Treasure')), findsOneWidget);

    session.dispose();
  });

  testWidgets('a rare find is tagged, and a dungeon wears its tag', (
    tester,
  ) async {
    final session = await pumpZoneDetail(tester, explorationLevel: 21);

    // the cache is a long shot against the meadow's even table
    expect(inRow(EntityId.HIDDEN_CACHE, find.text('RARE')), findsOneWidget);
    expect(inRow(EntityId.CHICKEN, find.text('RARE')), findsNothing);

    // the meadow's dungeon is listed by name, with no odds to roll
    final dungeon = row(EntityId.GRAINERY_ENTRANCE);
    expect(dungeon, findsOneWidget);
    expect(inRow(EntityId.GRAINERY_ENTRANCE, find.text('DUNGEON')), findsOne);
    expect(
      inRow(EntityId.GRAINERY_ENTRANCE, find.textContaining('%')),
      findsNothing,
    );

    session.dispose();
  });

  testWidgets('outlevelling the zone clears the locks', (tester) async {
    final session = await pumpZoneDetail(tester, explorationLevel: 21);
    final details = detailsOf(session, ZoneId.TUTORIAL_FARM);

    // nothing is locked any more: every row rolls at its real odds
    expect(details.lockedCount, 0);
    expect(find.byIcon(Icons.lock_outline), findsNothing);
    for (final d in details.entities) {
      expect(d.chance, greaterThan(0));
      expect(inRow(d.id, find.text(odds(d))), findsOneWidget, reason: d.name);
    }

    session.dispose();
  });

  // The item table is a second card with its own rules: a find pays loot but
  // no exploration xp, and it can carry a stack range the entity rows never
  // do. The meadow has no item table at all, so this is read off a zone the
  // catalog actually gives one to.
  group('the finds table', () {
    // item finds are off in the game; this keeps the table honest in the
    // meantime
    setUp(() => ExplorationSystem.itemFindsEnabled = true);
    tearDown(() => ExplorationSystem.itemFindsEnabled = false);

    /// A zone whose item table holds something other than the NULL filler,
    /// and the lowest level that opens one of its finds.
    (ZoneId, WeightedDropTableEntry<ItemId>)? zoneWithItemFinds() {
      for (final zone in ZoneId.values) {
        final real = zone.definition.discoverableItems
            .where((e) => e.id != ItemId.NULL)
            .toList();
        if (real.isEmpty) continue;
        real.sort((a, b) => a.unlockLevel.compareTo(b.unlockLevel));
        return (zone, real.first);
      }
      return null;
    }

    testWidgets(
      'a gated find is listed, locked, with the level that opens it',
      (tester) async {
        final found = zoneWithItemFinds();
        expect(found, isNotNull, reason: 'no zone has an item table any more');
        final (zone, entry) = found!;
        expect(
          entry.unlockLevel,
          greaterThan(1),
          reason: 'expected the first find to be gated',
        );

        final session = await pumpZoneDetail(
          tester,
          explorationLevel: 1,
          zoneId: zone,
        );
        final details = detailsOf(session, zone);
        expect(details.items, isNotEmpty);

        await tester.scrollUntilVisible(find.text('FINDS'), 120);
        for (final d in details.items) {
          expect(d.locked, isTrue);
          expect(find.text(label(d)), findsWidgets);
          expect(find.text('Exploration ${d.unlockLevel}'), findsWidgets);
          // a locked row shows no odds, only the level that opens it
          expect(d.chance, 0);
        }

        session.dispose();
      },
    );

    testWidgets('an open find shows its stack range and odds, but no xp', (
      tester,
    ) async {
      final (zone, entry) = zoneWithItemFinds()!;
      final session = await pumpZoneDetail(
        tester,
        explorationLevel: entry.unlockLevel,
        zoneId: zone,
      );
      final details = detailsOf(session, zone);

      final open = details.items.where((d) => !d.locked).toList();
      expect(open, isNotEmpty, reason: 'the find did not open at its level');

      await tester.scrollUntilVisible(find.text('FINDS'), 120);
      for (final d in open) {
        await tester.scrollUntilVisible(find.text(label(d)), 120);
        expect(find.text(label(d)), findsOneWidget);
        expect(find.text(odds(d)), findsWidgets);
        // finds pay loot, not exploration xp, so the xp column is left out
        expect(d.xp, 0);
        expect(find.text('${trim(d.xp)} xp'), findsNothing);
      }

      session.dispose();
    });
  });

  testWidgets('a zone\'s roads are among its discoveries', (tester) async {
    // below the forest road's level: the meadow's one road is still locked
    final session = await pumpZoneDetail(tester, explorationLevel: 1);
    final row = find.byKey(const ValueKey('info-path-SOUTHWOOD_FOREST'));
    expect(row, findsOneWidget);
    expect(
      find.descendant(of: row, matching: find.text('Exploration 5')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row, matching: find.text('Road to Southwood Forest')),
      findsNothing,
    );

    // found and followed, it names where it goes and counts as found
    session.saveGameData.worldData.discoverRoad(
      ZoneId.TUTORIAL_FARM,
      ZoneId.SOUTHWOOD_FOREST,
    );
    session.worldController.refresh();
    await tester.pump();
    expect(
      find.descendant(of: row, matching: find.text('Road to Southwood Forest')),
      findsOneWidget,
    );
    session.dispose();
  });
}

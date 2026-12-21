import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/node_view.dart';
import 'package:rpg/widgets/exploration_goal_card.dart';
import 'package:rpg/widgets/exploration_style.dart';
import 'package:rpg/widgets/fill_bar.dart';
import 'package:rpg/widgets/node_tile.dart';

// The exploration screen's grid (design/EXPLORATION_NODES.md): each node a
// tile with a cell per entity on its table — its art and rate once
// discovered, "???" with no label while not — the selected one bordered, a
// bar for the action running on it, and a flash on each cell an action
// discovers. Goals sit above as cards with a count and a bar segment a step.
void main() {
  setUpAll(registerCatalogIconResolvers);

  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: Center(child: child)),
    ),
  );

  const node = NodeId.SOUTHGLEN_ROOT_CELLAR;

  NodeView viewOf(
    NodeId n, {
    bool locked = false,
    bool selected = false,
    Set<EntityId> discovered = const {},
  }) => NodeView(
    node: n,
    locked: locked,
    unlockLevel: n.definition.unlockLevel,
    selected: selected,
    fullyExplored: false,
    entities: [
      for (final e in n.definition.entries)
        (
          entry: e,
          entity: e.entity,
          discovered: discovered.contains(e.entity),
          perMinute: discovered.contains(e.entity) ? 2.5 : 0,
          progress: discovered.contains(e.entity) ? 0.4 : 0,
          capped: false,
        ),
    ],
  );

  testWidgets('a discovered entity shows its art and rate, the rest ???', (
    tester,
  ) async {
    final first = node.definition.entities.first;
    final second = node.definition.entities.toSet().elementAt(1);
    await pump(
      tester,
      SizedBox(
        width: 200,
        child: ExploreNodeTile(view: viewOf(node, discovered: {first})),
      ),
    );
    expect(find.text(node.definition.name), findsOneWidget);
    expect(find.byKey(ValueKey('node-find-${first.name}')), findsOneWidget);
    expect(find.byKey(ValueKey('node-rate-${first.name}')), findsOneWidget);
    // every entry for the discovered entity shows the rate
    expect(
      find.text('+150/h'),
      findsNWidgets(node.definition.entities.where((e) => e == first).length),
    );
    // an undiscovered one is a ??? with no label
    expect(find.byKey(ValueKey('node-find-${second.name}')), findsNothing);
    expect(find.byKey(ValueKey('node-rate-${second.name}')), findsNothing);
    // every other entity on the table is one
    expect(
      find.text('???'),
      findsNWidgets(node.definition.entities.where((e) => e != first).length),
    );
  });

  testWidgets('a locked node wears a lock and its level, and is not tapped', (
    tester,
  ) async {
    var taps = 0;
    await pump(
      tester,
      SizedBox(
        width: 200,
        child: ExploreNodeTile(
          view: viewOf(NodeId.SOUTHGLEN_SCARECROW_FIELD, locked: true),
          onTap: () => taps++,
        ),
      ),
    );
    expect(find.byKey(const ValueKey('node-lock')), findsOneWidget);
    expect(
      find.text(
        'Lv ${NodeId.SOUTHGLEN_SCARECROW_FIELD.definition.unlockLevel}',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byType(ExploreNodeTile));
    expect(taps, 0);
  });

  testWidgets('the selected node is bordered in the active colour', (
    tester,
  ) async {
    await pump(
      tester,
      SizedBox(
        width: 200,
        child: ExploreNodeTile(view: viewOf(node, selected: true)),
      ),
    );
    final tile = tester.widget<ExplorationTile>(find.byType(ExplorationTile));
    final colors = ExplorationColors.of(
      tester.element(find.byType(ExploreNodeTile)),
    );
    expect(tile.borderColor, colors.active);
  });

  testWidgets('an action flashes each entity it discovered, once', (
    tester,
  ) async {
    final entities = node.definition.entities.toSet().toList();
    Widget tile(int seq, Set<EntityId> flash) => SizedBox(
      width: 200,
      child: ExploreNodeTile(
        view: viewOf(node, discovered: entities.toSet()),
        flashSequence: seq,
        flashEntries: {for (final e in flash) NodeEntry(e)},
      ),
    );
    await pump(tester, tile(0, const {}));
    expect(
      find.byKey(ValueKey('discovery-flash-${entities[0].name}')),
      findsNothing,
    );

    await pump(tester, tile(1, entities.toSet()));
    await tester.pump(const Duration(milliseconds: 100));
    for (final e in entities) {
      expect(find.byKey(ValueKey('discovery-flash-${e.name}')), findsOneWidget);
    }
    // it fades away, and a rebuild with the same action doesn't replay it
    await tester.pump(const Duration(seconds: 1));
    await pump(tester, tile(1, entities.toSet()));
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.byKey(ValueKey('discovery-flash-${entities[0].name}')),
      findsNothing,
    );

    // the next action flashes only what it discovered
    await pump(tester, tile(2, {entities[1]}));
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.byKey(ValueKey('discovery-flash-${entities[0].name}')),
      findsNothing,
    );
    expect(
      find.byKey(ValueKey('discovery-flash-${entities[1].name}')),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('the node being explored shows the action filling', (
    tester,
  ) async {
    final ticker = ValueNotifier(0);
    addTearDown(ticker.dispose);
    await pump(
      tester,
      SizedBox(
        width: 200,
        child: ExploreNodeTile(
          view: viewOf(node, selected: true),
          active: true,
          progress: () => 0.4,
          ticker: ticker,
        ),
      ),
    );
    final bar = tester.widget<FillBar>(
      find.byKey(const ValueKey('node-action-progress')),
    );
    expect(bar.value, 0.4);
  });

  testWidgets('nodes sit two to a row', (tester) async {
    await pump(
      tester,
      SizedBox(
        width: 358,
        child: NodeTileGrid(
          tiles: [
            for (final n in const [
              NodeId.SOUTHGLEN_ROOT_CELLAR,
              NodeId.SOUTHGLEN_HEDGEROW,
              NodeId.SOUTHGLEN_NORTH_PASTURE,
            ])
              ExploreNodeTile(view: viewOf(n)),
          ],
        ),
      ),
    );
    final tiles = find.byType(ExploreNodeTile);
    final r0 = tester.getRect(tiles.at(0));
    final r1 = tester.getRect(tiles.at(1));
    final r2 = tester.getRect(tiles.at(2));
    expect(r1.top, r0.top);
    expect(r1.left, greaterThan(r0.right));
    expect(r2.top, greaterThan(r0.bottom));
  });

  testWidgets('goal cards sit three to a row and count the steps to go', (
    tester,
  ) async {
    var tapped = 0;
    await pump(
      tester,
      SizedBox(
        width: 358,
        child: ExplorationGoalRow(
          cards: [
            for (var i = 0; i < 4; i++)
              ExplorationGoalCard(
                key: ValueKey('goal-$i'),
                icon: const Icon(Icons.signpost_outlined),
                label: 'Road ???',
                found: 3,
                need: 4,
                onTap: () => tapped++,
              ),
          ],
        ),
      ),
    );
    final r0 = tester.getRect(find.byKey(const ValueKey('goal-0')));
    final r2 = tester.getRect(find.byKey(const ValueKey('goal-2')));
    final r3 = tester.getRect(find.byKey(const ValueKey('goal-3')));
    expect(r2.top, r0.top);
    expect(r3.top, greaterThan(r0.bottom));
    expect(r3.width, closeTo(r0.width, 0.5));
    expect(find.text('ROAD ???'), findsNWidgets(4));
    final bar = tester.widget<SegmentedFillBar>(
      find.descendant(
        of: find.byKey(const ValueKey('goal-0')),
        matching: find.byType(SegmentedFillBar),
      ),
    );
    expect((bar.filled, bar.total), (3, 4));
    await tester.tap(find.byKey(const ValueKey('goal-3')));
    expect(tapped, 1);
  });

  testWidgets('places found draw one segment each', (tester) async {
    await pump(
      tester,
      const SizedBox(
        width: 300,
        child: SegmentedFillBar(
          filled: 4,
          total: 10,
          foregroundColor: Colors.amber,
          backgroundColor: Colors.grey,
        ),
      ),
    );
    final segments = tester
        .widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(SegmentedFillBar),
            matching: find.byType(DecoratedBox),
          ),
        )
        .map((b) => (b.decoration as BoxDecoration).color)
        .toList();
    expect(segments, [
      ...List.filled(4, Colors.amber),
      ...List.filled(6, Colors.grey),
    ]);
  });

  test('a rate reads per hour, two significant figures, at most 4 characters', () {
    String h(double perHour) => ExploreNodeTile.perHour(perHour / 60);
    expect(ExploreNodeTile.perHour(0), '0/h');
    expect(h(0.01), '<0.1/h');
    expect(h(0.4), '0.4/h');
    expect(h(4.2), '4.2/h');
    expect(h(4), '4.0/h');
    expect(h(9.96), '10/h');
    expect(h(42.4), '42/h');
    expect(h(423), '420/h');
    expect(h(999), '1.0k/h');
    expect(h(4200), '4.2k/h');
    expect(h(42000), '42k/h');
    for (final v in <double>[0.1, 0.55, 3.3, 9.4, 12, 99, 640, 7700, 31000]) {
      final label = h(v);
      expect(label.length - 2, inInclusiveRange(2, 4), reason: label);
    }
  });
}

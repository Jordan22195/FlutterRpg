import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/node_view.dart';
import 'package:rpg/theme/hearth_theme.dart';
import 'package:rpg/theme/zone_palette.dart';
import 'package:rpg/widgets/exploration_goal_card.dart';
import 'package:rpg/widgets/exploration_style.dart';
import 'package:rpg/widgets/fill_bar.dart';
import 'package:rpg/widgets/node_tile.dart';

// The Exploration tab's expedition log: each place an art tile with its
// finds standing in its scene ("?" until seen), locked places fainter, with
// a lock and the level they want, goals as cards with a count and one bar
// segment per step, and the places found as one segment each.
void main() {
  setUpAll(registerCatalogIconResolvers);

  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: Center(child: child)),
    ),
  );

  const node = NodeId.SOUTHGLEN_ROOT_CELLAR;
  final entity = node.definition.entity;

  testWidgets('a found place shows the finds it has unlocked, the rest a "?"', (
    tester,
  ) async {
    // a save whose seen-list predates this node still shows its finds:
    // finding the node placed them all
    await pump(
      tester,
      NodeTile(
        view: NodeView(
          node: node,
          kind: NodeTileKind.found,
          unlockLevel: 3,
          progress: 0.1,
          rates: [
            (entity: EntityId.CHICKEN, perMinute: 2, known: true),
            (entity: EntityId.TREE, perMinute: 1, known: false),
          ],
        ),
      ),
    );
    expect(find.text(node.definition.name), findsOneWidget);
    expect(find.text('Lv 3'), findsOneWidget);
    expect(find.text('10%'), findsOneWidget);
    // a find its bar has yet to unlock (never seen) is still a "?"
    expect(find.byKey(const ValueKey('node-find-CHICKEN')), findsOneWidget);
    expect(find.byKey(const ValueKey('node-find-TREE')), findsNothing);
    expect(find.byKey(const ValueKey('node-find-unknown')), findsOneWidget);
    // no rates on the tile: they live on the Entities tab
    expect(find.textContaining('/min'), findsNothing);
  });

  testWidgets('a rumour shows the finds seen elsewhere, ? for the rest', (
    tester,
  ) async {
    Future<void> rumour({required bool chickenSeen}) => pump(
      tester,
      NodeTile(
        view: NodeView(
          node: node,
          kind: NodeTileKind.rumour,
          rates: [
            (entity: EntityId.CHICKEN, perMinute: 2, known: chickenSeen),
            (entity: EntityId.TREE, perMinute: 1, known: false),
          ],
        ),
      ),
    );

    await rumour(chickenSeen: false);
    expect(find.text('Contents unknown'), findsOneWidget);
    expect(find.byKey(const ValueKey('node-find-unknown')), findsNWidgets(2));

    await rumour(chickenSeen: true);
    expect(find.text('Undiscovered'), findsOneWidget);
    expect(find.byKey(const ValueKey('node-find-CHICKEN')), findsOneWidget);
    expect(find.byKey(const ValueKey('node-find-unknown')), findsOneWidget);
  });

  testWidgets('a locked place wears a lock and the Exploration it wants', (
    tester,
  ) async {
    await pump(
      tester,
      NodeTile(
        view: NodeView(
          node: node,
          kind: NodeTileKind.locked,
          unlockLevel: 10,
          rates: [(entity: entity, perMinute: 2, known: true)],
        ),
      ),
    );
    expect(find.byKey(ValueKey('node-locked-${node.name}')), findsOneWidget);
    expect(find.byKey(const ValueKey('node-lock')), findsOneWidget);
    expect(find.text('Exploration 10'), findsOneWidget);
    expect(find.byKey(const ValueKey('node-find-unknown')), findsOneWidget);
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

  testWidgets('places sit two to a row, the active one badged', (tester) async {
    await pump(
      tester,
      SizedBox(
        width: 358,
        child: NodeTileGrid(
          tiles: [
            for (final (i, n) in const [
              NodeId.SOUTHGLEN_ROOT_CELLAR,
              NodeId.SOUTHGLEN_HEDGEROW,
              NodeId.SOUTHGLEN_NORTH_PASTURE,
            ].indexed)
              NodeTile(
                active: i == 0,
                view: NodeView(
                  node: n,
                  kind: NodeTileKind.found,
                  unlockLevel: 1,
                  progress: 0,
                ),
              ),
          ],
        ),
      ),
    );
    final tiles = find.byType(NodeTile);
    final r0 = tester.getRect(tiles.at(0));
    final r1 = tester.getRect(tiles.at(1));
    final r2 = tester.getRect(tiles.at(2));
    expect(r1.top, r0.top);
    expect(r1.left, greaterThan(r0.right));
    expect(r2.top, greaterThan(r0.bottom));
    expect(find.byKey(const ValueKey('node-exploring-badge')), findsOneWidget);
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

  testWidgets('a tile takes its colours from the zone it is drawn in', (
    tester,
  ) async {
    Future<ExplorationColors> drawnIn(ZonePalette palette) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: hearthTheme(palette),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 175,
                child: NodeTile(
                  active: true,
                  view: NodeView(
                    node: node,
                    kind: NodeTileKind.found,
                    progress: 0.4,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      // the app's theme eases from one zone to the next
      await tester.pump(const Duration(seconds: 1));
      final colors = ExplorationColors.of(
        tester.element(find.byType(NodeTile)),
      );
      final bar = tester.widget<SegmentedFillBar>(
        find.descendant(
          of: find.byKey(const ValueKey('node-progress')),
          matching: find.byType(SegmentedFillBar),
        ),
      );
      expect(bar.foregroundColor, colors.progress);
      expect(colors.progress, ExplorationColors.from(palette).progress);
      return colors;
    }

    final meadow = await drawnIn(ZonePalette.meadow);
    final swamp = await drawnIn(ZonePalette.swamp);
    expect(swamp.progress, isNot(meadow.progress));
    expect(swamp.active, isNot(meadow.active));
    expect(swamp.active, ZonePalette.swamp.accent);
    expect(swamp.progress, ZonePalette.swamp.accent);
    expect(swamp.track, ZonePalette.swamp.track);
    expect(swamp.border, ZonePalette.swamp.border);
  });
}

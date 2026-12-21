import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/node_view.dart';
import 'package:rpg/theme/game_colors.dart';
import 'package:rpg/widgets/node_tile.dart';

/// A node tile's exploration progress (design/EXPLORATION_NODES.md §7): a
/// bar under each discovered entity, yellow while it fills and green once
/// capped; the node's percent in the header, or a green check once fully
/// explored; and a "miss" flash when an action misses.
void main() {
  setUpAll(registerCatalogIconResolvers);

  const node = NodeId.SOUTHGLEN_ROOT_CELLAR;

  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(child: SizedBox(width: 220, child: child)),
      ),
    ),
  );

  NodeView viewOf({
    double progress = 0.4,
    bool capped = false,
    bool fullyExplored = false,
  }) => NodeView(
    node: node,
    locked: false,
    unlockLevel: 1,
    selected: true,
    fullyExplored: fullyExplored,
    progress: progress,
    entities: [
      for (final e in node.definition.entries)
        (
          entry: e,
          entity: e.entity,
          discovered: true,
          perMinute: 1,
          progress: progress,
          capped: capped,
        ),
    ],
  );

  BoxDecoration fill(WidgetTester tester, NodeEntry e) =>
      tester
              .widget<Container>(
                find.byKey(ValueKey('node-progress-fill-${e.key}')),
              )
              .decoration!
          as BoxDecoration;

  final first = node.definition.entries.first;

  testWidgets('a filling entity\'s bar is yellow, partly full', (tester) async {
    await pump(tester, ExploreNodeTile(view: viewOf(progress: 0.4)));
    expect(fill(tester, first).color, GameColors.exploreFilling);
    final size = tester.getSize(
      find.byKey(ValueKey('node-progress-fill-${first.key}')),
    );
    final track = tester.getSize(
      find.byKey(ValueKey('node-progress-${first.key}')),
    );
    expect(size.width, closeTo(track.width * 0.4, 0.5));
  });

  testWidgets('a capped entity\'s bar is green and full', (tester) async {
    await pump(
      tester,
      ExploreNodeTile(view: viewOf(progress: 1, capped: true)),
    );
    expect(fill(tester, first).color, GameColors.exploreCapped);
  });

  testWidgets('the header shows the node percent, rounded down', (
    tester,
  ) async {
    await pump(tester, ExploreNodeTile(view: viewOf(progress: 0.426)));
    expect(find.byKey(const ValueKey('node-percent')), findsOneWidget);
    expect(find.text('42%'), findsOneWidget);
    expect(find.byKey(const ValueKey('node-complete')), findsNothing);
  });

  testWidgets('a fully explored node wears a green check, not a percent', (
    tester,
  ) async {
    await pump(
      tester,
      ExploreNodeTile(
        view: viewOf(progress: 1, capped: true, fullyExplored: true),
      ),
    );
    final check = tester.widget<Icon>(
      find.byKey(const ValueKey('node-complete')),
    );
    expect(check.color, GameColors.exploreCapped);
    expect(find.byKey(const ValueKey('node-percent')), findsNothing);
  });

  testWidgets('a missed action flashes "miss" over the tile, then fades', (
    tester,
  ) async {
    await pump(tester, ExploreNodeTile(view: viewOf(), flashSequence: 0));
    expect(find.byKey(const ValueKey('node-miss-flash')), findsNothing);
    await pump(
      tester,
      ExploreNodeTile(view: viewOf(), flashSequence: 1, flashMiss: true),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey('node-miss-flash')), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const ValueKey('node-miss-flash')), findsNothing);
  });

  testWidgets('a landed action flashes no miss', (tester) async {
    await pump(tester, ExploreNodeTile(view: viewOf(), flashSequence: 0));
    await pump(tester, ExploreNodeTile(view: viewOf(), flashSequence: 1));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey('node-miss-flash')), findsNothing);
  });

  test('percent rounds down and stays within 0–100', () {
    expect(ExploreNodeTile.percent(0), '0%');
    expect(ExploreNodeTile.percent(0.999), '99%');
    expect(ExploreNodeTile.percent(1), '100%');
    expect(ExploreNodeTile.percent(1.2), '100%');
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/node_view.dart';
import 'package:rpg/services/node_service.dart';
import 'package:rpg/widgets/fill_bar.dart';
import 'package:rpg/widgets/node_tile.dart';

// A found node's tile carries its progress: each exploration fills one segment,
// one a node entity, with the percentage beside them, and a node past
// level 1 wears a "★N" chip on its scene. A node not yet found has none.
void main() {
  setUpAll(registerCatalogIconResolvers);

  Future<void> pumpTile(WidgetTester tester, NodeView view) =>
      tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: NodeTile(view: view)),
        ),
      );

  testWidgets('a found node shows how full its bar is', (tester) async {
    const cellar = NodeId.SOUTHGLEN_ROOT_CELLAR;
    final n = NodeService.explorationsToFill(cellar);
    await pumpTile(
      tester,
      NodeView(node: cellar, kind: NodeTileKind.found, progress: 1 / n),
    );
    expect(find.byKey(const ValueKey('node-progress')), findsOneWidget);
    expect(find.text('${(100 / n).round()}%'), findsOneWidget);
    final bar = tester.widget<SegmentedFillBar>(
      find.descendant(
        of: find.byKey(const ValueKey('node-progress')),
        matching: find.byType(SegmentedFillBar),
      ),
    );
    expect((bar.filled, bar.total), (1, n));
    expect(find.byKey(const ValueKey('node-level')), findsNothing);
  });

  testWidgets('a levelled node shows its node level', (tester) async {
    await pumpTile(
      tester,
      const NodeView(
        node: NodeId.SOUTHGLEN_ROOT_CELLAR,
        kind: NodeTileKind.found,
        progress: 0.3,
        nodeLevel: 3,
      ),
    );
    expect(find.byKey(const ValueKey('node-level')), findsOneWidget);
    expect(find.text('★3'), findsOneWidget);
  });

  testWidgets('a rumour has no progress bar', (tester) async {
    await pumpTile(
      tester,
      const NodeView(
        node: NodeId.SOUTHGLEN_HEDGEROW,
        kind: NodeTileKind.rumour,
      ),
    );
    expect(find.byKey(const ValueKey('node-progress')), findsNothing);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/node_view.dart';
import 'package:rpg/widgets/fill_bar.dart';
import 'package:rpg/widgets/node_tile.dart';

// A found node's tile carries its progress: each survey fills one of ten
// segments, with the percentage beside them, and a full bar puts a "×2"
// chip on its scene. A node not yet found has none.
void main() {
  setUpAll(registerCatalogIconResolvers);

  Future<void> pumpTile(WidgetTester tester, NodeView view) =>
      tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: NodeTile(view: view)),
        ),
      );

  testWidgets('a found node shows how full its bar is', (tester) async {
    await pumpTile(
      tester,
      const NodeView(
        node: NodeId.SOUTHGLEN_ROOT_CELLAR,
        kind: NodeTileKind.found,
        progress: 0.4,
      ),
    );
    expect(find.byKey(const ValueKey('node-progress')), findsOneWidget);
    expect(find.text('40%'), findsOneWidget);
    final bar = tester.widget<SegmentedFillBar>(
      find.descendant(
        of: find.byKey(const ValueKey('node-progress')),
        matching: find.byType(SegmentedFillBar),
      ),
    );
    expect((bar.filled, bar.total), (4, 10));
    expect(find.byKey(const ValueKey('node-rates-doubled')), findsNothing);
  });

  testWidgets('a full bar says the rates are doubled', (tester) async {
    await pumpTile(
      tester,
      const NodeView(
        node: NodeId.SOUTHGLEN_ROOT_CELLAR,
        kind: NodeTileKind.found,
        progress: 1,
      ),
    );
    expect(find.byKey(const ValueKey('node-rates-doubled')), findsOneWidget);
    expect(find.text('×2'), findsOneWidget);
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

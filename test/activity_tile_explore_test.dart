import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/main.dart';
import 'package:rpg/screens/explore_node_screen.dart';
import 'package:rpg/screens/explore_screen.dart';
import 'package:rpg/screens/main_shell.dart';
import 'package:rpg/services/file_manager_service.dart';
import 'package:rpg/widgets/progress_bars.dart';

// fixed pumps: the session's periodic timers never settle
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('the dock activity tile opens the node being explored', (
    tester,
  ) async {
    await tester.pumpWidget(
      MyApp(rawSave: const {}, fileManagerService: FileManagerService()),
    );
    await settle(tester);

    final session = Provider.of<GameSession>(
      tester.element(find.byType(MainShell)),
      listen: false,
    );
    final world = session.worldController;
    final zone = world.viewedZoneId;
    // a node still to find in the zone, picked and explored
    final node = NodeId.inZone(
      zone,
    ).firstWhere((n) => world.targetOn(zone, n) != null);
    world.exploreNode(node);
    await settle(tester);
    expect(world.exploringPick()?.node, node);

    await tester.tap(find.byType(ActivityButton).first);
    await settle(tester);

    final screen = tester.widget<ExploreNodeScreen>(
      find.byType(ExploreNodeScreen),
    );
    expect(screen.node, node);
    // the zone sits under it, so back lands on the zone
    expect(find.byType(ExploreScreen, skipOffstage: false), findsOneWidget);

    session.worldController.stopExplore();
  });
}

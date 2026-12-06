import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:rpg/game_session.dart';
import 'package:rpg/main.dart';
import 'package:rpg/services/node_service.dart';
import 'package:rpg/screens/explore_screen.dart';
import 'package:rpg/screens/main_shell.dart';
import 'package:rpg/services/file_manager_service.dart';
import 'package:rpg/screens/action_screen.dart';
import 'package:rpg/widgets/hearth_nav_bar.dart';

// fixed pumps: the session's periodic timers never settle
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('the Action tab opens the exploration screen being explored', (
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
    // the zone's first node, selected and explored
    final node = NodeService.explorable(zone).first;
    world.exploreNode(node);
    await settle(tester);
    expect(world.exploringZone(), zone);
    expect(world.selectedNode(zone), node);

    await tester.tap(
      find.descendant(
        of: find.byType(HearthNavBar),
        matching: find.text('Action'),
      ),
    );
    await settle(tester);

    final screen = tester.widget<ExploreScreen>(find.byType(ExploreScreen));
    expect(screen.exploration, isTrue);
    expect(find.byKey(ValueKey('node-${node.name}')), findsOneWidget);
    // the Action tab's own screen sits under it, not a zone
    expect(find.byType(ActionScreen, skipOffstage: false), findsOneWidget);

    session.worldController.stopExplore();
  });
}

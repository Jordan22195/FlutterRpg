import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/ui_state.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/main.dart';
import 'package:rpg/screens/action_screen.dart';
import 'package:rpg/screens/crafting_screen.dart';
import 'package:rpg/services/node_service.dart';
import 'package:rpg/screens/explore_screen.dart';
import 'package:rpg/screens/main_shell.dart';
import 'package:rpg/services/file_manager_service.dart';
import 'package:rpg/widgets/hearth_nav_bar.dart';
import 'package:rpg/widgets/node_tile.dart';
import 'package:rpg/widgets/progress_bars.dart';

// The Action tab shows what is being done; the Map tab is for browsing.
// Fixed pumps: the session's periodic timers never settle.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 100));
}

const zoneId = ZoneId.TUTORIAL_FARM;

Finder navTab(String label) =>
    find.descendant(of: find.byType(HearthNavBar), matching: find.text(label));

GameSession sessionOf(WidgetTester tester) => Provider.of<GameSession>(
  tester.element(find.byType(MainShell)),
  listen: false,
);

/// Boots a new game on the map. [phone] sizes the window like one, for the
/// zone screens' tiles; the explore encounter is left at the test default,
/// as activity_tile_explore_test does.
Future<void> boot(WidgetTester tester, {bool phone = true}) async {
  if (phone) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }
  await tester.pumpWidget(
    MyApp(rawSave: const {}, fileManagerService: FileManagerService()),
  );
  await settle(tester);
}

/// Enters the farm on the Map tab.
Future<void> enterFarm(WidgetTester tester) async {
  await tester.tap(find.byKey(ValueKey('map-node-${zoneId.name}')));
  await settle(tester);
  await tester.tap(find.text('Enter'));
  await settle(tester);
  expect(find.byType(ExploreScreen), findsOneWidget);
}

/// Taps the anvil's tile on the zone screen.
Future<void> openAnvil(WidgetTester tester) async {
  final tile = find.text(EntityId.ANVIL.definition.name);
  await tester.dragUntilVisible(
    tile,
    find.byType(Scrollable).first,
    const Offset(0, -120),
  );
  await settle(tester);
  await tester.tap(tile);
  await settle(tester);
}

Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

void main() {
  testWidgets('an entity opened from a zone opens on the Action tab, and '
      'backing out of it returns to the zone', (tester) async {
    await boot(tester);
    await enterFarm(tester);
    await openAnvil(tester);

    final session = sessionOf(tester);
    expect(find.byType(CraftingScreen), findsOneWidget);
    expect(session.saveGameData.uiState.tab, ShellTab.action);
    expect(session.saveGameData.uiState.actionTarget, UiState.actionEntity);
    // the zone stays where it was on the Map tab
    expect(find.byType(ExploreScreen), findsNothing);
    expect(find.byType(ExploreScreen, skipOffstage: false), findsOneWidget);

    await tester.tap(find.widgetWithIcon(IconButton, Icons.arrow_back));
    await settle(tester);

    expect(find.byType(CraftingScreen), findsNothing);
    expect(find.byType(ExploreScreen), findsOneWidget);
    expect(session.saveGameData.uiState.tab, ShellTab.map);
    expect(session.saveGameData.uiState.mapZone, zoneId);

    await unmount(tester);
  });

  testWidgets('a zone exploration screen and its nodes open on the Action tab, '
      'and backing out retraces the way in', (tester) async {
    await boot(tester);
    await enterFarm(tester);
    final session = sessionOf(tester);

    await tester.tap(find.byKey(const ValueKey('exploration-button')));
    await settle(tester);
    expect(session.saveGameData.uiState.tab, ShellTab.action);
    expect(
      session.saveGameData.uiState.actionTarget,
      UiState.actionExploration,
    );
    expect(
      tester.widget<ExploreScreen>(find.byType(ExploreScreen)).exploration,
      isTrue,
    );

    // the grid says what exploring is for: it feeds the zone's spawn rates
    expect(find.byKey(const ValueKey('explore-supply-hint')), findsOneWidget);

    // a node is picked on the grid, not opened: the first tap selects it,
    // the second opens its details over the same screen
    final tile = find.byType(ExploreNodeTile).first;
    await tester.ensureVisible(tile);
    await settle(tester);
    final view = tester.widget<ExploreNodeTile>(tile).view;
    if (!view.selected) {
      await tester.tap(tile);
      await settle(tester);
    }
    await tester.tap(find.byType(ExploreNodeTile).first);
    await settle(tester);
    expect(find.byKey(const ValueKey('node-detail-body')), findsOneWidget);
    expect(
      session.saveGameData.uiState.actionTarget,
      UiState.actionExploration,
    );
    Navigator.of(
      tester.element(find.byKey(const ValueKey('node-detail-body'))),
    ).pop();
    await settle(tester);
    expect(find.byKey(const ValueKey('node-detail-body')), findsNothing);

    // and back to the zone on the Map tab
    await tester.tap(find.widgetWithIcon(IconButton, Icons.arrow_back).last);
    await settle(tester);
    expect(session.saveGameData.uiState.tab, ShellTab.map);
    expect(
      tester.widget<ExploreScreen>(find.byType(ExploreScreen)).exploration,
      isFalse,
    );

    await unmount(tester);
  });

  testWidgets('the Action tab keeps its screen while the map is browsed', (
    tester,
  ) async {
    await boot(tester);
    await enterFarm(tester);
    await openAnvil(tester);

    // over to the map, back out of the zone, then back to the Action tab
    await tester.tap(navTab('Map'));
    await settle(tester);
    expect(find.byType(ExploreScreen), findsOneWidget);
    await tester.tap(navTab('Map'));
    await settle(tester);
    expect(find.byType(ExploreScreen), findsNothing);

    await tester.tap(navTab('Action'));
    await settle(tester);
    expect(find.byType(CraftingScreen), findsOneWidget);

    await unmount(tester);
  });

  testWidgets('the Action tab is disabled until a screen is opened there, '
      'then always reopens the last one', (tester) async {
    await boot(tester);
    final session = sessionOf(tester);

    // nothing opened yet: the tab ignores the tap
    await tester.tap(navTab('Action'));
    await settle(tester);
    expect(session.saveGameData.uiState.tab, ShellTab.map);
    expect(find.byType(ActionScreen), findsNothing);

    // open the anvil from the farm and back out of it: back on the map
    await enterFarm(tester);
    await openAnvil(tester);
    await tester.tap(find.widgetWithIcon(IconButton, Icons.arrow_back));
    await settle(tester);
    expect(session.saveGameData.uiState.tab, ShellTab.map);
    expect(session.saveGameData.uiState.actionTarget, UiState.actionEntity);

    // the Action tab rebuilds the anvil rather than an empty screen
    await tester.tap(navTab('Action'));
    await settle(tester);
    expect(session.saveGameData.uiState.tab, ShellTab.action);
    expect(find.byType(CraftingScreen), findsOneWidget);

    await unmount(tester);
  });

  testWidgets('re-tapping the Action tab brings the running activity back', (
    tester,
  ) async {
    await boot(tester);
    final session = sessionOf(tester);
    final world = session.worldController;
    final zone = world.viewedZoneId;
    final node = NodeService.explorable(zone).first;
    world.exploreNode(node);
    await settle(tester);

    await tester.tap(navTab('Action'));
    await settle(tester);
    expect(
      tester.widget<ExploreScreen>(find.byType(ExploreScreen)).exploration,
      isTrue,
    );

    // backing out goes to the map. the exploration screen's back arrow
    // sits at the foot of its header, as tall as the window is wide: a
    // phone-sized window keeps it on screen
    await tester.tap(find.widgetWithIcon(IconButton, Icons.arrow_back).last);
    await settle(tester);
    expect(sessionOf(tester).saveGameData.uiState.tab, ShellTab.map);

    await tester.tap(navTab('Action'));
    await settle(tester);
    final screen = tester.widget<ExploreScreen>(find.byType(ExploreScreen));
    expect(screen.exploration, isTrue);
    expect(world.selectedNode(zone), node);

    world.stopExplore();
    await unmount(tester);
  });

  testWidgets('what is running shows on the Action tab, not the status row', (
    tester,
  ) async {
    await boot(tester, phone: false);
    expect(find.byType(ActivityButton), findsNothing);
    expect(find.byKey(const ValueKey('action-tab-pulse')), findsNothing);
    expect(find.byKey(const ValueKey('action-tab-icon-idle')), findsOneWidget);

    final world = sessionOf(tester).worldController;
    final zone = world.viewedZoneId;
    final node = NodeService.explorable(zone).first;
    world.exploreNode(node);
    await settle(tester);

    expect(find.byType(ActivityButton), findsNothing);
    expect(find.byKey(const ValueKey('action-tab-pulse')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('action-tab-icon-EXPLORATION')),
      findsOneWidget,
    );

    world.stopExplore();
    await unmount(tester);
  });
}

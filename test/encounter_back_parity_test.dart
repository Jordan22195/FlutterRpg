import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/dungeons/dungeons.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/main.dart';
import 'package:rpg/screens/action_screen.dart';
import 'package:rpg/screens/dungeon_screen.dart';
import 'package:rpg/services/file_manager_service.dart';
import 'package:rpg/screens/encounter_screen.dart';
import 'package:rpg/screens/entity_opener.dart';
import 'package:rpg/screens/explore_screen.dart';
import 'package:rpg/data/ui_state.dart';

import 'action_tab_test.dart' as shell;
import 'dungeon_screen_test.dart' as dungeon;

// The encounter's back arrow and the iOS edge swipe (and the system back)
// are the same way out of the screen, and must land in the same place.

// opened the way a zone screen's tile opens it
Future<void> openChicken(WidgetTester tester) async {
  EntityOpener.maybeOf(
    tester.element(find.byType(ExploreScreen)),
  )!.open(EntityId.CHICKEN, shell.zoneId);
  await shell.settle(tester);
  expect(find.byType(EncounterScreen), findsOneWidget);
}

typedef Outcome = ({
  ShellTab tab,
  bool encounter,
  bool zone,
  bool exploring,
  Object? viewed,
});

Future<Outcome> outcome(WidgetTester tester) async {
  final session = shell.sessionOf(tester);
  final out = (
    tab: session.saveGameData.uiState.tab,
    encounter: find.byType(EncounterScreen).evaluate().isNotEmpty,
    zone: find.byType(ExploreScreen).evaluate().isNotEmpty,
    exploring: session.saveGameData.uiState.actionTarget.isNotEmpty,
    viewed: session.saveGameData.uiState.mapZone,
  );
  await shell.unmount(tester);
  return out;
}

Future<Outcome> run(
  WidgetTester tester,
  Future<void> Function() back,
) async {
  await shell.boot(tester);
  final session = shell.sessionOf(tester);
  session.explorationService.addEntityToZone(
    EntityId.CHICKEN,
    12,
    shell.zoneId,
    session.saveGameData.worldData,
  );
  await shell.enterFarm(tester);
  await openChicken(tester);
  await back();
  await shell.settle(tester);
  await shell.settle(tester);
  return outcome(tester);
}

Future<void> arrow(WidgetTester tester) =>
    tester.tap(find.widgetWithIcon(IconButton, Icons.arrow_back));

Future<void> edgeSwipe(WidgetTester tester) async {
  // most of the way across, then let go slowly: a drag, not a fling
  final width = tester.view.physicalSize.width / tester.view.devicePixelRatio;
  final g = await tester.startGesture(const Offset(5, 400));
  for (var i = 0; i < 20; i++) {
    await g.moveBy(Offset(width * 0.04, 0));
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pump(const Duration(milliseconds: 200));
  await g.up();
}

Future<void> systemBack(WidgetTester tester) =>
    tester.binding.handlePopRoute();

void main() {
  final ways = <String, Future<void> Function(WidgetTester)>{
    'back arrow': arrow,
    'edge swipe': edgeSwipe,
    'system back': systemBack,
  };
  for (final MapEntry(key: name, value: back) in ways.entries) {
    testWidgets('iOS: $name out of an encounter returns to the zone', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        final out = await run(tester, () => back(tester));
        expect(out.encounter, isFalse);
        expect(out.tab, ShellTab.map);
        expect(out.zone, isTrue);
        expect(out.viewed, shell.zoneId);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  }

  for (final MapEntry(key: name, value: back) in ways.entries) {
    testWidgets('iOS: $name out of a dungeon floor returns to its floors', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        await tester.pumpWidget(
          MyApp(rawSave: const {}, fileManagerService: FileManagerService()),
        );
        await shell.settle(tester);
        final session = dungeon.sessionOf(tester);
        session.inventoryService.setItemCount(
          session.saveGameData.inventoryData,
          ItemId.GOBLIN_QUEEN_KEY,
          1,
        );
        dungeon.makeStrong(session);
        await dungeon.openLair(tester);
        await dungeon.tapFloorButton(tester, 'Enter Floor 1');
        await tester.tap(find.widgetWithText(FilledButton, 'Spend key'));
        await shell.settle(tester);
        expect(find.byType(EncounterScreen), findsOneWidget);
        await back(tester);
        await shell.settle(tester);
        await shell.settle(tester);
        expect(find.byType(EncounterScreen), findsNothing);
        expect(find.byType(DungeonScreen), findsOneWidget);
        expect(session.saveGameData.uiState.tab, ShellTab.action);
        expect(
          session.saveGameData.uiState.actionTarget,
          'dungeon:${DungeonId.GOBLIN_QUEEN_LAIR.name}',
        );
        await shell.unmount(tester);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  }

  // the swipe shows where it goes as it is dragged: the button lands on the
  // zone the encounter was opened from, so that is what the swipe uncovers,
  // not the Action tab's idle screen it would never stop on
  testWidgets('iOS: an edge swipe out of the Action tab\'s last screen '
      'uncovers the zone it lands on', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await shell.boot(tester);
      final session = shell.sessionOf(tester);
      session.explorationService.addEntityToZone(
        EntityId.CHICKEN,
        12,
        shell.zoneId,
        session.saveGameData.worldData,
      );
      await shell.enterFarm(tester);
      await openChicken(tester);
      expect(find.byType(ExploreScreen), findsNothing);

      final g = await tester.startGesture(const Offset(5, 400));
      for (var i = 0; i < 8; i++) {
        await g.moveBy(const Offset(20, 0));
        await tester.pump(const Duration(milliseconds: 50));
      }
      // half way: the encounter is sliding off the zone, not the idle screen
      expect(find.byType(EncounterScreen), findsOneWidget);
      expect(find.byType(ExploreScreen), findsOneWidget);
      expect(find.byType(ActionScreen), findsNothing);

      // let go short of half way with no speed: it springs back, and the
      // Action tab is as it was
      for (var i = 0; i < 4; i++) {
        await g.moveBy(const Offset(-20, 0));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pump(const Duration(milliseconds: 300));
      await g.up();
      await shell.settle(tester);
      expect(find.byType(EncounterScreen), findsOneWidget);
      expect(find.byType(ExploreScreen), findsNothing);
      expect(session.saveGameData.uiState.tab, ShellTab.action);

      await shell.unmount(tester);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}

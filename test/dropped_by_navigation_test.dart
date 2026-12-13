import 'package:rpg/widgets/info_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/main.dart';
import 'package:rpg/screens/encounter_screen.dart';
import 'package:rpg/screens/map_screen.dart';
import 'package:rpg/services/file_manager_service.dart';
import 'package:rpg/widgets/item_stack_tile.dart';

import 'combat_screen_test.dart' show settle;

/// An item's "Dropped by" row is a way to the monster: tapping the row
/// opens its own screen where it stands, tapping its icon reads its details
/// without leaving.
void main() {
  const zoneId = ZoneId.TUTORIAL_FARM;

  /// Boots the app on the map with chickens standing in the farm, and opens
  /// Chicken Meat's dialog over it.
  Future<GameSession> openMeat(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MyApp(rawSave: const {}, fileManagerService: FileManagerService()),
    );
    await settle(tester);

    final mapContext = tester.element(find.byType(MapScreen));
    final session = Provider.of<GameSession>(mapContext, listen: false);
    session.explorationService.addEntityToZone(
      EntityId.CHICKEN,
      12,
      zoneId,
      session.saveGameData.worldData,
    );

    showItemInfoDialog(mapContext, ItemId.CHICKEN_MEAT);
    await settle(tester);
    expect(find.byType(InfoSheet), findsOneWidget);
    return session;
  }

  Finder row() => find.byKey(const ValueKey('dropped-by-CHICKEN'));

  testWidgets('tapping the row opens the monster where it stands', (
    tester,
  ) async {
    final session = await openMeat(tester);

    await tester.ensureVisible(row());
    await settle(tester);
    // it ends on an arrow, not a chevron: it goes somewhere, rather than
    // opening another page of the sheet
    expect(
      find.descendant(
        of: row(),
        matching: find.byKey(const ValueKey('dropped-by-go-CHICKEN')),
      ),
      findsOneWidget,
    );
    expect(find.byIcon(infoGoToIcon), findsWidgets);
    // the name, not the icon, so it's the row's own tap
    await tester.tap(
      find.descendant(
        of: row(),
        matching: find.text(EntityId.CHICKEN.definition.name),
      ),
    );
    await settle(tester);

    // the dialog is gone and the chicken's screen is up, in its zone
    expect(find.byType(InfoSheet), findsNothing);
    expect(find.byType(EncounterScreen), findsOneWidget);
    final player = session.saveGameData.playerData;
    expect(player.currentEntityViewId, EntityId.CHICKEN);
    expect(player.currentZoneViewId, zoneId);
  });

  testWidgets('tapping its icon reads its details instead', (tester) async {
    await openMeat(tester);

    final icon = find.byKey(const ValueKey('dropped-by-icon-CHICKEN'));
    await tester.ensureVisible(icon);
    await settle(tester);
    await tester.tap(icon);
    await settle(tester);

    // the chicken's page, in the meat's sheet rather than a second one
    // over it, with the meat's kept under it - and no screen change
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.byType(InfoSheet), findsOneWidget);
    expect(find.byType(InfoSheet, skipOffstage: false), findsNWidgets(2));
    expect(find.byTooltip('Back'), findsOneWidget);
    expect(find.byType(EncounterScreen), findsNothing);
    expect(
      find.descendant(
        of: find.byType(InfoSheet),
        matching: find.text('MONSTER STATS'),
      ),
      findsOneWidget,
    );
  });
}

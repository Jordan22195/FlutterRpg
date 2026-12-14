import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/game_session.dart';
import 'package:provider/provider.dart';

import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/main.dart';
import 'package:rpg/screens/crafting_screen.dart';
import 'package:rpg/screens/firepit_screen.dart';
import 'package:rpg/services/file_manager_service.dart';
import 'package:rpg/theme/game_colors.dart';
import 'package:rpg/theme/hearth_theme.dart';
import 'package:rpg/theme/zone_palette.dart';
import 'package:rpg/widgets/action_dock.dart';
import 'package:rpg/widgets/art_header.dart';
import 'package:rpg/widgets/empty_state.dart';
import 'package:rpg/widgets/recipe_info_body.dart';
import 'package:rpg/widgets/crafting_info_panel.dart';
import 'package:rpg/widgets/primary_button.dart';
import 'package:rpg/widgets/stage_panel.dart';
import 'package:rpg/widgets/status_row.dart';

// The crafting stations sit under their zone's art strip, always
// collapsed: the station on a tinted stage, the recipe, the timer and
// rings, the tabs, and a dock whose button names its action.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  const zoneId = ZoneId.TUTORIAL_FARM;

  Future<void> openStation(WidgetTester tester, EntityId station) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MyApp(rawSave: const {}, fileManagerService: FileManagerService()),
    );
    await settle(tester);
    await tester.tap(find.byKey(ValueKey('map-node-${zoneId.name}')));
    await settle(tester);
    await tester.tap(find.text('Enter'));
    await settle(tester);
    // a cold fire slot has no tile of its own: the way in is the tile that
    // offers to light one
    final tile = find.text(
      station == EntityId.FIREPIT ? 'Light a fire' : station.definition.name,
    );
    // the places grid can run under the dock, so bring the tile up first
    await tester.dragUntilVisible(
      tile,
      find.byType(Scrollable).first,
      const Offset(0, -120),
    );
    await settle(tester);
    await tester.tap(tile);
    await settle(tester);
  }

  void expectStripHeader(WidgetTester tester, String title) {
    expect(find.byType(AppBar), findsNothing);
    final header = tester.widget<ArtHeader>(find.byType(ArtHeader));
    expect(header.collapse, 1);
    expect(header.title, title);
    expect(header.subtitle, zoneId.definition.name);
    expect(header.backLabel, 'Back to ${zoneId.definition.name}');
    expect(
      find.descendant(
        of: find.byType(ArtHeader),
        matching: find.byType(StatusRow),
      ),
      findsOneWidget,
    );
  }

  testWidgets('the firepit names its fire and its action', (tester) async {
    await openStation(tester, EntityId.FIREPIT);

    expectStripHeader(tester, 'Firepit');
    expect(
      find.descendant(
        of: find.byType(ArtHeaderChip),
        matching: find.text('Firemaking'),
      ),
      findsOneWidget,
    );

    final stage = tester.widget<StagePanel>(find.byType(StagePanel));
    // the palette's fire tint, whichever palette the zone is drawn in
    expect(
      stage.tint,
      tester.element(find.byType(StagePanel)).palette.fireTint,
    );

    // the action is named on the button's face, and nowhere above the dock
    expect(
      find.descendant(
        of: find.byType(MomentumPrimaryButton),
        matching: find.text('Light Fire'),
      ),
      findsOneWidget,
    );
    expect(find.text('Light Fire'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ActionDock),
        matching: find.byType(MomentumPrimaryButton),
      ),
      findsOneWidget,
    );

    expect(find.text('Cooked · 0'), findsOneWidget);
    // the panel's tabs are the output and the recipe, with no buffs tab
    expect(find.textContaining('Buffs'), findsNothing);
    expect(
      find.widgetWithText(EmptyState, 'Nothing cooked this session'),
      findsOneWidget,
    );

    // nothing is padded under the tabs, so a page that fits springs back
    // to rest when dragged. the firepit always stacks cooking under the
    // fire, so its page runs past a phone's height and that can't be
    // measured by scroll extent as the anvil's is; the padding is the thing
    final list = tester.widget<ListView>(
      find
          .descendant(
            of: find.byType(FirepitScreen),
            matching: find.byType(ListView),
          )
          .first,
    );
    expect((list.padding! as EdgeInsets).bottom, 0);

    await tester.tap(find.byTooltip('Back to ${zoneId.definition.name}'));
    await settle(tester);
    expect(find.byType(StagePanel), findsNothing);
  });

  testWidgets('the anvil names itself and the skill it trains', (tester) async {
    await openStation(tester, EntityId.ANVIL);

    expectStripHeader(tester, EntityId.ANVIL.definition.name);
    expect(
      find.descendant(
        of: find.byType(ArtHeaderChip),
        matching: find.text('Blacksmithing'),
      ),
      findsOneWidget,
    );

    final stage = tester.widget<StagePanel>(find.byType(StagePanel));
    expect(stage.tint, ZonePalette.meadow.craftingTint);
    expect(
      find.descendant(
        of: find.byType(MomentumPrimaryButton),
        matching: find.text('Craft'),
      ),
      findsOneWidget,
    );

    // an empty crafted tab fits the screen with nothing under it, so a drag
    // springs back to rest rather than leaving the page scrolled. at this
    // height the page only just fits: padding left under the tabs would tip
    // it into scrolling
    tester.view.physicalSize = const Size(390, 780);
    await settle(tester);
    final page = tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(CraftingScreen),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position;
    expect(page.maxScrollExtent, 0);
    tester.view.physicalSize = const Size(390, 844);
    await settle(tester);

    // the recipe's info page runs past the screen, so it keeps room under it for the
    // dock's fade to fall on
    final infoTab = find.descendant(
      of: find.byType(CraftingInfoPanel),
      matching: find.text('Info'),
    );
    await tester.ensureVisible(infoTab);
    await settle(tester);
    await tester.tap(infoTab);
    await settle(tester);
    expect(
      tester.getBottomLeft(find.byType(CraftingInfoPanel)).dy -
          tester.getBottomLeft(find.byType(RecipeInfoBody)).dy,
      32,
    );
  });

  testWidgets('picking another recipe mid-craft puts the button back at rest', (
    tester,
  ) async {
    await openStation(tester, EntityId.ANVIL);
    final session = Provider.of<GameSession>(
      tester.element(find.byType(CraftingScreen)),
      listen: false,
    );
    session.inventoryService.setItemCount(
      session.saveGameData.inventoryData,
      ItemId.COPPER_BAR,
      50,
    );
    final smithing =
        session.saveGameData.playerData.skillData[SkillId.BLACKSMITHING]!;
    smithing.xp = smithing.xpTable[40];
    final crafting = session.craftingController;
    // two recipes the anvil offers out of copper bars alone
    final copper = crafting
        .availableRecipes()
        .where(
          (r) =>
              r.inputs.keys.toSet().containsAll({ItemId.COPPER_BAR}) &&
              r.inputs.length == 1 &&
              crafting.meetsRecipeLevelRequirement(r.id),
        )
        .map((r) => r.id)
        .toList();
    expect(copper.length, greaterThanOrEqualTo(2));

    Finder buttonIcon(IconData icon) => find.descendant(
      of: find.byType(MomentumPrimaryButton),
      matching: find.byIcon(icon),
    );

    crafting.selectRecipe(copper[0]);
    await settle(tester);
    await tester.tap(find.byType(MomentumPrimaryButton));
    await settle(tester);
    expect(crafting.activeRecipeId, copper[0]);
    expect(buttonIcon(Icons.fast_forward), findsOneWidget);

    // another recipe picked: it is not the one being made, so the button
    // offers to start it rather than claiming it is already running
    crafting.selectRecipe(copper[1]);
    await settle(tester);
    expect(buttonIcon(Icons.play_arrow), findsOneWidget);
    expect(buttonIcon(Icons.fast_forward), findsNothing);

    // and pressing it makes the pick
    await tester.tap(find.byType(MomentumPrimaryButton));
    await settle(tester);
    expect(crafting.activeRecipeId, copper[1]);
    expect(buttonIcon(Icons.fast_forward), findsOneWidget);

    session.actionTimingController.stop();
    await settle(tester);
  });
}

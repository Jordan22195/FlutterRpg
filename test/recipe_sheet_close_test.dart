import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/controllers/action_timing_controller.dart';
import 'package:rpg/controllers/buff_controller.dart';
import 'package:rpg/controllers/crafting_controller.dart';
import 'package:rpg/controllers/encounter_controller.dart';
import 'package:rpg/controllers/inventory_controller.dart';
import 'package:rpg/controllers/player_data_controller.dart';
import 'package:rpg/controllers/world_controller.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/screens/crafting_screen.dart';
import 'package:rpg/utilities/image_resolver.dart';
import 'package:rpg/widgets/recipe_card.dart';
import 'package:rpg/widgets/recipe_picker_sheet.dart';

/// A picker sheet closes one-handed: from the Close at its foot, or by
/// pulling its list down past the top. An ordinary scroll leaves it open.
void main() {
  setUp(resetRecipePickerPlaces);

  Future<GameSession> pumpCraftingScreen(WidgetTester tester) async {
    final factory = GameSessionFactory();
    final catalogs = factory.catalog1();
    final save = factory.newGame(catalogs);
    final session = factory.create(
      save: save,
      catalogs: catalogs,
      vsync: const TestVSync(),
    );

    registerCatalogIconResolvers();
    EnumImageProviderLookup.register<SkillId>(SkillController.imageProviderFor);

    tester.view.physicalSize = const Size(1000, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    // at the anvil: blacksmithing has more recipes than the sheet fits
    save.playerData.currentEntityViewId = EntityId.ANVIL;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<WorldController>.value(
            value: session.worldController,
          ),
          Provider<GameSession>.value(value: session),
          ChangeNotifierProvider<CraftingController>.value(
            value: session.craftingController,
          ),
          ChangeNotifierProvider<InventoryController>.value(
            value: session.inventoryController,
          ),
          ChangeNotifierProvider<ActionTimingController>.value(
            value: session.actionTimingController,
          ),
          ChangeNotifierProvider<BuffController>.value(
            value: session.buffController,
          ),
          ChangeNotifierProvider<EncounterController>.value(
            value: session.encounterController,
          ),
          ChangeNotifierProvider<PlayerDataController>.value(
            value: session.playerDataController,
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: CraftingScreen())),
      ),
    );
    await tester.pump();
    return session;
  }

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(find.byType(RecipeCard).first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(RecipePickerSheet), findsOneWidget);
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  /// The recipe list, not the metal tab strip, which scrolls sideways.
  Finder recipeList() => find
      .descendant(
        of: find.byType(RecipePickerSheet),
        matching: find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        ),
      )
      .first;

  testWidgets('the sheet stops short of the top of the screen', (
    tester,
  ) async {
    final session = await pumpCraftingScreen(tester);
    await openSheet(tester);

    final sheet = tester.getRect(find.byType(RecipePickerSheet));
    expect(sheet.height, lessThanOrEqualTo(2000 * 0.8 + 0.5));
    session.dispose();
  });

  testWidgets('the Close at the foot dismisses the sheet', (tester) async {
    final session = await pumpCraftingScreen(tester);
    await openSheet(tester);

    final close = find.byKey(const ValueKey('sheet-close-bottom'));
    expect(close, findsOneWidget);
    expect(find.byType(SheetCloseButton), findsOneWidget);
    // it sits below the list, at the foot of the sheet
    expect(
      tester.getRect(close).top,
      greaterThanOrEqualTo(tester.getRect(recipeList()).bottom),
    );

    await tester.tap(close.hitTestable());
    await settle(tester);
    expect(find.byType(RecipePickerSheet), findsNothing);
    session.dispose();
  });

  testWidgets('pulling the list down from its top dismisses the sheet', (
    tester,
  ) async {
    final session = await pumpCraftingScreen(tester);
    await openSheet(tester);
    expect(tester.state<ScrollableState>(recipeList()).position.pixels, 0);

    // slow, so no fling of the sheet's own drag can be what closes it
    await tester.timedDrag(
      recipeList(),
      const Offset(0, PullDownToClose.threshold + 60),
      const Duration(seconds: 1),
    );
    await settle(tester);
    expect(find.byType(RecipePickerSheet), findsNothing);
    session.dispose();
  });

  testWidgets('scrolling the list normally leaves the sheet open', (
    tester,
  ) async {
    final session = await pumpCraftingScreen(tester);
    await openSheet(tester);

    // down the list...
    await tester.drag(recipeList(), const Offset(0, -500));
    await settle(tester);
    final scrolled = tester
        .state<ScrollableState>(recipeList())
        .position
        .pixels;
    expect(scrolled, greaterThan(200));
    expect(find.byType(RecipePickerSheet), findsOneWidget);

    // ...and partway back up, stopping short of the top
    await tester.drag(recipeList(), const Offset(0, 150));
    await settle(tester);
    expect(find.byType(RecipePickerSheet), findsOneWidget);
    expect(
      tester.state<ScrollableState>(recipeList()).position.pixels,
      greaterThan(0),
    );
    session.dispose();
  });

  testWidgets('a short pull past the top does not dismiss', (tester) async {
    final session = await pumpCraftingScreen(tester);
    await openSheet(tester);

    // well under the threshold, slop included
    await tester.drag(recipeList(), const Offset(0, 40));
    await settle(tester);
    expect(find.byType(RecipePickerSheet), findsOneWidget);
    session.dispose();
  });
}

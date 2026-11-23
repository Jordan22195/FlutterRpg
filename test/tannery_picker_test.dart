import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/controllers/action_timing_controller.dart';
import 'package:rpg/controllers/buff_controller.dart';
import 'package:rpg/controllers/crafting_controller.dart';
import 'package:rpg/controllers/encounter_controller.dart';
import 'package:rpg/controllers/inventory_controller.dart';
import 'package:rpg/controllers/player_data_controller.dart';
import 'package:rpg/controllers/world_controller.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/data/skill_category.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/screens/crafting_screen.dart';
import 'package:rpg/utilities/image_resolver.dart';
import 'package:rpg/widgets/recipe_card.dart';
import 'package:rpg/widgets/recipe_picker_sheet.dart';

/// The Tannery's recipe picker, tabbed by leather tier, and Leatherworking's
/// place on the skills screen.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<GameSession> pumpBench(
    WidgetTester tester, {
    String? savedSelection,
  }) async {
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

    save.playerData.currentEntityViewId = EntityId.TANNERY;
    if (savedSelection != null) {
      save.craftingState.selectedRecipeByEntity[EntityId.TANNERY] = {
        SkillId.LEATHERWORKING: savedSelection,
      };
      save.craftingState.activeRecipeId = savedSelection;
    }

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

  test('leatherworking sits in the crafting skills', () {
    expect(
      kSkillsByCategory[SkillCategory.crafting],
      contains(SkillId.LEATHERWORKING),
    );
  });

  test('every leather tier has a short tab name', () {
    expect(leatherTierLabel(LeatherTier.ROUGH), 'Rough');
    expect(leatherTierLabel(LeatherTier.WILD), 'Wildhide');
    expect(leatherTierLabel(LeatherTier.MYTHIC), 'Mythic');
    expect(
      LeatherTier.values.map(leatherTierLabel).toSet(),
      hasLength(LeatherTier.values.length),
    );
  });

  testWidgets('the picker offers a tab per leather tier and filters by it', (
    tester,
  ) async {
    final session = await pumpBench(tester);
    await tester.tap(find.byType(RecipeCard).first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    // nine tiers run past the sheet's edge: the strip scrolls sideways
    final strip = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.right,
    );
    for (final tier in LeatherTier.values) {
      final tab = find.bySemanticsLabel('${leatherTierLabel(tier)} tab');
      await tester.scrollUntilVisible(tab, 80, scrollable: strip);
      expect(tab, findsOneWidget, reason: tier.name);
    }
    await tester.drag(strip, const Offset(2000, 0));
    await tester.pump();
    final all = find.byType(RecipePickerCard).evaluate().length;

    await tester.tap(find.bySemanticsLabel('Tanned tab'));
    await tester.pump();
    final cards = find.byType(RecipePickerCard);
    expect(cards.evaluate().length, lessThan(all));
    final tier = LeatherTier.TANNED;
    // the tier's own tan leads its tab
    expect(
      (cards.evaluate().first.widget as RecipePickerCard).recipe.id,
      'tan_${tier.hide.name.toLowerCase()}',
    );
    for (final e in cards.evaluate()) {
      final r = (e.widget as RecipePickerCard).recipe;
      expect(
        r.inputs.containsKey(tier.leather) ||
            r.output.any((o) => o.id == tier.leather),
        isTrue,
        reason: r.id,
      );
    }
    session.dispose();
  });
}

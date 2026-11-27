import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/controllers/action_timing_controller.dart';
import 'package:rpg/controllers/buff_controller.dart';
import 'package:rpg/controllers/crafting_controller.dart';
import 'package:rpg/controllers/equipment_controller.dart';
import 'package:rpg/controllers/inventory_controller.dart';
import 'package:rpg/controllers/potion_controller.dart';
import 'package:rpg/controllers/world_controller.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/data/world_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/services/exploration_service.dart';
import 'package:rpg/utilities/image_resolver.dart';
import 'package:rpg/widgets/item_stack_tile.dart';
import 'package:rpg/widgets/recipe_detail_dialog.dart';

/// The seen list that keeps a found monster named in "Dropped by" after
/// it is cleared, and the recipe details page.
void main() {
  late GameSession session;
  late SaveGameData save;

  setUp(() {
    final factory = GameSessionFactory();
    final catalogs = factory.catalog1();
    save = factory.newGame(catalogs);
    session = factory.create(
      save: save,
      catalogs: catalogs,
      vsync: const TestVSync(),
    );
    registerCatalogIconResolvers();
    EnumImageProviderLookup.register<SkillId>(SkillController.imageProviderFor);
  });

  tearDown(() => session.dispose());

  group('the seen list', () {
    final home = DropSources.homeZoneOf(EntityId.CHICKEN)!;

    void clearChickens() {
      final zone = save.worldData.zones[home]!;
      zone.discoveredEntities.removeWhere((e) => e.id == EntityId.CHICKEN);
      zone.permanentEntities.removeWhere((e) => e.id == EntityId.CHICKEN);
    }

    bool chickenKnown() => session.worldController
        .dropSources(ItemId.CHICKEN_MEAT)
        .singleWhere((s) => s.entity == EntityId.CHICKEN)
        .known;

    test('finding one remembers it, even once they are all cleared', () {
      clearChickens();
      save.worldData.seenEntities.remove(EntityId.CHICKEN);
      expect(chickenKnown(), isFalse);

      ExplorationService().addEntityToZone(
        EntityId.CHICKEN,
        3,
        home,
        save.worldData,
      );
      expect(save.worldData.seenEntities, contains(EntityId.CHICKEN));

      clearChickens();
      expect(chickenKnown(), isTrue);
    });

    test('it survives a save round trip', () {
      save.worldData.seenEntities.add(EntityId.CHICKEN);
      final json =
          jsonDecode(jsonEncode(save.worldData.toJson()))
              as Map<String, dynamic>;
      final loaded = WorldData.fromJson(json);
      expect(loaded.seenEntities, contains(EntityId.CHICKEN));
    });

    test('an older save starts it from what stands found in its zones', () {
      save.worldData.zones[home]!.discoveredEntities.add(
        EncounterEntity(id: EntityId.CHICKEN, count: 2),
      );
      final json =
          jsonDecode(jsonEncode(save.worldData.toJson()))
              as Map<String, dynamic>;
      json.remove('seenEntities');
      final loaded = WorldData.fromJson(json);
      expect(loaded.seenEntities, contains(EntityId.CHICKEN));
    });

    test('a retired id in the list is dropped, not thrown on', () {
      final json =
          jsonDecode(jsonEncode(save.worldData.toJson()))
              as Map<String, dynamic>;
      json['seenEntities'] = ['CHICKEN', 'NO_SUCH_ENTITY'];
      final loaded = WorldData.fromJson(json);
      expect(loaded.seenEntities, {EntityId.CHICKEN});
    });
  });

  group('the recipe page', () {
    Widget host(Widget child) => MultiProvider(
      providers: [
        Provider<GameSession>.value(value: session),
        ChangeNotifierProvider<WorldController>.value(
          value: session.worldController,
        ),
        ChangeNotifierProvider<InventoryController>.value(
          value: session.inventoryController,
        ),
        ChangeNotifierProvider<BuffController>.value(
          value: session.buffController,
        ),
        ChangeNotifierProvider<ActionTimingController>.value(
          value: session.actionTimingController,
        ),
        ChangeNotifierProvider<PotionController>.value(
          value: session.potionController,
        ),
        ChangeNotifierProvider<CraftingController>.value(
          value: session.craftingController,
        ),
        ChangeNotifierProvider<EquipmentController>.value(
          value: session.equipmentController,
        ),
      ],
      child: MaterialApp(home: Scaffold(body: child)),
    );

    Future<void> openRecipe(WidgetTester tester, String recipeId) async {
      await tester.pumpWidget(
        host(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showRecipeDetailDialog(context, recipeId),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgets('gear shows a card per quality it can land on', (tester) async {
      const id = 'forge_copper_helmet';
      final details = session.craftingController.recipeDetails(id);
      expect(details.rollsQuality, isTrue);
      await openRecipe(tester, id);

      expect(find.text('QUALITY ODDS'), findsOneWidget);
      for (final o in details.outcomes) {
        final card = find.byKey(ValueKey('recipe-quality-${o.quality!.name}'));
        expect(card, o.chance > 0 ? findsOneWidget : findsNothing);
        if (o.chance > 0) {
          await tester.ensureVisible(card);
          // its stats against what's worn, item level first
          expect(
            find.descendant(
              of: card,
              matching: find.byKey(const ValueKey('stat-chip-item-level')),
            ),
            findsOneWidget,
          );
        }
      }
    });

    testWidgets('ingredients read held against needed, short in red', (
      tester,
    ) async {
      const id = 'forge_copper_helmet';
      final recipe = session.craftingController.getRecipe(id);
      final input = recipe.inputs.entries.first;
      save.inventoryData.itemMap[input.key] = input.value - 1;
      await openRecipe(tester, id);

      final row = find.byKey(ValueKey('recipe-ingredient-${input.key.name}'));
      final count = tester.widget<Text>(
        find.descendant(
          of: row,
          matching: find.byKey(const ValueKey('recipe-ingredient-count')),
        ),
      );
      expect(
        count.textSpan!.toPlainText(),
        '${input.value - 1} / ${input.value}',
      );
      final tile = tester.widget<ItemStackTile<ItemId>>(
        find.descendant(of: row, matching: find.byType(ItemStackTile<ItemId>)),
      );
      expect(tile.borderColor, isNotNull);
      // its source: a bar is crafted
      expect(
        find.descendant(of: row, matching: find.textContaining('Crafted')),
        findsOneWidget,
      );
    });

    testWidgets('a potion shows what it does and its yield by quality', (
      tester,
    ) async {
      final recipe = session.craftingController
          .availableRecipesFor(SkillId.ALCHEMY)
          .firstWhere(
            (r) =>
                r.rollsBonusOutput &&
                r.output.first.id.definition is BuffItemDefinition,
          );
      final details = session.craftingController.recipeDetails(recipe.id);
      await openRecipe(tester, recipe.id);

      final potion = recipe.output.first.id.definition as BuffItemDefinition;
      final bonus = potion.skillBonus.entries.single;
      expect(
        find.byKey(ValueKey('item-effect-${bonus.key.name}')),
        findsOneWidget,
      );

      expect(find.text('POTIONS PER CRAFT'), findsOneWidget);
      // the stack each tier pays, the ladder's way
      final counts = [for (final o in details.outcomes) o.minCount];
      expect(counts, [
        for (var i = 1; i <= counts.length; i++) i * recipe.output.first.count,
      ]);
      for (final o in details.outcomes) {
        final row = find.byKey(ValueKey('recipe-yield-${o.quality!.name}'));
        expect(
          find.descendant(of: row, matching: find.text('×${o.minCount}')),
          findsOneWidget,
        );
      }
      expect(find.text('Made / hour'), findsOneWidget);
    });

    testWidgets('can craft reads red when you can make none', (tester) async {
      const id = 'forge_copper_helmet';
      for (final input
          in session.craftingController.getRecipe(id).inputs.keys) {
        save.inventoryData.itemMap.remove(input);
      }
      await openRecipe(tester, id);
      final tile = find.byKey(const ValueKey('recipe-can-craft'));
      expect(find.descendant(of: tile, matching: find.text('0')), findsOne);
    });

    testWidgets('a recipe card on an item page opens the recipe', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showItemInfoDialog(context, ItemId.COPPER_BAR),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      final card = find.byKey(const ValueKey('recipe-card-smelt_copper_bar'));
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('recipe-detail-smelt_copper_bar')),
        findsOneWidget,
      );
    });
  });
}

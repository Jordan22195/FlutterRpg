import 'package:rpg/widgets/info_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:rpg/catalogs/enchantments/enchantments.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/controllers/action_timing_controller.dart';
import 'package:rpg/controllers/buff_controller.dart';
import 'package:rpg/controllers/crafting_controller.dart';
import 'package:rpg/controllers/equipment_controller.dart';
import 'package:rpg/controllers/inventory_controller.dart';
import 'package:rpg/controllers/potion_controller.dart';
import 'package:rpg/controllers/world_controller.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/utilities/image_resolver.dart';
import 'package:rpg/widgets/equipment_info_dialog.dart';
import 'package:rpg/widgets/item_stack_tile.dart';

/// The item and gear detail pages: what an item is for (the recipes that
/// use it), how to get it (the recipes that make it, and who drops it), and
/// the headline a junk item or a consumable leads with.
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

  Future<void> openItem(WidgetTester tester, ItemId id) async {
    await tester.pumpWidget(
      host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showItemInfoDialog(context, id),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Finder inDialog(Finder f) =>
      find.descendant(of: find.byType(InfoSheet), matching: f);

  group('dropped by', () {
    test('a zone monster is unknown until one stands found', () {
      ZoneId? home = DropSources.homeZoneOf(EntityId.CHICKEN);
      expect(home, isNotNull);
      expect(
        DropSources.entitiesDropping(ItemId.CHICKEN_MEAT),
        contains(EntityId.CHICKEN),
      );

      sourceFor() => session.worldController
          .dropSources(ItemId.CHICKEN_MEAT)
          .singleWhere((s) => s.entity == EntityId.CHICKEN);

      // nothing in a new game has been found yet
      final zone = save.worldData.zones[home]!;
      zone.discoveredEntities.removeWhere((e) => e.id == EntityId.CHICKEN);
      zone.permanentEntities.removeWhere((e) => e.id == EntityId.CHICKEN);
      expect(sourceFor().known, isFalse);
      expect(sourceFor().standing, 0);

      zone.discoveredEntities.add(
        EncounterEntity(id: EntityId.CHICKEN, count: 7),
      );
      expect(sourceFor().known, isTrue);
      expect(sourceFor().standing, 7);
      expect(sourceFor().zone, home);
    });

    test('a dungeon monster is unknown until it is beaten', () {
      sourceFor() => session.worldController
          .dropSources(ItemId.CHICKEN_MEAT)
          .singleWhere((s) => s.entity == EntityId.BIG_RED);
      expect(sourceFor().zone, isNull);
      expect(sourceFor().known, isFalse);

      save.worldData.seenEntities.add(EntityId.BIG_RED);
      expect(sourceFor().known, isTrue);
    });

    test('found sources list ahead of the ones still to find', () {
      final sources = session.worldController.dropSources(ItemId.LOGS);
      final firstUnknown = sources.indexWhere((s) => !s.known);
      if (firstUnknown < 0) return;
      expect(sources.skip(firstUnknown).every((s) => !s.known), isTrue);
    });

    testWidgets('the dialog names found sources and hides the rest', (
      tester,
    ) async {
      final home = DropSources.homeZoneOf(EntityId.CHICKEN)!;
      final zone = save.worldData.zones[home]!;
      zone.discoveredEntities.removeWhere((e) => e.id == EntityId.CHICKEN);
      zone.permanentEntities.removeWhere((e) => e.id == EntityId.CHICKEN);
      save.worldData.seenEntities.add(EntityId.BIG_RED);
      await openItem(tester, ItemId.CHICKEN_MEAT);

      expect(inDialog(find.text('DROPPED BY')), findsOneWidget);
      expect(
        inDialog(find.byKey(const ValueKey('dropped-by-BIG_RED'))),
        findsOneWidget,
      );
      // the ones still to find are one line, counted, never named
      final unknown = find.byKey(const ValueKey('dropped-by-unknown'));
      expect(inDialog(unknown), findsOneWidget);
      final hidden = session.worldController
          .dropSources(ItemId.CHICKEN_MEAT)
          .where((s) => !s.known)
          .length;
      expect(
        find.descendant(
          of: unknown,
          matching: find.text(
            hidden == 1 ? '1 more source' : '$hidden more sources',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: unknown,
          matching: find.text(EntityId.CHICKEN.definition.name),
        ),
        findsNothing,
      );
    });
  });

  group('recipes', () {
    testWidgets('a material lists what uses it, with what you hold', (
      tester,
    ) async {
      save.inventoryData.itemMap[ItemId.COPPER_BAR] = 2;
      await openItem(tester, ItemId.COPPER_BAR);

      final using = session.craftingController.recipesUsing(ItemId.COPPER_BAR);
      expect(using.length, greaterThan(3), reason: 'fixture: needs a cap');

      // the count tile, then the first three cards and a way to the rest
      expect(inDialog(find.text('${using.length} recipes')), findsWidgets);
      final usedIn = find.byKey(const ValueKey('item-used-in'));
      for (final r in using.take(3)) {
        expect(
          find.descendant(
            of: usedIn,
            matching: find.byKey(ValueKey('recipe-card-${r.id}')),
          ),
          findsOneWidget,
        );
      }
      expect(
        find.descendant(
          of: usedIn,
          matching: find.byKey(ValueKey('recipe-card-${using[3].id}')),
        ),
        findsNothing,
      );

      // each card reads its bar cost against the 2 held
      final first = find.byKey(ValueKey('recipe-card-${using.first.id}'));
      final chip = find.descendant(
        of: first,
        matching: find.byKey(const ValueKey('recipe-input-COPPER_BAR')),
      );
      expect(find.descendant(of: chip, matching: find.text('2')), findsOne);
      expect(
        find.descendant(
          of: chip,
          matching: find.text(' / ${using.first.inputs[ItemId.COPPER_BAR]}'),
        ),
        findsOne,
      );

      final showAll = find.byKey(const ValueKey('recipe-show-all'));
      await tester.ensureVisible(showAll);
      await tester.pumpAndSettle();
      await tester.tap(showAll);
      await tester.pumpAndSettle();
      expect(showAll, findsNothing);
      expect(
        find.descendant(
          of: usedIn,
          matching: find.byKey(ValueKey('recipe-card-${using.last.id}')),
        ),
        findsOneWidget,
      );
    });

    testWidgets('enchanting dust lists the enchants it goes into', (
      tester,
    ) async {
      // the bench's tiers are their own catalog, not crafting recipes: the
      // dust used to read as an "Item" used in nothing
      save.inventoryData.itemMap[ItemId.ENCHANTING_DUST] = 12;
      await openItem(tester, ItemId.ENCHANTING_DUST);

      final enchants = EnchantmentCatalog().recipes
          .where((r) => r.inputs.containsKey(ItemId.ENCHANTING_DUST))
          .toList();
      expect(enchants, isNotEmpty, reason: 'fixture: dust feeds an enchant');

      expect(
        tester.widget<Text>(find.byKey(const ValueKey('detail-subtitle'))).data,
        'Material · Enchanting',
      );
      expect(
        inDialog(
          find.text(
            enchants.length == 1 ? '1 recipe' : '${enchants.length} recipes',
          ),
        ),
        findsWidgets,
      );
      final usedIn = find.byKey(const ValueKey('item-used-in-enchanting'));
      expect(
        find.descendant(of: usedIn, matching: find.text('USED IN')),
        findsOneWidget,
      );
      for (final r in enchants) {
        final card = find.descendant(
          of: usedIn,
          matching: find.byKey(ValueKey('enchant-card-${r.id}')),
        );
        expect(card, findsOneWidget);
        // the dust it takes, against the 12 held
        final chip = find.byKey(
          ValueKey('enchant-input-${r.id}-ENCHANTING_DUST'),
        );
        expect(find.descendant(of: chip, matching: find.text('12')), findsOne);
        expect(
          find.descendant(
            of: chip,
            matching: find.text(' / ${r.inputs[ItemId.ENCHANTING_DUST]}'),
          ),
          findsOne,
        );
      }
    });

    testWidgets('a crafted item says what it is made from', (tester) async {
      await openItem(tester, ItemId.COPPER_BAR);
      final made = find.byKey(const ValueKey('item-made-from'));
      expect(made, findsOneWidget);
      expect(
        find.descendant(
          of: made,
          matching: find.byKey(const ValueKey('recipe-card-smelt_copper_bar')),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a recipe past your level is locked', (tester) async {
      await openItem(tester, ItemId.COPPER_BAR);
      final locked = session.craftingController
          .recipesUsing(ItemId.COPPER_BAR)
          .take(3)
          .where(
            (r) =>
                !session.craftingController.meetsRecipeLevelRequirement(r.id),
          );
      for (final r in locked) {
        expect(
          find.descendant(
            of: find.byKey(ValueKey('recipe-card-${r.id}')),
            matching: find.byKey(const ValueKey('recipe-locked')),
          ),
          findsOneWidget,
        );
      }
    });
  });

  group('headlines', () {
    testWidgets('junk leads with its price and what the stack is worth', (
      tester,
    ) async {
      save.inventoryData.itemMap[ItemId.OLD_BOOT] = 4;
      await openItem(tester, ItemId.OLD_BOOT);

      final value = ItemId.OLD_BOOT.definition.value;
      expect(inDialog(find.text('SELL TO ANY SHOP')), findsOneWidget);
      expect(inDialog(find.text('${value}g')), findsOneWidget);
      expect(inDialog(find.text('${value * 4}g')), findsOneWidget);
      expect(
        tester
            .widget<Text>(
              inDialog(find.byKey(const ValueKey('detail-subtitle'))),
            )
            .data,
        'Junk',
      );
    });

    testWidgets('food says what it heals', (tester) async {
      final food = ItemId.values.firstWhere(
        (i) => i.definition is FoodItemDefinition,
      );
      await openItem(tester, food);
      final def = food.definition as FoodItemDefinition;
      final card = find.byKey(const ValueKey('item-effect-food'));
      expect(
        find.descendant(of: card, matching: find.text('WHEN YOU EAT IT')),
        findsOne,
      );
      expect(
        find.descendant(of: card, matching: find.text('+${def.restoreAmount}')),
        findsOne,
      );
    });

    testWidgets('a potion says what it raises and for how long', (
      tester,
    ) async {
      await openItem(tester, ItemId.MINOR_SPEED_POTION);
      final def = ItemId.MINOR_SPEED_POTION.definition as BuffItemDefinition;
      final bonus = def.skillBonus.entries.single;
      final card = find.byKey(ValueKey('item-effect-${bonus.key.name}'));
      expect(
        find.descendant(of: card, matching: find.text('+${bonus.value}')),
        findsOne,
      );
      expect(
        find.descendant(of: card, matching: find.textContaining('Lasts')),
        findsOne,
      );
    });
  });

  testWidgets('a crafted piece of gear says how to get it', (tester) async {
    final helmet = ItemId.COPPER_HELMET.build() as EquipmentItem;
    await tester.pumpWidget(
      host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showEquipmentInfoDialog(context, helmet),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final made = find.byKey(const ValueKey('item-made-from'));
    expect(
      find.descendant(of: made, matching: find.text('HOW TO GET')),
      findsOne,
    );
    expect(
      find.descendant(
        of: made,
        matching: find.byKey(const ValueKey('recipe-card-forge_copper_helmet')),
      ),
      findsOne,
    );
    expect(
      inDialog(find.byKey(const ValueKey('item-dropped-by'))),
      findsOneWidget,
    );
  });
}

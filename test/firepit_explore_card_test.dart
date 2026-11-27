import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/controllers/action_queue_controller.dart';
import 'package:rpg/controllers/action_timing_controller.dart';
import 'package:rpg/controllers/buff_controller.dart';
import 'package:rpg/controllers/crafting_controller.dart';
import 'package:rpg/controllers/encounter_controller.dart';
import 'package:rpg/controllers/inventory_controller.dart';
import 'package:rpg/controllers/player_data_controller.dart';
import 'package:rpg/controllers/world_controller.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/screens/explore_screen.dart';
import 'package:rpg/utilities/image_resolver.dart';
import 'package:rpg/widgets/countdown_timer.dart';
import 'package:rpg/widgets/item_stack_tile.dart';
import 'package:rpg/widgets/station_card.dart';

// The explore list is the only place that tells you a fire can be cooked at,
// so the firepit card has to change with what is burning in it.
void main() {
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<GameSession> pumpExplore(
    WidgetTester tester, {
    String? lightRecipeId,
    int firemakingLevel = 40,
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

    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final firemaking = save.playerData.skillData[SkillId.FIREMAKING]!;
    firemaking.xp = firemaking.xpTable[firemakingLevel];
    save.inventoryData.itemMap[ItemId.LOGS] = 200;
    save.inventoryData.itemMap[ItemId.DRY_TWIGS] = 50;

    if (lightRecipeId != null) {
      save.craftingState.craftingEntityId = EntityId.FIREPIT;
      save.craftingState.activeRecipeId = lightRecipeId;
      session.craftingSystem.craftActiveRecipe(
        save.craftingState,
        save.playerData,
        save.inventoryData,
        save.playerData.buffData,
        save.worldData,
      );
    }

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<GameSession>.value(value: session),
          ChangeNotifierProvider<WorldController>.value(
            value: session.worldController,
          ),
          ChangeNotifierProvider<BuffController>.value(
            value: session.buffController,
          ),
          ChangeNotifierProvider<CraftingController>.value(
            value: session.craftingController,
          ),
          ChangeNotifierProvider<InventoryController>.value(
            value: session.inventoryController,
          ),
          ChangeNotifierProvider<ActionTimingController>.value(
            value: session.actionTimingController,
          ),
          ChangeNotifierProvider<ActionQueueController>.value(
            value: session.actionQueueController,
          ),
          ChangeNotifierProvider<PlayerDataController>.value(
            value: session.playerDataController,
          ),
          // the status row over the art reads the encounter for its
          // damage numbers
          ChangeNotifierProvider<EncounterController>.value(
            value: session.encounterController,
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: ExploreScreen())),
      ),
    );
    await settle(tester);

    return session;
  }

  /// The line under the fire card's name: the skills it trains.
  Finder skillLine(String text) => find.descendant(
    of: find.byKey(const ValueKey(EntityId.FIREPIT)),
    matching: find.textContaining(text),
  );

  testWidgets('a cold zone offers to light a fire, first among its stations', (
    tester,
  ) async {
    final session = await pumpExplore(tester);

    // no fire is burning, so no firepit stands there: just the way to make
    // one, a circled "+" with no counter
    expect(find.text('Firepit'), findsNothing);
    for (final slot in FireSlots.slots) {
      expect(find.byKey(ValueKey(slot)), findsNothing);
    }
    final light = find.byKey(const ValueKey('light-fire-tile'));
    expect(light, findsOneWidget);
    expect(find.text('Light a fire'), findsOneWidget);
    expect(
      find.descendant(
        of: light,
        matching: find.byIcon(Icons.add_circle_outline),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('0/3'), findsNothing);
    expect(find.byType(CountdownTimer), findsNothing);

    // it leads the stations
    final grid = tester.widget<StationGrid>(find.byType(StationGrid));
    expect(grid.cards.first.key, const ValueKey('light-fire-tile'));

    session.dispose();
  });

  testWidgets('lighting a fire turns the slot into a Fire card, with a new '
      'empty slot beside it', (tester) async {
    final session = await pumpExplore(tester, lightRecipeId: 'bonfire_stamina');

    final fire = find.byKey(const ValueKey(EntityId.FIREPIT));
    final light = find.byKey(const ValueKey('light-fire-tile'));
    expect(fire, findsOneWidget);
    expect(light, findsOneWidget);
    expect(tester.widget(fire), isA<StationCard>());
    // the lit fire first, the empty slot next to it
    expect(tester.getRect(fire).top, tester.getRect(light).top);
    expect(tester.getRect(fire).left, lessThan(tester.getRect(light).left));
    // on a warm edge
    final card = tester.widget<StationCard>(fire);
    expect(card.borderColor, isNotNull);

    // five cards now: the odd one out at the end takes the whole row
    final grid = find.byType(StationGrid);
    final cards = tester.widget<StationGrid>(grid).cards;
    expect(cards.length, 5);
    expect(
      tester.getRect(find.byKey(cards.last.key!)).width,
      tester.getRect(grid).width,
    );

    session.dispose();
  });

  testWidgets('at the cap, the slot names the level the next fire opens at', (
    tester,
  ) async {
    // level 1 holds one fire; the second opens at 13
    final session = await pumpExplore(
      tester,
      lightRecipeId: 'cookfire',
      firemakingLevel: 1,
    );

    expect(find.byKey(const ValueKey(EntityId.FIREPIT)), findsOneWidget);
    expect(find.byKey(const ValueKey('light-fire-tile')), findsNothing);
    expect(find.byKey(const ValueKey('next-fire-tile')), findsOneWidget);
    expect(find.text('Next at Firemaking 13'), findsOneWidget);

    session.dispose();
  });

  testWidgets('a lit cookfire advertises cooking too', (tester) async {
    final session = await pumpExplore(tester, lightRecipeId: 'cookfire');

    // the card becomes the fire, and names both skills it now trains
    expect(find.text('Cookfire'), findsOneWidget);
    expect(find.text('Firepit'), findsNothing);
    expect(skillLine('Firemaking · Cooking'), findsOneWidget);
    expect(find.byType(CountdownTimer), findsOneWidget);

    session.dispose();
  });

  testWidgets('a bonfire burns without advertising cooking', (tester) async {
    final session = await pumpExplore(tester, lightRecipeId: 'bonfire_stamina');

    expect(find.text('Stamina Bonfire'), findsOneWidget);
    expect(skillLine('Firemaking'), findsOneWidget);
    expect(skillLine('Cooking'), findsNothing);
    expect(find.byType(CountdownTimer), findsOneWidget);

    session.dispose();
  });

  group('a lit fire wears what it gives', () {
    final stats = find.byKey(const ValueKey('place-tile-fire-stats'));
    Finder chipFor(SkillId skill) => find.descendant(
      of: stats,
      matching: find.byWidgetPredicate(
        (w) => w is BuffBadge && w.skill == skill,
      ),
    );

    testWidgets('a cookfire: cooking and hitpoints, on the fire\'s tile', (
      tester,
    ) async {
      final session = await pumpExplore(tester, lightRecipeId: 'cookfire');

      expect(stats, findsOneWidget);
      expect(
        find.ancestor(
          of: stats,
          matching: find.byKey(const ValueKey(EntityId.FIREPIT)),
        ),
        findsOneWidget,
      );
      expect(chipFor(SkillId.COOKING), findsOneWidget);
      expect(chipFor(SkillId.HITPOINTS), findsOneWidget);
      // at the card's right edge, past the burn time
      final tile = tester.getRect(find.byKey(const ValueKey(EntityId.FIREPIT)));
      expect(tester.getCenter(stats).dx, greaterThan(tile.center.dx));
      expect(
        tester.getCenter(stats).dx,
        greaterThan(tester.getCenter(find.byType(CountdownTimer)).dx),
      );

      session.dispose();
    });

    testWidgets('a bonfire: the stat its reagent gives', (tester) async {
      final session = await pumpExplore(
        tester,
        lightRecipeId: 'bonfire_stamina',
      );
      // a bonfire wears the stat its reagent picked, at its wood's power
      final power = find.descendant(
        of: stats,
        matching: find.byWidgetPredicate(
          (w) => w is BuffBadge && w.skill == SkillId.STAMINA && w.amount == 5,
        ),
      );
      expect(power, findsOneWidget);
      session.dispose();
    });

    testWidgets('a cold zone wears none', (tester) async {
      final session = await pumpExplore(tester);
      expect(stats, findsNothing);
      session.dispose();
    });
  });
}

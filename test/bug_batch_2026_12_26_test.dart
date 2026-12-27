import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:rpg/catalogs/dungeons/dungeons.dart';
import 'package:rpg/catalogs/entities/drop_sources.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/recipes/recipes.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/controllers/buff_controller.dart';
import 'package:rpg/controllers/inventory_controller.dart';
import 'package:rpg/data/ObjectStack.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/widgets/exploration_goal_card.dart';
import 'package:rpg/widgets/find_flash.dart';
import 'package:rpg/widgets/inventory_grid.dart';
import 'package:rpg/widgets/item_stack_tile.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final factory = GameSessionFactory();

  GameSession build([SaveGameData? save]) {
    final catalogs = factory.catalog1();
    final session = factory.create(
      save: save ?? factory.newGame(catalogs),
      catalogs: catalogs,
      vsync: const TestVSync(),
    );
    addTearDown(session.dispose);
    return session;
  }

  // built outside the widget test's fake clock, so its timers aren't left
  // pending there
  late GameSession widgetSession;
  setUp(() => widgetSession = build());

  final playerZones = ZoneId.values.where(
    (z) => z != ZoneId.NULL && !z.name.startsWith('DEV_'),
  );

  test('every zone has a firepit', () {
    for (final z in playerZones) {
      expect(
        z.definition.permanentEntities,
        contains(EntityId.FIREPIT),
        reason: z.name,
      );
    }
  });

  test('every boss in a zone dungeon stands at the zone\'s level cap', () {
    final world = build().worldController;
    for (final z in playerZones) {
      for (final e in z.definition.permanentEntities) {
        final def = e.definition;
        if (def is! DungeonEntityDefinition) continue;
        final cap = world.zoneCombatLevelRange(z)!.max;
        for (final floor in def.dungeonId.definition.entries) {
          final boss =
              floor.entities.last.entityId.definition as CombatEntityDefinition;
          expect(boss.level, cap, reason: '${z.name}: ${boss.name}');
        }
      }
    }
  });

  test('the forest mine is no quicker to reach than to leave', () {
    expect(
      ZoneTravelGraph.edgeTravelTime(ZoneId.SOUTH_HAVEN, ZoneId.FOREST_MINE),
      ZoneTravelGraph.edgeTravelTime(ZoneId.FOREST_MINE, ZoneId.SOUTH_HAVEN),
    );
  });

  test('alchemy brews an attack potion at every tier', () {
    final attack = RecipeCatalog()
        .recipesForSkill(SkillId.ALCHEMY)
        .map((r) => r.output.single.id.definition)
        .whereType<PotionDefinition>()
        .where((d) => d.skill == SkillId.ATTACK);
    expect(attack.map((d) => d.tier).toSet(), PotionTier.values.toSet());
  });

  test('the key is on its holder\'s table until it drops', () {
    final session = build();
    final world = session.worldController;
    final zone = world.viewedZoneId;
    final key = zone.definition.dungeonKey!;
    List<ItemId> table(EntityId id) => [
      for (final d in world.entityDetails(id.build() as EncounterEntity).drops)
        d.itemId,
    ];
    expect(table(key.holder), contains(key.item));
    expect(table(EntityId.CHICKEN), isNot(contains(key.item)));

    session.saveGameData.worldData.dungeonKeys.add(zone);
    expect(table(key.holder), isNot(contains(key.item)));
  });

  group('coal\'s "Dropped by"', () {
    test('names nothing unmet, and leaves out what can never be met', () {
      final sources = build().worldController.dropSources(ItemId.COAL);
      expect(sources.where((s) => s.known), isEmpty);
      final ids = sources.map((s) => s.entity);
      expect(ids, contains(EntityId.ROTWOOD_SCARECROW));
      expect(ids, contains(EntityId.LODE_GOLEM));
      expect(ids, isNot(contains(EntityId.STEEL_GOLEM)));
      expect(ids, isNot(contains(EntityId.ROTWOOD_SCARECROW_1)));
      expect(DropSources.isObtainable(EntityId.GOBLIN_QUEEN), isTrue);
    });

    test('a floor cleared before the update makes its monsters known', () {
      final save = factory.newGame(factory.catalog1());
      save.dungeonProgress.recordRun(DungeonId.GRAINERY, 2);
      final known = build(save).worldController
          .dropSources(ItemId.COAL)
          .where((s) => s.known)
          .map((s) => s.entity);
      expect(known, contains(EntityId.ROTWOOD_SCARECROW_BOSS));
      expect(known, isNot(contains(EntityId.LODE_GOLEM)));
    });
  });

  test('18 leather cloaks at level 22 roll the odds the recipe shows', () {
    final session = build();
    final save = session.saveGameData;
    final recipe = RecipeCatalog()
        .recipesForSkill(SkillId.LEATHERWORKING)
        .firstWhere((r) => r.output.single.id == ItemId.ROUGH_LEATHER_CLOAK);
    expect(recipe.levelRequirement, 11);
    final skill = save.playerData.skillData[SkillId.LEATHERWORKING]!;
    skill.xp = skill.xpTable[22];
    const crafts = 20000;
    for (final e in recipe.inputs.entries) {
      save.inventoryData.itemMap[e.key] = e.value * crafts;
    }
    final shown = {
      for (final o in session.craftingSystem
          .buildRecipeDetails(save.playerData, save.inventoryData, recipe.id)
          .outcomes)
        o.quality: o.chance,
    };
    save.craftingState.activeRecipeId = recipe.id;
    final rolled = <Rarity, int>{};
    for (var i = 0; i < crafts; i++) {
      final result = session.craftingSystem.craftActiveRecipe(
        save.craftingState,
        save.playerData..skillData[SkillId.LEATHERWORKING]!.xp =
            skill.xpTable[22],
        save.inventoryData,
        save.playerData.buffData,
        save.worldData,
      );
      final q = result.equipment.single.quality;
      rolled[q] = (rolled[q] ?? 0) + 1;
      save.inventoryData.equipment.clear();
      save.craftingState.craftedItems.equipment.clear();
    }
    // ignore: avoid_print
    print('shown $shown\nrolled $rolled of $crafts');
    for (final q in [Rarity.COMMON, Rarity.UNCOMMON, Rarity.RARE, Rarity.EPIC]) {
      expect(rolled[q]! / crafts, closeTo(shown[q]!, 0.012), reason: q.name);
    }
  });

  testWidgets('a loot tile and its flash cover the same square', (
    tester,
  ) async {
    registerCatalogIconResolvers();
    final session = widgetSession;
    final flash = LootFlashTracker();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<BuffController>.value(
            value: session.buffController,
          ),
          ChangeNotifierProvider<InventoryController>.value(
            value: session.inventoryController,
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: InventoryGrid(
              items: [ObjectStack<ItemId>(id: ItemId.LOGS, count: 3)],
              wrapTile: flash.wrap,
            ),
          ),
        ),
      ),
    );
    final art = find.descendant(
      of: find.byWidgetPredicate((w) => w is ItemStackTile),
      matching: find.byType(DecoratedBox),
    );
    expect(
      tester.getRect(find.byKey(const ValueKey('find-flash'))),
      tester.getRect(art.first),
    );
  });

  testWidgets('a road tile shows the whole of what it needs', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ExplorationGoalRow(
            cards: [
              ExplorationGoalCard(
                icon: SizedBox(),
                label: 'Road ???',
                found: 100,
                need: 100,
                percent: true,
              ),
            ],
          ),
        ),
      ),
    );
    final count = find.byKey(const ValueKey('goal-count'));
    final paragraph = tester.renderObject<RenderBox>(
      find.descendant(of: count, matching: find.byType(RichText)),
    );
    // laid out at its full width, and drawn inside the card
    expect(
      paragraph.size.width,
      greaterThanOrEqualTo(paragraph.getMaxIntrinsicWidth(double.infinity)),
    );
    expect(
      tester.getRect(count).right,
      lessThanOrEqualTo(tester.getRect(find.byType(ExplorationGoalCard)).right),
    );
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/controllers/buff_controller.dart';
import 'package:rpg/controllers/inventory_controller.dart';
import 'package:rpg/data/ObjectStack.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/theme/game_colors.dart';
import 'package:rpg/utilities/image_resolver.dart';
import 'package:rpg/widgets/crafting_info_panel.dart';
import 'package:rpg/widgets/encounter_info_panel.dart';
import 'package:rpg/widgets/find_flash.dart';
import 'package:rpg/widgets/stage_panel.dart';

// The loot windows flash the tile of whatever just came in, with the same
// flash an explore's find plays; what was there when the window opened does
// not flash.
void main() {
  late GameSession session;

  setUp(() {
    final factory = GameSessionFactory();
    final catalogs = factory.catalog1();
    session = factory.create(
      save: factory.newGame(catalogs),
      catalogs: catalogs,
      vsync: const TestVSync(),
    );
    registerCatalogIconResolvers();
    EnumImageProviderLookup.register<SkillId>(SkillController.imageProviderFor);
  });

  tearDown(() => session.dispose());

  final ids = ItemId.values.where((i) => i != ItemId.NULL).take(3).toList();

  Widget host(Widget panel) => MultiProvider(
    providers: [
      ChangeNotifierProvider<BuffController>.value(
        value: session.buffController,
      ),
      ChangeNotifierProvider<InventoryController>.value(
        value: session.inventoryController,
      ),
    ],
    child: MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: panel)),
    ),
  );

  /// The flash's alpha over the tile keyed [id], mid-flash.
  double flashAlpha(WidgetTester tester, Object id) {
    final box = tester.widget<DecoratedBox>(
      find.descendant(
        of: find.byKey(ValueKey(('loot-flash', id))),
        matching: find.byKey(const ValueKey('find-flash')),
      ),
    );
    return (box.decoration as BoxDecoration).color!.a;
  }

  Future<void> checkFlash(
    WidgetTester tester,
    Widget Function(List<ObjectStack> drops) panel,
  ) async {
    final before = [
      ObjectStack<ItemId>(id: ids[0], count: 2),
      ObjectStack<ItemId>(id: ids[1], count: 1),
    ];
    await tester.pumpWidget(host(panel(before)));
    await tester.pump(const Duration(milliseconds: 100));
    // opening on a haul flashes none of it
    expect(flashAlpha(tester, ids[0]), 0);
    expect(flashAlpha(tester, ids[1]), 0);

    // one stack grows and a new one comes in
    final after = [
      ObjectStack<ItemId>(id: ids[0], count: 2),
      ObjectStack<ItemId>(id: ids[1], count: 2),
      ObjectStack<ItemId>(id: ids[2], count: 1),
    ];
    await tester.pumpWidget(host(panel(after)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(flashAlpha(tester, ids[0]), 0);
    expect(flashAlpha(tester, ids[1]), greaterThan(0));
    expect(flashAlpha(tester, ids[2]), greaterThan(0));

    // the flash runs out, and an unchanged rebuild does not play it again
    await tester.pump(FindFlash.duration);
    await tester.pumpWidget(host(panel(after)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(flashAlpha(tester, ids[1]), 0);
    expect(flashAlpha(tester, ids[2]), 0);
  }

  testWidgets('the encounter loot window flashes what just dropped', (
    tester,
  ) async {
    await checkFlash(
      tester,
      (drops) => EncounterInfoPanel(
        drops: drops,
        lootLabel: 'Loot',
        emptyLootLabel: 'No loot this session',
      ),
    );
  });

  testWidgets('the crafting window flashes what was just made', (tester) async {
    await checkFlash(
      tester,
      (drops) => CraftingInfoPanel(items: drops, recipeId: ''),
    );
  });

  // a dungeon floor's stage carries the member's name in its corner, but
  // its sprite stands centred, as on a world encounter's stage
  testWidgets('a stage with a heading keeps its sprite centred', (
    tester,
  ) async {
    const spriteKey = ValueKey('stage-sprite');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              child: StagePanel(
                height: 124,
                tint: const SpriteTint(
                  fill: Colors.black12,
                  border: Colors.black26,
                ),
                sprite: const SizedBox(key: spriteKey, width: 84, height: 84),
                heading: const Text('A rather long monster name'),
              ),
            ),
          ),
        ),
      ),
    );
    final stage = tester.getRect(find.byType(StagePanel));
    final sprite = tester.getRect(find.byKey(spriteKey));
    expect(sprite.center.dx, closeTo(stage.center.dx, 0.5));
    expect(sprite.center.dy, closeTo(stage.center.dy, 0.5));
    // the heading keeps to the room left of the sprite
    final heading = tester.getRect(find.text('A rather long monster name'));
    expect(heading.right, lessThan(sprite.left));
  });
}

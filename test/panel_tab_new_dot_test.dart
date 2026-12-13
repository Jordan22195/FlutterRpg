import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/controllers/buff_controller.dart';
import 'package:rpg/controllers/inventory_controller.dart';
import 'package:rpg/data/ObjectStack.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/widgets/crafting_info_panel.dart';
import 'package:rpg/widgets/encounter_info_panel.dart';

// The encounter panel's Loot tab and the crafting panel's Crafted tab wear
// a dot, as the gear screen dots new gear, when a new item (not a grown
// stack) lands in the haul while another tab is open; opening the tab clears it.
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
  });

  tearDown(() => session.dispose());

  final ids = ItemId.values.where((i) => i != ItemId.NULL).take(3).toList();
  final dot = find.byKey(const ValueKey('tab-new-dot'));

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

  Future<void> checkDot(
    WidgetTester tester, {
    required Widget Function(List<ObjectStack> haul) panel,
    required String haulTab,
    required String otherTab,
  }) async {
    final one = [ObjectStack<ItemId>(id: ids[0], count: 1)];
    final grown = [ObjectStack<ItemId>(id: ids[0], count: 2)];
    final more = [
      ObjectStack<ItemId>(id: ids[0], count: 2),
      ObjectStack<ItemId>(id: ids[1], count: 1),
    ];

    await tester.pumpWidget(host(panel(one)));
    await tester.pump();
    expect(dot, findsNothing);

    // something lands while the haul's own tab is showing: no dot
    await tester.pumpWidget(host(panel(grown)));
    await tester.pump();
    expect(dot, findsNothing);

    // on another tab, a new item dots the haul's tab
    await tester.tap(find.text(otherTab));
    await tester.pump();
    await tester.pumpWidget(host(panel(more)));
    await tester.pump();
    expect(dot, findsOneWidget);

    // an unchanged rebuild keeps it; opening the tab clears it
    await tester.pumpWidget(host(panel(more)));
    await tester.pump();
    expect(dot, findsOneWidget);
    await tester.tap(find.textContaining(haulTab));
    await tester.pump();
    expect(dot, findsNothing);

    // a stack that only grew does not dot it
    await tester.tap(find.text(otherTab));
    await tester.pump();
    await tester.pumpWidget(
      host(
        panel([
          ObjectStack<ItemId>(id: ids[0], count: 3),
          ObjectStack<ItemId>(id: ids[1], count: 4),
        ]),
      ),
    );
    await tester.pump();
    expect(dot, findsNothing);

    // a new item does, even alongside a grown stack
    await tester.pumpWidget(
      host(
        panel([
          ObjectStack<ItemId>(id: ids[0], count: 5),
          ObjectStack<ItemId>(id: ids[1], count: 4),
          ObjectStack<ItemId>(id: ids[2], count: 1),
        ]),
      ),
    );
    await tester.pump();
    expect(dot, findsOneWidget);
  }

  testWidgets('the encounter panel dots its Loot tab', (tester) async {
    await checkDot(
      tester,
      panel: (drops) => EncounterInfoPanel(
        drops: drops,
        lootLabel: 'Loot',
        emptyLootLabel: 'No loot this session',
        infoBody: const Text('info page'),
      ),
      haulTab: 'Loot',
      otherTab: 'Info',
    );
  });

  testWidgets('the crafting panel dots its Crafted tab', (tester) async {
    await checkDot(
      tester,
      panel: (items) => CraftingInfoPanel(
        items: items,
        recipeId: '',
        extraTab: const CraftingExtraTab(
          label: 'Extra',
          child: Text('extra page'),
        ),
      ),
      haulTab: 'Crafted',
      otherTab: 'Extra',
    );
  });
}

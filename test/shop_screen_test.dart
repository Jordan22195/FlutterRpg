import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/widgets/equipment_picker.dart';
import 'package:rpg/widgets/item_stack_tile.dart';
import 'package:provider/provider.dart';

import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/controllers/equipment_controller.dart';
import 'package:rpg/controllers/inventory_controller.dart';
import 'package:rpg/controllers/world_controller.dart';
import 'package:rpg/controllers/shop_controller.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/screens/shop_screen.dart';
import 'package:rpg/utilities/image_resolver.dart';
import 'package:rpg/data/skill_data.dart';

// Boots a real session, drops the player in the dev forest viewing the
// trading post, and renders the actual ShopScreen through the provider
// tree to verify buy/sell wiring end to end.
void main() {
  testWidgets('shop screen lists stock and trades with the player', (
    tester,
  ) async {
    final factory = GameSessionFactory();
    final catalogs = factory.catalog1();
    final save = factory.newGame(catalogs);
    final session = factory.create(
      save: save,
      catalogs: catalogs,
      vsync: const TestVSync(),
    );

    // icon resolvers so ItemStackTile/IconRenderer don't throw
    registerCatalogIconResolvers();
    EnumImageProviderLookup.register<SkillId>(SkillController.imageProviderFor);

    // give the player coins + a sellable stack and move them to the dev
    // forest, viewing the trading post
    save.inventoryData.itemMap[ItemId.COINS] = 10000;
    save.inventoryData.itemMap[ItemId.COPPER_ORE] = 5;
    save.playerData.currentZoneId = ZoneId.DEV_FOREST;
    save.playerData.currentEntityViewId = EntityId.TRADING_POST;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<WorldController>.value(
            value: session.worldController,
          ),
          ChangeNotifierProvider<ShopController>.value(
            value: session.shopController,
          ),
          ChangeNotifierProvider<InventoryController>.value(
            value: session.inventoryController,
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: ShopScreen())),
      ),
    );
    await tester.pump();

    // header renders
    expect(find.text('Trading Post'), findsOneWidget);

    // the buy-all toggle sits in the Buy / Sell banner beside the tabs,
    // not in the scrolling list
    final buyAllToggle = find.byKey(const ValueKey('shop-buy-all-toggle'));
    expect(buyAllToggle, findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('shop-list')),
        matching: buyAllToggle,
      ),
      findsNothing,
    );
    expect(
      find.ancestor(
        of: buyAllToggle,
        matching: find.ancestor(
          of: find.byKey(const ValueKey('shop-tabs')),
          matching: find.byType(Row),
        ),
      ),
      findsWidgets,
    );

    // the balance reads in its own chip
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('shop-coin-balance'))).data,
      '10000',
    );
    // the purse is a readout, not a coin stack
    expect(
      find.byWidgetPredicate((w) => w is ItemStackTile && w.id == ItemId.COINS),
      findsNothing,
    );

    // restock filled the shelf with 10 items (the lazy ListView only
    // builds the visible subset, so assert stock via the controller)
    expect(session.shopController.stock().length, 10);
    final buyButtons = find.textContaining(RegExp(r'^Buy \d'));
    expect(buyButtons, findsWidgets);

    final coinsBeforeBuy = session.shopController.playerCoins();

    // buy the first item; coins drop (player has plenty of coins so this should always work)
    await tester.ensureVisible(buyButtons.first);
    await tester.pumpAndSettle();
    await tester.tap(buyButtons.first);
    await tester.pump();
    expect(session.shopController.playerCoins(), lessThan(coinsBeforeBuy));

    await tester.tap(find.byKey(const ValueKey('shop-tab-sell')));
    await tester.pump();
    // the list may still be long; drag it up to reveal the sell rows
    final listView = find.byKey(const ValueKey('shop-list'));
    for (
      int i = 0;
      i < 6 && find.textContaining('Sell ').evaluate().isEmpty;
      i++
    ) {
      await tester.drag(listView, const Offset(0, -300));
      await tester.pump();
    }
    final sellButton = find.textContaining('Sell ');
    expect(sellButton, findsWidgets);

    final coinsBeforeSell = session.shopController.playerCoins();
    final oreBefore = save.inventoryData.itemMap[ItemId.COPPER_ORE] ?? 0;

    // Target the copper ore sell row explicitly instead of `.first`
    // to avoid flakiness when other inventory items have 0-value sell prices
    final copperOreText = find.text('Copper Ore');
    // the shorter coin header shows sell rows sooner, so scroll to this one
    await tester.scrollUntilVisible(
      copperOreText,
      300,
      scrollable: find.descendant(
        of: listView,
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();

    // Find the Card parent of copper ore by searching upward in the widget tree
    final copperOreCard = find.ancestor(
      of: copperOreText,
      matching: find.byType(Card),
    );

    expect(
      copperOreCard,
      findsOneWidget,
      reason: 'Copper ore should be in a Card widget',
    );

    // Find the sell button within that Card
    final copperOreSellButton = find.descendant(
      of: copperOreCard.first,
      matching: find.textContaining('Sell '),
    );

    expect(
      copperOreSellButton,
      findsWidgets,
      reason: 'Copper ore Card should have a Sell button',
    );

    await tester.tap(copperOreSellButton.first);
    await tester.pump();
    expect(session.shopController.playerCoins(), greaterThan(coinsBeforeSell));
    expect(save.inventoryData.itemMap[ItemId.COPPER_ORE] ?? 0, oreBefore - 1);

    session.dispose();
  });

  testWidgets('holding a buy button buys repeatedly until released', (
    tester,
  ) async {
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

    save.inventoryData.itemMap[ItemId.COINS] = 10000;
    save.playerData.currentZoneId = ZoneId.DEV_FOREST;
    save.playerData.currentEntityViewId = EntityId.TRADING_POST;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<WorldController>.value(
            value: session.worldController,
          ),
          ChangeNotifierProvider<ShopController>.value(
            value: session.shopController,
          ),
          ChangeNotifierProvider<InventoryController>.value(
            value: session.inventoryController,
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: ShopScreen())),
      ),
    );
    await tester.pump();

    // top up the held slot so the hold has something to repeat on: the
    // trading post's pieces come one to a slot, and a bought-out slot stays
    // put, sold out, rather than sliding the next one under the finger
    session.shopController.stock().first.count = 50;

    final buyButtons = find.textContaining(RegExp(r'^Buy \d'));
    await tester.ensureVisible(buyButtons.first);
    await tester.pumpAndSettle();

    final coinsBeforeHold = session.shopController.playerCoins();

    // hold past the long-press threshold, then keep pumping the repeat
    // interval while still down: each tick should buy again
    final gesture = await tester.startGesture(
      tester.getCenter(buyButtons.first),
    );
    await tester.pump(kLongPressTimeout + kPressTimeout);
    final coinsAfterFirstHit = session.shopController.playerCoins();
    expect(coinsAfterFirstHit, lessThan(coinsBeforeHold));

    await tester.pump(const Duration(milliseconds: 120));
    await tester.pump(const Duration(milliseconds: 120));
    final coinsAfterRepeats = session.shopController.playerCoins();
    expect(coinsAfterRepeats, lessThan(coinsAfterFirstHit));

    // releasing stops the repeat: coins stay put across further ticks
    await gesture.up();
    await tester.pump();
    final coinsAfterRelease = session.shopController.playerCoins();
    await tester.pump(const Duration(milliseconds: 500));
    expect(session.shopController.playerCoins(), coinsAfterRelease);

    session.dispose();
  });

  testWidgets('holding a buy button past one second speeds up the repeat', (
    tester,
  ) async {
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

    save.inventoryData.itemMap[ItemId.COINS] = 1000000;
    save.playerData.currentZoneId = ZoneId.DEV_FOREST;
    save.playerData.currentEntityViewId = EntityId.TRADING_POST;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<WorldController>.value(
            value: session.worldController,
          ),
          ChangeNotifierProvider<ShopController>.value(
            value: session.shopController,
          ),
          ChangeNotifierProvider<InventoryController>.value(
            value: session.inventoryController,
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: ShopScreen())),
      ),
    );
    await tester.pump();

    // top up the held slot so the fast phase isn't cut short by running
    // out of stock (a fresh restock only guarantees 1-10 units)
    final entry = session.shopController.stock().first;
    entry.count = 500;
    final price = session.shopController.buyPrice(entry.itemId);

    final buyButtons = find.textContaining(RegExp(r'^Buy \d'));
    await tester.ensureVisible(buyButtons.first);
    await tester.pumpAndSettle();

    int coins() => session.shopController.playerCoins();

    final gesture = await tester.startGesture(
      tester.getCenter(buyButtons.first),
    );

    // trips the long-press threshold: fires the first buy and starts the
    // normal 120ms-interval repeat
    await tester.pump(kLongPressTimeout + kPressTimeout);
    final coinsAfterFirstHit = coins();

    // stay well inside the first second, still on the normal interval
    await tester.pump(const Duration(milliseconds: 240));
    final boughtNormalPhase = (coinsAfterFirstHit - coins()) ~/ price;

    // cross the one-second mark, then measure a fresh window once the
    // fast interval has taken over
    await tester.pump(const Duration(milliseconds: 900));
    final coinsAtAccel = coins();
    await tester.pump(const Duration(milliseconds: 150));
    final boughtFastPhase = (coinsAtAccel - coins()) ~/ price;

    // the fast interval is 8x quicker (120ms -> 15ms), so even a shorter
    // window should buy several times as much
    expect(boughtFastPhase, greaterThan(boughtNormalPhase * 3));

    await gesture.up();
    session.dispose();
  });

  testWidgets('a bought-out slot stays, greyed, saying it is sold out', (
    tester,
  ) async {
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

    save.inventoryData.itemMap[ItemId.COINS] = 1000000;
    save.playerData.currentZoneId = ZoneId.DEV_FOREST;
    save.playerData.currentEntityViewId = EntityId.TRADING_POST;

    Future<void> pumpShop() async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<WorldController>.value(
              value: session.worldController,
            ),
            ChangeNotifierProvider<ShopController>.value(
              value: session.shopController,
            ),
            ChangeNotifierProvider<InventoryController>.value(
              value: session.inventoryController,
            ),
          ],
          child: const MaterialApp(home: Scaffold(body: ShopScreen())),
        ),
      );
      await tester.pump();
    }

    await pumpShop();
    final slots = session.shopController.stock().length;

    // buy the shelf's first slot out
    final entry = session.shopController.stock().first;
    while (entry.count > 0) {
      expect(session.shopController.buy(entry), isTrue);
    }
    await tester.pump();

    // the row is still there — the shelf is as long as it was — greyed,
    // with its price swapped for a disabled "Sold out"
    expect(session.shopController.stock().length, slots);
    final soldOut = find.text('Sold out');
    expect(soldOut, findsOneWidget);
    expect(
      find.ancestor(of: soldOut, matching: find.byType(Opacity)),
      findsWidgets,
    );

    // tapping it buys nothing
    final coins = session.shopController.playerCoins();
    await tester.tap(soldOut, warnIfMissed: false);
    await tester.pump();
    expect(session.shopController.playerCoins(), coins);

    session.dispose();
  });

  testWidgets('a held sell row stays put after its stack runs out', (
    tester,
  ) async {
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

    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    // a short stack to sell out, and the row that would slide under it
    save.inventoryData.itemMap[ItemId.COPPER_ORE] = 3;
    save.inventoryData.itemMap[ItemId.LOGS] = 50;
    save.playerData.currentZoneId = ZoneId.DEV_FOREST;
    save.playerData.currentEntityViewId = EntityId.TRADING_POST;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<WorldController>.value(
            value: session.worldController,
          ),
          ChangeNotifierProvider<ShopController>.value(
            value: session.shopController,
          ),
          ChangeNotifierProvider<InventoryController>.value(
            value: session.inventoryController,
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: ShopScreen())),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('shop-tab-sell')));
    await tester.pump();

    Finder rowOf(String name) =>
        find.ancestor(of: find.text(name), matching: find.byType(Card)).first;
    final copperRow = rowOf('Copper Ore');
    final sell = find.descendant(
      of: copperRow,
      matching: find.textContaining('Sell '),
    );
    await tester.ensureVisible(sell);
    await tester.pump();
    final rowTop = tester.getTopLeft(copperRow).dy;

    // hold well past three sales' worth of repeats
    final gesture = await tester.startGesture(tester.getCenter(sell));
    await tester.pump(kLongPressTimeout + kPressTimeout);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }

    // the ore is gone, but its row is still there, in its place, empty
    expect(save.inventoryData.itemMap[ItemId.COPPER_ORE] ?? 0, 0);
    expect(find.text('Copper Ore'), findsOneWidget);
    expect(tester.getTopLeft(rowOf('Copper Ore')).dy, rowTop);
    expect(
      find.descendant(
        of: rowOf('Copper Ore'),
        matching: find.text('None left'),
      ),
      findsOneWidget,
    );
    // and nothing slid under the finger: the logs were never touched
    expect(save.inventoryData.itemMap[ItemId.LOGS], 50);

    // letting go clears the empty row
    await gesture.up();
    await tester.pump();
    expect(find.text('Copper Ore'), findsNothing);
    expect(save.inventoryData.itemMap[ItemId.LOGS], 50);

    session.dispose();
  });

  testWidgets('the sell-all toggle sells a whole stack in one press', (
    tester,
  ) async {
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

    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    save.inventoryData.itemMap[ItemId.COINS] = 0;
    save.inventoryData.itemMap[ItemId.COPPER_ORE] = 5;
    save.inventoryData.itemMap[ItemId.LOGS] = 50;
    save.playerData.currentZoneId = ZoneId.DEV_FOREST;
    save.playerData.currentEntityViewId = EntityId.TRADING_POST;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<WorldController>.value(
            value: session.worldController,
          ),
          ChangeNotifierProvider<ShopController>.value(
            value: session.shopController,
          ),
          ChangeNotifierProvider<InventoryController>.value(
            value: session.inventoryController,
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: ShopScreen())),
      ),
    );
    await tester.pump();

    final price = session.shopController.sellPrice(ItemId.COPPER_ORE);
    await tester.tap(find.byKey(const ValueKey('shop-tab-sell')));
    await tester.pump();
    Finder rowOf(String name) =>
        find.ancestor(of: find.text(name), matching: find.byType(Card)).first;

    // off by default: a press sells one
    final toggle = find.byKey(const ValueKey('shop-sell-all-toggle'));
    expect(tester.widget<Switch>(toggle).value, isFalse);
    expect(
      find.descendant(
        of: rowOf('Copper Ore'),
        matching: find.text('Sell ${price}c'),
      ),
      findsOneWidget,
    );

    // on: the button prices the whole stack...
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pump();
    final sellAll = find.descendant(
      of: rowOf('Copper Ore'),
      matching: find.text('Sell all ${price * 5}c'),
    );
    expect(sellAll, findsOneWidget);

    // ...and one press sells all of it, and only it
    await tester.tap(sellAll);
    await tester.pump();
    expect(save.inventoryData.itemMap[ItemId.COPPER_ORE] ?? 0, 0);
    expect(save.inventoryData.itemMap[ItemId.COINS], price * 5);
    expect(save.inventoryData.itemMap[ItemId.LOGS], 50);

    session.dispose();
  });

  testWidgets('sell junk asks with the count and total, then sells it all', (
    tester,
  ) async {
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

    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    save.inventoryData.itemMap[ItemId.COINS] = 0;
    save.inventoryData.itemMap[ItemId.COPPER_ORE] = 5;
    save.inventoryData.itemMap[ItemId.OLD_BOOT] = 2;
    save.inventoryData.itemMap[ItemId.EGGSHELL_SHARDS] = 3;
    save.playerData.currentZoneId = ZoneId.DEV_FOREST;
    save.playerData.currentEntityViewId = EntityId.TRADING_POST;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<WorldController>.value(
            value: session.worldController,
          ),
          ChangeNotifierProvider<ShopController>.value(
            value: session.shopController,
          ),
          ChangeNotifierProvider<InventoryController>.value(
            value: session.inventoryController,
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: ShopScreen())),
      ),
    );
    await tester.pump();

    final button = find.byKey(const ValueKey('shop-sell-junk'));
    // the Buy tab has no junk button
    expect(button, findsNothing);
    await tester.tap(find.byKey(const ValueKey('shop-tab-sell')));
    await tester.pump();
    expect(button, findsOneWidget);
    expect(find.text('Sell junk (5)'), findsOneWidget);

    final controller = session.shopController;
    final coins =
        controller.sellPrice(ItemId.OLD_BOOT) * 2 +
        controller.sellPrice(ItemId.EGGSHELL_SHARDS) * 3;

    // cancelling sells nothing
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('shop-sell-junk-summary')))
          .data,
      'Sell 5 junk items for ${coins}c?',
    );
    await tester.tap(find.byKey(const ValueKey('shop-sell-junk-cancel')));
    await tester.pumpAndSettle();
    expect(save.inventoryData.itemMap[ItemId.OLD_BOOT], 2);
    expect(save.inventoryData.itemMap[ItemId.COINS], 0);

    // confirming sells every junk stack and only junk
    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('shop-sell-junk-confirm')));
    await tester.pumpAndSettle();
    expect(save.inventoryData.itemMap[ItemId.OLD_BOOT] ?? 0, 0);
    expect(save.inventoryData.itemMap[ItemId.EGGSHELL_SHARDS] ?? 0, 0);
    expect(save.inventoryData.itemMap[ItemId.COPPER_ORE], 5);
    expect(save.inventoryData.itemMap[ItemId.COINS], coins);

    // no junk left: the button is gone
    expect(button, findsNothing);

    session.dispose();
  });

  testWidgets('the buy-all toggle buys a whole slot in one press', (
    tester,
  ) async {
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

    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    save.inventoryData.itemMap[ItemId.COINS] = 10000000;
    save.playerData.currentZoneId = ZoneId.DEV_FOREST;
    save.playerData.currentEntityViewId = EntityId.TRADING_POST;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<WorldController>.value(
            value: session.worldController,
          ),
          ChangeNotifierProvider<ShopController>.value(
            value: session.shopController,
          ),
          ChangeNotifierProvider<InventoryController>.value(
            value: session.inventoryController,
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: ShopScreen())),
      ),
    );
    await tester.pump();

    final shop = session.shopController;
    final entry = shop.stock().first;
    final slot = entry.count;
    final price = shop.buyPrice(entry.itemId);
    final coins = shop.playerCoins();
    expect(slot, greaterThan(0));

    final toggle = find.byKey(const ValueKey('shop-buy-all-toggle'));
    expect(tester.widget<Switch>(toggle).value, isFalse);

    // on: the first row prices the whole slot, and one press buys it all
    await tester.tap(toggle);
    await tester.pump();
    final buyAll = find.text('Buy all ${price * slot}c').first;
    expect(buyAll, findsOneWidget);
    await tester.tap(buyAll);
    await tester.pump();

    expect(entry.count, 0);
    expect(shop.playerCoins(), coins - price * slot);

    session.dispose();
  });

  testWidgets('the search field filters the dev shop as you type', (
    tester,
  ) async {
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

    // no coins at all: the dev shop gives everything away
    save.inventoryData.itemMap.remove(ItemId.COINS);
    save.inventoryData.itemMap[ItemId.COPPER_ORE] = 5;
    save.inventoryData.itemMap[ItemId.LOGS] = 3;
    save.playerData.currentZoneId = ZoneId.DEV_FOREST;
    save.playerData.currentEntityViewId = EntityId.DEV_SHOP;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<WorldController>.value(
            value: session.worldController,
          ),
          ChangeNotifierProvider<ShopController>.value(
            value: session.shopController,
          ),
          ChangeNotifierProvider<InventoryController>.value(
            value: session.inventoryController,
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: ShopScreen())),
      ),
    );
    await tester.pump();

    final search = find.byKey(const ValueKey('shop-search'));
    final rows = find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Card),
    );

    // matching is by contained text, any case, narrowing on each keystroke
    final oreName = session.shopController.itemName(ItemId.COPPER_ORE);
    await tester.enterText(search, 'ppEr o');
    await tester.pump();
    final shownIds = tester
        .widgetList<ItemStackTile>(
          find.descendant(
            of: rows,
            matching: find.byWidgetPredicate((w) => w is ItemStackTile),
          ),
        )
        .map((t) => t.id)
        .toList();
    expect(shownIds, contains(ItemId.COPPER_ORE));
    expect(shownIds, isNot(contains(ItemId.LOGS)));
    for (final id in shownIds) {
      final name = session.shopController.itemName(id as ItemId);
      expect(name.toLowerCase(), contains('pper o'), reason: name);
    }

    // a free price reads 0 and buys with an empty purse
    final buy = find.descendant(
      of: find
          .ancestor(of: find.text(oreName), matching: find.byType(Card))
          .first,
      matching: find.text('Buy 0c'),
    );
    expect(buy, findsOneWidget);
    await tester.tap(buy);
    await tester.pump();
    expect(save.inventoryData.itemMap[ItemId.COPPER_ORE], 6);

    // nothing matches: both lists say so
    await tester.enterText(search, 'zzzz no such item');
    await tester.pump();
    expect(rows, findsNothing);
    expect(find.text('No matches.'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('shop-tab-sell')));
    await tester.pump();
    expect(find.text('No matches.'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('shop-tab-buy')));
    await tester.pump();

    // clearing the field brings every row back
    await tester.enterText(search, '');
    await tester.pump();
    expect(rows, findsWidgets);
    expect(find.text('No matches.'), findsNothing);

    session.dispose();
  });

  testWidgets('gear on either list wears the gear card, set against what is '
      'worn', (tester) async {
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

    save.inventoryData.itemMap[ItemId.COINS] = 1000000;
    save.playerData.currentZoneId = ZoneId.DEV_FOREST;
    save.playerData.currentEntityViewId = EntityId.TRADING_POST;

    // wear a helmet, so a helmet on the shelf has something to compare to
    final worn = ItemId.COPPER_HELMET.build() as EquipmentItem;
    save.inventoryData.equipment.add(worn);
    expect(session.equipmentController.equipItem(worn), isTrue);

    Future<void> pumpShop() async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<WorldController>.value(
              value: session.worldController,
            ),
            ChangeNotifierProvider<ShopController>.value(
              value: session.shopController,
            ),
            ChangeNotifierProvider<InventoryController>.value(
              value: session.inventoryController,
            ),
            ChangeNotifierProvider<EquipmentController>.value(
              value: session.equipmentController,
            ),
          ],
          child: const MaterialApp(home: Scaffold(body: ShopScreen())),
        ),
      );
      await tester.pump();
    }

    // stock the shelf with one helmet and one plain item, not due a restock
    final shop = save.worldData.zones[ZoneId.DEV_FOREST]!.permanentEntities
        .whereType<ShopEntity>()
        .firstWhere((s) => s.id == EntityId.TRADING_POST);
    shop.nextRestockAt = DateTime.now().add(const Duration(days: 1));
    shop.stock
      ..clear()
      ..add(ShopStockSlot(itemId: ItemId.IRON_HELMET, count: 2))
      ..add(ShopStockSlot(itemId: ItemId.LOGS, count: 5));
    await pumpShop();

    final cards = find.byType(EquipmentPickerCard);
    expect(cards, findsOneWidget);
    final card = tester.widget<EquipmentPickerCard>(cards);
    expect(card.item.id, ItemId.IRON_HELMET);
    expect(card.item.count, 2);
    // compared against the helmet being worn
    expect(card.baseline?.id, ItemId.COPPER_HELMET);
    // the buy button rides at the card's right edge, and still buys
    final buy = find.descendant(
      of: cards,
      matching: find.textContaining(RegExp(r'^Buy \d')),
    );
    expect(buy, findsOneWidget);
    final coins = session.shopController.playerCoins();
    await tester.tap(buy);
    await tester.pump();
    expect(session.shopController.playerCoins(), lessThan(coins));

    // the bought helmet sells from the gear card too
    await tester.tap(find.byKey(const ValueKey('shop-tab-sell')));
    await tester.pump();
    expect(find.byKey(const ValueKey('shop-sell-all-toggle')), findsOneWidget);
    expect(find.byKey(const ValueKey('shop-buy-all-toggle')), findsNothing);
    final sellCard = find.byWidgetPredicate(
      (w) => w is EquipmentPickerCard && w.item.id == ItemId.IRON_HELMET,
    );
    await tester.scrollUntilVisible(
      sellCard,
      300,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('shop-list')),
        matching: find.byType(Scrollable),
      ),
    );
    expect(
      find.descendant(of: sellCard, matching: find.textContaining('Sell ')),
      findsOneWidget,
    );

    session.dispose();
  });
}

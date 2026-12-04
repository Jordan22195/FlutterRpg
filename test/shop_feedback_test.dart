import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/controllers/inventory_controller.dart';
import 'package:rpg/controllers/shop_controller.dart';
import 'package:rpg/controllers/world_controller.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/screens/shop_screen.dart';
import 'package:rpg/services/shop_service.dart';
import 'package:rpg/utilities/image_resolver.dart';
import 'package:rpg/widgets/icon_renderer.dart';

Future<GameSession> _pump(WidgetTester tester, {required int coins}) async {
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
  save.inventoryData.itemMap[ItemId.COINS] = coins;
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
  return session;
}

void main() {
  testWidgets('a trade flashes the row it happened on, then settles', (
    tester,
  ) async {
    final session = await _pump(tester, coins: 10000);
    final name = session.shopController.itemName(
      session.shopController.stock().first.itemId,
    );
    final card = find.ancestor(
      of: find.text(name).first,
      matching: find.byKey(const ValueKey('shop-row-card')),
    );
    Color? color() => tester.widget<Card>(card).color;
    final rest = color();

    await tester.tap(find.text(name).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(color(), isNot(rest));

    await tester.pump(const Duration(milliseconds: 400));
    expect(color(), rest);
    session.dispose();
  });

  testWidgets('tapping the card, not just the label, buys; it confirms and '
      'the balance shows the change', (tester) async {
    final session = await _pump(tester, coins: 10000);
    final before = session.shopController.playerCoins();

    final name = session.shopController.itemName(
      session.shopController.stock().first.itemId,
    );
    // tap the item's name, nowhere near the button
    await tester.tap(find.text(name).first);
    await tester.pump();

    final spent = before - session.shopController.playerCoins();
    expect(spent, greaterThan(0));

    // the balance shows what it just lost, drawn with the coins asset
    expect(find.byKey(const ValueKey('shop-coin-delta')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('shop-coin-delta'))).data,
      '−${spent}c',
    );
    expect(
      find.byWidgetPredicate(
        (w) => w is IconRenderer<ItemId> && w.id == ItemId.COINS,
      ),
      findsOneWidget,
    );
    expect(find.byType(SnackBar), findsNothing);

    // the change fades on its own
    await tester.pump(const Duration(seconds: 2));
    expect(find.byKey(const ValueKey('shop-coin-delta')), findsNothing);
    await tester.pumpAndSettle(const Duration(seconds: 5));
    session.dispose();
  });

  testWidgets('a bought-out slot reads Sold out and ignores taps', (
    tester,
  ) async {
    final session = await _pump(tester, coins: 100000);
    final slot = session.shopController.stock().first;
    final name = session.shopController.itemName(slot.itemId);
    slot.count = 1;
    session.shopController.setSortMode(ShopSortMode.CATALOG);
    await tester.pump();

    await tester.tap(find.text(name).first);
    await tester.pump();
    expect(slot.count, 0);
    expect(find.text('Sold out'), findsWidgets);

    final coins = session.shopController.playerCoins();
    await tester.tap(find.text(name).first);
    await tester.pump();
    expect(session.shopController.playerCoins(), coins);
    await tester.pumpAndSettle(const Duration(seconds: 5));
    session.dispose();
  });
}

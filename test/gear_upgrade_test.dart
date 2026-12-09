import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/controllers/buff_controller.dart';
import 'package:rpg/controllers/encounter_controller.dart';
import 'package:rpg/controllers/equipment_controller.dart';
import 'package:rpg/controllers/inventory_controller.dart';
import 'package:rpg/controllers/potion_controller.dart';
import 'package:rpg/data/equipment_data.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/screens/gear_screen.dart';
import 'package:rpg/utilities/image_resolver.dart';
import 'package:rpg/widgets/equipment_picker.dart';

// A gear slot wears a dot when the bag holds something the player can wear
// there whose stats add up to more than what is in it.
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

  EquipmentData gear() => session.saveGameData.playerData.equipmentData;

  void setLevel(SkillId skill, int level) {
    final data = session.saveGameData.playerData.skillData[skill]!;
    data.xp = data.xpTable[level];
  }

  void bag(ItemId id) => session.inventoryService.addEquipment(
    session.saveGameData.inventoryData,
    id.build() as EquipmentItem,
  );

  void wear(ItemId id) =>
      session.equipmentService.equipItem(id.build() as EquipmentItem, gear());

  Future<void> pumpGear(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<InventoryController>.value(
            value: session.inventoryController,
          ),
          ChangeNotifierProvider<BuffController>.value(
            value: session.buffController,
          ),
          ChangeNotifierProvider<PotionController>.value(
            value: session.potionController,
          ),
          ChangeNotifierProvider<EquipmentController>.value(
            value: session.equipmentController,
          ),
          ChangeNotifierProvider<EncounterController>.value(
            value: session.encounterController,
          ),
        ],
        child: const MaterialApp(home: GearScreen()),
      ),
    );
    await tester.pump();
  }

  Finder dotOn(String slotKey) => find.descendant(
    of: find.byKey(ValueKey(slotKey)),
    matching: find.byKey(const ValueKey('upgrade-dot')),
  );

  group('the dot', () {
    testWidgets('a gear piece never held before lights its slot only', (
      tester,
    ) async {
      bag(ItemId.COPPER_HELMET);
      await pumpGear(tester);
      expect(dotOn('gear-slot-${ArmorSlots.HEAD.name}'), findsOneWidget);
      expect(dotOn('gear-slot-${ArmorSlots.CHEST.name}'), findsNothing);
    });

    testWidgets('a worse piece still counts when it is new', (tester) async {
      setLevel(SkillId.DEFENCE, 99);
      wear(ItemId.MITHRIL_HELMET);
      bag(ItemId.COPPER_HELMET);
      await pumpGear(tester);
      expect(dotOn('gear-slot-${ArmorSlots.HEAD.name}'), findsOneWidget);
    });

    testWidgets('a second copy of something already held does not', (
      tester,
    ) async {
      bag(ItemId.COPPER_HELMET);
      session.inventoryController.markGearSeen(ArmorSlots.HEAD.name);
      bag(ItemId.COPPER_HELMET);
      await pumpGear(tester);
      expect(dotOn('gear-slot-${ArmorSlots.HEAD.name}'), findsNothing);
    });

    testWidgets('a new rarity of something held counts', (tester) async {
      bag(ItemId.COPPER_HELMET);
      session.inventoryController.markGearSeen(ArmorSlots.HEAD.name);
      final better = ItemId.COPPER_HELMET.build() as EquipmentItem
        ..quality = Rarity.values.last;
      session.inventoryService.addEquipment(
        session.saveGameData.inventoryData,
        better,
      );
      await pumpGear(tester);
      expect(dotOn('gear-slot-${ArmorSlots.HEAD.name}'), findsOneWidget);
    });

    testWidgets('a piece the player cannot wear yet still lights it', (
      tester,
    ) async {
      bag(ItemId.MITHRIL_HELMET);
      await pumpGear(tester);
      expect(dotOn('gear-slot-${ArmorSlots.HEAD.name}'), findsOneWidget);
    });

    testWidgets('wrist and 2h weapon with a dagger worn', (tester) async {
      final dagger = ItemId.values.firstWhere((i) {
        final d = i.definition;
        return d is EquipmentItemDefinition &&
            d.armorSlot == ArmorSlots.WEAPON_1H;
      });
      wear(dagger);
      bag(ItemId.ROUGH_LEATHER_BRACERS);
      bag(ItemId.FROSTBITE_GREATSWORD);
      await pumpGear(tester);
      expect(dotOn('gear-slot-${ArmorSlots.WRIST.name}'), findsOneWidget);
      expect(dotOn('gear-slot-${ArmorSlots.WEAPON_1H.name}'), findsOneWidget);
    });

    testWidgets('tools get one too', (tester) async {
      bag(ItemId.STONE_AXE);
      await pumpGear(tester);
      expect(dotOn('gear-tool-${SkillId.WOODCUTTING.name}'), findsOneWidget);
      expect(dotOn('gear-tool-${SkillId.MINING.name}'), findsNothing);
    });

    testWidgets('opening the picker clears that slot only', (tester) async {
      bag(ItemId.COPPER_HELMET);
      bag(ItemId.STONE_AXE);
      await pumpGear(tester);
      await tester.tap(
        find.byKey(ValueKey('gear-slot-${ArmorSlots.HEAD.name}')),
      );
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(GearScreen))).maybePop();
      await tester.pumpAndSettle();
      expect(dotOn('gear-slot-${ArmorSlots.HEAD.name}'), findsNothing);
      expect(dotOn('gear-tool-${SkillId.WOODCUTTING.name}'), findsOneWidget);
    });

    test('the nav badge follows every tile, and clears with the last', () {
      final inv = session.inventoryController;
      bool any() => inv.hasNewGear();
      expect(any(), isFalse);
      bag(ItemId.COPPER_HELMET);
      bag(ItemId.STONE_AXE);
      expect(any(), isTrue);
      inv.markGearSeen(ArmorSlots.HEAD.name);
      expect(any(), isTrue);
      inv.markGearSeen('TOOL_${SkillId.WOODCUTTING.name}');
      expect(any(), isFalse);
    });

    test('the flags survive a save round trip', () {
      bag(ItemId.COPPER_HELMET);
      final json = session.saveGameData.inventoryData.toJson();
      expect(json['newGear'], isNotEmpty);
    });

    test(
      'a reload through create() keeps new pieces new and seen ones seen',
      () {
        bag(ItemId.COPPER_HELMET);
        bag(ItemId.STONE_AXE);
        session.inventoryController.markGearSeen(
          'TOOL_${SkillId.WOODCUTTING.name}',
        );
        final factory = GameSessionFactory();
        final decoded =
            jsonDecode(jsonEncode(session.saveGameData.toJson()))
                as Map<String, dynamic>;
        final reloaded = factory.create(
          save: SaveGameData.fromJson(decoded),
          catalogs: factory.catalog1(),
          vsync: const TestVSync(),
        );
        addTearDown(reloaded.dispose);
        final inv = reloaded.inventoryController;
        EquipmentItem held(ItemId id) => reloaded
            .saveGameData
            .inventoryData
            .equipment
            .firstWhere((e) => e.id == id);
        expect(
          inv.isNewGear(ArmorSlots.HEAD.name, held(ItemId.COPPER_HELMET)),
          isTrue,
        );
        expect(
          inv.isNewGear(
            'TOOL_${SkillId.WOODCUTTING.name}',
            held(ItemId.STONE_AXE),
          ),
          isFalse,
        );
        expect(inv.hasNewGear(tile: ArmorSlots.HEAD.name), isTrue);
      },
    );
  });

  group('the picker', () {
    // a seen iron helmet, then a new copper one: the bag order puts iron
    // first, item level too, so new-first is what moves copper up
    Future<void> openHeadPicker(WidgetTester tester) async {
      await pumpGear(tester);
      await tester.tap(
        find.byKey(ValueKey('gear-slot-${ArmorSlots.HEAD.name}')),
      );
      await tester.pumpAndSettle();
    }

    void bagSeenIronThenNewCopper() {
      bag(ItemId.IRON_HELMET);
      session.inventoryController.markGearSeen(ArmorSlots.HEAD.name);
      bag(ItemId.COPPER_HELMET);
    }

    List<ItemId> listed(WidgetTester tester) => [
      for (final card in tester.widgetList<EquipmentPickerCard>(
        find.byType(EquipmentPickerCard),
      ))
        if (!card.isEquipped) card.item.id,
    ];

    Finder dotOnCard(ItemId id) => find.descendant(
      of: find.byWidgetPredicate(
        (w) => w is EquipmentPickerCard && !w.isEquipped && w.item.id == id,
      ),
      matching: find.byKey(const ValueKey('new-item-dot')),
    );

    testWidgets('a new piece wears a dot and leads the list', (tester) async {
      bagSeenIronThenNewCopper();
      final bagOrder = [
        for (final item in session.inventoryController.getSlotItemList(
          ArmorSlots.HEAD,
        ))
          item.id,
      ];
      expect(
        bagOrder.indexOf(ItemId.IRON_HELMET),
        lessThan(bagOrder.indexOf(ItemId.COPPER_HELMET)),
      );

      await openHeadPicker(tester);
      expect(listed(tester).first, ItemId.COPPER_HELMET);
      expect(dotOnCard(ItemId.COPPER_HELMET), findsOneWidget);
      expect(dotOnCard(ItemId.IRON_HELMET), findsNothing);
    });

    testWidgets('a sort chip sorts normally, new or not', (tester) async {
      bagSeenIronThenNewCopper();
      await openHeadPicker(tester);
      await tester.tap(find.byKey(const ValueKey('equipment-sort-itemLevel')));
      await tester.pumpAndSettle();
      expect(listed(tester), [ItemId.IRON_HELMET, ItemId.COPPER_HELMET]);
      // the dot stays: it is the order that changes
      expect(dotOnCard(ItemId.COPPER_HELMET), findsOneWidget);

      // un-picking the chip goes back to the bag's order, not new-first
      await tester.tap(find.byKey(const ValueKey('equipment-sort-itemLevel')));
      await tester.pumpAndSettle();
      expect(listed(tester).first, ItemId.IRON_HELMET);
    });

    testWidgets('opening it marks the pieces seen for the next opening', (
      tester,
    ) async {
      bagSeenIronThenNewCopper();
      await openHeadPicker(tester);
      expect(dotOnCard(ItemId.COPPER_HELMET), findsOneWidget);
      Navigator.of(tester.element(find.byType(GearScreen))).maybePop();
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(ValueKey('gear-slot-${ArmorSlots.HEAD.name}')),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('new-item-dot')), findsNothing);
      expect(listed(tester).first, ItemId.IRON_HELMET);
    });

    testWidgets('tools list their new pieces first too', (tester) async {
      setLevel(SkillId.WOODCUTTING, 99);
      final axes = ItemId.values
          .where((id) {
            final d = id.definition;
            return d is EquipmentItemDefinition &&
                d.armorSlot == ArmorSlots.TOOL &&
                (id.build() as EquipmentItem).skillRequirement ==
                    SkillId.WOODCUTTING;
          })
          .take(2)
          .toList();
      expect(axes, hasLength(2));
      bag(axes[0]);
      session.inventoryController.markGearSeen(
        'TOOL_${SkillId.WOODCUTTING.name}',
      );
      bag(axes[1]);
      await pumpGear(tester);
      await tester.tap(
        find.byKey(ValueKey('gear-tool-${SkillId.WOODCUTTING.name}')),
      );
      await tester.pumpAndSettle();
      expect(listed(tester).first, axes[1]);
      expect(dotOnCard(axes[1]), findsOneWidget);
      expect(dotOnCard(axes[0]), findsNothing);
    });
  });

  group('the back swipe', () {
    Future<List<String>> pumpWithBack(WidgetTester tester) async {
      final calls = <String>[];
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<InventoryController>.value(
              value: session.inventoryController,
            ),
            ChangeNotifierProvider<BuffController>.value(
              value: session.buffController,
            ),
            ChangeNotifierProvider<PotionController>.value(
              value: session.potionController,
            ),
            ChangeNotifierProvider<EquipmentController>.value(
              value: session.equipmentController,
            ),
            ChangeNotifierProvider<EncounterController>.value(
              value: session.encounterController,
            ),
          ],
          child: MaterialApp(home: GearScreen(onBack: () => calls.add('back'))),
        ),
      );
      await tester.pump();
      return calls;
    }

    testWidgets('a swipe in from the left edge goes back', (tester) async {
      final calls = await pumpWithBack(tester);
      await tester.dragFrom(const Offset(5, 1200), const Offset(200, 0));
      await tester.pumpAndSettle();
      expect(calls, ['back']);
    });

    testWidgets('a swipe that starts mid-screen or runs left does not', (
      tester,
    ) async {
      final calls = await pumpWithBack(tester);
      await tester.dragFrom(const Offset(400, 1200), const Offset(200, 0));
      await tester.dragFrom(const Offset(5, 1200), const Offset(-5, 0));
      await tester.pumpAndSettle();
      expect(calls, isEmpty);
    });

    testWidgets('the edge strip leaves the slot taps alone', (tester) async {
      bag(ItemId.COPPER_HELMET);
      final calls = await pumpWithBack(tester);
      // inside the strip: the head tile starts 16 in from the edge
      final tile = tester.getRect(
        find.byKey(ValueKey('gear-slot-${ArmorSlots.HEAD.name}')),
      );
      expect(tile.left, lessThan(GearScreen.backSwipeEdge));
      await tester.tapAt(Offset(tile.left + 2, tile.center.dy));
      await tester.pumpAndSettle();
      expect(find.byType(EquipmentPickerCard), findsWidgets);
      expect(calls, isEmpty);
    });
  });
}

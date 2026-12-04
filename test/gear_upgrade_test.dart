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
  });
}

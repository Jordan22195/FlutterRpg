import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:rpg/catalogs/item_sets/item_sets.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/controllers/buff_controller.dart';
import 'package:rpg/controllers/equipment_controller.dart';
import 'package:rpg/controllers/inventory_controller.dart';
import 'package:rpg/data/equipment_data.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/utilities/image_resolver.dart';
import 'package:rpg/utilities/util.dart';
import 'package:rpg/widgets/equipment_info_dialog.dart';
import 'package:rpg/widgets/equipment_picker.dart';
import 'package:rpg/widgets/item_set_panel.dart';

// Equipment sets: a set's bonus is added to the gear stats only while every
// one of its pieces is worn.
void main() {
  group('the catalog', () {
    test('every set has two or more distinct equipment pieces and a bonus', () {
      final wrong = <String>[];
      for (final set in ItemSetId.values) {
        final def = set.definition;
        if (def.pieces.length < 2) wrong.add('${set.name} has < 2 pieces');
        if (def.pieces.toSet().length != def.pieces.length) {
          wrong.add('${set.name} lists a piece twice');
        }
        for (final piece in def.pieces) {
          final item = piece.definition;
          if (item is! EquipmentItemDefinition) {
            wrong.add('${set.name}: ${piece.name} is not equipment');
          } else if (item.armorSlot == ArmorSlots.TOOL) {
            // tools sit under a skill, not in the armour slots, so they
            // could never complete a set
            wrong.add('${set.name}: ${piece.name} is a tool');
          }
        }
        if (def.bonus.isEmpty || def.bonus.values.any((v) => v <= 0)) {
          wrong.add('${set.name} has no positive bonus');
        }
      }
      expect(wrong, isEmpty);
    });

    test('a piece is in at most one set', () {
      final owner = <ItemId, ItemSetId>{};
      for (final set in ItemSetId.values) {
        for (final piece in set.definition.pieces) {
          expect(owner[piece], isNull, reason: '${piece.name} in two sets');
          owner[piece] = set;
        }
      }
    });

    test('every set can be worn whole at once', () {
      for (final set in ItemSetId.values) {
        final slots = [
          for (final piece in set.definition.pieces)
            (piece.definition as EquipmentItemDefinition).armorSlot,
        ];
        int count(ArmorSlots s) => slots.where((x) => x == s).length;
        for (final slot in slots.toSet()) {
          // two rings fit, one of anything else
          final room = slot == ArmorSlots.FINGER ? 2 : 1;
          expect(count(slot), lessThanOrEqualTo(room), reason: set.name);
        }
        // a two-handed weapon takes both hands
        if (slots.contains(ArmorSlots.WEAPON_2H)) {
          expect(count(ArmorSlots.WEAPON_1H), 0, reason: set.name);
          expect(count(ArmorSlots.OFFHAND), 0, reason: set.name);
        }
      }
    });

    test('ItemSetId.of finds a piece\'s set, and null outside every set', () {
      expect(ItemSetId.of(ItemId.BASIC_FISHERS_HAT), ItemSetId.BASIC_FISHERS);
      expect(ItemSetId.of(ItemId.COPPER_HELMET), isNull);
    });
  });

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
  void wear(Iterable<ItemId> ids) {
    for (final id in ids) {
      session.equipmentService.equipItem(id.build() as EquipmentItem, gear());
    }
  }

  const set = ItemSetId.BASIC_FISHERS;
  final pieces = set.definition.pieces;

  // what the worn pieces give on their own, without any set bonus
  Map<SkillId, int> piecesAlone() {
    Map<SkillId, int> stats = {};
    for (final item in gear().armorEquipment.values) {
      if (item != null) stats = Util.addMap(stats, item.effectiveSkillBonus);
    }
    return stats;
  }

  group('the bonus', () {
    test('a partial set pays nothing', () {
      wear(pieces.take(pieces.length - 1));
      final service = session.equipmentService;
      expect(service.wornSetPieces(gear()), {set: pieces.length - 1});
      expect(service.completeSets(gear()), isEmpty);
      expect(service.setBonusTotals(gear()), isEmpty);
      expect(service.getStatTotals(gear()), piecesAlone());
    });

    test('the full set adds its bonus to the gear stats', () {
      wear(pieces);
      final service = session.equipmentService;
      expect(service.completeSets(gear()), [set]);
      expect(service.setBonusTotals(gear()), set.definition.bonus);
      expect(
        service.getStatTotals(gear()),
        Util.addMap(piecesAlone(), set.definition.bonus),
      );
      // and so the stats the game plays by
      final breakdown = session.equipmentController.getStatBreakdown();
      for (final MapEntry(key: skill, value: points)
          in set.definition.bonus.entries) {
        expect(
          breakdown.gear[skill],
          (piecesAlone()[skill] ?? 0) + points,
          reason: skill.name,
        );
      }
    });

    test('taking a piece off takes the bonus away', () {
      wear(pieces);
      final slot =
          (pieces.first.definition as EquipmentItemDefinition).armorSlot;
      gear().armorEquipment[slot] = null;
      expect(session.equipmentService.setBonusTotals(gear()), isEmpty);
    });
  });

  group('the UI', () {
    Widget providers(Widget child) => MultiProvider(
      providers: [
        ChangeNotifierProvider<InventoryController>.value(
          value: session.inventoryController,
        ),
        ChangeNotifierProvider<BuffController>.value(
          value: session.buffController,
        ),
        ChangeNotifierProvider<EquipmentController>.value(
          value: session.equipmentController,
        ),
      ],
      child: MaterialApp(home: Scaffold(body: child)),
    );

    Future<void> openInfo(WidgetTester tester, ItemId id) async {
      await tester.pumpWidget(
        providers(
          Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  showEquipmentInfoDialog(context, id.build() as EquipmentItem),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgets('a set piece\'s details list the set and what is worn', (
      tester,
    ) async {
      wear(pieces.take(3));
      await openInfo(tester, pieces.last);

      expect(find.byType(ItemSetPanel), findsOneWidget);
      expect(find.text('3/${pieces.length} worn'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('item-set-piece-worn')),
        findsNWidgets(3),
      );
      expect(find.text('Full set bonus'), findsOneWidget);
      for (final skill in set.definition.bonus.keys) {
        expect(
          find.byKey(ValueKey('item-set-bonus-${skill.name}')),
          findsOneWidget,
        );
      }
    });

    testWidgets('a complete set reads as active', (tester) async {
      wear(pieces);
      await openInfo(tester, pieces.first);
      expect(find.text('Set bonus active'), findsOneWidget);
    });

    testWidgets('a piece in no set shows no set panel', (tester) async {
      await openInfo(tester, ItemId.COPPER_HELMET);
      expect(find.byType(ItemSetPanel), findsNothing);
    });

    testWidgets('the picker card names the set', (tester) async {
      await tester.pumpWidget(
        providers(
          EquipmentPickerCard(
            item: pieces.first.build() as EquipmentItem,
            baseline: null,
          ),
        ),
      );
      final label = tester.widget<Text>(
        find.byKey(const ValueKey('equipment-card-set')),
      );
      expect(label.data, set.definition.name);
    });
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:rpg/catalogs/dungeons/dungeons.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/controllers/buff_controller.dart';
import 'package:rpg/controllers/equipment_controller.dart';
import 'package:rpg/controllers/inventory_controller.dart';
import 'package:rpg/data/equipment_data.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/utilities/image_resolver.dart';
import 'package:rpg/widgets/dungeon_banner.dart';
import 'package:rpg/widgets/equipment_info_dialog.dart';
import 'package:rpg/widgets/equipment_picker.dart';

// An equipment piece's details are set against the piece wearing it would
// take off: its own slot for armour, the weapon in hand for a weapon, the
// tool for its skill, the weaker ring for a ring.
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
  EquipmentItem piece(ItemId id) => id.build() as EquipmentItem;
  EquipmentItem wear(ItemId id) {
    final item = piece(id);
    session.equipmentService.equipItem(item, gear());
    return item;
  }

  group('what an item is measured against', () {
    test('armour: its own slot', () {
      final worn = wear(ItemId.COPPER_HELMET);
      expect(
        session.equipmentService.counterpartFor(
          piece(ItemId.IRON_HELMET),
          gear(),
        ),
        same(worn),
      );
      expect(
        session.equipmentService.counterpartFor(
          piece(ItemId.COPPER_CHESTPLATE),
          gear(),
        ),
        isNull,
      );
    });

    test('a weapon: whatever is in hand, one hand or two', () {
      final greatsword = wear(ItemId.COPPER_GREATSWORD);
      expect(
        session.equipmentService.counterpartFor(
          piece(ItemId.COPPER_DAGGER),
          gear(),
        ),
        same(greatsword),
      );
    });

    test('a tool: the tool for its skill', () {
      final axe = piece(ItemId.STONE_AXE);
      gear().equipedTools[SkillId.WOODCUTTING] = axe;
      expect(
        session.equipmentService.counterpartFor(piece(ItemId.IRON_AXE), gear()),
        same(axe),
      );
      expect(
        session.equipmentService.counterpartFor(
          piece(ItemId.STONE_PICKAXE),
          gear(),
        ),
        isNull,
      );
    });

    test('a ring: the weaker of two, and nothing while a finger is free', () {
      final service = session.equipmentService;
      final gold = piece(ItemId.TOPAZ_RING);
      final diamond = piece(ItemId.SAPPHIRE_RING);
      gear().armorEquipment[ArmorSlots.FINGER] = gold;
      expect(service.counterpartFor(piece(ItemId.RUBY_RING), gear()), isNull);

      gear().armorEquipment[ArmorSlots.FINGER_2] = diamond;
      final weaker = service.statTotal(gold) <= service.statTotal(diamond)
          ? gold
          : diamond;
      expect(
        service.counterpartFor(piece(ItemId.RUBY_RING), gear()),
        same(weaker),
      );
    });
  });

  group('the popup', () {
    Future<void> open(WidgetTester tester, EquipmentItem item) async {
      await tester.pumpWidget(
        MultiProvider(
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
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showEquipmentInfoDialog(context, item),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      // the sheet slides up from the bottom
      await tester.pumpAndSettle();
    }

    Iterable<EquipmentStatLine> rows(WidgetTester tester) => tester
        .widgetList<EquipmentStatRow>(find.byType(EquipmentStatRow))
        .map((row) => row.line);

    testWidgets('a better piece shows its gain on each stat', (tester) async {
      wear(ItemId.COPPER_HELMET);
      await open(tester, piece(ItemId.MITHRIL_HELMET));

      expect(
        rows(tester).any(
          (line) =>
              line.delta != null && line.delta!.startsWith('+') && line.gain,
        ),
        isTrue,
      );
      // the stats speak for themselves: no line naming what they are set
      // against, and no total
      expect(find.textContaining('Compared with'), findsNothing);
      expect(find.textContaining('Total'), findsNothing);
    });

    testWidgets('a worse piece reads as a loss', (tester) async {
      wear(ItemId.MITHRIL_HELMET);
      await open(tester, piece(ItemId.COPPER_HELMET));

      expect(
        rows(tester).any(
          (line) =>
              line.delta != null && line.delta!.startsWith('−') && !line.gain,
        ),
        isTrue,
      );
    });

    testWidgets('a stat it takes away shows the loss, not a zero', (
      tester,
    ) async {
      final worn = wear(ItemId.COPPER_HELMET);
      final taken = worn.effectiveSkillBonus.entries.firstWhere(
        (e) => e.value > 0,
      );
      // any piece measured against the worn helmet that lacks one of its
      // stats
      final other = ItemId.values
          .map((id) => id.build())
          .whereType<EquipmentItem>()
          .where(
            (p) =>
                session.equipmentService.counterpartFor(p, gear()) == worn &&
                (p.effectiveSkillBonus[taken.key] ?? 0) == 0,
          )
          .firstOrNull;
      expect(
        other,
        isNotNull,
        reason: "no piece drops a stat the worn one has",
      );
      await open(tester, other!);

      final row = find.byKey(ValueKey('stat-${taken.key.name}'));
      expect(row, findsOneWidget);
      final line = tester.widget<EquipmentStatRow>(row).line;
      expect(line.lost, isTrue);
      // the loss sits where the value would, and no bare 0 is drawn
      expect(
        find.descendant(of: row, matching: find.text('−${taken.value}')),
        findsOneWidget,
      );
      expect(find.descendant(of: row, matching: find.text('0')), findsNothing);
    });

    testWidgets('onyx shows its xp bonus, set against the onyx worn', (
      tester,
    ) async {
      wear(ItemId.ONYX_NECKLACE); // round necklace: +3%
      await open(tester, piece(ItemId.ONYX_RADIANT_NECKLACE)); // +34%

      final xp = tester
          .widget<EquipmentStatRow>(find.byKey(const ValueKey('stat-chip-xp')))
          .line;
      expect(xp.value, '+34% xp');
      expect(xp.delta, '+31%');
      expect(xp.gain, isTrue);
    });

    testWidgets('a stat gem shows no xp line', (tester) async {
      await open(tester, piece(ItemId.RUBY_RADIANT_RING));
      expect(find.byKey(const ValueKey('stat-chip-xp')), findsNothing);
    });

    testWidgets('the piece being worn shows no deltas', (tester) async {
      final worn = wear(ItemId.COPPER_HELMET);
      await open(tester, worn);

      expect(rows(tester).every((line) => line.delta == null), isTrue);
      expect(find.text('Equipped'), findsNothing);
    });

    testWidgets('item level shows its change against the worn piece', (
      tester,
    ) async {
      wear(ItemId.COPPER_HELMET);
      await open(tester, piece(ItemId.IRON_HELMET));
      final line = rows(tester).firstWhere(
        (l) => (l.key as ValueKey<String>).value == 'stat-chip-item-level',
      );
      expect(line.value, 'iLvl 3');
      expect(line.delta, '+2');
      expect(line.gain, isTrue);
    });

    testWidgets('over an empty slot every stat is a gain against zero', (
      tester,
    ) async {
      final helmet = piece(ItemId.COPPER_HELMET);
      await open(tester, helmet);
      final lines = rows(tester).toList();
      expect(lines, isNotEmpty);
      for (final line in lines) {
        expect(line.delta, isNotNull, reason: '${line.key} has no delta');
        expect(line.delta, startsWith('+'));
        expect(line.gain, isTrue);
      }
      // each stat's gain is the whole of it
      for (final e in helmet.effectiveSkillBonus.entries) {
        if (e.value == 0) continue;
        final line = lines.firstWhere(
          (l) => l.key == ValueKey('stat-${e.key.name}'),
        );
        expect(line.delta, '+${e.value}');
      }
      expect(find.text('vs. empty slot'), findsOneWidget);
      expect(find.text('Nothing equipped here'), findsNothing);
    });

    testWidgets('a weapon over an empty hand gains its damage and dps', (
      tester,
    ) async {
      final sword = piece(ItemId.COPPER_SWORD) as WeaponItem;
      await open(tester, sword);
      EquipmentStatLine line(String key) =>
          rows(tester).firstWhere((l) => l.key == ValueKey(key));
      expect(line('stat-chip-damage').delta, '+${formatDamage(sword.damage)}');
      expect(line('stat-chip-damage').gain, isTrue);
      expect(
        line('stat-chip-dps').delta,
        '+${formatDamage(sword.damagePerSecond)}',
      );
      expect(line('stat-chip-item-level').gain, isTrue);
      // an empty hand has no pace to beat
      expect(line('stat-chip-speed').delta, isNull);
    });

    testWidgets('a weapon lists its swing figures above its stats', (
      tester,
    ) async {
      wear(ItemId.COPPER_GREATSWORD);
      await open(tester, piece(ItemId.COPPER_DAGGER));

      final all = rows(tester).toList();
      final firstStat = all.indexWhere((line) => !line.weapon);
      final lastWeapon = all.lastIndexWhere((line) => line.weapon);
      expect(lastWeapon, greaterThanOrEqualTo(0));
      if (firstStat >= 0) expect(lastWeapon, lessThan(firstStat));
      expect(find.byKey(const ValueKey('stat-chip-dps')), findsOneWidget);
    });

    test(
      'lines run item level, damage, dps, swing, then atk def str spd stam rec',
      () {
        final sword = WeaponItem(
          id: ItemId.COPPER_GREATSWORD,
          enchantBonus: {
            SkillId.RECOVERY: 1,
            SkillId.STAMINA: 1,
            SkillId.SPEED: 1,
            SkillId.STRENGTH: 1,
            SkillId.DEFENCE: 1,
            SkillId.ATTACK: 1,
          },
        );
        expect(
          [
            for (final line in equipmentStatLines(sword, null))
              (line.key as ValueKey<String>).value,
          ],
          [
            'stat-chip-item-level',
            'stat-chip-damage',
            'stat-chip-dps',
            'stat-chip-speed',
            'stat-ATTACK',
            'stat-DEFENCE',
            'stat-STRENGTH',
            'stat-SPEED',
            'stat-STAMINA',
            'stat-RECOVERY',
          ],
        );
      },
    );

    testWidgets('the header names the slot, one hand, two or off-hand', (
      tester,
    ) async {
      for (final (id, label) in [
        (ItemId.COPPER_SWORD, 'One-handed weapon'),
        (ItemId.COPPER_GREATSWORD, 'Two-handed weapon'),
        (ItemId.COPPER_SHIELD, 'Off-hand'),
        (ItemId.COPPER_HELMET, 'Head'),
      ]) {
        await open(tester, piece(id));
        expect(
          tester
              .widget<Text>(find.byKey(const ValueKey('equipment-slot')))
              .data,
          label,
        );
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
      }
    });

    testWidgets('the detail shows no coin value', (tester) async {
      await open(tester, piece(ItemId.COPPER_HELMET));
      expect(find.byKey(const ValueKey('equipment-value')), findsNothing);
      expect(find.text('Sells for'), findsNothing);
    });

    testWidgets('the dev tools start folded away', (tester) async {
      await open(tester, piece(ItemId.COPPER_HELMET));
      expect(find.text('Dev: rarity'), findsNothing);
      await tester.ensureVisible(find.text('Dev tools'));
      await tester.tap(find.text('Dev tools'));
      await tester.pumpAndSettle();
      expect(find.text('Dev: rarity'), findsOneWidget);
    });
  });
  testWidgets('a dungeon\'s collection log sets each unique against the '
      'piece it would replace', (tester) async {
    final dungeon = DungeonId.WOLF_DEN;
    final unique = dungeon.definition.uniques.first;
    final slot = piece(unique).armorSlot;
    // something worn where the unique would go
    final worn = wear(
      ItemId.values.firstWhere(
        (id) =>
            id != unique &&
            id.build() is EquipmentItem &&
            piece(id).armorSlot == slot,
      ),
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<EquipmentController>.value(
        value: session.equipmentController,
        child: MaterialApp(
          home: Scaffold(
            body: DungeonUniquesList(
              name: 'Wolf Den',
              dungeonId: dungeon,
              uniques: [unique],
              obtainedRarities: (_) => null,
            ),
          ),
        ),
      ),
    );
    final card = tester.widget<EquipmentPickerCard>(
      find.byType(EquipmentPickerCard),
    );
    expect(card.item.id, unique);
    expect(card.baseline, same(worn));
  });

  testWidgets('the picker sets each piece against zero over an empty slot', (
    tester,
  ) async {
    final helmet = piece(ItemId.COPPER_HELMET);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => EquipmentPicker.show(
                context,
                title: 'Change head',
                slotLabel: 'Head',
                equipped: null,
                available: [helmet],
                onEquip: (_) {},
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final card = find.byType(EquipmentPickerCard);
    expect(card, findsOneWidget);
    for (final e in helmet.effectiveSkillBonus.entries) {
      if (e.value == 0) continue;
      expect(
        find.descendant(of: card, matching: find.text('+${e.value}')),
        findsWidgets,
        reason: '${e.key.name} shows no gain',
      );
    }
    expect(
      find.descendant(
        of: card,
        matching: find.text('+${formatItemLevel(helmet.itemLevel)}'),
      ),
      findsWidgets,
    );
  });
}

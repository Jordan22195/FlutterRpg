import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:rpg/catalogs/enchantments/enchantments.dart';
import 'package:rpg/catalogs/recipes/recipes.dart';
import 'package:rpg/catalogs/save_template.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/controllers/save_slot_controller.dart';
import 'package:rpg/data/equipment_data.dart';
import 'package:rpg/data/inventory_data.dart';
import 'package:rpg/data/skill_category.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/main.dart';
import 'package:rpg/screens/main_shell.dart';
import 'package:rpg/services/file_manager_service.dart';
import 'package:rpg/services/node_service.dart';
import 'package:rpg/services/path_discovery_service.dart';
import 'package:rpg/systems/save_template_builder.dart';

import 'support/memory_save_store.dart';

final _skills = kSkillsByCategory.values.expand((s) => s).toList();

/// A save from [template], loaded the way the app loads one.
GameSession _load(SaveTemplate template) {
  final built = SaveTemplateBuilder().build(template, slotId: 'slot_9');
  final raw = jsonDecode(jsonEncode(built.toJson())) as Map<String, dynamic>;
  final factory = GameSessionFactory();
  return factory.create(
    save: SaveGameData.fromJson(raw),
    catalogs: factory.catalog1(),
    vsync: const TestVSync(),
  );
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  test('there is one template per level range', () {
    expect(SaveTemplate.values.map((t) => t.level), [1, 20, 40, 60, 80, 99]);
  });

  for (final t in SaveTemplate.values) {
    group(t.label, () {
      late GameSession session;
      late SaveGameData save;

      setUp(() {
        session = _load(t);
        save = session.saveGameData;
      });
      tearDown(() => session.dispose());

      test('every skill stands at its level', () {
        for (final skill in _skills) {
          final floor = skill == SkillId.HITPOINTS && t.level < 10;
          expect(
            session.skillService.getLevel(save.playerData.skillData[skill]!),
            floor ? 10 : t.level,
            reason: skill.name,
          );
        }
        expect(save.playerData.newUnlocks, isEmpty);
      });

      test('its gear fills every slot and can be worn', () {
        final gear = save.playerData.equipmentData;
        final worn = session.equipmentService.equippedItems(gear);
        expect(worn.map((e) => e.id).toSet(), t.worn.toSet());

        final levels = {for (final s in _skills) s: t.level};
        for (final item in [...worn, ...save.inventoryData.equipment]) {
          expect(
            session.equipmentService.meetsRequirement(item, levels),
            isTrue,
            reason: item.id.name,
          );
        }
        for (final slot in ArmorSlots.values) {
          if (slot == ArmorSlots.TOOL || slot == ArmorSlots.WEAPON_2H) continue;
          final jewellery =
              slot.itemSlot == ArmorSlots.FINGER || slot == ArmorSlots.NECK;
          // jewellery starts past level 1's means
          if (jewellery && t.level == 1) continue;
          expect(gear.armorEquipment[slot], isNotNull, reason: slot.name);
        }
        for (final skill in InventoryData.toolSkills) {
          expect(gear.equipedTools[skill], isNotNull, reason: skill.name);
        }
        expect(save.inventoryData.newGear, isEmpty);
      });

      test('its food, potions and materials suit its level', () {
        final recipes = RecipeCatalog();
        final known = [
          for (final s in SkillId.values)
            for (final r in recipes.recipesForSkill(s))
              if (r.levelRequirement <= t.level) r,
        ];
        final makes = {
          for (final r in known)
            for (final o in r.output) o.id,
        };
        final uses = {
          for (final r in known) ...r.inputs.keys,
          for (final r in EnchantmentCatalog().recipes)
            if (r.levelRequirement <= t.level) ...r.inputs.keys,
        };
        expect(makes, containsAll([t.food, ...t.potions]));
        // a hide is tanned a level before the first thing sewn from it
        expect({...uses, ...makes}, containsAll(t.materials));

        // and there is something to craft in every crafting skill
        final bag = save.inventoryData.itemMap;
        for (final skill in kSkillsByCategory[SkillCategory.crafting]!) {
          if (skill == SkillId.ENCHANTING) continue;
          expect(
            known.any(
              (r) =>
                  r.skill == skill &&
                  r.inputs.entries.every((i) => (bag[i.key] ?? 0) >= i.value),
            ),
            isTrue,
            reason: skill.name,
          );
        }
        expect(
          EnchantmentCatalog().recipes.any(
            (r) =>
                r.levelRequirement <= t.level &&
                r.inputs.entries.every((i) => (bag[i.key] ?? 0) >= i.value),
          ),
          isTrue,
        );
        expect(save.playerData.equipmentData.equipedFood, t.food);
        expect(bag[t.food], SaveTemplate.foodCount);
      });

      test('it stands somewhere it could have walked to', () {
        final world = save.worldData;
        expect(save.playerData.currentZoneId, t.zone);
        expect(world.knownZones, contains(t.zone));
        for (final (a, b) in world.discoveredRoads) {
          bool earned(ZoneId from, ZoneId to) =>
              ZoneTravelGraph.discoveryLevelOf(from, to) <= t.level &&
              (PathDiscoveryService.usesSignpost(from) ||
                  PathDiscoveryService.percentExplored(from, world) >=
                      PathDiscoveryService.percentToOpen(from, to));
          expect(earned(a, b) || earned(b, a), isTrue, reason: '$a-$b');
        }
        expect(
          NodeService.zonePercent(world.zones[t.zone]!),
          greaterThanOrEqualTo(t.zoneExplored),
        );
        for (final z in world.dungeonKeys) {
          expect(world.knownZones, contains(z));
        }
      });

      test('it starts rested', () {
        final player = save.playerData;
        final service = session.playerDataService;
        expect(player.hitpoints, service.maxHitpoints(player));
        expect(player.stamina, service.getMaxStamina(player));
      });
    });
  }

  testWidgets('picking a template opens a new save, and leaves the running '
      'one as it was', (tester) async {
    tester.view.physicalSize = const Size(375, 1600) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final files = FileManagerService(store: MemorySaveStore());
    final index = await files.loadIndex();
    await tester.pumpWidget(
      MyApp(
        rawSave: await files.loadSlot(index.activeSlotId),
        fileManagerService: files,
        saveSlots: index,
      ),
    );
    await _settle(tester);
    GameSession live() =>
        tester.element(find.byType(MainShell)).read<GameSession>();
    final attack = live().saveGameData.playerData.skillData[SkillId.ATTACK]!;
    attack.xp = attack.xpTable[7];
    live().saveGameData.debugSettings.maxSkillLevel = 10;

    await tester.tap(find.bySemanticsLabel('Settings'));
    await _settle(tester);
    // the list of saves holds no templates
    expect(find.text('Level 60'), findsNothing);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('settings-new-from-template')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const ValueKey('settings-new-from-template')));
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('settings-template-LEVEL_60')));
    await _settle(tester);

    final made = live();
    expect(made.saveGameData.slotId, 'slot_2');
    expect(made.playerDataController.getSkillLevel(SkillId.MINING), 60);
    expect(made.saveGameData.debugSettings.maxSkillLevel, isNull);
    // a save that starts at its levels did not just gain them
    expect(made.saveGameData.playerData.newUnlocks, isEmpty);

    final slots = tester
        .element(find.byType(MainShell))
        .read<SaveSlotController>();
    expect(slots.slots.map((s) => s.name), ['Save 1', 'Level 60']);
    expect(slots.activeSlotId, 'slot_2');

    final left = SaveGameData.fromJson(await files.loadSlot('slot_1'));
    expect(left.playerData.skillData[SkillId.ATTACK]!.xp, attack.xp);
  });
}

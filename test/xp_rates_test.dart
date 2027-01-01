import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/enchantments/enchantments.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/recipes/recipes.dart';
import 'package:rpg/data/action_result.dart';
import 'package:rpg/data/player_data.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/data/xp_tuning.dart';
import 'package:rpg/services/buff_service.dart';
import 'package:rpg/services/enchanting_service.dart';
import 'package:rpg/services/equipment_service.dart';
import 'package:rpg/services/inventory_service.dart';
import 'package:rpg/services/player_data_service.dart';
import 'package:rpg/services/skill_service.dart';
import 'package:rpg/systems/enchanting_system.dart';
import 'support/pacing_model.dart';

/// Each skill's rate is the one lever on its pace: it has to scale what the
/// skill is really paid, live and offline, and what the screens quote, and
/// leave every other skill alone.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late PacingModel model;
  setUp(() => model = PacingModel());
  tearDown(() {
    debugXpRates = {};
    model.dispose();
  });

  /// Runs [body] at [skill]'s rate times [by].
  T scaled<T>(SkillId skill, double by, T Function() body) {
    debugXpRates = {skill: (xpRates[skill] ?? 1) * by};
    try {
      return body();
    } finally {
      debugXpRates = {};
    }
  }

  /// One batch (or live action) of [actions] at [id], from a fresh pool.
  EncounterActionResult act(
    EntityId id,
    Stance stance, {
    required bool offline,
    int actions = 200,
  }) {
    final session = model.session;
    final save = model.save;
    final entity = id.build() as EncounterEntity..count = 1000000;
    session.encounterService.setEncounterEntity(save.encounterData, entity);
    session.playerDataService.setStance(stance, save.playerData);
    final system = session.encounterSystem;
    final count = offline ? actions : 1;
    return switch (entity.entityType) {
      SkillId.FISHING => system.executeFishingAction(
        playerState: save.playerData,
        encounter: save.encounterData,
        world: save.worldData,
        playerInventory: save.inventoryData,
        actionCount: count,
        offline: offline,
      ),
      SkillId.HERBALISM => system.executeHerbalismAction(
        playerState: save.playerData,
        encounter: save.encounterData,
        worldState: save.worldData,
        playerInventory: save.inventoryData,
        actionCount: count,
        offline: offline,
      ),
      _ => system.executePlayerAction(
        playerState: save.playerData,
        encounter: save.encounterData,
        worldState: save.worldData,
        playerInventory: save.inventoryData,
        actionCount: count,
        offline: offline,
        at: save.playerData.lastActionTime,
        span: Duration(seconds: actions * 3),
      ),
    };
  }

  /// Live actions until one pays.
  EncounterActionResult live(EntityId id, Stance stance) {
    for (var i = 0; i < 500; i++) {
      final r = act(id, stance, offline: false);
      if ((r.xp.values.fold(0.0, (a, b) => a + b)) > 0) return r;
    }
    fail('nothing landed on ${id.name}');
  }

  test('every skill that trains has a rate', () {
    final rated = xpRates.keys.toSet();
    for (final r in RecipeCatalog().recipes) {
      expect(rated, contains(r.skill), reason: r.id);
    }
    for (final id in EntityId.values) {
      final def = id.definition;
      if (def is EncounterEntityDefinition && def.entityType != SkillId.NULL) {
        expect(rated, contains(def.entityType), reason: id.name);
      }
    }
    expect(xpRates.values.every((r) => r > 0), isTrue);
  });

  for (final offline in [false, true]) {
    final how = offline ? 'offline' : 'live';

    for (final (skill, id) in [
      (SkillId.WOODCUTTING, EntityId.OAK_TREE),
      (SkillId.MINING, EntityId.IRON),
    ]) {
      test('$how, ${skill.name} pays its rate a point of damage', () {
        model.setPeer(40);
        final perDamage =
            (id.definition as EncounterEntityDefinition).xpPerHp;
        final r = scaled(
          skill,
          3,
          () => offline
              ? act(id, Stance.fast, offline: true)
              : live(id, Stance.fast),
        );
        // a batch pays on fractional damage, a hitpoint or so apart
        expect(
          r.xp[skill],
          closeTo(
            r.damageDone * perDamage * xpRates[skill]! * 3,
            offline ? perDamage * 3 * 15 : 1e-6,
          ),
        );
      });
    }

    for (final (skill, id) in [
      (SkillId.FISHING, EntityId.RIVER),
      (SkillId.HERBALISM, EntityId.REEDMINT),
    ]) {
      test('$how, ${skill.name} pays its rate on what was gathered', () {
        model.setPeer(40);
        final r = scaled(
          skill,
          3,
          () => offline
              ? act(id, Stance.fast, offline: true)
              : live(id, Stance.fast),
        );
        final base = r.items.fold(
          0.0,
          (s, i) => s + i.id.definition.xpValue * i.count,
        );
        expect(base, greaterThan(0));
        expect(r.xp[skill], closeTo(base * xpRates[skill]! * 3, 1e-6));
      });
    }

    test('$how, each combat skill answers only to its own rate', () {
      model.setPeer(40);
      for (final turned in [
        SkillId.ATTACK,
        SkillId.DEFENCE,
        SkillId.HITPOINTS,
      ]) {
        final r = scaled(
          turned,
          5,
          () => offline
              ? act(EntityId.ZOMBIE, Stance.fast, offline: true)
              : live(EntityId.ZOMBIE, Stance.fast),
        );
        double want(SkillId s) => xpRates[s]! * (s == turned ? 5 : 1);
        // every one is paid on the same damage, so they stand in proportion
        final damage = r.xp[SkillId.HITPOINTS]! / want(SkillId.HITPOINTS);
        expect(damage, greaterThan(0));
        expect(
          r.xp[SkillId.ATTACK],
          closeTo(damage / 2 * want(SkillId.ATTACK), 1e-6),
        );
        expect(
          r.xp[SkillId.DEFENCE],
          closeTo(damage / 2 * want(SkillId.DEFENCE), 1e-6),
        );
      }
    });
  }

  test('a recipe quotes and pays its skill rate', () {
    for (final r in RecipeCatalog().recipes) {
      expect(
        scaled(r.skill, 4, () => r.xp),
        closeTo(r.baseXp * xpRates[r.skill]! * 4, 1e-6),
        reason: r.id,
      );
    }
    final enchant = EnchantmentCatalog().recipes.first;
    expect(
      scaled(SkillId.ENCHANTING, 4, () => enchant.xp),
      closeTo(enchant.baseXp * xpRates[SkillId.ENCHANTING]! * 4, 1e-6),
    );
  });

  test('disenchanting pays the Enchanting rate', () {
    final equipment = EquipmentService();
    final system = EnchantingSystem(
      enchantingService: EnchantingService(),
      inventoryService: InventoryService(),
      playerDataService: PlayerDataService(
        buffService: BuffService(),
        equpmentService: equipment,
        skillService: SkillService(),
      ),
      equipmentService: equipment,
      enchantmentCatalog: EnchantmentCatalog(),
    );
    final save = model.save;
    double paid(double by) => scaled(SkillId.ENCHANTING, by, () {
      final piece = ItemId.COPPER_HELMET.build() as EquipmentItem;
      save.inventoryData.equipment.add(piece);
      final result = system.disenchant(
        piece.instanceId,
        save.playerData,
        save.inventoryData,
      );
      return result.xp[SkillId.ENCHANTING]!;
    });
    final one = paid(1);
    expect(one, greaterThan(0));
    expect(paid(3), closeTo(one * 3, 1e-6));
  });

  // the model quotes the same numbers the screens do; the core skills are
  // the boost bar's, which it works out for itself
  for (final (skill, clock) in [
    for (final s in xpRates.keys)
      if (s != SkillId.STAMINA &&
          s != SkillId.SPEED &&
          s != SkillId.STRENGTH &&
          s != SkillId.RECOVERY)
        (s, Clock.actionOnly),
  ]) {
    test('doubling ${skill.name} halves its hours', () {
      model.setPeer(40);
      final before = model.rate(skill, clock)!.xpPerHour;
      final fresh = PacingModel()..setPeer(40);
      final after = scaled(skill, 2, () => fresh.rate(skill, clock)!.xpPerHour);
      fresh.dispose();
      expect(after, closeTo(before * 2, before * 1e-6));
    });
  }

  test('the core skills are paid their rates over a settle', () {
    Map<SkillId, double> settle(double by) {
      final m = PacingModel()..setPeer(40);
      final save = m.save;
      final player = save.playerData;
      debugXpRates = {SkillId.RECOVERY: xpRates[SkillId.RECOVERY]! * by};
      final tree = EntityId.TREE.build() as EncounterEntity..count = 1000000;
      save.worldData.zones[player.currentZoneId]!.discoveredEntities.add(tree);
      player.currentEntityViewId = EntityId.TREE;
      m.session.encounterController.startEncounterActionFor(tree);
      player.stamina = 0;
      final before = player.skillData[SkillId.RECOVERY]!.xp;
      final now = DateTime.now();
      player.lastActionTime = now.subtract(const Duration(seconds: 20));
      m.session.offlineProgressSystem.settle(
        player,
        save.actionTimingData,
        now: now,
      );
      m.session.actionTimingController.stop();
      final gained = player.skillData[SkillId.RECOVERY]!.xp - before;
      m.dispose();
      debugXpRates = {};
      return {SkillId.RECOVERY: gained};
    }

    final one = settle(1)[SkillId.RECOVERY]!;
    final two = settle(2)[SkillId.RECOVERY]!;
    expect(one, greaterThan(0));
    expect(two, closeTo(one * 2, one * 0.05));
  });
}

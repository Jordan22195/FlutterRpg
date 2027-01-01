import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/enchantments/enchantments.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/recipes/recipes.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/controllers/action_timing_controller.dart';
import 'package:rpg/data/combat_tuning.dart';
import 'package:rpg/data/entity_details.dart';
import 'package:rpg/data/player_data.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/data/swing_profile.dart';
import 'package:rpg/data/xp_tuning.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/services/enchanting_service.dart';
import 'package:rpg/services/node_service.dart';

/// How fast every skill can level, worked out from the game's own numbers.
///
/// The player modelled is a "peer": every skill stands at the level being
/// asked about, wearing a full common smithed set, sword and shield (or
/// two-hander) and tool of the best metal that level can wear. Gathering is
/// done in a skilling set, [skillingSet] saying which: the four gathering
/// skills are paced in the previous tier's. No potions, fires, uniques,
/// enchants, jewellery or held boost. Rates are what the loop pays left
/// running.
///
/// Two answers for everything that is gathered or fought:
///  - [stocked]: the pools never run dry. A pool banks 8 hours of regrowth,
///    so this is what play after some time elsewhere feels like.
///  - otherwise sustained: every node reachable is fully explored, and the
///    player works one zone round the clock, held to what it regrows.
class PacingModel {
  PacingModel() {
    final factory = GameSessionFactory();
    final catalogs = factory.catalog1();
    save = factory.newGame(catalogs);
    session = factory.create(
      save: save,
      catalogs: catalogs,
      vsync: const TestVSync(),
    );
  }

  late final GameSession session;
  late final SaveGameData save;
  final NodeService _nodes = NodeService();
  final EnchantingService _enchanting = EnchantingService();

  static const devZones = {
    ZoneId.NULL,
    ZoneId.DEV_FOREST,
    ZoneId.DEV_DUNGEON_TESTING,
  };

  /// The metal a level wears, by its item-name prefix.
  static const metals = [
    (1, 'COPPER'),
    (20, 'IRON'),
    (40, 'STEEL'),
    (60, 'MITHRIL'),
    (70, 'ADAMANT'),
    (80, 'RUNE'),
    (90, 'DRAGON'),
  ];

  static const _tools = {
    SkillId.WOODCUTTING: 'AXE',
    SkillId.MINING: 'PICKAXE',
    SkillId.FISHING: 'FISHING_ROD',
    SkillId.HERBALISM: 'SICKLE',
    SkillId.EXPLORATION: 'COMPASS',
  };

  static const _armour = [
    'HELMET',
    'PAULDRONS',
    'CHESTPLATE',
    'BELT',
    'BRACERS',
    'LEGS',
    'BOOTS',
    'GLOVES',
  ];

  static const gathering = {
    SkillId.WOODCUTTING,
    SkillId.MINING,
    SkillId.FISHING,
    SkillId.HERBALISM,
  };
  static const combat = {SkillId.ATTACK, SkillId.DEFENCE, SkillId.HITPOINTS};

  int _level = 0;

  /// The skilling set worn to gather.
  SkillingSet get skillingSet => _skillingSet;
  SkillingSet _skillingSet = SkillingSet.previous;
  set skillingSet(SkillingSet value) {
    if (value == _skillingSet) return;
    _skillingSet = value;
    _workMemo.clear();
    _costMemo.clear();
  }

  /// Puts on [skill]'s [skillingSet] for this level, each piece as it is
  /// built, with no secondaries rolled; nothing when there is no such tier.
  void wearSkillingSet(SkillId skill) {
    final open = [
      for (final t in SkillingGearTier.values)
        if (t.skillLevelRequirement <= _level) t,
    ];
    final tier = switch (_skillingSet) {
      SkillingSet.none => null,
      SkillingSet.previous => open.length < 2 ? null : open[open.length - 2],
      SkillingSet.full => open.last,
    };
    if (tier == null) return;
    for (final id in _setPieces[(skill, tier)] ?? const <ItemId>[]) {
      session.equipmentService.equipItem(
        EquipmentItem(id: id),
        save.playerData.equipmentData,
      );
    }
  }

  static final Map<(SkillId, SkillingGearTier), List<ItemId>> _setPieces = () {
    final out = <(SkillId, SkillingGearTier), List<ItemId>>{};
    for (final id in ItemId.values) {
      final def = id.definition;
      if (def is SkillingGearDefinition) {
        (out[(def.skill, def.tier)] ??= []).add(id);
      }
    }
    return out;
  }();

  String metalAt(int level) => metals.lastWhere((m) => m.$1 <= level).$2;

  /// Puts every skill at [level] (Speed at [speed] when given) in its gear.
  void setPeer(int level, {int? speed}) {
    _level = level;
    final player = save.playerData;
    for (final data in player.skillData.values) {
      data.xp = data.xpTable[level];
    }
    if (speed != null) {
      final data = player.skillData[SkillId.SPEED]!;
      data.xp = data.xpTable[speed];
    }
    final metal = metalAt(level);
    final gear = player.equipmentData;
    for (final slot in gear.armorEquipment.keys.toList()) {
      gear.armorEquipment[slot] = null;
    }
    for (final e in _tools.entries) {
      gear.equipedTools[e.key] = _item('${metal}_${e.value}');
    }
    for (final piece in _armour) {
      session.equipmentService.equipItem(_item('${metal}_$piece'), gear);
    }
    equipWeapon('SWORD');
    _stance(Stance.fast);
  }

  void equipWeapon(String shape) {
    final gear = save.playerData.equipmentData;
    final metal = metalAt(_level);
    session.equipmentService.equipItem(_item('${metal}_$shape'), gear);
    if (shape != 'GREATSWORD') {
      session.equipmentService.equipItem(_item('${metal}_SHIELD'), gear);
    }
  }

  EquipmentItem _item(String name) =>
      EquipmentItem(id: ItemId.values.byName(name));

  void _stance(Stance stance, [SkillId? worked]) {
    session.playerDataService.setStance(stance, save.playerData);
    if (stance == Stance.strong) save.playerData.skillBoost = worked!;
  }

  // ---- working one entity ----

  final Map<(int, int, EntityId, SkillId), Work?> _workMemo = {};

  /// The best way to work [id] for [target]'s xp, or null when it can't be.
  /// For combat that is the best weapon and stance, with the time spent
  /// making the food the fight eats counted in.
  Work? workFor(EntityId id, SkillId target) {
    final speed = _levelOf(SkillId.SPEED);
    // food is priced first, so every fight at this level reads one price
    if (id.definition is CombatEntityDefinition) _itemCosts(true);
    return _workMemo.putIfAbsent((_level, speed, id, target), () {
      final entity = id.build();
      if (entity is! EncounterEntity) return null;
      final def = id.definition as EncounterEntityDefinition;
      if (def.requiredLevel > _level) return null;
      if (entity is CombatEntity) return _fight(entity, target);
      return _gather(entity, def, target);
    });
  }

  int _levelOf(SkillId skill) =>
      session.playerDataService.getSkillLevel(skill, save.playerData);

  Work? _gather(
    EncounterEntity entity,
    EncounterEntityDefinition def,
    SkillId target,
  ) {
    Work? best;
    // the set goes on over the armour, which goes back on after
    final armour = save.playerData.equipmentData.armorEquipment;
    final worn = {...armour};
    wearSkillingSet(def.entityType);
    final stances =
        gathering.contains(def.entityType) &&
            def.entityType != SkillId.HERBALISM
        ? [Stance.fast, Stance.strong]
        : [Stance.fast];
    for (final stance in stances) {
      _stance(stance, def.entityType);
      final d = session.worldController.entityDetails(entity);
      final Work work;
      if (def.entityType == SkillId.HERBALISM) {
        work = Work(
          id: entity.id,
          how: stance.name,
          hours: 1 / d.picksPerHour,
          xp: d.xpPerUnit * d.expectedYield,
          items: _yields(d, d.expectedYield),
        );
      } else if (def.entityType == SkillId.FISHING) {
        // a spot is never used up; one unit here is one catch
        if (d.playerCatchesPerHour <= 0 || d.xpPerCatch <= 0) continue;
        work = Work(
          id: entity.id,
          how: stance.name,
          hours: 1 / d.playerCatchesPerHour,
          xp: d.xpPerCatch,
          items: _yields(d, 1),
          endless: true,
        );
      } else {
        work = Work(
          id: entity.id,
          how: stance.name,
          hours: _killHours(d),
          xp: d.xpPerUnit,
          items: _yields(d, 1),
        );
      }
      if (best == null || work.xpPerHour > best.xpPerHour) best = work;
    }
    armour.addAll(worn);
    _stance(Stance.fast);
    return best;
  }

  Work? _fight(CombatEntity entity, SkillId target) {
    Work? best;
    for (final shape in ['DAGGER', 'SWORD', 'GREATSWORD']) {
      equipWeapon(shape);
      for (final stance in [Stance.fast, Stance.offensive, Stance.defensive]) {
        final share = switch (target) {
          SkillId.HITPOINTS => 1.0,
          SkillId.ATTACK => switch (stance) {
            Stance.offensive => 1.0,
            Stance.defensive => 0.0,
            _ => 0.5,
          },
          SkillId.DEFENCE => switch (stance) {
            Stance.offensive => 0.0,
            Stance.defensive => 1.0,
            _ => 0.5,
          },
          _ => 0.0,
        };
        if (share == 0) continue;
        _stance(stance);
        final d = session.worldController.entityDetails(entity);
        // one hit has to leave auto-eat room to work: two in a row from
        // full must not kill
        if (d.entityMaxHit * 2 >= d.playerMaxHp) continue;
        final fight = _killHours(d);
        final eaten = _swingsPer(fight, entity) * d.entityAverageDamage;
        final foodHours = eaten * foodHoursPerHitpoint();
        if (!foodHours.isFinite) continue;
        final work = Work(
          id: entity.id,
          how: '${shape.toLowerCase()}, ${stance.name}',
          hours: fight + foodHours,
          fightHours: fight,
          xp: entity.maxHitPoints * share * xpRateOf(target),
          items: _yields(d, 1),
        );
        if (best == null || work.xpPerHour > best.xpPerHour) best = work;
      }
    }
    equipWeapon('SWORD');
    _stance(Stance.fast);
    return best;
  }

  /// The enemy's swings in one kill: its timer starts over with each enemy.
  double _swingsPer(double hours, CombatEntity e) => e.attackInterval <= 0
      ? 0
      : (hours * 3600 / e.attackInterval).floorToDouble();

  /// Hours to clear one, overkill wasted, as a batched fight charges it.
  double _killHours(EntityDetails d) {
    final swing = SwingProfile(
      hitChance: d.playerHitChance,
      maxHit: d.playerMaxHit,
    );
    return swing.actionsForHits(swing.hitsToRemove(d.entity.maxHitPoints)) *
        d.playerActionInterval /
        3600;
  }

  Map<ItemId, double> _yields(EntityDetails d, double scale) {
    final out = <ItemId, double>{};
    for (final drop in d.drops) {
      if (drop.locked || drop.itemId == ItemId.NULL) continue;
      final n = drop.chance * (drop.minCount + drop.maxCount) / 2;
      out.update(
        drop.itemId,
        (v) => v + n * (drop.bonus ? 1 : scale),
        ifAbsent: () => n * (drop.bonus ? 1 : scale),
      );
    }
    return out;
  }

  // ---- where things are ----

  /// The zones a peer can stand in.
  Iterable<ZoneId> reachable() => ZoneId.values.where((z) {
    if (devZones.contains(z)) return false;
    final def = z.definition;
    return def.explorationLevel <= _level &&
        (def.requiredSkill == SkillId.NULL || def.requiredLevel <= _level);
  });

  /// What [zone] regrows an hour of each entity on its nodes, every
  /// one of them fully explored. Endless for a fishing spot.
  Map<EntityId, double> supply(ZoneId zone) {
    final out = <EntityId, double>{};
    for (final node in NodeService.explorable(zone)) {
      for (final entry in NodeService.entriesOf(node)) {
        final rate =
            _nodes.baseRateAt(node, entry) * NodeState.discoveryCap * 60;
        out[entry.entity] = (out[entry.entity] ?? 0) + rate;
      }
    }
    // a fishing spot stands for good and is never used up
    for (final id in zone.definition.permanentEntities) {
      if (id.definition is FishingEntityDefinition) out[id] = double.infinity;
    }
    return out;
  }

  /// The best rate [skill] is gathered or fought at here.
  Rate? fieldRate(SkillId skill, {required bool stocked}) {
    Rate? best;
    for (final zone in reachable()) {
      final here = <(Work, double)>[];
      for (final e in supply(zone).entries) {
        final def = e.key.definition;
        if (def is! EncounterEntityDefinition) continue;
        final fits = combat.contains(skill)
            ? def is CombatEntityDefinition
            : def.entityType == skill;
        if (!fits) continue;
        final work = workFor(e.key, skill);
        if (work != null) here.add((work, e.value));
      }
      if (here.isEmpty) continue;
      here.sort((a, b) => b.$1.xpPerHour.compareTo(a.$1.xpPerHour));
      final top = here.first.$1;
      var xp = 0.0;
      if (stocked || top.endless) {
        xp = top.xpPerHour;
      } else {
        // the best thing until it runs out, then the next
        var left = 1.0;
        for (final (work, grown) in here) {
          final share = work.endless ? left : min(left, grown * work.hours);
          xp += share * work.xpPerHour;
          left -= share;
          if (left <= 1e-9) break;
        }
      }
      if (best == null || xp > best.xpPerHour) {
        best = Rate(xp, '${top.id.definition.name} (${top.how})', zone: zone);
      }
    }
    return best;
  }

  // ---- what things cost ----

  /// Hours of a peer's time to come by one [item]; infinite with no source
  /// among zones and recipes. Shops and dungeons are left out.
  double hoursPerItem(ItemId item, {required bool stocked}) =>
      _itemCosts(stocked)[item] ?? double.infinity;

  final Map<(int, int, bool), Map<ItemId, double>> _costMemo = {};

  Map<ItemId, double> _itemCosts(bool stocked) {
    final key = (_level, _levelOf(SkillId.SPEED), stocked);
    final known = _costMemo[key];
    if (known != null) return known;
    final costs = <ItemId, double>{};
    _costMemo[key] = costs;

    void offer(ItemId id, double hours) {
      if (hours < (costs[id] ?? double.infinity)) costs[id] = hours;
    }

    void field({required bool fights}) {
      for (final zone in reachable()) {
        for (final e in supply(zone).entries) {
          final def = e.key.definition;
          if (def is! EncounterEntityDefinition) continue;
          if (def is CombatEntityDefinition != fights) continue;
          final work = workFor(
            e.key,
            fights ? SkillId.HITPOINTS : def.entityType,
          );
          if (work == null) continue;
          final hours = stocked || work.endless
              ? work.hours
              : max(work.hours, 1 / e.value);
          work.items.forEach((id, n) {
            if (n > 0) offer(id, hours / n);
          });
        }
      }
    }

    // recipes feed recipes (ore, bar, plate), so run to a fixed point
    void craft() {
      for (var pass = 0; pass < 6; pass++) {
        for (final r in session.craftingRecipes) {
          if (r.levelRequirement > _level) continue;
          final hours = inputHours(r, stocked: stocked) + benchHours();
          if (!hours.isFinite) continue;
          _outputs(r).forEach((id, n) {
            if (n > 0) offer(id, hours / n);
          });
        }
      }
    }

    field(fights: false);
    craft();
    // fights eat food, which the gathered half above has priced
    field(fights: true);
    craft();
    return costs;
  }

  Map<ItemId, double> _outputs(CraftingRecipe r) {
    final d = session.craftingController.recipeDetails(r.id);
    if (d.rollsQuality) return {r.output.first.id: 1};
    final out = <ItemId, double>{};
    for (final o in d.outcomes) {
      final id = o.itemId ?? r.output.first.id;
      out[id] = (out[id] ?? 0) + o.chance * (o.minCount + o.maxCount) / 2;
    }
    return out;
  }

  double inputHours(CraftingRecipe r, {required bool stocked}) =>
      r.inputs.entries.fold(
        0.0,
        (sum, e) => sum + e.value * hoursPerItem(e.key, stocked: stocked),
      );

  /// One bench action: nothing equipped paces it, so only Speed does.
  double benchHours() {
    _stance(Stance.fast);
    return session.actionTimingController
            .idleActionDurationFor(null)
            .inMicroseconds /
        3.6e9;
  }

  /// The cheapest healing a peer can make: gathered, then cooked.
  double foodHoursPerHitpoint() {
    // gathered costs only: a fight is what is asking
    final costs = _itemCosts(true);
    var best = double.infinity;
    for (final e in costs.entries) {
      final def = e.key.definition;
      if (def is! FoodItemDefinition || def.restoreAmount <= 0) continue;
      best = min(best, e.value / def.restoreAmount);
    }
    return best;
  }

  /// The best recipe for [skill]: xp an hour of its bench time alone, or
  /// with every input's gathering counted in.
  Rate? craftRate(
    SkillId skill, {
    bool benchOnly = false,
    bool stocked = true,
  }) {
    Rate? best;
    for (final r in session.craftingRecipes) {
      if (r.skill != skill || r.levelRequirement > _level) continue;
      final inputs = inputHours(r, stocked: stocked);
      if (!inputs.isFinite) continue;
      final hours = benchHours() + (benchOnly ? 0 : inputs);
      final xp = r.xp / hours;
      if (best == null || xp > best.xpPerHour) best = Rate(xp, r.name);
    }
    return best;
  }

  /// Enchanting: craft a piece, disenchant it, and spend what comes out on
  /// enchants, the dearest first.
  Rate? enchantRate({bool benchOnly = false, bool stocked = true}) {
    final bench = _enchantBenchHours();
    Rate? best;
    for (final r in session.craftingRecipes) {
      if (r.levelRequirement > _level) continue;
      final d = session.craftingController.recipeDetails(r.id);
      if (!d.rollsQuality) continue;
      final inputs = inputHours(r, stocked: stocked);
      if (!inputs.isFinite) continue;
      var xp = 0.0;
      var hours = bench + (benchOnly ? 0 : inputs + benchHours());
      final have = <ItemId, double>{};
      for (final o in d.outcomes) {
        final quality = o.quality;
        if (quality == null || o.chance <= 0) continue;
        final piece = EquipmentItem(id: r.output.first.id)
          ..quality = quality
          ..rollSecondaries(Random(1));
        final stats = piece.effectiveSkillBonus.values.fold(0, (a, b) => a + b);
        xp += o.chance * stats * 2 * xpRateOf(SkillId.ENCHANTING);
        final material = _enchanting.materialForQuality(quality);
        have[material] =
            (have[material] ?? 0) +
            o.chance * _enchanting.disenchantYield(stats, _level);
      }
      final recipes = EnchantmentCatalog().recipes.toList()
        ..sort((a, b) => b.xp.compareTo(a.xp));
      for (final e in recipes) {
        if (e.levelRequirement > _level) continue;
        final n = e.inputs.entries
            .map((i) => (have[i.key] ?? 0) / i.value)
            .reduce(min);
        if (n <= 0) continue;
        e.inputs.forEach((id, count) => have[id] = have[id]! - n * count);
        xp += n * e.xp;
        hours += n * bench;
      }
      final rate = xp / hours;
      if (best == null || rate > best.xpPerHour) {
        best = Rate(rate, 'disenchant ${r.output.first.id.definition.name}');
      }
    }
    return best;
  }

  double _enchantBenchHours() =>
      session.actionTimingController
          .idleActionDurationFor(SkillId.ENCHANTING)
          .inMicroseconds /
      3.6e9;

  /// Exploration: a node pays for as long as it is explored, capped or not.
  Rate? exploreRate() {
    final player = save.playerData;
    final damage =
        session.playerDataService.swingDamage(player, SkillId.EXPLORATION) ??
        unarmedDamage;
    final hours =
        session.actionTimingController
            .idleActionDurationFor(SkillId.EXPLORATION)
            .inMicroseconds /
        3.6e9;
    Rate? best;
    for (final zone in reachable()) {
      for (final node in NodeService.explorable(zone)) {
        final swing = _nodes.swingAt(
          node,
          attack: _level,
          weaponDamage: damage,
        );
        final xp = swing.hitChance * _nodes.xpOf(node) / hours;
        if (best == null || xp > best.xpPerHour) {
          best = Rate(xp, node.definition.name, zone: zone);
        }
      }
    }
    return best;
  }

  /// The core skills train by the second off the boost, alongside whatever
  /// else runs: the best bar fill to hold, resting whenever stamina runs
  /// out.
  Rate? coreRate(SkillId skill) {
    final timing = ActionTimingService();
    final recovery = session.playerDataService.staminaRecoveryPerSecond(
      save.playerData,
    );
    Rate? best;
    for (var pct = 1; pct <= 100; pct++) {
      final fill = pct / 100;
      final speedStance = skill != SkillId.STRENGTH;
      final ceiling = speedStance
          ? timing.maxSpeedBoostForStat(_level)
          : timing.maxStrengthBoostForStat(_level);
      final mult = 1 + (ceiling - 1) * fill;
      var drain = timing.boostDrain(
        mult,
        speedStance: speedStance,
        ceiling: ceiling,
      );
      // a strength boost is charged by the swing: a two-second sword's
      if (!speedStance) drain /= 2;
      final boosting = recovery / (recovery + drain);
      final perSecond =
          switch (skill) {
            SkillId.STAMINA => boosting,
            SkillId.RECOVERY => recovery * (1 - boosting),
            _ => mult * boosting,
          } *
          xpRateOf(skill);
      if (best == null || perSecond * 3600 > best.xpPerHour) {
        best = Rate(perSecond * 3600, 'boost held at $pct%');
      }
    }
    return best;
  }

  // ---- the answer ----

  /// The three clocks a skill is read on.
  Rate? rate(SkillId skill, Clock clock) {
    final stocked = clock != Clock.sustained;
    if (gathering.contains(skill) || combat.contains(skill)) {
      return fieldRate(skill, stocked: stocked);
    }
    switch (skill) {
      case SkillId.EXPLORATION:
        return exploreRate();
      case SkillId.SPEED ||
          SkillId.STAMINA ||
          SkillId.RECOVERY ||
          SkillId.STRENGTH:
        return coreRate(skill);
      case SkillId.ENCHANTING:
        return enchantRate(
          benchOnly: clock == Clock.actionOnly,
          stocked: stocked,
        );
      default:
        return craftRate(
          skill,
          benchOnly: clock == Clock.actionOnly,
          stocked: stocked,
        );
    }
  }

  void dispose() => session.dispose();
}

/// The skilling set a peer gathers in.
enum SkillingSet {
  /// The tool alone.
  none,

  /// All six pieces of the tier below the best one the level can wear, so
  /// none before 20. What the gathering skills are paced in.
  previous,

  /// All six pieces of the best tier the level can wear.
  full,
}

/// What an hour is taken to cover.
enum Clock {
  /// The skill's own actions, with every material already in the bag.
  actionOnly,

  /// Materials and food counted in, gathered from pools that never run dry.
  stocked,

  /// The same, held to what the zones regrow.
  sustained,
}

/// One unit of an entity worked: a kill, a felled tree, a pick, a catch.
class Work {
  final EntityId id;
  final String how;
  final double hours;

  /// [hours] without the time spent making food.
  final double fightHours;
  final double xp;
  final Map<ItemId, double> items;
  final bool endless;

  Work({
    required this.id,
    required this.how,
    required this.hours,
    double? fightHours,
    required this.xp,
    required this.items,
    this.endless = false,
  }) : fightHours = fightHours ?? hours;

  double get xpPerHour => xp / hours;
}

class Rate {
  final double xpPerHour;
  final String via;
  final ZoneId? zone;
  Rate(this.xpPerHour, this.via, {this.zone});
}

extension on GameSession {
  static final _recipes = RecipeCatalog().recipes;
  List<CraftingRecipe> get craftingRecipes => _recipes;
}

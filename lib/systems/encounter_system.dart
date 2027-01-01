import '../data/regen_details.dart';
import 'dart:math';

import 'package:flutter/foundation.dart' show visibleForTesting;

import 'package:rpg/data/skill_data.dart';
import '../data/combat_tuning.dart';

import '../services/combat_auto_eat_service.dart';
import '../services/encounter_service.dart';
import '../services/exploration_service.dart';
import '../services/node_service.dart';
import '../services/player_data_service.dart';
import '../services/weighted_drop_table_service.dart';
import '../catalogs/entities/entities.dart';
import '../data/action_result.dart';
import '../data/auto_eat_rule.dart';
import '../data/entity_details.dart';
import '../data/player_data.dart';
import '../data/encounter_data.dart';
import '../data/world_data.dart';
import '../data/inventory_data.dart';
import '../data/item_drop_type.dart';
import '../data/swing_profile.dart';
import '../data/xp_tuning.dart';
import '../data/ObjectStack.dart';
import '../services/inventory_service.dart';
import '../catalogs/items/items.dart';
import '../catalogs/zones/zones.dart';

class EncounterSystem {
  /// XP a point of damage is worth to the damage-based skills (combat,
  /// woodcutting, mining) before the skill's own rate ([xpRateOf]), which is
  /// the number to tune. Also used by the explore screen to estimate a
  /// node's xp yield.
  static const double xpPerDamage = 1;

  static final Random _yieldRng = Random();

  final EncounterService _encounterService;
  final ExplorationService _explorationService;
  final PlayerDataService _playerDataService;
  final WeightedDropTableService _dropTableService;
  final InventoryService _inventoryService;
  final CombatAutoEatService _autoEatService;
  final NodeService _nodeService;

  EncounterSystem({
    required EncounterService encounterService,
    required ExplorationService explorationService,
    required PlayerDataService playerDataService,
    required WeightedDropTableService dropTableService,
    required InventoryService inventoryService,
    required CombatAutoEatService autoEatService,
    NodeService? nodeService,
  }) : _nodeService =
           nodeService ?? NodeService(encounterService: encounterService),
       _inventoryService = inventoryService,
       _dropTableService = dropTableService,
       _playerDataService = playerDataService,
       _explorationService = explorationService,
       _encounterService = encounterService,
       _autoEatService = autoEatService;

  /// Told of every food eaten - auto-eat and the eat button live, and the
  /// auto-eater in an offline settle - with how many. What the activity
  /// log counts as eaten.
  void Function(ItemId food, int count)? onEat;

  /// Auto-eats one equipped food when hp is low (shared rule). Used during
  /// automated combat (manual encounters and queued encounters both run
  /// through the timing loop). Returns true when it ate.
  bool autoEat({
    required PlayerData playerState,
    required InventoryData playerInventory,
    AutoEatRule? rule,
  }) {
    // read before eating: finishing a stack switches to the next food.
    // autoEat fills an empty slot itself; doing it first names what it eats
    _autoEatService.ensureFoodEquipped(playerState, playerInventory);
    final food = playerState.equipmentData.equipedFood;
    final ate = _autoEatService.autoEat(
      playerState: playerState,
      playerInventory: playerInventory,
      rule: rule,
    );
    if (ate) onEat?.call(food, 1);
    return ate;
  }

  // ---- farming a zone's nodes (design/EXPLORATION_NODES.md §3) ----

  /// The zone [entity] is the farm pool of, when nodes keep it filled:
  /// whichever zone holds this very instance, the player's own or not, so a
  /// pool in a zone the player has left still regrows when it is looked at.
  /// A dungeon's members are no zone's pool, and run as they always did.
  Zone? _nodeZoneOf(
    PlayerData playerState,
    WorldData worldState,
    EncounterEntity? entity,
  ) {
    if (entity == null) return null;
    return _nodeService.zoneOfPool(
      worldState,
      entity,
      hint: playerState.currentZoneId,
    );
  }

  /// Whether farming [entity] should keep running with none standing: its
  /// nodes are regenerating, and the farm waits for the next one rather
  /// than stopping. A fight waits too — the empty stage does not swing at
  /// the player (see EncounterController.onActionTimingFrame), and the
  /// fight picks up when the next one grows back.
  bool waitsForRegen(
    PlayerData playerState,
    WorldData worldState,
    EncounterEntity? entity,
  ) => _nodeZoneOf(playerState, worldState, entity) != null;

  /// [entity]'s farm pool brought up to [now], with how far its next one is
  /// through growing back (null when its nodes are all full). Null when it
  /// is not a node-backed farm pool — a dungeon member, a fishing spot.
  ({int count, double? progress})? regenStatus(
    PlayerData playerState,
    WorldData worldState,
    EncounterEntity entity, {
    DateTime? now,
  }) {
    final zone = _nodeZoneOf(playerState, worldState, entity);
    if (zone == null) return null;
    final at = now ?? DateTime.now();
    _nodeService.settle(zone, at);
    return (
      count: entity.count,
      progress: _nodeService.regenProgressOfType(zone, entity.id, at),
    );
  }

  /// [entity]'s farm pool brought up to [now], with the zone's regen for
  /// it: what the count pill's details popup shows. Null when it is not a
  /// node-backed farm pool.
  RegenDetails? regenDetails(
    PlayerData playerState,
    WorldData worldState,
    EncounterEntity entity, {
    DateTime? now,
  }) {
    final zone = _nodeZoneOf(playerState, worldState, entity);
    if (zone == null) return null;
    final at = now ?? DateTime.now();
    _nodeService.settle(zone, at);
    return RegenDetails(
      count: entity.count,
      cap: _nodeService.capOfType(zone, entity.id),
      perMinute: _nodeService.typeRegenPerMinute(zone, entity.id),
      period: _nodeService.typePeriod(zone, entity.id),
      progress: _nodeService.regenProgressOfType(zone, entity.id, at),
    );
  }

  /// Runs [body] for a node-backed farm pool: brought up to date first, and
  /// for an offline gathering stretch lent the regen its nodes grow over
  /// [span], so the batch gathers up to stock plus regen. With none standing
  /// even then, the farm waits: it is charged, and nothing happens. A fight
  /// waits the same way, and picks up on the next one to grow back.
  EncounterActionResult _onNodes({
    required PlayerData playerState,
    required WorldData worldState,
    required EncounterData encounter,
    required InventoryData playerInventory,
    required int actionCount,
    required bool offline,
    required DateTime? at,
    required Duration? span,
    required EncounterActionResult Function() body,
    Random? rng,
  }) {
    final zone = _nodeZoneOf(playerState, worldState, encounter.entity);
    if (zone == null) {
      // a dungeon's monsters are never found by exploring, so beating one is
      // what makes it known
      final result = body();
      for (final s in result.entitiesDefeated) {
        worldState.seenEntities.add(s.id);
      }
      return result;
    }
    final e = encounter.entity!;
    final start = at ?? DateTime.now();
    _nodeService.settle(zone, start);
    final lent = offline && span != null
        ? _nodeService.beginRegenWindow(zone, e, span)
        : 0;
    if (e.count > 0 && e.hitpoints <= 0 && e.maxHitPoints > 0) {
      e.hitpoints = e.maxHitPoints;
    }
    final EncounterActionResult result;
    if (e.count <= 0) {
      result = EncounterActionResult()
        ..actionsPerformed = actionCount
        ..waitingForRegen = true;
    } else {
      result = body();
      // the time a batch spent waiting on regen is still time worked. a
      // fight that killed the player pays only for the part they lived
      if (offline && !result.playerDied) result.actionsPerformed = actionCount;
      _rollDungeonKey(
        zone,
        worldState,
        playerInventory,
        encounter.itemDrops,
        result,
        rng,
      );
    }
    if (offline && span != null) {
      _nodeService.endRegenWindow(zone, e, lent, start.add(span));
    }
    if (e.count <= 0) result.waitingForRegen = true;
    return result;
  }

  /// Rolls [zone]'s dungeon key for what [result] killed: a flat chance per
  /// kill of the key's holder, here and in no other zone, until it drops
  /// once (design/EXPLORATION_NODES.md §6, "Dungeon key"). The drop opens
  /// the dungeon for good and pays the key into the bag.
  ///
  /// A batch rolls once for all its kills, at the chance that at least one
  /// of them drops it, so an offline settle lands the key as often as the
  /// same kills one by one would.
  void _rollDungeonKey(
    Zone zone,
    WorldData worldState,
    InventoryData playerInventory,
    InventoryData encounterDrops,
    EncounterActionResult result,
    Random? rng,
  ) {
    final key = zone.id.definition.dungeonKey;
    if (key == null || worldState.dungeonKeys.contains(zone.id)) return;
    final kills = result.entitiesDefeated
        .where((s) => s.id == key.holder)
        .fold<int>(0, (sum, s) => sum + s.count);
    if (kills <= 0) return;
    final chance = 1 - pow(1 - key.chance, kills);
    if ((rng ?? _keyRng).nextDouble() >= chance) return;
    worldState.dungeonKeys.add(zone.id);
    _payOutItems(
      [ObjectStack<ItemId>(id: key.item, count: 1)],
      playerInventory,
      encounterDrops,
      result,
    );
  }

  static final Random _keyRng = Random();

  /// Runs n ticks of the currently active encounter.
  /// Mutates player/world/inventories/encounterState as needed.
  ///
  /// With [offline] set the whole count is settled in one pass off average
  /// damage rather than rolled tick by tick, which is what lets a stretch of
  /// time away resolve in a single call.
  ///
  /// A zone's farm pool waits for its nodes to regrow rather than running
  /// dry: see [_onNodes].
  EncounterActionResult executePlayerAction({
    required PlayerData playerState,
    required EncounterData encounter,
    required WorldData worldState,
    required InventoryData playerInventory,
    bool instantRespawn = false,
    int actionCount = 1,
    bool offline = false,
    DateTime? at,
    Duration? span,
    Random? rng,
  }) => _onNodes(
    playerState: playerState,
    worldState: worldState,
    encounter: encounter,
    playerInventory: playerInventory,
    actionCount: actionCount,
    offline: offline,
    at: at,
    span: span,
    rng: rng,
    body: () => _executePlayerAction(
      playerState: playerState,
      encounter: encounter,
      worldState: worldState,
      playerInventory: playerInventory,
      instantRespawn: instantRespawn,
      actionCount: actionCount,
      offline: offline,
      at: at,
      span: span,
      rng: rng,
    ),
  );

  /// Picks the herb node in front of the player; see [_executeHerbalismAction].
  EncounterActionResult executeHerbalismAction({
    required PlayerData playerState,
    required EncounterData encounter,
    required WorldData worldState,
    required InventoryData playerInventory,
    int actionCount = 1,
    bool offline = false,
    DateTime? at,
    Duration? span,
  }) => _onNodes(
    playerState: playerState,
    worldState: worldState,
    encounter: encounter,
    playerInventory: playerInventory,
    actionCount: actionCount,
    offline: offline,
    at: at,
    span: span,
    body: () => _executeHerbalismAction(
      playerState: playerState,
      encounter: encounter,
      worldState: worldState,
      playerInventory: playerInventory,
      actionCount: actionCount,
      offline: offline,
      at: at,
    ),
  );

  /// Runs n ticks of the currently active encounter.
  /// Mutates player/world/inventories/encounterState as needed.
  ///
  /// With [offline] set the whole count is settled in one pass off average
  /// damage rather than rolled tick by tick, which is what lets a stretch of
  /// time away resolve in a single call.
  EncounterActionResult _executePlayerAction({
    required PlayerData playerState,
    required EncounterData encounter,
    required WorldData worldState,
    required InventoryData playerInventory,
    // a dungeon card's queue has the next enemy step straight up, with no
    // respawn pause between them
    bool instantRespawn = false,
    int actionCount = 1,
    bool offline = false,
    DateTime? at,
    Duration? span,
    // tests only, so a run of live swings can be reproduced and held up
    // against the batch that is meant to match it
    Random? rng,
  }) {
    final result = EncounterActionResult();

    final stats = _playerDataService.getStatTotals(playerState, at: at);
    // a strength stance swings harder on top of the points it lends
    final multiplier = _playerDataService.strengthDamageMultiplier(
      playerState,
      at: at,
    );

    if (!_encounterService.encounterConditionsMet(playerState, encounter)) {
      return result;
    }

    final e = encounter.entity!;
    // a tree wants an axe, ore a pickaxe: no swing without one
    if (!hasRequiredTool(playerState, e.id)) return result;

    if (offline) {
      // how the player's swings land on this entity. null means they cannot
      // scratch it - the loop still swings for the whole stretch, it just
      // never lands a kill, so the batch is charged its actions and pays
      // nothing.
      final swing = _encounterService.playerSwingProfile(
        stats,
        playerState,
        encounter,
        damage: _playerDataService.swingDamage(playerState, e.entityType),
        multiplier: multiplier,
      );
      // a pool of nothing is not a fight anyone can model: live, every swing
      // caps at the target's 0 hitpoints and "kills" it. bad content, so
      // charge the stretch and pay nothing rather than settle a landslide.
      if (swing == null || e.maxHitPoints <= 0) {
        result.actionsPerformed = actionCount;
        return result;
      }

      // the enemy swings back for as long as the fight lasts, which is
      // however much of the stretch the player spends fighting: the whole
      // of it, or up to the moment the last one drops
      final playerInterval = span == null || actionCount <= 0
          ? 0.0
          : (span.inMicroseconds / 1e6) / actionCount;
      // clearing the group means finishing the one already standing - which
      // an earlier segment may have left part-damaged - and then every one
      // behind it from full. actions only land on the interval, so the last
      // one arrives on a whole action.
      final hitsToClear =
          swing.hitsToRemove(e.hitpoints) +
          (e.count - 1) * swing.hitsToRemove(e.maxHitPoints);
      final timeToClear =
          swing.actionsForHits(hitsToClear).ceil() * playerInterval;
      final window = playerInterval <= 0
          ? 0.0
          : (timeToClear < span!.inMicroseconds / 1e6
                ? timeToClear
                : span.inMicroseconds / 1e6);

      var elapsed = window;
      if (window > 0 && e is CombatEntity) {
        elapsed = _settleIncomingDamage(
          playerState: playerState,
          playerInventory: playerInventory,
          entity: e,
          stats: stats,
          seconds: window,
          // how long one enemy lasts: its swing timer starts over with each
          cycle:
              swing.actionsForHits(swing.hitsToRemove(e.maxHitPoints)) *
              playerInterval,
          result: result,
        );
      }

      // actions are what the elapsed time bought: a fight cut short by the
      // player's death pays only for the part they were alive for.
      //
      // The tolerance is the one [OfflineProgressSystem.settle] takes on
      // its own cut, for the same reason: a window measured as exactly n
      // actions divides back out to a hair under n in floating point, and
      // the action it drops is the one that would have finished the group.
      // A dungeon card left one hit short never hands off, so its whole
      // segment is charged for the part of it that was worked.
      int actions = playerInterval <= 0
          ? actionCount
          : (elapsed / playerInterval + 1e-9).floor();
      if (actions > actionCount) actions = actionCount;

      final fight = _spendHits(swing, e, actions);
      final enemiesToKill = fight.kills;

      // roll loot on x enemies
      // roll drops: the guaranteed main drop plus any layered bonus rolls
      // (rare uniques, bulk stacks) the entity defines. a non-encounter
      // entity has no drop table and cannot be fought — guard rather than
      // cast, so bad content is an empty result instead of a crash mid-fight
      final def = e.id.definition;
      if (def is! EncounterEntityDefinition) return result;
      _payOutDrops(
        _dropTableService.rollMulitpleTimes(
          enemiesToKill,
          def.weightedDropTable,
        ),
        playerInventory,
        encounter.itemDrops,
        result,
      );
      _payOutDrops(
        _dropTableService.rollBonusMulitpleTimes(
          enemiesToKill,
          def.rolledBonusDrops,
        ),
        playerInventory,
        encounter.itemDrops,
        result,
      );

      // decrement entity count by x
      encounter.entity!.count -= enemiesToKill;
      if (enemiesToKill > 0) {
        result.entitiesDefeated = [
          ObjectStack<EntityId>(id: e.id, count: enemiesToKill),
        ];
      }

      // what the batch actually did. the loop settling time away credits
      // only the time these actions were worth, so this has to stay
      // proportional to the stretch they covered.
      result.actionsPerformed = actions;
      // the hitpoints the fight took off, which is what the entity's own
      // bar has lost. xp is paid on [FightOutcome.damageForXp] instead - see
      // there for why the two differ.
      result.damageDone = fight.hitpointsRemoved;

      // reward xp
      result.xp.addAll(_damageXp(e, playerState, fight.damageForXp));
      if (e is CombatEntity) {
        result.xp[SkillId.HITPOINTS] = _hitpointsXp(fight.damageForXp);
      }
      // Apply XP to player
      if (result.xp.isNotEmpty) {
        result.xp = _playerDataService.applyXp(playerState, result.xp);
      }

      return result;
    }

    // a swing is a swing whether or not it lands
    result.actionsPerformed = 1;

    // do damage
    final r = _encounterService.resolvePlayerDamage(
      stats,
      playerState,
      encounter,
      damage: _playerDataService.swingDamage(playerState, e.entityType),
      multiplier: multiplier,
      rng: rng,
    );
    result.damageDone = r.damageDone;
    result.maxRoll = r.maxRoll;
    result.maxHit = r.maxHit;
    result.enemyDied = r.enemyDied;
    result.kills = r.kills;

    if (result.damageDone <= 0) {
      return result; // miss/no progress this tick
    }

    // xp accrues on every damaging action, scaled by the damage done
    result.xp.addAll(_damageXp(e, playerState, result.damageDone.toDouble()));

    // combat also trains hitpoints, at its own rate
    if (e is CombatEntity) {
      result.xp[SkillId.HITPOINTS] = _hitpointsXp(result.damageDone);
    }

    // Handle death
    if (result.enemyDied) {
      // one, or more when a heavy swing at a node ran on into the next
      final kills = r.kills < 1 ? 1 : r.kills;
      result.entitiesDefeated = [ObjectStack<EntityId>(id: e.id, count: kills)];

      // decrement world entity count
      encounter.entity!.count -= kills;
      if (encounter.entity!.count > 0) {
        _encounterService.respawn(
          encounter,
          e,
          instant: instantRespawn,
          carry: r.overflowCarry,
        );
      } else {
        //_explorationService.removeEntityFromZone(
        //  e.id,
        //  playerState.currentZoneId,
        //  worldState,
        //);
      }

      // roll drops: the guaranteed main drop plus any layered bonus rolls
      // (rare uniques, bulk stacks) the entity defines.
      //
      // [rng] is threaded through here too, not just into the damage roll.
      // A caller that passes a seed is asking for a reproducible run, and
      // loot is most of what a run is worth reproducing — leaving the drop
      // roll on its own unseeded Random made seeded tests of rare drops
      // silently probabilistic.
      final def = e.id.definition;
      if (def is! EncounterEntityDefinition) return result;
      // an entity may drop nothing at all but its bonus rolls; an empty main
      // table has no pick to make, and rolling it would not return one
      final mainTable = def.weightedDropTable;
      for (var i = 0; i < kills; i++) {
        if (mainTable.isNotEmpty) {
          _payOutDrops(
            [_dropTableService.roll(mainTable, rng: rng)],
            playerInventory,
            encounter.itemDrops,
            result,
          );
        }
        _payOutDrops(
          _dropTableService.rollBonus(def.rolledBonusDrops, rng: rng),
          playerInventory,
          encounter.itemDrops,
          result,
        );
      }
    }

    // Apply XP to player
    if (result.xp.isNotEmpty) {
      result.xp = _playerDataService.applyXp(playerState, result.xp);
    }

    return result;
  }

  /// Spends [actions] worth of swings on [e], taking its hitpoints down and
  /// stepping the next one up as each drops.
  ///
  /// The entity's own [EncounterEntity.hitpoints] is the carry between
  /// segments. A settle cuts the window at every buff expiry and level-up
  /// (see [OfflineProgressSystem]), and a fight that was halfway through
  /// something when the cut landed has to still be halfway through it on the
  /// other side - otherwise every boundary quietly heals whatever was
  /// standing, and on a long-lived entity that is most of the damage.
  ///
  /// Two damage numbers come back because they answer different questions.
  /// `hitpointsRemoved` is what the bars actually lost, in whole hitpoints.
  /// `damageForXp` is the same damage with its fraction kept, because an
  /// action worth half a point has to pay half a point of xp: a batch too
  /// small to move an integer hitpoint - the single-action probe the settle
  /// loop opens with - would otherwise report no xp at all, and the loop
  /// reads that back as a rate of zero and stops predicting level-ups for
  /// the rest of the window.
  ///
  /// Neither of them pays for overkill. A kill is worth the pool it emptied
  /// and nothing more, however far past it the swing would have rolled -
  /// which is the same cap [EncounterService.calculateAttackDamage] applies
  /// live.
  ({int kills, int hitpointsRemoved, double damageForXp}) _spendHits(
    SwingProfile swing,
    EncounterEntity e,
    int actions,
  ) {
    var hitsLeft = swing.hitsForActions(actions);
    var damageForXp = 0.0;
    var kills = 0;
    var removed = 0;

    // finish the one already standing, which an earlier segment may have
    // left part-damaged. it pays for the pool it emptied and not a point
    // more - the hit that finishes something is worth what was left of it,
    // however hard it swings.
    final hitsToFinish = swing.hitsToRemove(e.hitpoints);
    if (e.count > 0 && hitsToFinish > 0 && hitsLeft >= hitsToFinish) {
      hitsLeft -= hitsToFinish;
      removed += e.hitpoints;
      damageForXp += e.hitpoints;
      kills++;
      e.hitpoints = e.maxHitPoints;
    }

    // then whole ones from full, which is arithmetic rather than a loop
    final hitsPerKill = swing.hitsToRemove(e.maxHitPoints);
    if (kills < e.count && hitsPerKill > 0) {
      var more = (hitsLeft / hitsPerKill).floor();
      if (more > e.count - kills) more = e.count - kills;
      if (more > 0) {
        hitsLeft -= more * hitsPerKill;
        removed += more * e.maxHitPoints;
        damageForXp += more * e.maxHitPoints;
        kills += more;
      }
    }

    // and whatever is left chips at the next one without finishing it. it
    // has to stop a hitpoint short: a pool taken to zero here would be a
    // kill this batch never counted or rolled loot for.
    if (kills < e.count && hitsLeft > 0) {
      final pool = e.hitpoints.toDouble();
      final chip = hitsLeft * swing.damagePerHit;
      damageForXp += chip < pool ? chip : pool;
      var applied = chip.floor();
      if (applied >= e.hitpoints) applied = e.hitpoints - 1;
      if (applied > 0) {
        e.hitpoints -= applied;
        removed += applied;
      }
    }

    return (kills: kills, hitpointsRemoved: removed, damageForXp: damageForXp);
  }

  /// Runs the enemy's side of a batched fight over [seconds] and applies what
  /// it came to: the damage taken, the food eaten keeping up with it, the
  /// defence xp the blocks paid, and whether it killed the player.
  ///
  /// Returns the seconds actually fought, which is the whole window unless
  /// the player died partway through it - the caller pays actions and kills
  /// for that stretch and no more.
  double _settleIncomingDamage({
    required PlayerData playerState,
    required InventoryData playerInventory,
    required CombatEntity entity,
    required Map<SkillId, int> stats,
    required double seconds,
    double cycle = 0,
    required EncounterActionResult result,
  }) {
    final maxHp = maxHitpointsFrom(stats);
    final defence = stats[SkillId.DEFENCE] ?? 1;
    _autoEatService.ensureFoodEquipped(playerState, playerInventory);
    final food = _autoEatService.equippedFood(playerState);
    final equipped = playerState.equipmentData.equipedFood;

    // the rest of the bag, in the order the slot moves through it once the
    // equipped stack is spent: on down the healing order from it, then
    // round from the top. without it the stretch eats only the stack that
    // happened to be equipped when it began, and starves the player with
    // the bag still full.
    final next = <ItemId>[];
    if (food != null) {
      final carried = _inventoryService
          .getFoodItemsSortedByHealing(playerInventory)
          .where(
            (id) =>
                id != equipped &&
                _inventoryService.getItemCount(playerInventory, id) > 0,
          )
          .toList();
      next
        ..addAll(
          carried.where(
            (id) => InventoryService.compareFoodByHealing(id, equipped) > 0,
          ),
        )
        ..addAll(
          carried.where(
            (id) => InventoryService.compareFoodByHealing(id, equipped) < 0,
          ),
        );
    }

    final outcome = _encounterService.resolveIncomingDamage(
      hitpoints: playerState.hitpoints,
      maxHp: maxHp,
      eatThreshold: playerState.autoEatRule.threshold,
      foodCount: food == null
          ? 0
          : _autoEatService.availableFood(playerState, playerInventory),
      restoreAmount: food?.restoreAmount ?? 0,
      nextFood: [
        for (final id in next)
          (
            count: _inventoryService.getItemCount(playerInventory, id),
            restoreAmount: (id.definition as FoodItemDefinition).restoreAmount,
          ),
      ],
      enemyAttack: entity.attack,
      playerDefence: defence,
      attackInterval: entity.attackInterval,
      seconds: seconds,
      cycle: cycle,
    );

    if (outcome.foodEaten > 0) {
      final order = [equipped, ...next];
      for (var i = 0; i < outcome.foodEatenByStack.length; i++) {
        final count = outcome.foodEatenByStack[i];
        if (count <= 0) continue;
        _inventoryService.removeItems(playerInventory, order[i], count);
        onEat?.call(order[i], count);
        // the slot holds the last stack the stretch ate from
        playerState.equipmentData.equipedFood = order[i];
      }
      // a stretch that finished the stack hands the next one to the next
      _autoEatService.switchFoodIfOut(playerState, playerInventory);
    }
    _playerDataService.setHitpoints(outcome.hitpoints, playerState);

    result.playerDied = outcome.died;
    return outcome.elapsed;
  }

  /// The Hitpoints xp [damage] dealt in a fight pays, in any stance.
  double _hitpointsXp(num damage) =>
      xpPerDamage * damage * xpRateOf(SkillId.HITPOINTS);

  /// Where a point of damage's xp lands, at [xpPerDamage] a point times the
  /// rate of the skill it lands on.
  ///
  /// A fight pays the stance that fought it: offensive trains the weapon
  /// skill, defensive trains defence, and anything else splits the two
  /// evenly. A stance decides where the xp goes, and each skill is paid at
  /// its own rate, so a player who wants defence
  /// trains it by fighting defensively rather than by waiting to be missed.
  ///
  /// Only combat is routed. A tree pays woodcutting whatever the stance,
  /// because there is no second skill to give half of it to.
  Map<SkillId, double> _damageXp(
    EncounterEntity entity,
    PlayerData playerState,
    double damage,
  ) {
    final total = xpPerDamage * damage;
    if (entity is! CombatEntity) {
      return {
        entity.entityType:
            damage * _xpPerHp(entity) * xpRateOf(entity.entityType),
      };
    }

    final weapon = total * xpRateOf(entity.entityType);
    final defence = total * xpRateOf(SkillId.DEFENCE);
    switch (playerState.stance) {
      case Stance.offensive:
        return {entity.entityType: weapon};
      case Stance.defensive:
        return {SkillId.DEFENCE: defence};
      default:
        return {entity.entityType: weapon / 2, SkillId.DEFENCE: defence / 2};
    }
  }

  /// Fills the eat slot with the best food carried when it is empty or
  /// its stack is spent. See [CombatAutoEatService.ensureFoodEquipped].
  bool ensureFoodEquipped(PlayerData playerState, InventoryData inventory) =>
      _autoEatService.ensureFoodEquipped(playerState, inventory);

  /// Eats one of the equipped food items: consumes it from the player
  /// inventory and restores its heal amount, capped at max hp. Returns
  /// false (and changes nothing) when no edible food is equipped, the
  /// inventory is out, or the player is already at full health.
  bool eatEquipedFood({
    required PlayerData playerState,
    required InventoryData playerInventory,
  }) {
    _autoEatService.ensureFoodEquipped(playerState, playerInventory);
    final foodId = playerState.equipmentData.equipedFood;
    if (foodId == ItemId.NULL) return false;

    final def = foodId.definition;
    if (def is! FoodItemDefinition) return false;

    if (_inventoryService.getItemCount(playerInventory, foodId) <= 0) {
      return false;
    }

    final maxHp = _playerDataService.maxHitpoints(playerState);
    if (playerState.hitpoints >= maxHp) return false; // don't waste food

    _inventoryService.removeItems(playerInventory, foodId, 1);
    onEat?.call(foodId, 1);
    _playerDataService.heal(def.restoreAmount, playerState);
    _autoEatService.switchFoodIfOut(playerState, playerInventory);
    return true;
  }

  /// Rolls the active combat entity's attack against the player and
  /// applies the damage. Returns the damage dealt.
  int executeEntityAttack({
    required PlayerData playerState,
    required EncounterData encounter,
  }) {
    final stats = _playerDataService.getStatTotals(playerState);
    final result = _encounterService.entityAttack(encounter, stats);
    _playerDataService.applyDamage(result.damageDone, playerState);

    // blocked hits award defence xp for the damage avoided
    if (result.xp.isNotEmpty) {
      _playerDataService.applyXp(playerState, result.xp);
    }

    return result.damageDone;
  }

  /// The level of its own skill [id] needs before it can be worked — an
  /// herb's Herbalism, a fishing spot's Fishing; 0 for ungated entities.
  int requiredLevelFor(EntityId id) {
    final def = id.definition;
    return def is EncounterEntityDefinition ? def.requiredLevel : 0;
  }

  /// Whether the player's level in [id]'s skill (with tool bonuses, matching
  /// the zone-gate convention) meets its requirement. True for ungated
  /// entities.
  bool meetsLevelRequirement(
    PlayerData playerState,
    EntityId id, {
    DateTime? at,
  }) {
    final required = requiredLevelFor(id);
    if (required <= 0) return true;
    final def = id.definition as EncounterEntityDefinition;
    return unlockLevel(playerState, def.entityType, at: at) >= required;
  }

  /// The level [skill]'s unlocks are read against. Fishing's - the spots
  /// and the fish in them - open on the level the player has earned, not on
  /// what a rod, gear or a potion lifts it to: those make a cast land, they
  /// don't let a better fish bite. Everything else gated here reads the
  /// total, gear and buffs included.
  int unlockLevel(PlayerData playerState, SkillId skill, {DateTime? at}) {
    if (skill == SkillId.FISHING) {
      return _playerDataService.getSkillLevel(skill, playerState);
    }
    return _playerDataService.getStatTotals(playerState, at: at)[skill] ?? 0;
  }

  /// The gathering skill whose tool [id] is worked with — an axe for a
  /// tree, a pickaxe for ore, a rod for a fishing spot. Null when it takes
  /// none: fights use the weapon slots, and herbs are picked by hand.
  SkillId? requiredToolSkill(EntityId id) {
    final def = id.definition;
    if (def is! EncounterEntityDefinition) return null;
    return switch (def.entityType) {
      SkillId.WOODCUTTING ||
      SkillId.MINING ||
      SkillId.FISHING => def.entityType,
      _ => null,
    };
  }

  /// Whether the player has the tool [id] is worked with equipped. True for
  /// anything that takes no tool.
  bool hasRequiredTool(PlayerData playerState, EntityId id) {
    final skill = requiredToolSkill(id);
    if (skill == null) return true;
    return playerState.equipmentData.equipedTools[skill] != null;
  }

  /// Whether [id] can be worked at all: its skill level is met and its tool
  /// is in hand.
  bool canWork(PlayerData playerState, EntityId id, {DateTime? at}) =>
      meetsLevelRequirement(playerState, id, at: at) &&
      hasRequiredTool(playerState, id);

  /// Pays out what the main drop table rolled, into the player's bag and
  /// the encounter's own tally of what the fight has produced.
  ///
  /// A drop of equipment carries the quality its table line names, so it
  /// arrives as its own instance the way a crafted piece does — that is the
  /// whole reason the main table rolls for [ItemDropType] rather than a bare
  /// id. Everything else stacks by id, and comes back as the stacks that
  /// were paid so the caller can price them for xp.
  List<ObjectStack<ItemId>> _payOutDrops(
    List<ObjectStack<ItemDropType>> rolled,
    InventoryData playerInventory,
    InventoryData encounterDrops,
    EncounterActionResult result,
  ) {
    final stacks = <ObjectStack<ItemId>>[];
    for (final drop in rolled) {
      // a nested table is resolved away by WeightedDrops.flattened long
      // before this. One arriving here would be skipped by the NULL guard
      // below without a word, and the player would silently lose that whole
      // branch of the table - so say it out loud instead.
      assert(
        drop.id is! NestedDrop,
        'an unflattened nested drop table reached the payout',
      );
      if (drop.count <= 0 || drop.id.id == ItemId.NULL) continue;
      if (drop.id.id.build() is! EquipmentItem) {
        stacks.add(ObjectStack<ItemId>(id: drop.id.id, count: drop.count));
        continue;
      }
      // every inventory gets its own instance: sharing one object between
      // two of them would double-count when stacks merge. the secondaries
      // are rolled first, so each copy shows the pieces the bag received
      for (final piece in _dropAsEquipment(drop).rollEach()) {
        for (final target in [playerInventory, encounterDrops]) {
          _inventoryService.addEquipment(
            target,
            piece.copy()..count = piece.count,
          );
        }
        result.equipment.add(piece);
      }
    }
    _payOutItems(stacks, playerInventory, encounterDrops, result);
    return stacks;
  }

  /// Pays out plain item stacks — the stackable half of a payout, which
  /// [_payOutDrops] hands over once it has taken the equipment out.
  void _payOutItems(
    List<ObjectStack<ItemId>> stacks,
    InventoryData playerInventory,
    InventoryData encounterDrops,
    EncounterActionResult result,
  ) {
    if (stacks.isEmpty) return;
    result.items.addAll(stacks);
    _inventoryService.addItems(playerInventory, stacks);
    _inventoryService.addItems(encounterDrops, stacks);
  }

  EquipmentItem _dropAsEquipment(ObjectStack<ItemDropType> drop) {
    final piece = drop.id.id.build() as EquipmentItem;
    piece.quality = drop.id.rarity;
    piece.count = drop.count;
    return piece;
  }

  /// What a haul is worth to the skill that gathered it. Equipment is not
  /// priced: a spot pays its xp for the fish, not for what came up with it.
  double _xpFor(List<ObjectStack<ItemId>> stacks) {
    double xp = 0;
    for (final stack in stacks) {
      xp += stack.id.definition.xpValue * stack.count;
    }
    return xp;
  }

  /// Estimated xp for fully consuming ONE count of [e], mirroring the xp
  /// the actions actually award: damage-based skills accrue
  /// [_xpPerHp] per damage (one kill/fell/deplete deals the node's full
  /// hitpoints), while fishing and herbalism award the caught item's
  /// xpValue (weighted average across the drop table).
  double xpPerUnit(EncounterEntity e) {
    final def = e.id.definition;
    if (def is! EncounterEntityDefinition) return 0;

    switch (e.entityType) {
      case SkillId.FISHING:
      case SkillId.HERBALISM:
        double weightSum = 0;
        double xpSum = 0;
        // flattened, or a nested table would count its own weight at the
        // NULL item's xpValue of 0 and drag the average down
        for (final entry in def.itemDrops.flattened) {
          final xp = entry.id.definition.xpValue;
          weightSum += entry.weight;
          xpSum += entry.weight * xp * entry.count;
        }
        return weightSum <= 0 ? 0 : xpSum / weightSum * xpRateOf(e.entityType);
      default:
        return def.hitpoints * _xpPerHp(e) * xpRateOf(e.entityType);
    }
  }

  /// What a point of damage against [e] pays before its skill's rate: one
  /// rate for every fight, a tree's or vein's own for the rest.
  double _xpPerHp(EncounterEntity e) {
    if (e is CombatEntity) return xpPerDamage;
    final def = e.id.definition;
    return def is EncounterEntityDefinition ? def.xpPerHp : 0;
  }

  /// The weighted xp of one catch at fishing spot [e], over only the fish
  /// the player's earned level reaches - what a live cast rolls. 0 for
  /// anything that isn't fished.
  double _xpPerCatch(PlayerData playerState, EncounterEntity e) {
    final def = e.id.definition;
    if (e.entityType != SkillId.FISHING || def is! EncounterEntityDefinition) {
      return 0;
    }
    final table = def.dropTableAt(unlockLevel(playerState, SkillId.FISHING));
    var weight = 0.0;
    var xp = 0.0;
    for (final entry in table) {
      weight += entry.weight;
      xp += entry.weight * entry.id.id.definition.xpValue * entry.count;
    }
    return weight <= 0 ? 0 : xp / weight * xpRateOf(SkillId.FISHING);
  }

  /// Assembles the entity details snapshot the info popup renders: the
  /// entity's own stats, its drop table with per-kill probabilities, and
  /// the to-hit rolls both ways against the player's current stats.
  /// [actionInterval] is how long one action against [entity] takes from a
  /// standing start. It is passed in rather than worked out here: the
  /// interval depends on equipment and the speed stance, which the timing
  /// system owns.
  /// The top of the player's damage roll against [entity] as things stand:
  /// the swing's damage, times the attack multiplier, times a strength
  /// stance's multiplier at the current bar fill. Null for an action that
  /// does not swing at a pool (fishing, herbs).
  int? playerSwingMaxHit(PlayerData playerState, EncounterEntity entity) {
    final damage = _playerDataService.swingDamage(
      playerState,
      entity.entityType,
    );
    if (damage == null) return null;
    final stats = _playerDataService.getStatTotals(playerState);
    return _encounterService.weaponMaxHit(
      damage: damage,
      attack: stats[entity.entityType] ?? 0,
      defense: entity.defence,
      multiplier: _playerDataService.strengthDamageMultiplier(playerState),
    );
  }

  EntityDetails buildEntityDetails({
    required PlayerData playerState,
    required EncounterEntity entity,
    required Duration actionInterval,
    DungeonKey? dungeonKey,
  }) {
    final stats = _playerDataService.getStatTotals(playerState);
    final playerSkill = stats[entity.entityType] ?? 0;
    final playerDefence = stats[SkillId.DEFENCE] ?? 1;

    // the player's roll against the entity's difficulty. for damage-based
    // skills this is the to-hit chance; for herbs it is the chance each of
    // a pick's tries gives one
    final isHerb = entity.entityType == SkillId.HERBALISM;
    final playerHitChance = isHerb
        ? _encounterService.herbChance(playerSkill, entity.defence)
        : _encounterService.chanceToHit(playerSkill, entity.defence);

    final combat = entity is CombatEntity ? entity : null;

    return EntityDetails(
      entity: entity,
      requiredLevel: requiredLevelFor(entity.id),
      xpPerUnit: xpPerUnit(entity),
      xpPerCatch: _xpPerCatch(playerState, entity),
      playerSkillLevel: playerSkill,
      playerDefence: playerDefence,
      playerMaxHp: maxHitpointsFrom(stats),
      playerHitChance: playerHitChance,
      playerMaxHit:
          playerSwingMaxHit(playerState, entity) ??
          _encounterService.computeMaxHit(
            attack: playerSkill,
            defense: entity.defence,
          ),
      playerSwingDamage:
          _playerDataService.swingDamage(playerState, entity.entityType) ?? 0,
      swingOverflows: EncounterService.overflows(entity),
      playerActionInterval: actionInterval.inMicroseconds / 1e6,
      entityHitChance: combat == null
          ? 0
          : _encounterService.chanceToHit(combat.attack, playerDefence),
      entityMaxHit: combat == null
          ? 0
          : _encounterService.computeMaxHit(
              attack: combat.attack,
              defense: playerDefence,
            ),
      expectedYield: isHerb
          ? _encounterService.meanHerbYield(playerSkill, entity.defence)
          : 0,
      drops: [
        ..._buildDropChances(entity.id, playerState),
        // the zone's dungeon key, while it is still to drop
        if (dungeonKey != null && dungeonKey.holder == entity.id)
          EntityDropChance(
            itemId: dungeonKey.item,
            name: dungeonKey.item.definition.name,
            rarity: dungeonKey.item.definition.quality,
            chance: dungeonKey.chance,
            minCount: 1,
            maxCount: 1,
            bonus: true,
          ),
      ],
    );
  }

  /// The entity's drop table as per-kill probabilities: the main table
  /// always yields exactly one pick, and each layered bonus roll
  /// contributes its own pick with its own firing chance.
  ///
  /// A fishing spot's table is cut to the fish the player's earned level
  /// reaches, the way a cast rolls it, so the odds are the ones a cast has
  /// now. The fish past that level follow, locked, with the level each one
  /// opens at.
  List<EntityDropChance> _buildDropChances(
    EntityId id,
    PlayerData playerState,
  ) {
    final def = id.definition;
    if (def is! EncounterEntityDefinition) return const [];

    final main = def.itemDrops.flattened;
    if (def.entityType == SkillId.FISHING) {
      final level = unlockLevel(playerState, SkillId.FISHING);
      final locked = main.where((e) => e.unlockLevel > level).toList()
        ..sort((a, b) => a.unlockLevel.compareTo(b.unlockLevel));
      return [
        ...dropRows(
          main.where((e) => e.unlockLevel <= level).toList(),
          rollChance: 1.0,
          bonus: false,
        ),
        for (final e in locked)
          EntityDropChance(
            itemId: e.id,
            name: e.id.definition.name,
            rarity: e.rarity,
            chance: 0,
            minCount: e.lowCount,
            maxCount: e.highCount > e.lowCount ? e.highCount : e.lowCount,
            bonus: false,
            lockedUntil: e.unlockLevel,
          ),
        for (final roll in def.rolledBonusDrops)
          ...dropRows(
            roll.entries.flattened,
            rollChance: roll.chance,
            bonus: true,
          ),
      ];
    }

    return [
      ...dropRows(main, rollChance: 1.0, bonus: false),
      for (final roll in def.rolledBonusDrops)
        ...dropRows(
          roll.entries.flattened,
          rollChance: roll.chance,
          bonus: true,
        ),
    ];
  }

  /// One table's worth of rows. [entries] is expected flattened, so a
  /// nested table shows up as the items it can actually pay rather than as
  /// itself — the player reads the odds of getting a carp, not the odds of
  /// reaching the fish table and then a carp.
  ///
  /// Lines that describe the same drop are merged into one row. Flattening
  /// makes that ordinary: two nested tables can each carry coins, and two
  /// rows reading 10% is a worse answer than one reading 20%. Summing is
  /// exact here and only here, because a table yields exactly one pick and
  /// its lines are therefore mutually exclusive. Separate [DropRoll]s are
  /// independent events, which is why the merge lives at this level and not
  /// across [_buildDropChances].
  @visibleForTesting
  static List<EntityDropChance> dropRows(
    List<ItemDropType> entries, {
    required double rollChance,
    required bool bonus,
  }) {
    final total = entries.fold<double>(0, (sum, e) => sum + e.weight);
    if (total <= 0) return const [];

    final merged = <(ItemId, Rarity, int, int), EntityDropChance>{};
    for (final e in entries) {
      final maxCount = e.highCount > e.lowCount ? e.highCount : e.lowCount;
      final key = (e.id, e.rarity, e.lowCount, maxCount);
      final chance = rollChance * (e.weight / total);
      final seen = merged[key];
      merged[key] = EntityDropChance(
        itemId: e.id,
        name: e.id.definition.name,
        rarity: e.rarity,
        chance: (seen?.chance ?? 0) + chance,
        minCount: e.lowCount,
        maxCount: maxCount,
        bonus: bonus,
      );
    }

    // commonest first, so the chase drops sit at the bottom of the table
    final rows = merged.values.toList()
      ..sort((a, b) => b.chance.compareTo(a.chance));
    return rows;
  }

  /// One herbalism gather tick: consumes one count from the herb node and
  /// rolls how many herbs it gives against the herb's difficulty. A pick of
  /// none still uses the plant up.
  ///
  /// With [offline] set, [actionCount] picks are settled in one pass: the
  /// node gives up as many herbs as it has left, the drop table is rolled
  /// once per pick, and each pick pays the mean of its yield range rather
  /// than a fresh roll. That is the same expected haul as looping, which is
  /// what lets a stretch of time away resolve in one call.
  EncounterActionResult _executeHerbalismAction({
    required PlayerData playerState,
    required EncounterData encounter,
    required WorldData worldState,
    required InventoryData playerInventory,
    int actionCount = 1,
    bool offline = false,
    DateTime? at,
  }) {
    final result = EncounterActionResult();
    final stats = _playerDataService.getStatTotals(playerState, at: at);

    if (!_encounterService.herbalismConditionsMet(playerState, encounter)) {
      return result;
    }

    final e = encounter.entity!;
    final def = e.id.definition;
    if (def is! HerbEntityDefinition) return result;
    if (!meetsLevelRequirement(playerState, e.id, at: at)) return result;

    if (offline) {
      return _settleHerbalism(
        playerState: playerState,
        encounter: encounter,
        playerInventory: playerInventory,
        def: def,
        actionCount: actionCount,
        herbalismStat: stats[SkillId.HERBALISM] ?? 1,
      );
    }

    final gathered = _encounterService.rollHerbYield(
      herbalismStat: stats[SkillId.HERBALISM] ?? 1,
      defence: e.defence,
    );

    // one pick consumes one herb from the node; no hp/respawn cycle
    e.count--;
    result.actionsPerformed = 1;

    final rolled = _dropTableService.roll(def.weightedDropTable);
    final paid = _payOutDrops(
      [ObjectStack<ItemDropType>(id: rolled.id, count: gathered)],
      playerInventory,
      encounter.itemDrops,
      result,
    );

    // shown as the per-action feedback number on the encounter screen, 0
    // included
    result.damageDone = gathered;

    result.xp[SkillId.HERBALISM] = _xpFor(paid) * xpRateOf(SkillId.HERBALISM);
    result.xp = _playerDataService.applyXp(playerState, result.xp);

    return result;
  }

  /// A batch of [actionCount] picks, settled in one pass.
  ///
  /// A pick always costs one plant, whatever it gives, so the node caps the
  /// batch: what it cannot pay for is where the loop would have stopped, and
  /// the controller's conditions re-check stops it there.
  EncounterActionResult _settleHerbalism({
    required PlayerData playerState,
    required EncounterData encounter,
    required InventoryData playerInventory,
    required HerbEntityDefinition def,
    required int actionCount,
    required int herbalismStat,
  }) {
    final result = EncounterActionResult();
    final e = encounter.entity!;

    final picks = actionCount < e.count ? actionCount : e.count;
    if (picks <= 0) return result;

    // across a batch the tries average out, so the mean is paid per pick
    // instead of a random draw each - the same haul, without the draws.
    final meanYield = _encounterService.meanHerbYield(herbalismStat, e.defence);

    // the table is rolled once per pick; each roll's stack is then worth a
    // pick's yield, the way a single pick's stack is. the odd fraction of a
    // herb is rolled for rather than rounded, or a pick or two at a low
    // average would always come to nothing
    int whole(double herbs) {
      final sure = herbs.floor();
      return sure + (_yieldRng.nextDouble() < herbs - sure ? 1 : 0);
    }

    final drops = _dropTableService
        .rollMulitpleTimes(picks, def.weightedDropTable)
        .map(
          (stack) => ObjectStack<ItemDropType>(
            id: stack.id,
            count: whole(stack.count * meanYield),
          ),
        )
        .where((stack) => stack.count > 0)
        .toList();

    e.count -= picks;
    result.actionsPerformed = picks;

    final paid = _payOutDrops(
      drops,
      playerInventory,
      encounter.itemDrops,
      result,
    );

    double xp = 0;
    for (final drop in paid) {
      xp += drop.id.definition.xpValue * drop.count;
      result.damageDone += drop.count;
    }
    if (xp > 0) {
      result.xp[SkillId.HERBALISM] = xp * xpRateOf(SkillId.HERBALISM);
      result.xp = _playerDataService.applyXp(playerState, result.xp);
    }

    return result;
  }

  /// One fishing cast: rolls against the spot's difficulty and, when it
  /// catches, rolls what it caught.
  ///
  /// With [offline] set, [actionCount] casts are settled in one pass: the
  /// catches are the exact expected share of the casts rather than a roll
  /// each, and the drop table is rolled once per catch. A fishing spot never
  /// runs dry, so nothing caps the batch but the casts themselves.
  EncounterActionResult executeFishingAction({
    required PlayerData playerState,
    required EncounterData encounter,
    required WorldData world,
    required InventoryData playerInventory,
    int actionCount = 1,
    bool offline = false,
    DateTime? at,
  }) {
    final result = EncounterActionResult();
    final stats = _playerDataService.getStatTotals(playerState, at: at);

    if (!_encounterService.fishingConditionsMet(playerState, encounter)) {
      return result;
    }

    final e = encounter.entity!;
    // the spot asks for a Fishing level of its own, as an herb asks for
    // Herbalism, and a rod to fish it with
    if (!canWork(playerState, e.id, at: at)) return result;

    if (offline) {
      return _settleFishing(
        playerState: playerState,
        encounter: encounter,
        playerInventory: playerInventory,
        actionCount: actionCount,
        fishingStat: stats[SkillId.FISHING] ?? 1,
        fishingLevel: unlockLevel(playerState, SkillId.FISHING),
        maxHit: _castMaxHit(playerState, e, stats, at: at),
      );
    }

    // a cast is a cast whether or not it catches
    result.actionsPerformed = 1;

    // a cast deals damage to the pool. the pool never takes it: it stands
    // full for every cast, and its hitpoints are the measure of a catch —
    // a pool's worth lands one fish, and each further pool's worth of
    // overkill rolls the table again
    final fishing = stats[SkillId.FISHING] ?? 1;
    final maxHit = _castMaxHit(playerState, e, stats, at: at);
    final damage = _encounterService.calculateAttackDamage(
      attackerAttack: fishing,
      defenderDefense: e.defence,
      // uncapped: the overkill is what pays
      defenderHp: maxHit,
      weaponDamage: _playerDataService.swingDamage(
        playerState,
        SkillId.FISHING,
      ),
      multiplier: _playerDataService.strengthDamageMultiplier(
        playerState,
        at: at,
      ),
    );
    e.hitpoints = e.maxHitPoints;
    encounter.lastPlayerDamage = damage;
    result.damageDone = damage;

    if (damage <= 0) {
      return result; // miss/no progress this tick
    }

    // roll drops: only the fish this Fishing level reaches
    final def = e.id.definition;
    if (def is! EncounterEntityDefinition) return result;
    final catchTable = def.dropTableAt(
      unlockLevel(playerState, SkillId.FISHING),
    );
    if (catchTable.isEmpty) return result;
    result.catches = _encounterService.catchesFor(damage, e.maxHitPoints);
    // the top of what a cast can land, not of its damage roll: a range of
    // rolls all land the same number of fish, and every one of them is a
    // max catch. One fish is not one, though - at a spot a cast can't
    // overkill, every catch would light up
    result.maxHit =
        result.catches > 1 &&
        result.catches >= _encounterService.catchesFor(maxHit, e.maxHitPoints);
    final paid = _payOutDrops(
      [
        for (var i = 0; i < result.catches; i++)
          _dropTableService.roll(catchTable),
      ],
      playerInventory,
      encounter.itemDrops,
      result,
    );

    // each catch may come up with the water's reagents or its sunken cache
    // as well: paid beside the fish, and worth no fishing xp of their own
    _payOutDrops(
      _dropTableService.rollBonusMulitpleTimes(
        result.catches,
        def.rolledBonusDrops,
      ),
      playerInventory,
      encounter.itemDrops,
      result,
    );

    // xp is the fish's, each one of them, not the cast's
    result.xp[SkillId.FISHING] = _xpFor(paid) * xpRateOf(SkillId.FISHING);

    // Apply XP to player
    if (result.xp.isNotEmpty) {
      result.xp = _playerDataService.applyXp(playerState, result.xp);
    }

    return result;
  }

  /// The top of a cast's damage roll at [e]: the rod's damage, times what
  /// Fishing multiplies it by, soaked by the spot's defence and lifted by a
  /// strength stance - the same max hit an axe swings at a tree with.
  int _castMaxHit(
    PlayerData playerState,
    EncounterEntity e,
    Map<SkillId, int> stats, {
    DateTime? at,
  }) {
    final fishing = stats[SkillId.FISHING] ?? 1;
    final damage = _playerDataService.swingDamage(playerState, SkillId.FISHING);
    if (damage == null) {
      return _encounterService.computeMaxHit(
        attack: fishing,
        defense: e.defence,
      );
    }
    return _encounterService.weaponMaxHit(
      damage: damage,
      attack: fishing,
      defense: e.defence,
      multiplier: _playerDataService.strengthDamageMultiplier(
        playerState,
        at: at,
      ),
    );
  }

  /// A batch of [actionCount] casts, settled in one pass.
  ///
  /// A cast catches when its roll against the spot beats the spot, and
  /// catches again for each pool's worth of overkill, so the catches are the
  /// casts times that chance times the mean catches a landed cast makes -
  /// the exact mean rather than a roll each. The spot's hitpoints are left
  /// alone: they are the measure of a catch, and a spot replenishes rather
  /// than depleting.
  EncounterActionResult _settleFishing({
    required PlayerData playerState,
    required EncounterData encounter,
    required InventoryData playerInventory,
    required int actionCount,
    required int fishingStat,
    required int fishingLevel,
    required int maxHit,
  }) {
    final result = EncounterActionResult();
    final e = encounter.entity!;

    // every cast is an action, whether or not it caught anything
    result.actionsPerformed = actionCount;

    // casts that land, times the mean catches a landed cast makes off its
    // overkill
    final catches =
        (actionCount *
                _encounterService.chanceToHit(fishingStat, e.defence) *
                _encounterService.meanCatchesPerHit(maxHit, e.maxHitPoints))
            .round();
    if (catches <= 0) return result;

    // only the fish this Fishing level reaches, as a single cast rolls
    final def = e.id.definition as EncounterEntityDefinition;
    final catchTable = def.dropTableAt(fishingLevel);
    if (catchTable.isEmpty) return result;
    final drops = _payOutDrops(
      _dropTableService.rollMulitpleTimes(catches, catchTable),
      playerInventory,
      encounter.itemDrops,
      result,
    );
    // the water's reagents and cache ride along with the catches, as a
    // single cast pays them, and add no xp
    _payOutDrops(
      _dropTableService.rollBonusMulitpleTimes(catches, def.rolledBonusDrops),
      playerInventory,
      encounter.itemDrops,
      result,
    );

    double xp = 0;
    for (final drop in drops) {
      xp += drop.id.definition.xpValue * drop.count;
    }
    if (xp > 0) {
      result.xp[SkillId.FISHING] = xp * xpRateOf(SkillId.FISHING);
      result.xp = _playerDataService.applyXp(playerState, result.xp);
    }

    return result;
  }
}

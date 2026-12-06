import 'dart:math';

import 'package:rpg/services/buff_service.dart';
import 'package:rpg/utilities/util.dart';
import '../catalogs/entities/entities.dart';
import '../catalogs/zones/zones.dart';

import '../data/player_data.dart';
import '../data/combat_tuning.dart';
import '../data/skill_data.dart';

import '../services/equipment_service.dart';
import '../services/skill_service.dart';

class PlayerDataService {
  final BuffService _buffService;
  final EquipmentService _equipmentService;
  final SkillService _skillService;

  PlayerDataService({
    required BuffService buffService,
    required EquipmentService equpmentService,
    required SkillService skillService,
  }) : _buffService = buffService,
       _skillService = skillService,
       _equipmentService = equpmentService;

  // player data service is the excepiton of services not talkting to other services
  // becuase of the stat total calculation. Player data service will use buff, skill, and equipment
  // services to get stat totals.
  /// The player's stats as they stood at [at], defaulting to now. Only the
  /// buff half of the total moves with the clock, and only an offline settle
  /// asks about any instant but this one: it replays each segment of the gap
  /// against the buffs that were up for it.
  Map<SkillId, int> getStatTotals(PlayerData playerState, {DateTime? at}) =>
      getStatBreakdown(playerState, at: at).total;

  /// The player's combat level, by the same measure a creature's level is
  /// read back from its stats ([CombatType.levelOf]), so the two compare
  /// directly. Read off the totals — gear, potions and stance included — and
  /// off whichever of attack, ranged or magic the player hits hardest with.
  int combatLevel(PlayerData playerState, {DateTime? at}) {
    final stats = getStatTotals(playerState, at: at);
    final attack = [
      SkillId.ATTACK,
      SkillId.RANGED,
      SkillId.MAGIC,
    ].map((skill) => stats[skill] ?? 1).reduce(max);
    return CombatType.levelOf(
      attack: attack,
      defence: stats[SkillId.DEFENCE] ?? 1,
      // the health pool, which is what a creature's hitpoints are
      hitpoints: maxHitpointsFrom(stats),
    );
  }

  /// The player's health pool: the Hitpoints stat times
  /// [hitpointsPerStatPoint], the rate a creature's hitpoint weight pays
  /// out at too.
  int maxHitpoints(PlayerData playerState, {DateTime? at}) =>
      maxHitpointsFrom(getStatTotals(playerState, at: at));

  /// The same stats, with the sources kept apart: what the player has earned,
  /// what they are wearing, what they have drunk, and what the stance is
  /// lending them. [total] is exactly what [getStatTotals] answers — it is
  /// the same computation, so a readout that shows the split can never
  /// disagree with the number the game plays by.
  ///
  /// [stance] is separate rather than folded into [buffs] because it is not
  /// a buff: it comes off the action loop's boost bar and lands on one skill
  /// only. It is all zeroes whenever no stance is lending anything.
  ({
    Map<SkillId, int> skills,
    Map<SkillId, int> gear,
    Map<SkillId, int> buffs,
    Map<SkillId, int> stance,
    Map<SkillId, int> total,
  })
  getStatBreakdown(PlayerData playerState, {DateTime? at}) {
    Map<SkillId, int> skillStats = {};
    for (final s in playerState.skillData.entries) {
      skillStats[s.key] = _skillService.getLevel(s.value);
    }
    final equipmentStats = _equipmentService.getStatTotals(
      playerState.equipmentData,
    );
    final buffStats = _buffService.getBuffedStatTotal(
      playerState.buffData,
      playerState.currentZoneId,
      at: at,
    );

    final totals = Util.addMap(
      skillStats,
      Util.addMap(equipmentStats, buffStats),
    );
    final stanceStats = <SkillId, int>{};
    // a strength stance raises the stat it is spent on: flat points added,
    // the idle curve at an empty bar and the max curve at a full one. added
    // rather than multiplied, so a stance is worth the same however high
    // the skill it lands on already is. on attack, or the gathering skill on
    // a rock or tree, the swing's max hit is multiplied on top of this - see
    // [strengthDamageMultiplier]. strength itself is left alone so it can't
    // compound on itself, and speed shortens the interval instead.
    if (playerState.skillBoost != SkillId.SPEED &&
        playerState.skillBoost != SkillId.STRENGTH) {
      // DISABLED: the multiplicative version. it scaled the skill half of
      // the total by the sqrt curve, leaving gear out so a stance wasn't
      // worth more the better your equipment. kept intact so the curve can
      // be switched back on - note it read a *multiplier* off the player,
      // where the additive version reads the bar fill, so restoring it means
      // restoring what the action loop writes into PlayerData too.
      //
      // final bonus = boostStatBonus(totals[SkillId.STRENGTH] ?? 0);
      // // boostMultiplier is 1 + fill * bonus, so the fill is already in it
      // final scale =
      //     1 +
      //     bonus * kBoostIdleShare +
      //     (playerState.boostMultiplier - 1) * (1 - kBoostIdleShare);
      //
      // final base = skillStats[playerState.skillBoost] ?? 0;
      // final gear = (totals[playerState.skillBoost] ?? 0) - base;
      // totals[playerState.skillBoost] = (base * scale).round() + gear;

      final points = strengthBoostBonus(
        totals[SkillId.STRENGTH] ?? 0,
        playerState.boostFill,
      ).round();
      stanceStats[playerState.skillBoost] = points;
      totals[playerState.skillBoost] =
          (totals[playerState.skillBoost] ?? 0) + points;
    }

    return (
      skills: skillStats,
      gear: equipmentStats,
      buffs: buffStats,
      stance: stanceStats,
      total: totals,
    );
  }

  void setBoostFill(double fill, PlayerData playerState) {
    playerState.boostFill = fill;
  }

  /// The flat stat points a strength stance is worth at [fill]: the idle
  /// curve at an empty bar, the max curve at a full one, straight line
  /// between. The banner's `+n` renders this same number, so the readout
  /// and the stat can never disagree.
  double strengthBoostBonus(int strengthStat, double fill) {
    final idle = strengthIdleBonus(strengthStat);
    final max = strengthMaxBonus(strengthStat);
    return idle + (max - idle) * fill.clamp(0.0, 1.0);
  }

  /// What a strength stance multiplies a swing's max hit by: the stance
  /// boost off strength at the bar's fill, of which the equipped shape takes
  /// its strength affinity. 1 in every stance that doesn't swing harder -
  /// fast, defensive, and a strong stance with nothing to swing at.
  double strengthDamageMultiplier(PlayerData playerState, {DateTime? at}) {
    final boosted = playerState.skillBoost;
    if (boosted == SkillId.DEFENCE ||
        boosted == SkillId.SPEED ||
        boosted == SkillId.STRENGTH) {
      return 1.0;
    }
    final strength = getStatTotals(playerState, at: at)[SkillId.STRENGTH] ?? 0;
    final affinity = _equipmentService
        .affinityFor(boosted, playerState.equipmentData)
        .strength;
    return 1 + affinity * (stanceBoost(strength, playerState.boostFill) - 1);
  }

  /// What one swing of [skill]'s action deals before the attack multiplier;
  /// null for an action that does not swing at a pool (fishing, herbs).
  double? swingDamage(PlayerData playerState, SkillId skill) =>
      _equipmentService.swingDamageFor(skill, playerState.equipmentData);

  /// The `+n` the banner shows for a strength stance: the points it lends
  /// the stat it is spent on. Zero in the fast stance, and in a strength
  /// stance with nothing to lend itself to (a bench or a shop, where
  /// [setStance] leaves the boost on strength).
  int currentStrengthBoostPoints(PlayerData playerState) {
    final boosted = playerState.skillBoost;
    if (boosted == SkillId.SPEED || boosted == SkillId.STRENGTH) return 0;
    return getStatBreakdown(playerState).stance[boosted] ?? 0;
  }

  /// The stats a strength stance is lifting with the boost bar right now,
  /// and how far: [StatBoost.full] with the bar held full, [StatBoost.partial]
  /// part way up. Empty with the bar empty, and in a stance that lends
  /// nothing (fast, or strong with nothing to swing at).
  Map<SkillId, StatBoost> statBoosts(PlayerData playerState) {
    final boosted = playerState.skillBoost;
    final fill = playerState.boostFill;
    if (boosted == SkillId.SPEED || boosted == SkillId.STRENGTH || fill <= 0) {
      return const {};
    }
    return {boosted: fill >= 1.0 ? StatBoost.full : StatBoost.partial};
  }

  /// The skill the action loop's boost trains: speed in the fast stance,
  /// strength in every other. Every activity that runs the loop trains it,
  /// not just the ones that offer a stance picker.
  SkillId getBoostSkill(PlayerData playerState) {
    return boostTrainedSkill(playerState.skillBoost);
  }

  /// The stance is stored as the skill the action loop boosts.
  void setStance(Stance stance, PlayerData playerState) {
    playerState.stance = stance;
    // a pick, not a coercion: remembered across actions that can't offer it
    playerState.preferredStance = stance;
    if (stance == Stance.strong) {
      // the strong stance spends strength on whatever the open entity is
      // worked with - mining on a rock, woodcutting on a tree
      final definition = playerState.currentEntityViewId.definition;
      // a bench, a shop or no entity at all has no skill to lend the boost
      // to. strength stands in, and getStatTotals leaves it unscaled so it
      // can't compound on itself
      playerState.skillBoost = definition is EncounterEntityDefinition
          ? definition.entityType
          : SkillId.STRENGTH;
    } else if (stance == Stance.defensive) {
      playerState.skillBoost = SkillId.DEFENCE;
    } else if (stance == Stance.offensive) {
      playerState.skillBoost = SkillId.ATTACK;
    } else {
      playerState.skillBoost = SkillId.SPEED;
    }
  }

  /// Null when the boosted skill isn't one of the stance skills.
  Stance? getStance(PlayerData playerState) {
    return playerState.stance;
  }

  /// Called when an encounter starts: an entity that doesn't offer the
  /// current stance (fishing and herbalism offer none at all) drops the
  /// player back to fast.
  void coerceStanceFor(EncounterEntity entity, PlayerData playerState) {
    final allowed = stancesForEntity(entity);
    final current = getStance(playerState);
    final preferred = playerState.preferredStance;
    // the player's own pick comes back as soon as an action offers it again,
    // instead of staying lost to the last fast reset
    if (allowed.contains(preferred) && preferred != current) {
      setStance(preferred, playerState);
      // the view may not be on this entity yet: the boost follows it
      if (preferred == Stance.strong) {
        playerState.skillBoost = entity.entityType;
      }
      return;
    }
    if (current != null && allowed.contains(current)) return;
    resetStanceToFast(playerState);
  }

  /// Called when an activity that offers no stance at all starts: exploring
  /// and bench work. Only encounters coerce their own stance, so without
  /// this the stance a fight or a rock left behind keeps boosting the wrong
  /// skill — and keeps the action at its unreduced interval — for the whole
  /// session, with no picker on screen to put it back.
  void resetStanceToFast(PlayerData playerState) {
    playerState.skillBoost = SkillId.SPEED;
    playerState.stance = Stance.fast;
  }

  SkillData getSkillData(SkillId id, PlayerData playerState) {
    return playerState.skillData[id] ?? SkillData(name: id.name, xp: 0);
  }

  int getSkillLevel(SkillId id, PlayerData playerState) {
    return _skillService.getLevel(getSkillData(id, playerState));
  }

  double getSkillXp(SkillId id, PlayerData playerState) {
    return getSkillData(id, playerState).xp;
  }

  double getSkillProgress(SkillId id, PlayerData playerState) {
    return _skillService.percentProgressToLevelUp(
      getSkillData(id, playerState),
    );
  }

  /// [id]'s level and progress had it [xp] — see [SkillService.progressAtXp].
  int getSkillLevelAtXp(SkillId id, double xp, PlayerData playerState) {
    return _skillService.getLevelFromXp(xp, getSkillData(id, playerState));
  }

  double getSkillProgressAtXp(SkillId id, double xp, PlayerData playerState) {
    return _skillService.progressAtXp(xp, getSkillData(id, playerState));
  }

  double getNextLevelXp(SkillId id, PlayerData playerState) {
    return _skillService.nextLevelXp(getSkillData(id, playerState));
  }

  double getXpToLevelUp(SkillId id, PlayerData playerState) {
    return _skillService.xpToLevelUp(getSkillData(id, playerState));
  }

  /// Total xp [id] needs to stand at [level].
  double getXpAtLevel(SkillId id, int level, PlayerData playerState) {
    return _skillService.xpAtLevel(level, getSkillData(id, playerState));
  }

  int? getGoalLevel(SkillId id, PlayerData playerState) {
    return getSkillData(id, playerState).goalLevel;
  }

  void setGoalLevel(SkillId id, int level, PlayerData playerState) {
    getSkillData(id, playerState).goalLevel = level;
  }

  /// What one action of [id] pays, or null before it has paid anything. See
  /// [SkillData.lastActionXp].
  double? getLastActionXp(SkillId id, PlayerData playerState) {
    return getSkillData(id, playerState).lastActionXp;
  }

  void debugSetSkillLevel(SkillId id, int level, PlayerData playerState) {
    _skillService.setLevel(level, getSkillData(id, playerState));
  }

  // each point of stamina skill adds 10 to the stamina bar
  double getMaxStamina(PlayerData playerState, {DateTime? at}) {
    final staminaStat =
        getStatTotals(playerState, at: at)[SkillId.STAMINA] ?? 1;
    return 10.0 * (staminaStat < 1 ? 1 : staminaStat);
  }

  double getStaminaPercent(PlayerData playerState) {
    final max = getMaxStamina(playerState);
    if (max <= 0) return 0;
    return (playerState.stamina / max).clamp(0.0, 1.0);
  }

  /// Puts hp at [hp] outright, clamped to the pool. An offline settle
  /// resolves a whole stretch of a fight at once and writes the hp it
  /// arrived at, rather than replaying every hit and heal through
  /// [applyDamage] and [heal].
  void setHitpoints(int hp, PlayerData playerState, {DateTime? at}) {
    final maxHp = maxHitpoints(playerState, at: at);
    playerState.hitpoints = hp.clamp(0, maxHp);
  }

  void applyDamage(int damage, PlayerData playerState) {
    playerState.hitpoints -= damage;
    if (playerState.hitpoints < 0) {
      playerState.hitpoints = 0;
    }
  }

  // restore hitpoints, capped at the player's health pool
  void heal(int amount, PlayerData playerState) {
    if (amount <= 0) return;
    final maxHp = maxHitpoints(playerState);
    playerState.hitpoints += amount;
    if (playerState.hitpoints > maxHp) {
      playerState.hitpoints = maxHp;
    }
  }

  /// Stamina recovered per second per point of the recovery stat.
  static const double staminaRecoveryPerStat = 0.5;

  // the passive stamina regeneration rate from the recovery stat
  double staminaRecoveryPerSecond(PlayerData playerState, {DateTime? at}) {
    final recoveryStat =
        getStatTotals(playerState, at: at)[SkillId.RECOVERY] ?? 1;
    return staminaRecoveryPerStat * recoveryStat;
  }

  // clamped stamina adjustment: positive recovers, negative drains
  void changeStamina(double delta, PlayerData playerState, {DateTime? at}) {
    final max = getMaxStamina(playerState, at: at);
    playerState.stamina = (playerState.stamina + delta).clamp(0.0, max);
  }

  /// Moves the player to [id]. Arriving somewhere is also looking at it, and
  /// [PlayerData.currentZoneId]'s own setter is what carries the viewed zone
  /// along.
  void setCurrentZone(ZoneId id, PlayerData playerState) {
    playerState.currentZoneId = id;
  }

  ZoneId getCurrentZone(PlayerData playerState) {
    return playerState.currentZoneId;
  }

  /// Points the screens at [id] without moving the player - see
  /// [PlayerData.currentZoneViewId].
  void setViewedZone(ZoneId id, PlayerData playerState) {
    playerState.currentZoneViewId = id;
  }

  ZoneId getViewedZone(PlayerData playerState) {
    return playerState.currentZoneViewId;
  }

  /// Pays [xp] onto the player, raised by the xp bonus of any onyx worn,
  /// and returns what was actually paid so a report can show it.
  ///
  /// [isAction] is whether this pay is one action's worth, which is noted on
  /// the skill for the level goal tracker. The per-frame stance and recovery
  /// trickles pass false: they are not actions and would drown the number.
  Map<SkillId, double> applyXp(
    PlayerData playerState,
    Map<SkillId, double> xp, {
    bool isAction = true,
  }) {
    final percent = _equipmentService.xpPercentBonus(playerState.equipmentData);
    final paid = percent == 0
        ? xp
        : {
            for (final exp in xp.entries)
              exp.key: exp.value * (1 + percent / 100),
          };
    for (final exp in paid.entries) {
      final skill =
          playerState.skillData[exp.key] ?? SkillData(name: "error", xp: 1);
      _skillService.addXp(exp.value, skill);
      if (isAction) {
        _skillService.recordActionXp(
          exp.value,
          skill,
          average: _combatSkills.contains(exp.key),
        );
      }
    }
    return paid;
  }

  /// Skills paid per hit, whose action xp is a running average.
  static const _combatSkills = {
    SkillId.HITPOINTS,
    SkillId.ATTACK,
    SkillId.RANGED,
    SkillId.MAGIC,
    SkillId.DEFENCE,
  };
}

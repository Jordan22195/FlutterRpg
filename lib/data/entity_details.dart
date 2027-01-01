import '../catalogs/entities/entities.dart';
import '../catalogs/items/items.dart';
import 'skill_data.dart';
import 'swing_profile.dart';

/// One row of an entity's drop table: how likely the item is to land on a
/// single kill/gather, and how big the stack runs when it does.
class EntityDropChance {
  final ItemId itemId;
  final String name;

  /// The quality this line drops at. A table may list the same item more
  /// than once at different qualities, which is otherwise two identical
  /// looking rows.
  final Rarity rarity;

  /// Probability this drop lands on one kill (0..1).
  final double chance;

  final int minCount;
  final int maxCount;

  /// Rolled by a layered bonus roll rather than the main drop table.
  final bool bonus;

  /// The skill level this line opens at - a fish's own Fishing level - when
  /// the player hasn't reached it yet; 0 for a line that can drop now. A
  /// locked line has no [chance]: the table it would roll in is cut to what
  /// the player can catch.
  final int lockedUntil;

  bool get locked => lockedUntil > 0;

  const EntityDropChance({
    required this.itemId,
    required this.name,
    this.rarity = Rarity.COMMON,
    required this.chance,
    required this.minCount,
    required this.maxCount,
    required this.bonus,
    this.lockedUntil = 0,
  });

  /// True when the stack size varies (count..highCount).
  bool get hasCountRange => maxCount > minCount;
}

/// Snapshot of everything the entity details popup shows: the entity's own
/// stats, its drop table odds, and both sides of the combat roll resolved
/// against the player's current stats. Built by
/// [EncounterSystem.buildEntityDetails].
class EntityDetails {
  final EncounterEntity entity;

  /// Level gate for gathering the entity (herbs); 0 when ungated.
  final int requiredLevel;

  /// Estimated xp for consuming one count, matching the explore card.
  final double xpPerUnit;

  /// What one catch is worth on average to a fishing spot's skill: the fish
  /// table cut to the level the player has earned, weighted. 0 for anything
  /// that isn't fished.
  final double xpPerCatch;

  /// The player skill rolled against this entity (its [entityType]).
  final int playerSkillLevel;
  final int playerDefence;
  final int playerMaxHp;

  /// The player's chance for one action to land, and its damage ceiling.
  final double playerHitChance;
  final int playerMaxHit;

  /// Seconds one action against this entity takes right now, with whatever
  /// is equipped to perform it and whatever momentum the boost bar is
  /// holding. Standing still this is the idle timer's interval; mid-boost
  /// it is the shorter one the held button is producing, so the rates below
  /// move with the fight.
  final double playerActionInterval;

  /// Combat entities only: the entity's chance to land a hit on the player
  /// and how hard it hits. Both zero for everything else.
  final double entityHitChance;
  final int entityMaxHit;

  /// Herbs only: expected herbs per pick — its tries against the herb's
  /// difficulty, each worth one. 0 for
  /// every other entity, which yields one stack per successful action.
  final double expectedYield;

  final List<EntityDropChance> drops;

  /// What one of the player's swings deals before the attack multiplier —
  /// the equipped weapon's or tool's damage. 0 for an action that does not
  /// swing at a pool (fishing, herbs).
  final double playerSwingDamage;

  /// Whether a swing's leftover damage runs on into the next count rather
  /// than being lost - see [SwingProfile.overflow].
  final bool swingOverflows;

  const EntityDetails({
    required this.entity,
    required this.requiredLevel,
    required this.xpPerUnit,
    this.xpPerCatch = 0,
    required this.playerSkillLevel,
    required this.playerDefence,
    required this.playerMaxHp,
    required this.playerHitChance,
    required this.playerMaxHit,
    this.playerSwingDamage = 0,
    this.swingOverflows = false,
    required this.playerActionInterval,
    required this.entityHitChance,
    required this.entityMaxHit,
    required this.expectedYield,
    required this.drops,
  });

  SkillId get skill => entity.entityType;

  /// Whether the entity fights back, i.e. whether the incoming-damage
  /// section applies.
  bool get isCombat => entity is CombatEntity;

  /// Whether actions against this entity roll damage against its
  /// hitpoints. Fishing spots replenish and herbs are picked in one
  /// action, so neither has a damage/kill cycle.
  bool get usesDamage => skill != SkillId.FISHING && skill != SkillId.HERBALISM;

  double get playerMissChance => 1.0 - playerHitChance;

  /// Fish an average cast lands, misses included: the catch chance times
  /// the mean catches a landed cast makes, its damage uniform over
  /// 1..[playerMaxHit] — see [EncounterService.meanCatchesPerHit].
  double get playerAverageCatches {
    final pool = entity.maxHitPoints;
    if (playerMaxHit <= 0) return 0;
    if (pool <= 0) return playerHitChance;
    var total = 0;
    for (var d = 1; d <= playerMaxHit; d++) {
      total += (d + pool - 1) ~/ pool;
    }
    return playerHitChance * total / playerMaxHit;
  }

  /// [playerAverageCatches] at the player's own cast rate: the fish an hour
  /// of casting lands. 0 with no interval to divide by.
  double get playerCatchesPerHour {
    if (playerActionInterval <= 0) return 0;
    return playerAverageCatches * 3600 / playerActionInterval;
  }

  /// [playerCatchesPerHour] at [xpPerCatch] a catch: the Fishing xp an hour
  /// of casting pays.
  double get playerXpPerHour => playerCatchesPerHour * xpPerCatch;

  /// Picks an hour at the player's own rate: every action is a pick,
  /// whatever it gives, so this is just the action rate. 0 with no interval to divide by.
  double get picksPerHour =>
      playerActionInterval <= 0 ? 0 : 3600 / playerActionInterval;

  /// [picksPerHour] at [expectedYield] a pick: the herbs an hour yields.
  double get herbsPerHour => picksPerHour * expectedYield;

  /// The most fish one cast can land: a pool's worth of damage is a catch,
  /// and each further pool's worth of overkill rolls the table again — see
  /// [EncounterService.catchesFor].
  int get playerMaxCatch {
    final pool = entity.maxHitPoints;
    if (playerMaxHit <= 0) return 0;
    if (pool <= 0) return 1;
    return (playerMaxHit + pool - 1) ~/ pool;
  }

  /// Expected damage per action: the to-hit roll times the uniform
  /// 1..maxHit damage roll.
  double get playerAverageDamage => playerHitChance * (1 + playerMaxHit) / 2.0;

  /// Outgoing damage per second at the player's own action rate — the
  /// mirror of [entityDamagePerSecond], and what the two columns are read
  /// against each other for. 0 when nothing is being damaged.
  double get playerDamagePerSecond {
    if (!usesDamage || playerActionInterval <= 0) return 0;
    return playerAverageDamage / playerActionInterval;
  }

  /// Actions needed to take one count down from full hitpoints, misses and
  /// wasted overkill included, on the arithmetic a settle runs on
  /// ([SwingProfile.hitsToRemove]). Infinite when the player can't damage it
  /// at all.
  ///
  /// Overkill counts: a strong axe on a small tree wastes most of its swing,
  /// and dividing hitpoints by average damage would quote it far more xp an
  /// hour than it pays.
  double get actionsToKill {
    if (entity.maxHitPoints <= 0 || playerAverageDamage <= 0) {
      return double.infinity;
    }
    final swing = SwingProfile(
      hitChance: playerHitChance,
      maxHit: playerMaxHit,
      overflow: swingOverflows,
    );
    return swing.actionsForHits(swing.hitsToRemove(entity.maxHitPoints));
  }

  /// Whole counts cleared in an hour at the player's own action rate: how
  /// many kills, or nodes worked out. 0 when nothing can be cleared.
  double get killsPerHour {
    final toKill = actionsToKill;
    if (!usesDamage || !toKill.isFinite || playerActionInterval <= 0) return 0;
    return 3600 / (toKill * playerActionInterval);
  }

  /// [killsPerHour] at [xpPerUnit] a count: the xp an hour of clearing pays.
  double get clearXpPerHour => killsPerHour * xpPerUnit;

  /// The player's chance to turn aside an incoming swing. A blocked hit
  /// deals no damage and awards defence xp instead.
  double get blockChance => 1.0 - entityHitChance;

  double get entityAverageDamage => entityHitChance * (1 + entityMaxHit) / 2.0;

  /// Seconds between the entity's swings; 0 for non-combat entities.
  double get entityAttackInterval {
    final e = entity;
    return e is CombatEntity ? e.attackInterval : 0;
  }

  /// Incoming damage per second at the entity's swing rate.
  double get entityDamagePerSecond {
    final interval = entityAttackInterval;
    return interval <= 0 ? 0 : entityAverageDamage / interval;
  }
}

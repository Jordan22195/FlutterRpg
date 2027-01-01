import 'package:flutter/foundation.dart';

import 'skill_data.dart';

/// How fast each skill levels: the one lever to turn when pacing it
/// (design/PACING_PLAN.md).
///
/// A skill's rate multiplies whatever its actions pay. The xp on trees,
/// fish, recipes and zones sets how those compare with each other; the rate
/// sets the pace. Hours to 99 move in inverse: double a rate and the skill
/// takes half as long.
///
/// `flutter test tool/pacing_table.dart` prints the hours each rate gives,
/// and the rate each skill needs for its target.
///
/// - Attack, Defence and Hitpoints are xp per point of damage. Hitpoints is
///   paid on every fight whatever the stance, so to finish alongside the
///   other two it wants half their rate.
/// - Exploration also decides what level a player is on reaching each zone,
///   so a large change wants the zone levels recalculated.
const Map<SkillId, double> xpRates = {
  // combat
  SkillId.ATTACK: 1,
  SkillId.DEFENCE: 1,
  SkillId.HITPOINTS: 1 / 3,

  SkillId.EXPLORATION: 1,

  // gathering: the xp written on each tree, vein, fish and herb is what the
  // player gets, so these stay at 1 unless a whole skill wants turning
  // (design/GATHERING_PLAN.md)
  SkillId.WOODCUTTING: 1,
  SkillId.MINING: 1,
  SkillId.FISHING: 1,
  SkillId.HERBALISM: 1,

  // crafting
  SkillId.BLACKSMITHING: 1,
  SkillId.COOKING: 1,
  SkillId.LEATHERWORKING: 1,
  SkillId.FIREMAKING: 1,
  SkillId.ALCHEMY: 1,
  SkillId.ENCHANTING: 1,
  SkillId.JEWELCRAFTING: 1,

  // core, trained off the boost bar
  SkillId.STAMINA: 1,
  SkillId.SPEED: 1,
  SkillId.STRENGTH: 1,
  SkillId.RECOVERY: 1,
};

/// Rates a test puts in place of [xpRates]; empty in the game.
@visibleForTesting
Map<SkillId, double> debugXpRates = {};

/// What [skill]'s xp is multiplied by; 1 for a skill with no rate.
double xpRateOf(SkillId skill) => debugXpRates[skill] ?? xpRates[skill] ?? 1;

// ignore_for_file: constant_identifier_names

import 'package:rpg/data/skill_data.dart';

enum EquipmentMaterialId {
  NULL(MetalEquipmentParameters(fibLevel: 0, skillLevelRequirement: 0)),
  COPPER(MetalEquipmentParameters(fibLevel: 0, skillLevelRequirement: 1)),
  IRON(MetalEquipmentParameters(fibLevel: 2, skillLevelRequirement: 20)),
  STEEL(MetalEquipmentParameters(fibLevel: 3, skillLevelRequirement: 40)),
  MITHRIL(MetalEquipmentParameters(fibLevel: 4, skillLevelRequirement: 60)),
  ADAMANT(MetalEquipmentParameters(fibLevel: 5, skillLevelRequirement: 70)),
  RUNE(MetalEquipmentParameters(fibLevel: 6, skillLevelRequirement: 80)),
  DRAGON(MetalEquipmentParameters(fibLevel: 7, skillLevelRequirement: 90)),

  // The leathers, tanned at the Tannery from the hide each beast drops for
  // its level and stitched by Leatherworking. A leather piece splits its
  // rung two to one between attack and defence where plate puts all of it
  // into defence, so it leans on the offence rather than matching plate.
  // The names are a thickness ladder rather than a beast's: any beast high
  // enough drops the same hide. The top two run past the end of the metal
  // ladder, so they run up to the cap.
  ROUGH_LEATHER(
    LeatherEquipmentParameters(fibLevel: 0, skillLevelRequirement: 1),
  ),
  TANNED_LEATHER(
    LeatherEquipmentParameters(fibLevel: 2, skillLevelRequirement: 20),
  ),
  THICK_LEATHER(
    LeatherEquipmentParameters(fibLevel: 3, skillLevelRequirement: 40),
  ),
  RUGGED_LEATHER(
    LeatherEquipmentParameters(fibLevel: 4, skillLevelRequirement: 60),
  ),
  HARDENED_LEATHER(
    LeatherEquipmentParameters(fibLevel: 5, skillLevelRequirement: 70),
  ),
  WILDHIDE(LeatherEquipmentParameters(fibLevel: 6, skillLevelRequirement: 80)),
  ANCIENT_HIDE(
    LeatherEquipmentParameters(fibLevel: 7, skillLevelRequirement: 90),
  ),
  PRIMAL_HIDE(
    LeatherEquipmentParameters(fibLevel: 8, skillLevelRequirement: 95),
  ),
  MYTHIC_HIDE(
    LeatherEquipmentParameters(fibLevel: 9, skillLevelRequirement: 99),
  );

  // Added example values for iron

  // 1. The enum must declare a final variable to hold the data
  final EquipmentParameters parameters;

  // 2. The enum must have a const constructor to receive the data
  const EquipmentMaterialId(this.parameters);
}

class EquipmentParameters {
  final int fibLevel;
  final int skillLevelRequirement;
  final SkillId skillRequirement;
  final Map<SkillId, int> statWeight;

  const EquipmentParameters({
    required this.fibLevel,
    required this.skillRequirement,
    required this.skillLevelRequirement,
    required this.statWeight,
  });
}

class MetalEquipmentParameters extends EquipmentParameters {
  const MetalEquipmentParameters({
    required super.fibLevel,
    super.skillRequirement = SkillId.DEFENCE,

    required super.skillLevelRequirement,
    super.statWeight = const {SkillId.DEFENCE: 1},
  });
}

class LeatherEquipmentParameters extends EquipmentParameters {
  const LeatherEquipmentParameters({
    required super.fibLevel,
    super.skillRequirement = SkillId.DEFENCE,
    required super.skillLevelRequirement,
    super.statWeight = const {SkillId.ATTACK: 2, SkillId.DEFENCE: 1},
  });
}

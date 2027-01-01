import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/data/xp_tuning.dart';

/// A tier of enchantment that can be applied to equipment at the
/// enchanting bench. Consumes [inputs]; grants a random enchant name and
/// a random spread of combat stats totalling exactly [statTotal].
class EnchantRecipe {
  const EnchantRecipe({
    required this.id,
    required this.name,
    required this.levelRequirement,
    required this.statTotal,
    required this.inputs,
    required double xp,
  }) : baseXp = xp;

  final String id;
  final String name;

  /// Required enchanting skill level.
  final int levelRequirement;

  /// Total stat points the enchant grants (spread randomly).
  final int statTotal;

  /// Materials consumed per enchant.
  final Map<ItemId, int> inputs;

  /// The xp an enchant is authored at, before the skill's rate.
  final double baseXp;

  /// The xp an enchant pays: [baseXp] at Enchanting's rate ([xpRateOf]).
  double get xp => baseXp * xpRateOf(SkillId.ENCHANTING);
}

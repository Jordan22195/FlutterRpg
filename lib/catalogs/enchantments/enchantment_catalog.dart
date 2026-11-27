import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/enchantments/enchant_recipe.dart';
import 'package:rpg/data/skill_data.dart';

class EnchantmentCatalog {
  /// The combat stats an enchant can roll points into.
  static const List<SkillId> statPool = [
    SkillId.ATTACK,
    SkillId.STRENGTH,
    SkillId.DEFENCE,
    SkillId.HITPOINTS,
    SkillId.STAMINA,
    SkillId.SPEED,
    SkillId.RECOVERY,
  ];

  /// An enchant never carries both of these.
  static const (SkillId, SkillId) exclusivePair = (
    SkillId.SPEED,
    SkillId.STRENGTH,
  );

  /// The suffix an enchant takes ("... of the Boar"): named for whichever
  /// stat received the most points.
  static const Map<SkillId, String> nameForStat = {
    SkillId.ATTACK: 'Wolf',
    SkillId.STRENGTH: 'Boar',
    SkillId.DEFENCE: 'Bear',
    SkillId.HITPOINTS: 'Ox',
    SkillId.STAMINA: 'Stag',
    SkillId.SPEED: 'Eagle',
    SkillId.RECOVERY: 'Owl',
  };

  final List<EnchantRecipe> _recipes = const [
    EnchantRecipe(
      id: 'minor_enchant',
      name: 'Minor Enchant',
      levelRequirement: 1,
      statTotal: 2,
      inputs: {ItemId.ENCHANTING_DUST: 10},
      xp: 20,
    ),
    EnchantRecipe(
      id: 'lesser_enchant',
      name: 'Lesser Enchant',
      levelRequirement: 5,
      statTotal: 4,
      inputs: {ItemId.ENCHANTING_DUST: 20, ItemId.ENCHANTING_ESSENCE: 5},
      xp: 40,
    ),
    EnchantRecipe(
      id: 'greater_enchant',
      name: 'Greater Enchant',
      levelRequirement: 10,
      statTotal: 6,
      inputs: {ItemId.ENCHANTING_ESSENCE: 10, ItemId.ENCHANTING_RUNE: 3},
      xp: 80,
    ),
    EnchantRecipe(
      id: 'grand_enchant',
      name: 'Grand Enchant',
      levelRequirement: 20,
      statTotal: 9,
      inputs: {ItemId.ENCHANTING_RUNE: 8, ItemId.ENCHANTING_PRISM: 2},
      xp: 160,
    ),
    // the grand enchant again, with Tempest's storm shard standing in for
    // the two prisms
    EnchantRecipe(
      id: 'storm_enchant',
      name: 'Storm Enchant',
      levelRequirement: 20,
      statTotal: 9,
      inputs: {ItemId.ENCHANTING_RUNE: 8, ItemId.STORM_SHARD: 1},
      xp: 160,
    ),
    EnchantRecipe(
      id: 'soul_enchant',
      name: 'Soulbound Enchant',
      levelRequirement: 30,
      statTotal: 14,
      inputs: {ItemId.ENCHANTING_PRISM: 5, ItemId.SOUL_SHARD: 1},
      xp: 320,
    ),
  ];

  List<EnchantRecipe> get recipes => List.unmodifiable(_recipes);

  EnchantRecipe? recipeById(String id) {
    for (final r in _recipes) {
      if (r.id == id) return r;
    }
    return null;
  }
}

import 'package:rpg/catalogs/recipes/crafting_recipe.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/catalogs/recipes/data/alchemy_recipes.dart';
import 'package:rpg/catalogs/recipes/data/blacksmithing_recipes.dart';
import 'package:rpg/catalogs/recipes/data/cooking_recipes.dart';
import 'package:rpg/catalogs/recipes/data/firemaking_recipes.dart';
import 'package:rpg/catalogs/recipes/data/jewelcrafting_recipes.dart';
import 'package:rpg/catalogs/recipes/data/leatherworking_recipes.dart';

class RecipeCatalog {
  /// Every recipe, in skill order. The per-skill lists are the content;
  /// this is just their concatenation.
  static final List<CraftingRecipe> _recipes = [
    ...firemakingRecipes,
    ...cookingRecipes,
    ...blacksmithingRecipes,
    ...leatherworkingRecipes,
    ...jewelcraftingRecipes,
    ...alchemyRecipes,
  ];

  List<CraftingRecipe> get recipes => List.unmodifiable(_recipes);

  List<CraftingRecipe> recipesForSkill(SkillId skill) {
    return _recipes.where((r) => r.skill == skill).toList();
  }

  /// Whether [recipeId] names a recipe the catalog still ships. A save can
  /// hold an id a later release moved or retired.
  bool hasRecipe(String recipeId) => _recipes.any((r) => r.id == recipeId);

  CraftingRecipe recipeById(String recipeId) {
    try {
      return _recipes.firstWhere((r) => r.id == recipeId);
    } catch (_) {
      return CraftingRecipe(
        id: "id",
        name: "name",
        skill: SkillId.NULL,
        levelRequirement: 0,
        inputs: {},
        output: [],
        xp: 0,
      );
    }
  }
}

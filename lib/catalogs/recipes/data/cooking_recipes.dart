import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/recipes/crafting_recipe.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/services/weighted_drop_table_service.dart';

/// Cooking. One recipe per raw food; the BURNT_FOOD entry in each
/// output table is reweighted per craft against the player's cooking level.
///
/// A fish cooks at the Fishing level that catches it, so whatever the line
/// brings in, the fire can take; the meats sit at the level of the creature
/// that drops them.
const List<CraftingRecipe> cookingRecipes = [
  // Each fish pays a little more than the one before it, paced so 1 to 99
  // takes about thirty days of three-second cooks with no speed boost. The
  // early fish pay more of their level's xp, so the first stretches stay
  // short, and the crayfish at 7 and sturgeon at 70 split what were long
  // waits on one fish. Meat sits with the fish that open at its level.
  // Cooking
  CraftingRecipe(
    id: 'cook_chicken',
    name: 'Cooked Chicken',
    skill: SkillId.COOKING,
    levelRequirement: 1,
    xp: 3,
    inputs: {ItemId.CHICKEN_MEAT: 1},
    output: [
      WeightedDropTableEntry(id: ItemId.COOKED_CHICKEN, count: 1, weight: 1),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  CraftingRecipe(
    id: 'cook_beef',
    name: 'Cooked Beef',
    skill: SkillId.COOKING,
    levelRequirement: 5,
    xp: 3,
    inputs: {ItemId.COW_MEAT: 1},
    output: [
      WeightedDropTableEntry(id: ItemId.COOKED_BEEF, count: 1, weight: 1),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  CraftingRecipe(
    id: 'cook_minnow',
    name: 'Cooked Meat',
    skill: SkillId.COOKING,
    levelRequirement: 1,
    xp: 2,

    inputs: {ItemId.MINNOW: 1},
    output: [
      WeightedDropTableEntry(id: ItemId.COOKED_MINNOW, count: 1, weight: 1),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  CraftingRecipe(
    id: "cook_carp",
    name: "Cooked Carp",
    skill: SkillId.COOKING,
    levelRequirement: 5,
    xp: 3,
    inputs: {ItemId.CARP: 1},
    output: [
      WeightedDropTableEntry(id: ItemId.COOKED_CARP, count: 1, weight: 1),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  CraftingRecipe(
    id: "cook_crayfish",
    name: "Cooked Crayfish",
    skill: SkillId.COOKING,
    levelRequirement: 7,
    xp: 3.5,
    inputs: {ItemId.CRAYFISH: 1},
    output: [
      WeightedDropTableEntry(id: ItemId.COOKED_CRAYFISH, count: 1, weight: 1),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  CraftingRecipe(
    id: "cook_bluegill",
    name: "Cooked Bluegill",
    skill: SkillId.COOKING,
    levelRequirement: 10,
    xp: 4,
    inputs: {ItemId.BLUEGILL: 1},
    output: [
      WeightedDropTableEntry(id: ItemId.COOKED_BLUEGILL, count: 1, weight: 1),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  CraftingRecipe(
    id: "cook_trout",
    name: "Cooked Trout",
    skill: SkillId.COOKING,
    levelRequirement: 15,
    xp: 5,
    inputs: {ItemId.TROUT: 1},
    output: [
      WeightedDropTableEntry(id: ItemId.COOKED_TROUT, count: 1, weight: 1),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  CraftingRecipe(
    id: "cook_pike",
    name: "Cooked Pike",
    skill: SkillId.COOKING,
    levelRequirement: 20,
    xp: 5.5,
    inputs: {ItemId.PIKE: 1},
    output: [
      WeightedDropTableEntry(id: ItemId.COOKED_PIKE, count: 1, weight: 1),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  CraftingRecipe(
    id: "cook_bog_eel",
    name: "Cooked Bog Eel",
    skill: SkillId.COOKING,
    levelRequirement: 20,
    xp: 5.5,
    inputs: {ItemId.BOG_EEL: 1},
    output: [
      WeightedDropTableEntry(id: ItemId.COOKED_BOG_EEL, count: 1, weight: 1),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  CraftingRecipe(
    id: "cook_salmon",
    name: "Cooked Salmon",
    skill: SkillId.COOKING,
    levelRequirement: 35,
    xp: 6,
    inputs: {ItemId.SALMON: 1},
    output: [
      WeightedDropTableEntry(id: ItemId.COOKED_SALMON, count: 1, weight: 1),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  CraftingRecipe(
    id: "cook_catfish",
    name: "Cooked Catfish",
    skill: SkillId.COOKING,
    levelRequirement: 45,
    xp: 6.2,
    inputs: {ItemId.CATFISH: 1},
    output: [
      WeightedDropTableEntry(id: ItemId.COOKED_CATFISH, count: 1, weight: 1),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  CraftingRecipe(
    id: "cook_bass",
    name: "Cooked Bass",
    skill: SkillId.COOKING,
    levelRequirement: 55,
    xp: 7.9,
    inputs: {ItemId.BASS: 1},
    output: [
      WeightedDropTableEntry(id: ItemId.COOKED_BASS, count: 1, weight: 1),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  CraftingRecipe(
    id: "cook_whitefish",
    name: "Cooked Whitefish",
    skill: SkillId.COOKING,
    levelRequirement: 60,
    xp: 9.6,
    inputs: {ItemId.WHITEFISH: 1},
    output: [
      WeightedDropTableEntry(id: ItemId.COOKED_WHITEFISH, count: 1, weight: 1),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  CraftingRecipe(
    id: "cook_sturgeon",
    name: "Cooked Sturgeon",
    skill: SkillId.COOKING,
    levelRequirement: 70,
    xp: 11,
    inputs: {ItemId.STURGEON: 1},
    output: [
      WeightedDropTableEntry(id: ItemId.COOKED_STURGEON, count: 1, weight: 1),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  CraftingRecipe(
    id: "cook_tuna",
    name: "Cooked Tuna",
    skill: SkillId.COOKING,
    levelRequirement: 80,
    xp: 12,
    inputs: {ItemId.TUNA: 1},
    output: [
      WeightedDropTableEntry(id: ItemId.COOKED_TUNA, count: 1, weight: 1),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  CraftingRecipe(
    id: "cook_swordfish",
    name: "Cooked Swordfish",
    skill: SkillId.COOKING,
    levelRequirement: 86,
    xp: 15.4,
    inputs: {ItemId.SWORDFISH: 1},
    output: [
      WeightedDropTableEntry(id: ItemId.COOKED_SWORDFISH, count: 1, weight: 1),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  CraftingRecipe(
    id: "cook_shark",
    name: "Cooked Shark",
    skill: SkillId.COOKING,
    levelRequirement: 93,
    xp: 20.6,
    inputs: {ItemId.SHARK: 1},
    output: [
      WeightedDropTableEntry(id: ItemId.COOKED_SHARK, count: 1, weight: 1),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  // Species meats: each cooks at the level of the beast that drops it.
  CraftingRecipe(
    id: "cook_bear_rump",
    name: "Cooked Bear Rump",
    skill: SkillId.COOKING,
    levelRequirement: 20,
    xp: 4.5,
    inputs: {ItemId.BEAR_RUMP: 1},
    output: [
      WeightedDropTableEntry(id: ItemId.COOKED_BEAR_RUMP, count: 1, weight: 1),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  CraftingRecipe(
    id: "cook_toad_legs",
    name: "Cooked Toad Legs",
    skill: SkillId.COOKING,
    levelRequirement: 12,
    xp: 4,
    inputs: {ItemId.TOAD_LEGS: 1},
    output: [
      WeightedDropTableEntry(id: ItemId.COOKED_TOAD_LEGS, count: 1, weight: 1),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  CraftingRecipe(
    id: "cook_crab_meat",
    name: "Cooked Crab Meat",
    skill: SkillId.COOKING,
    levelRequirement: 20,
    xp: 4.5,
    inputs: {ItemId.CRAB_MEAT: 1},
    output: [
      WeightedDropTableEntry(id: ItemId.COOKED_CRAB_MEAT, count: 1, weight: 1),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  CraftingRecipe(
    id: "cook_turtle_meat",
    name: "Cooked Turtle Meat",
    skill: SkillId.COOKING,
    levelRequirement: 33,
    xp: 6,
    inputs: {ItemId.TURTLE_MEAT: 1},
    output: [
      WeightedDropTableEntry(
        id: ItemId.COOKED_TURTLE_MEAT,
        count: 1,
        weight: 1,
      ),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  CraftingRecipe(
    id: "cook_hippo_rump",
    name: "Cooked Hippo Rump",
    skill: SkillId.COOKING,
    levelRequirement: 33,
    xp: 6,
    inputs: {ItemId.HIPPO_RUMP: 1},
    output: [
      WeightedDropTableEntry(id: ItemId.COOKED_HIPPO_RUMP, count: 1, weight: 1),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  // Tiered meat (LootClass.BEAST): one per MeatTier, opening around
  // the level its beasts are fought at.
  CraftingRecipe(
    id: "cook_scrawny_meat",
    name: "Cooked Scrawny Meat",
    skill: SkillId.COOKING,
    levelRequirement: 1,
    xp: 3,
    inputs: {ItemId.SCRAWNY_MEAT: 1},
    output: [
      WeightedDropTableEntry(
        id: ItemId.COOKED_SCRAWNY_MEAT,
        count: 1,
        weight: 1,
      ),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  CraftingRecipe(
    id: "cook_gamey_meat",
    name: "Cooked Gamey Meat",
    skill: SkillId.COOKING,
    levelRequirement: 5,
    xp: 3.5,
    inputs: {ItemId.GAMEY_MEAT: 1},
    output: [
      WeightedDropTableEntry(id: ItemId.COOKED_GAMEY_MEAT, count: 1, weight: 1),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  CraftingRecipe(
    id: "cook_lean_meat",
    name: "Cooked Lean Meat",
    skill: SkillId.COOKING,
    levelRequirement: 20,
    xp: 5.5,
    inputs: {ItemId.LEAN_MEAT: 1},
    output: [
      WeightedDropTableEntry(id: ItemId.COOKED_LEAN_MEAT, count: 1, weight: 1),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  CraftingRecipe(
    id: "cook_marbled_meat",
    name: "Cooked Marbled Meat",
    skill: SkillId.COOKING,
    levelRequirement: 40,
    xp: 7,
    inputs: {ItemId.MARBLED_MEAT: 1},
    output: [
      WeightedDropTableEntry(
        id: ItemId.COOKED_MARBLED_MEAT,
        count: 1,
        weight: 1,
      ),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  CraftingRecipe(
    id: "cook_hearty_meat",
    name: "Cooked Hearty Meat",
    skill: SkillId.COOKING,
    levelRequirement: 55,
    xp: 8,
    inputs: {ItemId.HEARTY_MEAT: 1},
    output: [
      WeightedDropTableEntry(
        id: ItemId.COOKED_HEARTY_MEAT,
        count: 1,
        weight: 1,
      ),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  CraftingRecipe(
    id: "cook_prime_meat",
    name: "Cooked Prime Meat",
    skill: SkillId.COOKING,
    levelRequirement: 65,
    xp: 10,
    inputs: {ItemId.PRIME_MEAT: 1},
    output: [
      WeightedDropTableEntry(id: ItemId.COOKED_PRIME_MEAT, count: 1, weight: 1),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  CraftingRecipe(
    id: "cook_wild_meat",
    name: "Cooked Wild Meat",
    skill: SkillId.COOKING,
    levelRequirement: 75,
    xp: 12.5,
    inputs: {ItemId.WILD_MEAT: 1},
    output: [
      WeightedDropTableEntry(id: ItemId.COOKED_WILD_MEAT, count: 1, weight: 1),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  CraftingRecipe(
    id: "cook_ancient_meat",
    name: "Cooked Ancient Meat",
    skill: SkillId.COOKING,
    levelRequirement: 85,
    xp: 15,
    inputs: {ItemId.ANCIENT_MEAT: 1},
    output: [
      WeightedDropTableEntry(
        id: ItemId.COOKED_ANCIENT_MEAT,
        count: 1,
        weight: 1,
      ),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  CraftingRecipe(
    id: "cook_primal_meat",
    name: "Cooked Primal Meat",
    skill: SkillId.COOKING,
    levelRequirement: 92,
    xp: 19,
    inputs: {ItemId.PRIMAL_MEAT: 1},
    output: [
      WeightedDropTableEntry(
        id: ItemId.COOKED_PRIMAL_MEAT,
        count: 1,
        weight: 1,
      ),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
  CraftingRecipe(
    id: "cook_mythic_meat",
    name: "Cooked Mythic Meat",
    skill: SkillId.COOKING,
    levelRequirement: 97,
    xp: 22,
    inputs: {ItemId.MYTHIC_MEAT: 1},
    output: [
      WeightedDropTableEntry(
        id: ItemId.COOKED_MYTHIC_MEAT,
        count: 1,
        weight: 1,
      ),
      WeightedDropTableEntry(id: ItemId.BURNT_FOOD, count: 1, weight: 1),
    ],
  ),
];

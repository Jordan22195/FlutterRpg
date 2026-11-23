import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/recipes/recipes.dart';
import 'package:rpg/data/skill_data.dart';

/// The leatherworking ladder: nine leather tiers, each tanned from its
/// generic hide and stitched across the same nine shapes. Generated from a
/// tier table, so these assert the table makes the ladder the design calls
/// for, the way blacksmithing_ladder_test does for metal.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final recipes = RecipeCatalog().recipesForSkill(SkillId.LEATHERWORKING);
  CraftingRecipe byId(String id) => recipes.firstWhere(
    (r) => r.id == id,
    orElse: () => throw StateError('no recipe $id'),
  );

  // tier -> the level it opens at, the level its gear is worn at
  const bases = <LeatherTier, int>{
    LeatherTier.ROUGH: 1,
    LeatherTier.TANNED: 20,
    LeatherTier.THICK: 40,
    LeatherTier.RUGGED: 60,
    LeatherTier.HARDENED: 70,
    LeatherTier.WILD: 80,
    LeatherTier.ANCIENT: 90,
    LeatherTier.PRIMAL: 95,
    LeatherTier.MYTHIC: 99,
  };

  // shape -> leather it eats
  const pieces = <String, int>{
    'coif': 1,
    'bracers': 1,
    'chest': 3,
    'gloves': 1,
    'belt': 1,
    'pants': 3,
    'boots': 1,
    'spaulders': 2,
    'cloak': 1,
  };

  String stitchId(LeatherTier t, String piece) =>
      'stitch_${t.material.name.toLowerCase()}_$piece';

  test('every tier tans its hide and stitches all nine shapes', () {
    for (final tier in LeatherTier.values) {
      final tan = byId('tan_${tier.hide.name.toLowerCase()}');
      expect(tan.inputs, {tier.hide: 1});
      expect(tan.output.single.id, tier.leather);
      expect(tan.rollsBonusOutput, isTrue);
      for (final piece in pieces.keys) {
        final recipe = byId(stitchId(tier, piece));
        final out = recipe.output.single.id.definition;
        expect(out, isA<EquipmentItemDefinition>());
        expect((out as EquipmentItemDefinition).materialId, tier.material);
      }
    }
  });

  test('a tier opens where its gear is worn, and its tan opens it', () {
    for (final MapEntry(key: tier, value: base) in bases.entries) {
      expect(tier.material.parameters.skillLevelRequirement, base);
      expect(
        byId('tan_${tier.hide.name.toLowerCase()}').levelRequirement,
        base,
      );
      for (final piece in pieces.keys) {
        expect(
          byId(stitchId(tier, piece)).levelRequirement,
          greaterThanOrEqualTo(base),
        );
      }
    }
  });

  test('a shape eats the same leather in every tier', () {
    for (final tier in LeatherTier.values) {
      for (final MapEntry(key: piece, value: leather) in pieces.entries) {
        expect(byId(stitchId(tier, piece)).inputs, {tier.leather: leather});
      }
    }
  });

  test('nothing asks for a level past the cap', () {
    for (final r in recipes) {
      expect(r.levelRequirement, lessThanOrEqualTo(99), reason: r.id);
    }
  });

  test('a tier\'s last shape reaches the next tier\'s first level', () {
    final tiers = LeatherTier.values;
    for (var i = 0; i < tiers.length - 1; i++) {
      final tail = byId(stitchId(tiers[i], 'cloak')).levelRequirement;
      expect(tail, greaterThanOrEqualTo(bases[tiers[i + 1]]!), reason: '$i');
    }
  });

  test('shapes open in order within a tier', () {
    for (final tier in LeatherTier.values) {
      final levels = [
        for (final piece in pieces.keys)
          byId(stitchId(tier, piece)).levelRequirement,
      ];
      expect(levels, [...levels]..sort(), reason: tier.name);
    }
  });

  test('xp a leather rises up the rungs and up the tiers', () {
    double perLeather(LeatherTier t, String piece) =>
        byId(stitchId(t, piece)).xp / pieces[piece]!;
    for (final tier in LeatherTier.values) {
      expect(perLeather(tier, 'cloak'), greaterThan(perLeather(tier, 'coif')));
    }
    final tiers = LeatherTier.values;
    for (var i = 1; i < tiers.length; i++) {
      expect(
        perLeather(tiers[i], 'coif'),
        greaterThan(perLeather(tiers[i - 1], 'coif')),
      );
    }
  });

  test('every legacy hide still tans into the tier it sat at', () {
    const legacy = <ItemId, LeatherTier>{
      ItemId.COW_HIDE: LeatherTier.ROUGH,
      ItemId.WOLF_PELT: LeatherTier.ROUGH,
      ItemId.BEAR_HIDE: LeatherTier.TANNED,
      ItemId.HIPPO_HIDE: LeatherTier.TANNED,
      ItemId.ANIMAL_PELT: LeatherTier.THICK,
      ItemId.MURKJAW_HIDE: LeatherTier.THICK,
      ItemId.CROCODILE_HIDE: LeatherTier.THICK,
      ItemId.SERPENT_SCALE: LeatherTier.RUGGED,
      ItemId.SABERTOOTH_PELT: LeatherTier.RUGGED,
    };
    for (final MapEntry(key: hide, value: tier) in legacy.entries) {
      final tan = byId('tan_${hide.name.toLowerCase()}');
      expect(tan.inputs, {hide: 1});
      expect(tan.output.single.id, tier.leather);
    }
  });

  test('the recipe ids are the save format', () {
    // a saved craft queue names these; renaming one orphans it
    expect(
      recipes.map((r) => r.id),
      containsAll([
        'tan_thin_hide',
        'tan_mythic_pelt',
        'tan_cow_hide',
        'stitch_rough_leather_coif',
        'stitch_rough_leather_chest',
        'stitch_wildhide_pants',
        'stitch_mythic_hide_cloak',
      ]),
    );
    expect(recipes.length, LeatherTier.values.length * (1 + pieces.length) + 9);
  });
}

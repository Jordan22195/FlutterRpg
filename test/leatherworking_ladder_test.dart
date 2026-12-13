import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/recipes/recipes.dart';
import 'package:rpg/data/equipment_data.dart';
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

  // shape -> leather it eats, in the order the shapes open
  const pieces = <String, int>{
    'boots': 1,
    'spaulders': 2,
    'pants': 3,
    'belt': 1,
    'cloak': 1,
    'gloves': 1,
    'chest': 3,
    'bracers': 1,
    'coif': 1,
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

  test('rough leather spaulders open at 3 and the pants at 5', () {
    final spaulders = byId(stitchId(LeatherTier.ROUGH, 'spaulders'));
    final pants = byId(stitchId(LeatherTier.ROUGH, 'pants'));
    expect(spaulders.levelRequirement, 3);
    expect(spaulders.output.single.id, ItemId.ROUGH_LEATHER_SPAULDERS);
    expect(pants.levelRequirement, 5);
    expect(pants.output.single.id, ItemId.ROUGH_LEATHER_PANTS);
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
      final tail = byId(stitchId(tiers[i], pieces.keys.last)).levelRequirement;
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
      expect(perLeather(tier, 'coif'), greaterThan(perLeather(tier, 'boots')));
    }
    final tiers = LeatherTier.values;
    for (var i = 1; i < tiers.length; i++) {
      expect(
        perLeather(tiers[i], 'boots'),
        greaterThan(perLeather(tiers[i - 1], 'boots')),
      );
    }
  });

  test('at the same level, leather and metal open different slots', () {
    // each leather tier against the metal that opens at the same level
    const pairs = <LeatherTier, String>{
      LeatherTier.ROUGH: 'copper',
      LeatherTier.TANNED: 'iron',
      LeatherTier.THICK: 'steel',
      LeatherTier.RUGGED: 'mithril',
      LeatherTier.HARDENED: 'adamant',
      LeatherTier.WILD: 'rune',
      LeatherTier.ANCIENT: 'dragon',
    };
    final smithing = RecipeCatalog().recipesForSkill(SkillId.BLACKSMITHING);
    ArmorSlots? slotOf(CraftingRecipe r) =>
        switch (r.output.single.id.definition) {
          final EquipmentItemDefinition d => d.armorSlot,
          _ => null,
        };
    // slot -> the level it opens at, for the slots both skills make
    Map<ArmorSlots, int> opens(Iterable<CraftingRecipe> rs) => {
      for (final r in rs)
        if (slotOf(r) case final slot?) slot: r.levelRequirement,
    };

    for (final MapEntry(key: tier, value: metal) in pairs.entries) {
      final leather = opens(
        recipes.where(
          (r) => r.id.startsWith('stitch_${tier.material.name.toLowerCase()}_'),
        ),
      );
      final metalOpens = opens(
        smithing.where((r) => r.id.startsWith('forge_${metal}_')),
      );
      final shared = leather.keys.toSet().intersection(metalOpens.keys.toSet());
      expect(shared.length, 8, reason: '${tier.name}: $shared');
      leather.removeWhere((slot, _) => !shared.contains(slot));
      metalOpens.removeWhere((slot, _) => !shared.contains(slot));

      List<ArmorSlots> order(Map<ArmorSlots, int> m) =>
          (m.entries.toList()..sort((a, b) => a.value.compareTo(b.value)))
              .map((e) => e.key)
              .toList();
      // the first three slots each skill opens are three different slots
      expect(
        order(
          leather,
        ).take(3).toSet().intersection(order(metalOpens).take(3).toSet()),
        isEmpty,
        reason: '${tier.name} vs $metal open the same slots first',
      );

      // and at every level in the band, until both have every slot, the
      // two have opened different sets
      final last = [...leather.values, ...metalOpens.values].reduce(max);
      final first = [...leather.values, ...metalOpens.values].reduce(min);
      for (var level = first; level < last; level++) {
        Set<ArmorSlots> at(Map<ArmorSlots, int> m) => {
          for (final e in m.entries)
            if (e.value <= level) e.key,
        };
        expect(
          at(leather),
          isNot(equals(at(metalOpens))),
          reason: '${tier.name} and $metal match at level $level',
        );
      }
    }
  });

  test('the recipe ids are the save format', () {
    // a saved craft queue names these; renaming one orphans it
    expect(
      recipes.map((r) => r.id),
      containsAll([
        'tan_thin_hide',
        'tan_mythic_pelt',
        'stitch_rough_leather_coif',
        'stitch_rough_leather_chest',
        'stitch_wildhide_pants',
        'stitch_mythic_hide_cloak',
      ]),
    );
    expect(recipes.length, LeatherTier.values.length * (1 + pieces.length));
  });
}

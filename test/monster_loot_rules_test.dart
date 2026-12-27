import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/recipes/recipe_catalog.dart';
import 'package:rpg/data/item_drop_type.dart';

/// design/MONSTER_LOOT_CLASSES.md: what every monster must be able to drop,
/// counted over everything it can drop — main table, bonus rolls, and the
/// derived reagent and hide.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final monsters = {
    for (final id in EntityId.values)
      if (id.definition case final CombatEntityDefinition def) id: def,
  };

  Set<ItemId> dropsOf(CombatEntityDefinition def) => {
    for (final drop in def.itemDrops.flattened) drop.id,
    for (final roll in def.rolledBonusDrops)
      for (final drop in roll.entries.flattened) drop.id,
  };

  final recipeInputs = {
    for (final recipe in RecipeCatalog().recipes) ...recipe.inputs.keys,
  };

  // monsters cut down to their junk on purpose in the loot review: every
  // bat drops guano and wings, nothing else
  final junkOnly = {
    for (final MapEntry(:key, :value) in monsters.entries)
      if (value.archetype == giantBat) key,
  };

  test('every monster can drop at least 3 distinct items', () {
    final failures = [
      for (final MapEntry(:key, :value) in monsters.entries)
        if (!junkOnly.contains(key) && dropsOf(value).length < 3)
          '${key.name}: ${dropsOf(value).map((i) => i.name).toList()}',
    ];
    expect(failures, isEmpty, reason: failures.join('\n'));
  });

  test('every monster can drop a crafting material', () {
    final failures = [
      for (final MapEntry(:key, :value) in monsters.entries)
        if (!junkOnly.contains(key) &&
            !dropsOf(value).any(recipeInputs.contains))
          key.name,
    ];
    expect(failures, isEmpty, reason: failures.join('\n'));
  });

  test('each class drops its kind of material', () {
    final bars = {
      ItemId.COPPER_BAR,
      ItemId.IRON_BAR,
      ItemId.STEEL_BAR,
      ItemId.MITHRIL_BAR,
      ItemId.ADAMANTITE_BAR,
      ItemId.RUNITE_BAR,
      ItemId.DRAGON_BAR,
    };
    final enchanting = {
      ItemId.ENCHANTING_DUST,
      ItemId.ENCHANTING_ESSENCE,
      ItemId.ENCHANTING_RUNE,
      ItemId.ENCHANTING_PRISM,
      ItemId.SOUL_SHARD,
    };
    final meats = {for (final tier in MeatTier.values) tier.meat};
    final failures = <String>[];
    for (final MapEntry(:key, :value) in monsters.entries) {
      final drops = dropsOf(value);
      bool any(Set<ItemId> kind) => drops.any(kind.contains);
      final ok = switch (value.archetype.lootClass) {
        // one that turned the class lines off drops its own meat instead
        LootClass.BEAST => any(meats) || !value.dropsClassItems,
        LootClass.ELEMENTAL => any(enchanting),
        LootClass.GOLEM => any(bars) && drops.contains(ItemId.COAL),
        LootClass.HUMANOID =>
          drops.contains(ItemId.COINS) &&
              any(bars) &&
              // a dungeon boss pays its food raw
              (value.isDungeonBoss
                  ? any({
                      for (final d in LootClass.rawFoodFor(value.fibLevel))
                        d.id,
                    })
                  : drops.any((i) => i.definition is FoodItemDefinition)) &&
              drops.any((i) => i.definition is PotionDefinition),
        LootClass.UNDEAD => drops.contains(ItemId.COINS) && any(enchanting),
        LootClass.FIEND => true,
      };
      if (!ok) failures.add('${key.name} (${value.archetype.lootClass.name})');
    }
    expect(failures, isEmpty, reason: failures.join('\n'));
  });

  test('every beast drops its rung\'s meat, and a furred one its hide', () {
    for (final def in monsters.values) {
      if (def.archetype.lootClass != LootClass.BEAST) continue;
      final boss = def.isDungeonBoss;
      // one that turned the class lines off drops its own meat instead
      if (def.dropsClassItems) {
        expect(
          dropsOf(def),
          contains(MeatTier.forRung(def.fibLevel, boss: boss).meat),
        );
      }
      if (!def.archetype.dropsHide) continue;
      expect(
        dropsOf(def),
        contains(LeatherTier.forRung(def.fibLevel, boss: boss).hide),
      );
    }
  });

  test('the meat ladder by level', () {
    MeatTier at(int rung, {bool boss = false}) =>
        MeatTier.forRung(rung, boss: boss);
    // levels 1–3, 5–13, 21–34, then one tier a rung
    for (final rung in [0, 1, 2]) expect(at(rung), MeatTier.SCRAWNY);
    for (final rung in [3, 4, 5]) expect(at(rung), MeatTier.GAMEY);
    for (final rung in [6, 7]) expect(at(rung), MeatTier.LEAN);
    expect(at(8), MeatTier.MARBLED);
    expect(at(13), MeatTier.PRIMAL);
    // a boss drops a tier up, the only way to Mythic
    expect(at(4, boss: true), MeatTier.LEAN);
    expect(at(13, boss: true), MeatTier.MYTHIC);
    // Scrawny heals 3, Gamey 5
    int heal(MeatTier t) =>
        (t.cooked.definition as FoodItemDefinition).restoreAmount;
    expect(heal(MeatTier.SCRAWNY), 3);
    expect(heal(MeatTier.GAMEY), 5);
  });

  test('nothing writes the reagent or hide it already drops', () {
    // the derived rolls pay a monster's reagent and hide on their own; a
    // written line for the same item is a second, separate chance at it
    const bulkHide = {EntityId.FOREST_WOLF_UNCOMMON, EntityId.BEAR_UNCOMMON};
    final failures = <String>[];
    for (final MapEntry(key: id, value: def) in monsters.entries) {
      final derived = {
        ...?def.reagentDrop?.entries.map((e) => e.id),
        if (!bulkHide.contains(id)) ...?def.hideDrop?.entries.map((e) => e.id),
      };
      final written = {
        for (final drop in def.itemDrops.flattened) drop.id,
        for (final roll in def.bonusDrops)
          for (final drop in roll.entries.flattened) drop.id,
        for (final roll in def.archetype.lootClass.bonusDrops(def.fibLevel))
          for (final drop in roll.entries.flattened) drop.id,
      };
      final both = derived.intersection(written);
      if (both.isNotEmpty) {
        failures.add('${id.name}: ${both.map((i) => i.name).join(', ')}');
      }
    }
    expect(failures, isEmpty, reason: failures.join('\n'));
  });

  test('every monster drops its archetype\'s two junk items', () {
    for (final def in monsters.values) {
      final junk = def.archetype.junk;
      expect(junk, hasLength(2));
      for (final line in junk) {
        expect(line.id.definition.quality, Rarity.JUNK);
        expect(dropsOf(def), contains(line.id));
      }
    }
  });

  test('every tiered and species meat cooks', () {
    final raw = [
      for (final tier in MeatTier.values) tier.meat,
      ItemId.CHICKEN_MEAT,
      ItemId.COW_MEAT,
      ItemId.BEAR_RUMP,
      ItemId.TOAD_LEGS,
      ItemId.CRAB_MEAT,
      ItemId.TURTLE_MEAT,
      ItemId.HIPPO_RUMP,
    ];
    final cooked = {
      for (final recipe in RecipeCatalog().recipes)
        for (final input in recipe.inputs.keys) input,
    };
    expect(raw.where((id) => !cooked.contains(id)), isEmpty);
  });

  test('every junk and meat icon exists', () {
    final missing = [
      for (final id in ItemId.values)
        if (id.definition.quality == Rarity.JUNK ||
            MeatTier.values.any((t) => t.meat == id || t.cooked == id))
          if (id.definition.iconAsset case final path?)
            if (!File(path).existsSync()) '${id.name}: $path',
    ];
    expect(missing, isEmpty, reason: missing.join('\n'));
  });
}

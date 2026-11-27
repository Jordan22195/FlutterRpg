import 'dart:math';

import '../catalogs/enchantments/enchantments.dart';
import '../catalogs/items/items.dart';
import '../data/skill_data.dart';

class EnchantingService {
  /// The material an item of [quality] disenchants into.
  ItemId materialForQuality(Rarity quality) {
    switch (quality) {
      case Rarity.JUNK:
      case Rarity.COMMON:
        return ItemId.ENCHANTING_DUST;
      case Rarity.UNCOMMON:
        return ItemId.ENCHANTING_ESSENCE;
      case Rarity.RARE:
        return ItemId.ENCHANTING_RUNE;
      case Rarity.EPIC:
        return ItemId.ENCHANTING_PRISM;
      case Rarity.LEGENDARY:
        return ItemId.SOUL_SHARD;
    }
  }

  /// How many materials disenchanting yields: scales with the item's
  /// stat total and the player's enchanting level.
  int disenchantYield(int statTotal, int enchantingLevel) {
    final base = statTotal / 2.0;
    final levelMultiplier = 1 + 0.05 * enchantingLevel;
    final amount = (base * levelMultiplier).floor();
    return amount < 1 ? 1 : amount;
  }

  /// Applies a random enchant: [statTotal] points are spread across 1-3
  /// randomly chosen combat stats (each gets at least 1; never Speed with
  /// Strength). The item takes the suffix of its highest-rolled stat.
  /// Re-enchanting replaces the previous enchant.
  void applyRandomEnchant(EquipmentItem item, int statTotal, {Random? rng}) {
    final random = rng ?? Random();

    final skillCount = 1 + random.nextInt(min(3, statTotal));
    final (a, b) = EnchantmentCatalog.exclusivePair;
    final skills = <SkillId>[];
    for (final s in List<SkillId>.of(
      EnchantmentCatalog.statPool,
    )..shuffle(random)) {
      if (skills.length == skillCount) break;
      if ((s == a && skills.contains(b)) || (s == b && skills.contains(a))) {
        continue;
      }
      skills.add(s);
    }

    // every chosen skill gets 1 point; remaining points land randomly
    final bonus = <SkillId, int>{for (final s in skills) s: 1};
    for (var i = skills.length; i < statTotal; i++) {
      final s = skills[random.nextInt(skills.length)];
      bonus[s] = bonus[s]! + 1;
    }

    // ties go to whichever was picked first, which is already random
    var top = skills.first;
    for (final s in skills) {
      if (bonus[s]! > bonus[top]!) top = s;
    }

    item.enchantName = EnchantmentCatalog.nameForStat[top]!;
    item.enchantBonus = bonus;
  }
}

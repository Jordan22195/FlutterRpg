import 'package:rpg/catalogs/drop_tables.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/data/item_drop_type.dart';
import 'package:rpg/services/weighted_drop_table_service.dart';
import 'package:rpg/utilities/util.dart';

// ignore_for_file: constant_identifier_names

/// What kind of loot a monster leaves, by what it is. See
/// design/MONSTER_LOOT_CLASSES.md.
///
/// A class's lines are derived from the monster's rung, the way its reagent
/// and hide already are, so an archetype only writes the loot that is its
/// own: its signature lines and its junk.
enum LootClass {
  /// Meat; the hide comes from `CombatArchetype.dropsHide` and the reagent
  /// from its family.
  BEAST,

  /// Enchanting materials and the herbs of its potion tier. Oozes too.
  ELEMENTAL,

  /// Ore, bars and coal, and now and then a gem.
  GOLEM,

  /// Coins, cooked food (raw for a dungeon boss), bars and potions, and
  /// now and then a piece of metal gear.
  HUMANOID,

  /// Coins, enchanting materials and grave scrap, and now and then a piece
  /// of metal gear.
  UNDEAD,

  /// Deferred: fiends will get drops of their own. Until then only their
  /// signature lines, junk and reagent.
  FIEND;

  /// The lines this class adds to the main table of a monster on [rung].
  List<ItemDropType> itemDrops(int rung, {required bool boss}) {
    final tier = materialTier(rung, boss: boss);
    return switch (this) {
      BEAST => [
        ItemDropType(
          id: MeatTier.forRung(rung, boss: boss).meat,
          lowCount: 1,
          highCount: 2,
          weight: 3,
        ),
      ],
      ELEMENTAL => [
        // its tier's enchanting material, and more of the one below. Where
        // the two are the same item (the bottom tiers), one line
        if (enchantingFor(tier) == enchantingFor(tier - 1))
          ItemDropType(
            id: enchantingFor(tier),
            lowCount: 1,
            highCount: 4,
            weight: 5,
          )
        else ...[
          ItemDropType(
            id: enchantingFor(tier),
            lowCount: 1,
            highCount: 2,
            weight: 3,
          ),
          ItemDropType(
            id: enchantingFor(tier - 1),
            lowCount: 2,
            highCount: 4,
            weight: 2,
          ),
        ],
        NestedDrop(_herbsFor(rung), weight: 2),
      ],
      GOLEM => [
        ItemDropType(id: oreFor(tier), lowCount: 2, highCount: 4, weight: 3),
        ItemDropType(id: barFor(tier), lowCount: 1, highCount: 2, weight: 2),
        const ItemDropType(
          id: ItemId.COAL,
          lowCount: 2,
          highCount: 5,
          weight: 2,
        ),
      ],
      HUMANOID => [
        _coins(rung, weight: 4),
        NestedDrop(boss ? rawFoodFor(rung) : cookedFoodFor(rung), weight: 2),
        ItemDropType(id: barFor(tier), lowCount: 1, highCount: 2, weight: 1),
        NestedDrop(potionsFor(rung), weight: 1),
      ],
      UNDEAD => [
        _coins(rung, weight: 3),
        ItemDropType(
          id: enchantingFor(tier),
          lowCount: 1,
          highCount: 2,
          weight: 2,
        ),
        const NestedDrop(graveScrapDropTable, weight: 2),
      ],
      FIEND => const [],
    };
  }

  /// The bonus rolls this class adds for a monster on [rung].
  List<DropRoll> bonusDrops(int rung) {
    final gear = metalGearFor(rung);
    return switch (this) {
      GOLEM => const [DropRoll(chance: gemChance, entries: gemDropTable)],
      HUMANOID || UNDEAD when gear.isNotEmpty => [
        DropRoll(chance: gearChance, entries: gear),
      ],
      _ => const [],
    };
  }

  static const double gemChance = 0.05;
  static const double gearChance = 0.05;

  /// The material tier a monster on [rung] drops: the loot guide's trash
  /// rule, `rung − 6` (a boss `rung − 5`), the same gaps [LeatherTier]
  /// uses for hides.
  static int materialTier(int rung, {required bool boss}) =>
      (rung - (boss ? LeatherTier.bossRungGap : LeatherTier.regularRungGap))
          .clamp(0, _bars.length - 1);

  static const List<ItemId> _bars = [
    ItemId.COPPER_BAR,
    ItemId.IRON_BAR,
    ItemId.STEEL_BAR,
    ItemId.MITHRIL_BAR,
    ItemId.ADAMANTITE_BAR,
    ItemId.RUNITE_BAR,
    ItemId.DRAGON_BAR,
    ItemId.DRAGON_BAR,
    ItemId.DRAGON_BAR,
  ];

  // steel has no ore of its own: it is iron and coal, and coal is on the
  // golem table already
  static const List<ItemId> _ores = [
    ItemId.COPPER_ORE,
    ItemId.IRON_ORE,
    ItemId.IRON_ORE,
    ItemId.MITHRIL_ORE,
    ItemId.ADAMANTITE_ORE,
    ItemId.RUNEITE_ORE,
    ItemId.DRAGON_ORE,
    ItemId.DRAGON_ORE,
    ItemId.DRAGON_ORE,
  ];

  static const List<ItemId> _enchanting = [
    ItemId.ENCHANTING_DUST,
    ItemId.ENCHANTING_ESSENCE,
    ItemId.ENCHANTING_ESSENCE,
    ItemId.ENCHANTING_RUNE,
    ItemId.ENCHANTING_RUNE,
    ItemId.ENCHANTING_PRISM,
    ItemId.ENCHANTING_PRISM,
    ItemId.SOUL_SHARD,
    ItemId.SOUL_SHARD,
  ];

  static ItemId barFor(int tier) => _bars[tier.clamp(0, _bars.length - 1)];
  static ItemId oreFor(int tier) => _ores[tier.clamp(0, _ores.length - 1)];
  static ItemId enchantingFor(int tier) =>
      _enchanting[tier.clamp(0, _enchanting.length - 1)];

  /// The cooked food a humanoid on [rung] carries: the fish and meat that
  /// cook around its level.
  static List<ItemDropType> cookedFoodFor(int rung) => [
    for (final id in switch (rung) {
      <= 2 => const [ItemId.COOKED_CHICKEN, ItemId.COOKED_MINNOW],
      3 => const [ItemId.COOKED_BEEF, ItemId.COOKED_CARP],
      4 => const [ItemId.COOKED_CRAYFISH],
      5 => const [ItemId.COOKED_BLUEGILL],
      6 => const [ItemId.COOKED_TROUT, ItemId.COOKED_PIKE],
      7 => const [ItemId.COOKED_SALMON],
      8 => const [ItemId.COOKED_CATFISH, ItemId.COOKED_BASS],
      9 => const [ItemId.COOKED_WHITEFISH, ItemId.COOKED_STURGEON],
      10 => const [ItemId.COOKED_TUNA],
      11 => const [ItemId.COOKED_SWORDFISH],
      _ => const [ItemId.COOKED_SHARK],
    })
      ItemDropType(id: id, lowCount: 1, highCount: 2),
  ];

  /// The raw food a humanoid dungeon boss on [rung] carries: what
  /// [cookedFoodFor] gives, uncooked, so dungeons hand out food to cook.
  static List<ItemDropType> rawFoodFor(int rung) => [
    for (final id in switch (rung) {
      <= 2 => const [ItemId.CHICKEN_MEAT, ItemId.MINNOW],
      3 => const [ItemId.COW_MEAT, ItemId.CARP],
      4 => const [ItemId.CRAYFISH],
      5 => const [ItemId.BLUEGILL],
      6 => const [ItemId.TROUT, ItemId.PIKE],
      7 => const [ItemId.SALMON],
      8 => const [ItemId.CATFISH, ItemId.BASS],
      9 => const [ItemId.WHITEFISH, ItemId.STURGEON],
      10 => const [ItemId.TUNA],
      11 => const [ItemId.SWORDFISH],
      _ => const [ItemId.SHARK],
    })
      ItemDropType(id: id, lowCount: 1, highCount: 2),
  ];

  /// Every potion of the tier a monster on [rung] reaches, evenly.
  static List<ItemDropType> potionsFor(int rung) {
    final tier = PotionTier.values[ReagentGrade.forRung(rung).index];
    return [
      for (final id in ItemId.values)
        if (id.definition case final PotionDefinition def when def.tier == tier)
          ItemDropType(id: id),
    ];
  }

  /// The core and combat herb of the potion tier a monster on [rung]
  /// reaches.
  static List<ItemDropType> _herbsFor(int rung) {
    final tier = PotionTier.values[ReagentGrade.forRung(rung).index];
    return [
      ItemDropType(id: tier.coreHerb, lowCount: 1, highCount: 3),
      ItemDropType(id: tier.combatHerb, lowCount: 1, highCount: 3),
    ];
  }

  static ItemDropType _coins(int rung, {required double weight}) {
    final base = Util.fib(rung).clamp(1, 1 << 30);
    return ItemDropType(
      id: ItemId.COINS,
      lowCount: base,
      highCount: base * 3,
      weight: weight,
    );
  }

  /// Tool shapes the gear roll leaves out: the compass and the rod are
  /// found by exploring and fishing, not off a body.
  static const Set<WeaponTypeId> _toolShapes = {
    WeaponTypeId.COMPASS,
    WeaponTypeId.FISHING_ROD,
  };

  static const List<EquipmentMaterialId> _metals = [
    EquipmentMaterialId.COPPER,
    EquipmentMaterialId.IRON,
    EquipmentMaterialId.STEEL,
    EquipmentMaterialId.MITHRIL,
    EquipmentMaterialId.ADAMANT,
    EquipmentMaterialId.RUNE,
    EquipmentMaterialId.DRAGON,
  ];

  /// The gear tier a monster on [rung] drops (design/DUNGEON_LOOT_GUIDE.md,
  /// "Monster rung → item tier").
  static int gearTierFor(int rung) {
    if (rung <= 6) return 0;
    if (rung <= 8) return 2;
    return rung - 6;
  }

  /// Every plain metal weapon and armour piece on the gear tier [rung]
  /// sets, evenly, at common. Empty where no metal sits on that tier.
  /// Plain means smithed: no unique (a piece with its own secondaries, like
  /// the Den Fang) and no exploration or fishing tool.
  static List<ItemDropType> metalGearFor(int rung) {
    final tier = gearTierFor(rung);
    return [
      for (final id in ItemId.values)
        if (id.definition case final EquipmentItemDefinition def
            when def is! SkillingGearDefinition &&
                def is! JewelleryDefinition &&
                def.catalogSecondaries == null &&
                !(def is WeaponItemDefinition &&
                    _toolShapes.contains(def.weaponType)) &&
                _metals.contains(def.materialId) &&
                def.fibTier == tier)
          ItemDropType(id: id),
    ];
  }
}

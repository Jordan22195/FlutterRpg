import 'package:rpg/data/item_drop_type.dart';
import 'package:rpg/services/weighted_drop_table_service.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/catalogs/entities/entity_id.dart';
import 'package:rpg/catalogs/rarity.dart';
import 'package:rpg/catalogs/entities/combat_archetype.dart';
import 'package:rpg/catalogs/entities/combat_type.dart';
import 'package:rpg/catalogs/entities/loot_class.dart';
import 'package:rpg/catalogs/entities/model/combat_entity.dart';
import 'package:rpg/catalogs/entities/definition/encounter_entity_definition.dart';
import 'package:rpg/utilities/util.dart';
import 'package:rpg/catalogs/items/items.dart';

/// A thing that fights back. Its stats are never written by hand: [level]
/// sets the size of its stat budget and [combatType] splits that budget
/// across attack, defence and hitpoints, so every enemy sits on the same
/// curve and a level reads the same everywhere.
///
/// One definition is one monster. What every monster of its kind shares —
/// art, how it fights, the common loot — lives on its [CombatArchetype];
/// what makes this one its own (name, rung, loot of its own) is written
/// here.
///
/// Every monster is common: the constructor takes no rarity, so none can be
/// written, and [copyWith] ignores one. Rarity never fed a monster's stats,
/// xp or loot — the level is [fibLevel] alone.
///
/// Drops default to the archetype's, scaled to how far above its
/// [CombatArchetype.lootFibLevel] this monster sits (see [itemDrops]), so a
/// monster only writes the loot that sets it apart.
class CombatEntityDefinition extends EncounterEntityDefinition {
  /// The kind of monster this is.
  final CombatArchetype archetype;

  /// Index into [Util.fibonacciCache]: the rung of the ladder this monster
  /// stands on. A level is always a rung — there is no way to write one
  /// between them, so every monster lines up with a gear tier.
  final int fibLevel;

  /// Seconds between swings, or null to swing at the archetype's pace.
  final double? ownAttackInterval;

  /// Set on the one monster that ends a dungeon floor, and on nothing else:
  /// a boss is its own entity, so a monster that is a boss in one place is
  /// never also a regular somewhere. The dungeon screen draws its tile apart.
  final bool isDungeonBoss;

  /// The main table as written here, or null to inherit the archetype's.
  /// Written, it replaces the inherited table outright.
  final List<ItemDropType>? ownItemDrops;

  /// Lines added to the main table, on top of whichever [itemDrops]
  /// resolves to — inherited or written. Never scaled: they are written at
  /// the counts and qualities this monster drops them at.
  final List<ItemDropType> extraItemDrops;

  /// The bonus rolls as written here, or null to inherit the archetype's.
  /// `const []` turns the inherited ones off.
  final List<DropRoll>? ownBonusDrops;

  /// Bonus rolls added to whichever [bonusDrops] resolves to.
  final List<DropRoll> extraBonusDrops;

  /// Set to override [CombatArchetype.dropsClassItems] for this monster:
  /// false for one whose own lines replace what its [LootClass] would add
  /// to the main table (a chicken drops chicken meat, not the class's
  /// generic meat on top of it). Null follows the archetype.
  final bool? ownDropsClassItems;

  /// Whether the [LootClass] lines go on the main table: this monster's own
  /// setting, else its archetype's.
  bool get dropsClassItems => ownDropsClassItems ?? archetype.dropsClassItems;

  /// Off for a monster that skips its [LootClass]'s bonus rolls — a
  /// scarecrow is a golem for its ore, but carries no gems.
  final bool dropsClassBonus;

  /// The chance a kill drops the reagent part, or null for the default
  /// ([reagentChance], or always for a boss). 0 turns it off.
  final double? ownReagentChance;

  /// How many reagent parts a kill drops, or null for the default (one, or
  /// [bossReagentLow]–[bossReagentHigh] for a boss).
  final int? reagentLowCount;
  final int? reagentHighCount;

  /// How many hides a kill drops, or null for the default (one, or
  /// [bossHideLow]–[bossHideHigh] for a boss).
  final int? hideLowCount;
  final int? hideHighCount;

  const CombatEntityDefinition(
    this.archetype, {
    required this.fibLevel,
    required super.name,
    double? attackInterval,
    List<ItemDropType>? itemDrops,
    this.extraItemDrops = const [],
    List<DropRoll>? bonusDrops,
    this.extraBonusDrops = const [],
    this.isDungeonBoss = false,
    bool? dropsClassItems,
    this.dropsClassBonus = true,
    double? reagentChance,
    this.reagentLowCount,
    this.reagentHighCount,
    this.hideLowCount,
    this.hideHighCount,
    // art comes from the archetype, and the combat stats are derived from
    // level and type by the getters below; the fields the parent stores
    // for all of them are never read. Nor are the drop lists it stores:
    // the getters below resolve them against the archetype.
  }) : assert(fibLevel >= 0, 'a level is a rung of the Fibonacci ladder'),
       ownAttackInterval = attackInterval,
       ownItemDrops = itemDrops,
       ownBonusDrops = bonusDrops,
       ownReagentChance = reagentChance,
       ownDropsClassItems = dropsClassItems,
       super(
         iconAsset: '',
         entityType: SkillId.ATTACK,
         defence: 0,
         hitpoints: 0,
         itemDrops: const [],
       );

  /// How many rungs above the archetype's loot this monster stands: what
  /// its inherited drops are scaled by. A monster may stand below the rung
  /// its archetype's loot was written for — a level-89 banshee on an
  /// archetype whose loot is written at 144 — but then it cannot inherit,
  /// since that would mean dropping less than one of something: it writes
  /// its own tables, and the catalog test holds it to that.
  int get lootSteps => fibLevel - archetype.lootFibLevel;

  /// Resolved tables, built once per definition: rolled on every kill, and
  /// scaling a table flattens it.
  static final Expando<List<ItemDropType>> _itemDropsCache = Expando();
  static final Expando<List<DropRoll>> _bonusDropsCache = Expando();

  /// The table this monster writes or inherits: [ownItemDrops] if written,
  /// otherwise the archetype's scaled by [lootSteps]
  /// ([WeightedDrops.scaledBy] — more of each stack, equipment a rung up per
  /// step). The part of [itemDrops] that is not derived.
  List<ItemDropType> get baseItemDrops =>
      ownItemDrops ?? archetype.itemDrops.scaledBy(lootSteps);

  /// The lines its [LootClass] derives from this rung, less any item
  /// [baseItemDrops] or its junk already lists, and any its archetype
  /// omits: the class fills in what the written table lacks rather than
  /// giving one item two lines (and two rows on the info screen) at
  /// different counts. A class table nested in one line
  /// is opened up first, so a goblin that carries its own cooked fish
  /// still gets the class's other foods.
  List<ItemDropType> get classItemDrops {
    if (!dropsClassItems) return const [];
    final written = {
      for (final drop in baseItemDrops.flattened) drop.id,
      for (final drop in archetype.junk.flattened) drop.id,
      ...archetype.omitClassItems,
    };
    return [
      for (final drop
          in archetype.lootClass
              .itemDrops(fibLevel, boss: isDungeonBoss)
              .flattened)
        if (!written.contains(drop.id)) drop,
    ];
  }

  /// The archetype's junk, scaled like [baseItemDrops] but never below as
  /// written, so a monster that writes its own table still drops it.
  List<ItemDropType> get junkDrops =>
      archetype.junk.scaledBy(lootSteps < 0 ? 0 : lootSteps);

  /// The main table: [baseItemDrops], then [classItemDrops], [junkDrops]
  /// and [extraItemDrops] on top.
  @override
  List<ItemDropType> get itemDrops => _itemDropsCache[this] ??= [
    ...baseItemDrops,
    ...classItemDrops,
    ...junkDrops,
    ...extraItemDrops,
  ];

  /// The bonus rolls, resolved the way [itemDrops] is: each inherited roll
  /// keeps its chance and has its entries scaled.
  @override
  List<DropRoll> get bonusDrops => _bonusDropsCache[this] ??= [
    ...ownBonusDrops ??
        [
          for (final roll in archetype.bonusDrops)
            DropRoll(
              chance: roll.chance,
              entries: roll.entries.scaledBy(lootSteps),
            ),
        ],
    ...extraBonusDrops,
  ];

  /// The chance a regular monster drops its reagent part on a kill. A
  /// dungeon boss always does, [bossReagentLow]–[bossReagentHigh] of them.
  /// design/ALCHEMY_POTIONS.md, "Drop rate".
  static const double reagentChance = 0.5;
  static const int bossReagentLow = 2;
  static const int bossReagentHigh = 4;

  static final Expando<List<DropRoll>> _rolledBonusCache = Expando();

  /// This monster's alchemy reagent: its archetype's family, at the grade
  /// its rung reaches. Derived, so a new monster on a tagged archetype
  /// drops the right part without writing one. Null for an untagged one.
  DropRoll? get reagentDrop {
    final family = archetype.reagentFamily;
    if (family == null) return null;
    final chance = ownReagentChance ?? (isDungeonBoss ? 1.0 : reagentChance);
    if (chance <= 0) return null;
    return DropRoll(
      chance: chance,
      entries: [
        ItemDropType(
          id: reagentPart(family, ReagentGrade.forRung(fibLevel)),
          lowCount: reagentLowCount ?? (isDungeonBoss ? bossReagentLow : 1),
          highCount: reagentHighCount ?? (isDungeonBoss ? bossReagentHigh : 1),
        ),
      ],
    );
  }

  /// How many hides a dungeon boss drops; a regular beast drops one.
  static const int bossHideLow = 2;
  static const int bossHideHigh = 4;

  /// This monster's hide, for a beast ([CombatArchetype.dropsHide]): the
  /// generic hide of the tier its rung reaches ([LeatherTier.forRung]), on
  /// every kill. Null for anything that is not a beast.
  DropRoll? get hideDrop {
    if (!archetype.dropsHide) return null;
    return DropRoll(
      chance: 1.0,
      entries: [
        ItemDropType(
          id: LeatherTier.forRung(fibLevel, boss: isDungeonBoss).hide,
          lowCount: hideLowCount ?? (isDungeonBoss ? bossHideLow : 1),
          highCount: hideHighCount ?? (isDungeonBoss ? bossHideHigh : 1),
        ),
      ],
    );
  }

  @override
  List<DropRoll> get rolledBonusDrops => _rolledBonusCache[this] ??= [
    ...bonusDrops,
    if (dropsClassBonus) ...archetype.lootClass.bonusDrops(fibLevel),
    ?reagentDrop,
    ?hideDrop,
  ];

  @override
  String get iconAsset => archetype.iconAsset;

  CombatType get combatType => archetype.combatType;

  double get attackInterval => ownAttackInterval ?? archetype.attackInterval;

  /// The stat budget: the rung [fibLevel] names.
  ///
  /// Recoverable from the three stats via [CombatType.levelOf] — for a
  /// regular; a boss's hitpoints are multiplied past what its level gives.
  int get level => Util.fib(fibLevel);

  /// A fight reads as its combat level.
  @override
  int get displayLevel => level;

  int get attack => combatType.attackAt(level);

  @override
  int get defence => combatType.defenceAt(level);

  /// How many times a regular's hitpoints a dungeon boss stands on: the
  /// fight that ends a floor is meant to be one, not one more swing.
  static const int bossHitpointsMultiplier = 10;

  /// A boss has [bossHitpointsMultiplier] times what its level gives. Its
  /// attack and defence stay its level's, so the fight is longer, not
  /// harder to land a hit in.
  @override
  int get hitpoints =>
      combatType.hitpointsAt(level) *
      (isDungeonBoss ? bossHitpointsMultiplier : 1);

  @override
  CombatEntity toEntity(EntityId id) => CombatEntity(id: id);

  /// [iconAsset], [defence] and [hitpoints] are inherited from the base
  /// signature but have no meaning here — art comes from the archetype and
  /// the stats come from [level] and [combatType], so vary the archetype
  /// (or the fibLevel) instead.
  @override
  CombatEntityDefinition copyWith({
    CombatArchetype? archetype,
    int? fibLevel,
    double? attackInterval,
    String? name,
    String? iconAsset,
    Rarity? rarity,
    SkillId? entityType,
    int? defence,
    int? hitpoints,
    List<ItemDropType>? itemDrops,
    List<ItemDropType>? extraItemDrops,
    List<DropRoll>? bonusDrops,
    List<DropRoll>? extraBonusDrops,
    bool? isDungeonBoss,
    bool? dropsClassItems,
    bool? dropsClassBonus,
    double? reagentChance,
    int? reagentLowCount,
    int? reagentHighCount,
    int? hideLowCount,
    int? hideHighCount,
  }) {
    assert(
      iconAsset == null && defence == null && hitpoints == null,
      'art and combat stats are derived: pass an archetype or a fibLevel, '
      'not iconAsset/defence/hitpoints',
    );
    return CombatEntityDefinition(
      archetype ?? this.archetype,
      fibLevel: fibLevel ?? this.fibLevel,
      attackInterval: attackInterval ?? ownAttackInterval,
      name: name ?? this.name,
      // no rarity: a monster is always common
      // the written tables, not the resolved ones, so a copy on another
      // rung re-scales what it inherits rather than freezing this one's
      itemDrops: itemDrops ?? ownItemDrops,
      extraItemDrops: extraItemDrops ?? this.extraItemDrops,
      bonusDrops: bonusDrops ?? ownBonusDrops,
      extraBonusDrops: extraBonusDrops ?? this.extraBonusDrops,
      isDungeonBoss: isDungeonBoss ?? this.isDungeonBoss,
      dropsClassItems: dropsClassItems ?? ownDropsClassItems,
      dropsClassBonus: dropsClassBonus ?? this.dropsClassBonus,
      reagentChance: reagentChance ?? ownReagentChance,
      reagentLowCount: reagentLowCount ?? this.reagentLowCount,
      reagentHighCount: reagentHighCount ?? this.reagentHighCount,
      hideLowCount: hideLowCount ?? this.hideLowCount,
      hideHighCount: hideHighCount ?? this.hideHighCount,
    );
  }
}

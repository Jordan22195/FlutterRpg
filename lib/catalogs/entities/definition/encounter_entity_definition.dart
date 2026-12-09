import 'package:rpg/data/skill_data.dart';
import 'package:rpg/data/item_drop_type.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/services/weighted_drop_table_service.dart';
import 'package:rpg/catalogs/entities/entity_id.dart';
import 'package:rpg/catalogs/entities/model/encounter_entity.dart';
import 'package:rpg/catalogs/entities/definition/entity_definition.dart';

class EncounterEntityDefinition extends EntityDefinition {
  final SkillId entityType;
  final int defence;
  final int hitpoints;

  /// The main drop: rolled once per kill, always yields one weighted pick.
  final List<ItemDropType> itemDrops;

  /// Extra layered rolls on top of the main drop (rare uniques, bulk
  /// stacks, tertiary drops). Empty for most entities.
  final List<DropRoll> bonusDrops;

  /// The Exploration level at which this can be found, in every zone that
  /// lists it. Null leaves the gate to each zone's own entry. A vein sets
  /// it to the level its ore smelts at, so the gate lives here once rather
  /// than being repeated, and drifting, in every zone that holds the vein.
  final int? discoveryLevel;

  /// Xp a point of damage against this node pays, for the nodes whose xp is
  /// their damage (trees and veins). A harder node is worked slower, so it pays more
  /// a point to stay the better hour; 1 for everything else. Combat ignores
  /// it — a fight's xp is routed by stance instead.
  final double xpPerDamage;

  const EncounterEntityDefinition({
    required super.name,
    required super.iconAsset,
    super.rarity,
    required this.entityType,
    required this.defence,
    required this.hitpoints,
    required this.itemDrops,
    this.bonusDrops = const [],
    this.discoveryLevel,
    this.xpPerDamage = 1,
  });

  /// Every bonus roll a kill or a catch actually rolls: [bonusDrops], plus
  /// whatever a subclass derives rather than writes (a monster's reagent
  /// part, see CombatEntityDefinition). What the encounter rolls and the
  /// info sheet lists.
  List<DropRoll> get rolledBonusDrops => bonusDrops;

  /// [itemDrops] as a table keyed by the drops themselves, so a roll comes
  /// back knowing which quality it landed on rather than just which item.
  /// Built on read: a definition is const, so it cannot hold a table it
  /// assembled in its constructor.
  List<WeightedDropTableEntry<ItemDropType>> get weightedDropTable =>
      itemDrops.weighted;

  /// The level of [entityType] needed before this can be worked at all. A
  /// tree or a vein is gated by its own [defence], so the level to work a
  /// node reads straight off how hard it is to cut. Herbs and fishing spots
  /// set their own; anything else is ungated (0).
  int get requiredLevel =>
      entityType == SkillId.WOODCUTTING || entityType == SkillId.MINING
      ? defence
      : 0;

  /// The number a tile, card or info header shows as "Lv N" beside the
  /// skill icon. A fishing spot shows the Fishing level it asks for — its
  /// [defence] is only what a cast rolls against, and reads as a level the
  /// player never needs. Every other node shows its [defence], which for a
  /// tree, a vein or an herb is also its gate. A fight overrides this with
  /// its combat level.
  int get displayLevel =>
      entityType == SkillId.FISHING ? requiredLevel : defence;

  /// [weightedDropTable] cut to the drops a [level] in [entityType] reaches.
  /// A drop's own unlock level gates it the way [requiredLevel] gates the
  /// whole entity — a fishing spot's deeper fish wait on the Fishing level.
  List<WeightedDropTableEntry<ItemDropType>> dropTableAt(int level) =>
      WeightedDropTableService.availableAt(weightedDropTable, level);

  @override
  EncounterEntity toEntity(EntityId id) => EncounterEntity(id: id);

  @override
  EncounterEntityDefinition copyWith({
    String? name,
    String? iconAsset,
    Rarity? rarity,
    SkillId? entityType,
    int? defence,
    int? hitpoints,
    List<ItemDropType>? itemDrops,
    List<DropRoll>? bonusDrops,
  }) {
    return EncounterEntityDefinition(
      name: name ?? this.name,
      iconAsset: iconAsset ?? this.iconAsset,
      rarity: rarity ?? this.rarity,
      entityType: entityType ?? this.entityType,
      defence: defence ?? this.defence,
      hitpoints: hitpoints ?? this.hitpoints,
      itemDrops: itemDrops ?? this.itemDrops,
      bonusDrops: bonusDrops ?? this.bonusDrops,
      discoveryLevel: discoveryLevel,
      xpPerDamage: xpPerDamage,
    );
  }
}

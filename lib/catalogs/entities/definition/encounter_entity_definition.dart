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

  /// The level of [entityType] needed before this can be worked at all; 0
  /// for no gate. Written on every tree, vein, water and herb, apart from
  /// [defence], which sits above it so that skilling gear is worth wearing.
  final int requiredLevel;

  /// Xp each point of hitpoints taken off this pays, for the nodes whose xp
  /// is their damage: every tree and vein writes one, and test/
  /// catalog_integrity_test.dart fails without it. 0 elsewhere — a fight
  /// pays by stance, and a fish or an herb carries its own xp.
  final double xpPerHp;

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
    this.requiredLevel = 0,
    this.xpPerHp = 0,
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

  /// The number a tile, card or info header shows as "Lv N" beside the
  /// skill icon: the level a node asks for. Its [defence] is only what an
  /// action rolls against, and reads as a level the player never needs. A
  /// fight overrides this with its combat level.
  int get displayLevel => requiredLevel;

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
      requiredLevel: requiredLevel,
      xpPerHp: xpPerHp,
    );
  }
}

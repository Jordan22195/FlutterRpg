import 'package:rpg/data/item_drop_type.dart';
import 'package:rpg/services/weighted_drop_table_service.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/catalogs/entities/definition/encounter_entity_definition.dart';
import 'package:rpg/catalogs/rarity.dart';

// An herb node. Unlike trees/ore it has no meaningful hitpoints: one
// gathering action consumes one count, and the rolls against its difficulty
// (defence) set how many herbs it gives, down to none. Picking is
// gated behind a herbalism level. The runtime entity is a plain
// EncounterEntity, so nothing new serializes.
class HerbEntityDefinition extends EncounterEntityDefinition {
  const HerbEntityDefinition({
    required super.name,
    required super.iconAsset,
    super.rarity,
    super.entityType = SkillId.HERBALISM,
    required super.defence,
    super.hitpoints = 1,
    required super.itemDrops,
    super.bonusDrops,
    super.requiredLevel = 1,
  });

  @override
  HerbEntityDefinition copyWith({
    String? name,
    String? iconAsset,
    Rarity? rarity,
    SkillId? entityType,
    int? defence,
    int? hitpoints,
    List<ItemDropType>? itemDrops,
    List<DropRoll>? bonusDrops,
    int? requiredLevel,
  }) {
    return HerbEntityDefinition(
      name: name ?? this.name,
      iconAsset: iconAsset ?? this.iconAsset,
      rarity: rarity ?? this.rarity,
      entityType: entityType ?? this.entityType,
      defence: defence ?? this.defence,
      hitpoints: hitpoints ?? this.hitpoints,
      itemDrops: itemDrops ?? this.itemDrops,
      bonusDrops: bonusDrops ?? this.bonusDrops,
      requiredLevel: requiredLevel ?? this.requiredLevel,
    );
  }
}

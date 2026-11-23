import 'package:rpg/catalogs/entities/entity_id.dart';
import 'package:rpg/catalogs/entities/model/hidden_cache_entity.dart';
import 'package:rpg/catalogs/entities/definition/entity_definition.dart';
import 'package:rpg/catalogs/items/definition/skilling_gear_definition.dart';

/// A hidden cache: exploring's treasure chest. Exploring turns them up like
/// any other discovery, they stack on one tile per zone, and tapping the
/// tile opens them in the chest dialog. What comes out is drawn from the
/// zone it was found in (see `hiddenCacheRolls`), plus a long shot at a
/// piece of the Explorer's set of the cache's [tier] — caches are the only
/// source of Explorer's gear.
///
/// Each zone holds exactly one tier, the one its Exploration level falls in
/// ([tierForZoneLevel]).
class HiddenCacheEntityDefinition extends EntityDefinition {
  /// Which Explorer's set the cache can hold, and so how deep its lining is.
  final SkillingGearTier tier;

  const HiddenCacheEntityDefinition({
    required super.name,
    required super.iconAsset,
    super.rarity,
    required this.tier,
  });

  /// Rolls of the zone's resources one cache is lined with: Fibonacci up
  /// the tiers, as a bird's nest's lining is.
  int get liningRolls => const [2, 3, 5, 8, 13][tier.index];

  /// The chance one cache holds a piece of the Explorer's set: the same long
  /// shot a bird's nest of the same tier gives at the Woodcutter's.
  double get gearChance => const [0.13, 0.08, 0.05, 0.03, 0.02][tier.index];

  /// The cache tier a zone at Exploration [level] holds: the Explorer's set
  /// tier whose wear requirement it has reached (1/20/40/60/80).
  static SkillingGearTier tierForZoneLevel(int level) {
    var tier = SkillingGearTier.BASIC;
    for (final t in SkillingGearTier.values) {
      if (level >= t.skillLevelRequirement) tier = t;
    }
    return tier;
  }

  @override
  HiddenCacheEntity toEntity(EntityId id) => HiddenCacheEntity(id: id);
}

import 'package:rpg/catalogs/drop_tables.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/item_drop_type.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/services/weighted_drop_table_service.dart';

/// What hidden caches hold, read off the zone they are found in rather than
/// written per zone: a zone's lining is every crafting resource its own
/// gathering nodes, fishing spots and monsters drop, so a cache keeps up with
/// a zone's roster without being retuned by hand.

/// Whether [id] counts as a crafting resource a cache may be lined with:
/// gathered and monster materials (ores, logs, herbs, raw fish, hides,
/// bones) and fire and potion reagents. Not equipment, food, potions, maps,
/// coins, gems, or anything that itself opens like a chest.
bool isCacheResource(ItemId id) {
  if (id == ItemId.NULL || id == ItemId.COINS) return false;
  if (openableRolls.containsKey(id)) return false;
  if (_gemIds.contains(id)) return false;
  final def = id.definition;
  return def.runtimeType == ItemDefinition ||
      def is FireReagentDefinition ||
      def is ReagentPartDefinition;
}

final Set<ItemId> _gemIds = {for (final g in gemDropTable) g.id};

/// Every crafting resource [zone]'s discoverables and fixtures drop, evenly
/// weighted, each at the stack size its first source drops it in. Ordered as
/// the zone's own tables list them.
List<ItemDropType> zoneResourceDropTable(ZoneId zone) =>
    _resourceTables[zone] ??= _readResources(zone);

final Map<ZoneId, List<ItemDropType>> _resourceTables = {};

List<ItemDropType> _readResources(ZoneId zone) {
  final def = zone.definition;
  final seen = <ItemId, ItemDropType>{};
  void take(Iterable<ItemDropType> lines) {
    for (final line in lines) {
      if (!isCacheResource(line.id) || seen.containsKey(line.id)) continue;
      seen[line.id] = ItemDropType(
        id: line.id,
        lowCount: line.lowCount,
        highCount: line.highCount,
      );
    }
  }

  final ids = [
    ...def.discoverableEntities.map((e) => e.id),
    ...def.permanentEntities,
  ];
  for (final id in ids) {
    final entity = id.definition;
    if (entity is! EncounterEntityDefinition) continue;
    take(entity.itemDrops.flattened);
    for (final roll in entity.rolledBonusDrops) {
      take(roll.entries.flattened);
    }
  }
  return List.unmodifiable(seen.values);
}

/// The Explorer's set of [tier], evenly: a cache's long shot.
List<ItemDropType> explorersGearDropTable(SkillingGearTier tier) =>
    _explorerTables[tier] ??= List.unmodifiable([
      for (final id in ItemId.values)
        if (id.definition case SkillingGearDefinition(
          skill: SkillId.EXPLORATION,
          tier: final t,
        ) when t == tier)
          ItemDropType(id: id),
    ]);

final Map<SkillingGearTier, List<ItemDropType>> _explorerTables = {};

/// The chance one cache holds the zone's scouting map of each rarity, each
/// its own roll. A cache averages about 4.6 minutes of exploring back in
/// maps; mapped zones turn up around two caches an hour of exploring, so
/// maps return roughly a sixth of the time spent, and since a map's finds
/// can turn up caches of their own, that has to stay well under one.
const Map<Rarity, double> cacheMapChances = {
  Rarity.UNCOMMON: 0.05,
  Rarity.RARE: 0.02,
  Rarity.EPIC: 0.005,
  Rarity.LEGENDARY: 0.001,
};

/// What opening one [cache] found in [zone] rolls: [liningRolls] picks of the
/// zone's resources, a [gearChance] shot at the cache tier's Explorer's
/// piece, and a long shot at each of the zone's uncommon-to-legendary
/// scouting maps ([cacheMapChances]) where the zone has them. Empty for
/// anything that is not a cache.
List<DropRoll> hiddenCacheRolls(EntityId cache, ZoneId zone) {
  final def = cache.definition;
  if (def is! HiddenCacheEntityDefinition) return const [];
  final lining = zoneResourceDropTable(zone);
  return [
    if (lining.isNotEmpty)
      for (var i = 0; i < def.liningRolls; i++) DropRoll(entries: lining),
    DropRoll(chance: def.gearChance, entries: explorersGearDropTable(def.tier)),
    for (final e in cacheMapChances.entries)
      if (ScoutingMaps.mapOf(zone, e.key) case final map?)
        DropRoll(
          chance: e.value,
          entries: [ItemDropType(id: map)],
        ),
  ];
}

/// The cache [zone] holds, if any: the one discoverable entry in its table
/// that is a hidden cache.
EntityId? hiddenCacheOf(ZoneId zone) {
  for (final e in zone.definition.discoverableEntities) {
    if (e.id.definition is HiddenCacheEntityDefinition) return e.id;
  }
  return null;
}

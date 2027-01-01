import '../catalogs/zones/zones.dart';

/// One row of a zone's discovery list: something an explore can turn up,
/// and what it takes to be able to turn it up. Covers both the entity and
/// the item table, so the zone detail screen renders them the same way.
class ZoneDiscovery {
  /// The entity or item itself.
  final Enum id;

  /// Display name of the entity or item.
  final String name;

  /// Icon path, or empty when the catalog has no art for it.
  final String iconAsset;

  /// Exploration level an item becomes available at; 0 means it is part of
  /// the zone's baseline. For an entity it only sets the listing order.
  final int unlockLevel;

  /// Whether an item is still above the player's exploration level. Never
  /// true for an entity: exploring has no level requirement.
  final bool locked;

  /// For an item, the share of the unlocked table it accounts for (0..1);
  /// for an entity, the share of the zone's nodes it stands in.
  final double chance;

  /// For an entity, the Exploration xp finding its first node pays. Zero
  /// for item finds, which grant no exploration xp.
  final double xp;

  /// For an item, the smallest and largest stack an entry yields, mirroring
  /// [EntityDropChance] so the same "1-10" formatting applies. For an
  /// entity, how many nodes it stands in (both the same).
  final int minCount;
  final int maxCount;

  const ZoneDiscovery({
    required this.id,
    required this.name,
    required this.iconAsset,
    required this.unlockLevel,
    required this.locked,
    required this.chance,
    required this.xp,
    required this.minCount,
    required this.maxCount,
  });

  bool get hasCountRange => maxCount > minCount;
}

/// Snapshot of everything the zone detail screen shows: the zone's gates,
/// the player's standing in it, and every discovery it holds — unlocked or
/// not. Built by [ExplorationSystem.buildZoneDetails].
class ZoneDetails {
  final ZoneDefinition zone;

  /// The player's Exploration level, gear and buffs included, matching the
  /// level the gates themselves are checked against.
  final int explorationLevel;

  /// Exploration xp every explore here pays, before any defeat's lump.
  final double xpPerExplore;

  /// Entities an explore can turn up, baseline entries first and then in
  /// unlock order.
  final List<ZoneDiscovery> entities;

  /// Items an explore can turn up, same ordering. The drop table's "found
  /// nothing" entry is left out.
  final List<ZoneDiscovery> items;

  const ZoneDetails({
    required this.zone,
    required this.explorationLevel,
    required this.xpPerExplore,
    required this.entities,
    required this.items,
  });

  /// Exploration levels this zone sits at; its baseline difficulty.
  int get zoneLevel => zone.explorationLevel;

  /// How far the player has outlevelled the zone. 0 at parity.
  int get levelsAboveZone {
    final over = explorationLevel - zoneLevel;
    return over < 0 ? 0 : over;
  }

  bool get hasDiscoveries => entities.isNotEmpty || items.isNotEmpty;

  /// Discoveries still ahead of the player, across both tables — what
  /// levelling Exploration here still has to offer.
  int get lockedCount =>
      entities.where((d) => d.locked).length +
      items.where((d) => d.locked).length;
}

import 'package:rpg/catalogs/entities/definition/encounter_entity_definition.dart';
import 'package:rpg/catalogs/entities/entity_id.dart';
import 'package:rpg/catalogs/items/item_id.dart';
import 'package:rpg/catalogs/zones/zone_id.dart';
import 'package:rpg/data/item_drop_type.dart';

/// Which entities can pay out which items, read off the catalog: an item's
/// "Dropped by" list. Static content, so both maps are built once on first
/// use.
abstract final class DropSources {
  static final Map<ItemId, List<EntityId>> _byItem = () {
    final byItem = <ItemId, List<EntityId>>{};
    for (final id in EntityId.values) {
      final def = id.definition;
      if (def is! EncounterEntityDefinition) continue;
      // the main table and every bonus roll, flattened so a nested table
      // names the items it can actually pay
      final items = <ItemId>{
        for (final e in def.itemDrops.flattened) e.id,
        for (final roll in def.rolledBonusDrops)
          for (final e in roll.entries.flattened) e.id,
      };
      for (final item in items) {
        (byItem[item] ??= []).add(id);
      }
    }
    return byItem;
  }();

  static final Map<EntityId, ZoneId> _homeZone = () {
    final home = <EntityId, ZoneId>{};
    for (final zone in ZoneId.values) {
      // the dev zones stand outside the game a player sees, so they are
      // never named as where something lives
      if (zone.name.startsWith('DEV_')) continue;
      for (final id in zone.definition.definedEntityIds) {
        home.putIfAbsent(id, () => zone);
      }
    }
    return home;
  }();

  /// Every entity whose drops can include [item], in catalog order.
  static List<EntityId> entitiesDropping(ItemId item) =>
      _byItem[item] ?? const <EntityId>[];

  /// The first player-facing zone whose content lists [entity]; null for
  /// one that stands in no such zone (a dungeon's monsters, say, or one
  /// only the dev zones hold).
  static ZoneId? homeZoneOf(EntityId entity) => _homeZone[entity];
}

import 'package:rpg/catalogs/dungeons/dungeons.dart';
import 'package:rpg/catalogs/entities/definition/dungeon_entity_definition.dart';
import 'package:rpg/catalogs/entities/definition/encounter_entity_definition.dart';
import 'package:rpg/catalogs/entities/entity_id.dart';
import 'package:rpg/catalogs/items/item_id.dart';
import 'package:rpg/catalogs/zones/zone_id.dart';
import 'package:rpg/catalogs/zones/zone_travel_graph.dart';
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

  /// Every dungeon a player can get into: one with its entrance in a zone
  /// on the map, or a landmark that stands on its own.
  static final Set<EntityId> _dungeonMonsters = () {
    final open = <DungeonId>{
      for (final d in DungeonId.values)
        if (d.isReal && d.definition.type == DungeonType.LANDMARK) d,
      for (final id in _homeZone.keys)
        if (id.definition case final DungeonEntityDefinition def) def.dungeonId,
    };
    return {
      for (final d in open)
        for (final floor in d.definition.entries)
          for (final ref in floor.entities) ref.entityId,
    };
  }();

  static final Map<EntityId, ZoneId> _homeZone = () {
    final home = <EntityId, ZoneId>{};
    for (final zone in ZoneId.values) {
      // the dev zones stand outside the game a player sees, so they are
      // never named as where something lives
      if (zone.name.startsWith('DEV_')) continue;
      // nor is a zone no road leads to
      if (ZoneTravelGraph.neighbours(zone).isEmpty) continue;
      for (final id in zone.definition.definedEntityIds) {
        home.putIfAbsent(id, () => zone);
      }
    }
    return home;
  }();

  /// Every entity whose drops can include [item], in catalog order.
  static List<EntityId> entitiesDropping(ItemId item) =>
      _byItem[item] ?? const <EntityId>[];

  /// Whether a player can ever meet [entity]: it lives in a zone on the map
  /// or stands on a floor of a dungeon that can be entered. False for
  /// retired monsters, which stay in the catalog only for old saves.
  static bool isObtainable(EntityId entity) =>
      _homeZone.containsKey(entity) || _dungeonMonsters.contains(entity);

  /// The first player-facing zone whose content lists [entity]; null for
  /// one that stands in no such zone (a dungeon's monsters, say, or one
  /// only the dev zones hold).
  static ZoneId? homeZoneOf(EntityId entity) => _homeZone[entity];
}

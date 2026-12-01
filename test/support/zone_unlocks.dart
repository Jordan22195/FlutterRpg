import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/world_data.dart';
import 'package:rpg/services/node_service.dart';

/// Puts up every station, fishing spot and dungeon entrance a node holds
/// (design/ZONE_NODES.md §2.4), as if each had been found. For tests about
/// something other than exploring, which want the anvil, the pond and the
/// dungeons standing the way they did before nodes held them.
///
/// The nodes themselves are not marked found, so their rates stay out of the
/// way of a test that reads a farm pool's regen. (A save reloaded from JSON
/// keeps them the way an old save does: their nodes load as found.) [only]
/// limits it to those zones.
void unlockAllStations(WorldData world, {Set<ZoneId>? only}) {
  for (final zone in world.zones.values) {
    if (only != null && !only.contains(zone.id)) continue;
    for (final n in NodeId.inZone(zone.id)) {
      if (n.definition.unlocks.isEmpty) continue;
      for (final e in n.definition.unlocks) {
        NodeService.placeUnlock(zone, e);
      }
    }
  }
}

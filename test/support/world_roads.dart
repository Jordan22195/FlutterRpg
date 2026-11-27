import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/world_data.dart';

/// Opens every road on the map, as if every path had been found and
/// followed. For tests about something other than finding paths, which want
/// the whole world walkable the way it was before roads were discovered.
///
/// [except] leaves the roads touching those zones shut, for a test that
/// needs a place the player has not found.
void discoverAllRoads(WorldData world, {Set<ZoneId> except = const {}}) {
  for (final (a, b) in ZoneTravelGraph.travelEdges()) {
    if (except.contains(a) || except.contains(b)) continue;
    world.discoverRoad(a, b);
  }
}

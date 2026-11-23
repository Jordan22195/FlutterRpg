import '../catalogs/entities/entities.dart';
import '../catalogs/hidden_cache_loot.dart';
import '../catalogs/zones/zones.dart';
import '../data/chest_loot.dart';
import '../data/inventory_data.dart';
import '../data/world_data.dart';
import '../services/exploration_service.dart';
import 'birds_nest_system.dart';

/// Opens the hidden caches exploring has turned up. They wait on a tile in
/// the zone they were found in rather than in the bag; opening takes them
/// off the tile and pays out like a dungeon chest, and the tile goes once
/// the last is opened, until the next find.
class HiddenCacheSystem {
  final ExplorationService _explorationService;
  final BirdsNestSystem _payout;

  HiddenCacheSystem({
    required ExplorationService explorationService,
    required BirdsNestSystem payout,
  }) : _explorationService = explorationService,
       _payout = payout;

  /// How many [cache]s wait in [zoneId].
  int waiting(EntityId cache, ZoneId zoneId, WorldData worldState) {
    final e = _explorationService.getEntity(cache, zoneId, worldState);
    return e is HiddenCacheEntity ? e.count : 0;
  }

  /// Opens up to [max] of the [cache]s waiting in [zoneId] (all when null)
  /// into [playerInventory] and returns what came out.
  List<ChestLoot> open({
    required EntityId cache,
    required ZoneId zoneId,
    required WorldData worldState,
    required InventoryData playerInventory,
    int? max,
  }) {
    final e = _explorationService.getEntity(cache, zoneId, worldState);
    if (e is! HiddenCacheEntity || e.count <= 0) return const [];
    final count = max == null || max > e.count ? e.count : max;
    e.count -= count;
    if (e.count <= 0) {
      _explorationService.removeEntityFromZone(cache, zoneId, worldState);
    }
    return _payout.payOut(
      count,
      hiddenCacheRolls(cache, zoneId),
      playerInventory,
    );
  }
}

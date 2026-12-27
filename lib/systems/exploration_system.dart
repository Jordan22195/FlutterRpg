import 'dart:math';

import '../catalogs/entities/entities.dart';
import '../catalogs/items/items.dart';
import '../catalogs/zones/zones.dart';
import '../data/ObjectStack.dart';
import '../data/action_result.dart';
import '../data/combat_tuning.dart';
import '../data/inventory_data.dart';
import '../data/scouting_result.dart';
import '../data/player_data.dart';
import '../data/skill_data.dart';
import '../data/world_data.dart';
import '../data/zone_details.dart';
import '../services/encounter_service.dart';
import '../services/exploration_service.dart';
import '../services/inventory_service.dart';
import '../services/node_service.dart';
import '../services/path_discovery_service.dart';
import '../services/player_data_service.dart';
import '../services/weighted_drop_table_service.dart';

/// Owns the explore action (design/EXPLORATION_NODES.md): a fishing-style
/// cast at the selected node that misses or rolls entities off its table,
/// each roll raising that entity's rate in the zone, with a chance at a
/// hidden cache. Sits above the services because one explore touches
/// world, player, skill and inventory state at once.
class ExplorationSystem {
  final ExplorationService _explorationService;
  final PlayerDataService _playerDataService;
  final WeightedDropTableService _dropTableService;
  final InventoryService _inventoryService;
  final NodeService _nodeService;
  final EncounterService _encounterService;

  ExplorationSystem({
    required ExplorationService explorationService,
    required PlayerDataService playerDataService,
    required WeightedDropTableService dropTableService,
    required InventoryService inventoryService,
    NodeService? nodeService,
    EncounterService? encounterService,
    // kept so existing wiring compiles; roads are opened by NodeService now
    PathDiscoveryService? pathDiscoveryService,
  }) : _explorationService = explorationService,
       _playerDataService = playerDataService,
       _dropTableService = dropTableService,
       _inventoryService = inventoryService,
       _encounterService = encounterService ?? EncounterService(),
       _nodeService =
           nodeService ??
           NodeService(
             encounterService: encounterService ?? EncounterService(),
           );

  NodeService get nodeService => _nodeService;

  /// Whether exploring rolls a zone's item table at all. Off: an explore
  /// turns up entities only. The item roll is kept, and its tests switch
  /// this on to keep it honest.
  static bool itemFindsEnabled = false;

  /// The chance an explore action turns up a hidden cache, rolled once an
  /// action however many entries it rolls. Its tier follows the node's
  /// defence, so harder nodes turn up deeper caches.
  static double cacheChancePerAction = 0.02;

  /// The player's Exploration level including gear and buffs, matching the
  /// convention every other level gate in the game uses. It is also the
  /// attack every explore swings with.
  int explorationLevel(PlayerData playerState, {DateTime? at}) {
    return _playerDataService.getStatTotals(
          playerState,
          at: at,
        )[SkillId.EXPLORATION] ??
        1;
  }

  /// What one explore deals before the attack multiplier: the compass's
  /// damage, from the exploration tool slot, or a bare hand's.
  double weaponDamage(PlayerData playerState) =>
      _playerDataService.swingDamage(playerState, SkillId.EXPLORATION) ??
      unarmedDamage;

  /// The node exploring [zoneId] works on now: the selected one, or the
  /// zone's first open one. Null when none is open to the player.
  NodeId? selectedNode(
    PlayerData playerState,
    WorldData worldState,
    ZoneId zoneId,
  ) {
    final zone = worldState.zones[zoneId];
    if (zone == null) return null;
    return _nodeService.selectedNode(zone, explorationLevel(playerState));
  }

  /// How an explore of [node] lands for the player now.
  ({double hitChance, int maxHit, double hitsPerLanded}) swingAt(
    PlayerData playerState,
    NodeId node,
  ) => _nodeService.swingAt(
    node,
    attack: explorationLevel(playerState),
    weaponDamage: weaponDamage(playerState),
  );

  /// Selects [node] as what exploring [zoneId] works on.
  void selectNode(WorldData worldState, ZoneId zoneId, NodeId node) {
    worldState.zones[zoneId]?.pickedTarget = NodeService.keyOf(node);
  }

  /// Runs [numTimesToExplore] explore actions on the selected node of the
  /// player's current zone, defaulting to one.
  ///
  /// Each action is a fishing cast against the node: Exploration against
  /// its defence to land, and [NodeService.discoveriesFor] entries rolled
  /// off its table, the fraction as a chance. Each entry is a discovery
  /// ([NodeService.discover]). A landed action pays the node's xp once,
  /// and every action rolls once for a hidden cache.
  ///
  /// With [offline] set, or more than one action, the batch is settled in
  /// one pass off the average: what lands, how many entries those roll,
  /// and the entries split over the table.
  ExploreResult explore({
    required PlayerData playerState,
    required WorldData worldState,
    required InventoryData playerInventory,
    int numTimesToExplore = 1,
    bool offline = false,
    DateTime? at,
    Random? rng,
  }) {
    final result = ExploreResult();
    final zoneId = playerState.currentZoneId;
    final zone = worldState.zones[zoneId];
    // a town has nothing to explore: its roads are on its signpost
    if (zone == null ||
        PathDiscoveryService.usesSignpost(zoneId) ||
        numTimesToExplore <= 0) {
      return result;
    }
    final random = rng ?? Random();
    final now = at ?? DateTime.now();
    final level = explorationLevel(playerState, at: at);
    final damage = weaponDamage(playerState);

    result.actionsPerformed = numTimesToExplore;
    final node = _nodeService.selectedNode(zone, level);
    if (node == null) return result;
    result.node = node;
    // the time before grew at the old rates
    _nodeService.settle(zone, now);

    final grants = <EntityId, int>{};
    void discover(NodeEntry entry) {
      final e = entry.entity;
      final first = !(zone.nodes[node]?.isFound(entry) ?? false);
      final grant = _nodeService.discover(zone, worldState, node, entry, now);
      result.discoveries.add(e);
      result.entries.add(entry);
      if (first) result.firstDiscoveries.add(e);
      if (grant > 0) grants[e] = (grants[e] ?? 0) + grant;
    }

    final defence = _nodeService.defenceOf(node);
    var cacheRolls = numTimesToExplore;
    if (offline || numTimesToExplore > 1) {
      final swing = _nodeService.swingAt(
        node,
        attack: level,
        weaponDamage: damage,
      );
      result.landed = (numTimesToExplore * swing.hitChance).round();
      final entries = (result.landed * swing.hitsPerLanded).round();
      final split = _nodeService.rollEntries(node, entries, random);
      for (final MapEntry(key: e, value: n) in split.entries) {
        for (var i = 0; i < n; i++) {
          discover(e);
        }
      }
    } else {
      final maxHit = _nodeService.maxHitOn(
        node,
        attack: level,
        weaponDamage: damage,
      );
      // the node never takes the damage: what it rolls is how many entries
      // the action lands, as a fishing cast's overkill is more catches
      final rolled = _encounterService.calculateAttackDamage(
        attackerAttack: level,
        defenderDefense: defence,
        defenderHp: maxHit,
        weaponDamage: damage,
        rng: random,
      );
      result.damage = rolled;
      result.maxRoll = maxHit;
      if (rolled > 0) result.landed = 1;
      final hits = NodeService.wholeDiscoveries(
        _nodeService.discoveriesFor(node, rolled, level),
        random,
      );
      for (var i = 0; i < hits; i++) {
        discover(_nodeService.rollEntry(node, random));
      }
      cacheRolls = 1;
    }

    var caches = 0;
    for (var i = 0; i < cacheRolls; i++) {
      if (random.nextDouble() < cacheChancePerAction) caches++;
    }
    final cache = cacheFor(node);
    if (caches > 0 && cache != null) {
      _explorationService.addEntityToZone(cache, caches, zone.id, worldState);
      result.caches = caches;
    }

    for (final MapEntry(:key, :value) in grants.entries) {
      result.entities.add(ObjectStack<EntityId>(id: key, count: value));
    }
    if (result.caches > 0 && cache != null) {
      result.entities.add(ObjectStack<EntityId>(id: cache, count: caches));
    }

    result.xp = result.landed * _nodeService.xpOf(node);
    if (result.xp > 0) {
      // what was paid, gear's xp bonus included, so reports match the player
      final paid = _playerDataService.applyXp(playerState, {
        SkillId.EXPLORATION: result.xp,
      });
      result.xp = paid[SkillId.EXPLORATION] ?? result.xp;
    }

    if (itemFindsEnabled) {
      _forage(playerState, worldState, playerInventory, result, level, offline);
    }
    return result;
  }

  /// The hidden cache an action on [node] turns up: the tier its defence
  /// has reached, so a harder node holds a deeper one.
  EntityId? cacheFor(NodeId node) => cacheForNode(_nodeService, node);

  /// [cacheFor], for callers without a system.
  static EntityId? cacheForNode(NodeService nodes, NodeId node) {
    final tier = HiddenCacheEntityDefinition.tierForZoneLevel(
      nodes.defenceOf(node),
    );
    for (final id in EntityId.values) {
      final def = id.definition;
      if (def is HiddenCacheEntityDefinition && def.tier == tier) return id;
    }
    return null;
  }

  /// Each explore still rolls the zone's item table: a miss can find
  /// something too.
  void _forage(
    PlayerData playerState,
    WorldData worldState,
    InventoryData playerInventory,
    ExploreResult result,
    int level,
    bool offline,
  ) {
    final entries = _explorationService.getZoneItemDropTableEntries(
      playerState,
      level,
    );
    if (entries.isEmpty) return;
    final rolled = _dropTableService
        .rollMulitpleTimes(result.actionsPerformed, entries)
        .where((i) => i.id != ItemId.NULL && i.count > 0)
        .toList();
    final found = _explorationService.addItemsToCurrentZone(
      rolled,
      playerState,
      worldState,
    );
    // a find is kept by the player; the zone list is just the session's
    // running tally of what this explore turned up
    if (found) {
      _inventoryService.addItems(playerInventory, rolled);
      result.items.addAll(rolled);
    }
  }

  // ---- scouting maps ----

  /// Uses one scouting map [id] from [inventory]: its zone's farm pools
  /// grow by the map's [ScoutingMapItemDefinition.duration] of their rates
  /// at once, past the cap. Pays no xp. [exploreInterval] is unused now
  /// and kept so callers compile.
  ///
  /// Null, and the map kept, when [id] is not a map, the player has none, or
  /// the zone has no found node feeding anything yet.
  ScoutingResult? useScoutingMap({
    required ItemId id,
    required PlayerData playerState,
    required WorldData worldState,
    required InventoryData inventory,
    Duration? exploreInterval,
  }) {
    final zoneId = ScoutingMaps.zoneFor(id);
    final def = id.definition;
    if (zoneId == null || def is! ScoutingMapItemDefinition) return null;
    if (_inventoryService.getItemCount(inventory, id) <= 0) return null;

    final result = scoutZone(
      zoneId: zoneId,
      worldState: worldState,
      span: def.duration,
    );
    if (result != null) _inventoryService.removeItems(inventory, id, 1);
    return result;
  }

  /// What map [id] would add if used now: its duration, and how many
  /// entities that much of the zone's rates grows. Finds are 0 while no
  /// found node there feeds anything. Null when [id] is not a map.
  ({Duration duration, int finds})? previewScoutingMap({
    required ItemId id,
    WorldData? worldState,
  }) {
    final zoneId = ScoutingMaps.zoneFor(id);
    final def = id.definition;
    if (zoneId == null || def is! ScoutingMapItemDefinition) return null;
    final zone = worldState?.zones[zoneId];
    var finds = 0;
    if (zone != null) {
      for (final e in _nodeService.fedEntities(zone)) {
        finds += _grown(zone, e, def.duration);
      }
    }
    return (duration: def.duration, finds: finds);
  }

  /// How many of [entity] [span] of [zone]'s rate grows.
  int _grown(Zone zone, EntityId entity, Duration span) =>
      (_nodeService.typeRegenPerMinute(zone, entity) *
              span.inMicroseconds /
              Duration.microsecondsPerMinute)
          .floor();

  /// Grows every farm pool in [zoneId] by [span] of the zone's rate for
  /// it, at once and past the cap. Null, with the zone untouched, when no
  /// found node there feeds anything.
  ScoutingResult? scoutZone({
    required ZoneId zoneId,
    required WorldData worldState,
    required Duration span,
    DateTime? at,
  }) {
    final zone = worldState.zones[zoneId];
    if (zone == null || PathDiscoveryService.usesSignpost(zoneId)) return null;
    final fed = _nodeService.fedEntities(zone);
    if (fed.isEmpty) return null;
    _nodeService.settle(zone, at ?? DateTime.now());
    final found = <ObjectStack<EntityId>>[];
    for (final e in fed) {
      final grown = _grown(zone, e, span);
      if (grown <= 0) continue;
      _nodeService.poolFor(zone, e, create: true)!.count += grown;
      found.add(ObjectStack<EntityId>(id: e, count: grown));
    }
    return ScoutingResult(zone: zoneId, explores: 0, entities: found);
  }

  // ---- the Info tab ----

  /// Everything the zone detail screen shows for [zoneId]: the zone's own
  /// gates, the player's standing in it, and each entity it holds with the
  /// nodes it is found in — including the ones still locked, so the screen
  /// can show what the skill still has to offer here.
  ZoneDetails buildZoneDetails(PlayerData playerState, ZoneId zoneId) {
    final zone = zoneId.definition;
    final level = explorationLevel(playerState);

    final entities = <ZoneDiscovery>[];
    for (final entry in zone.discoverableEntities) {
      final def = entry.id.definition;
      // a cache is no node: it turns up off explorations
      if (def is HiddenCacheEntityDefinition) {
        final locked = level < entry.unlockLevel;
        entities.add(
          ZoneDiscovery(
            id: entry.id,
            name: def.name,
            iconAsset: def.iconAsset,
            unlockLevel: entry.unlockLevel,
            locked: locked,
            chance: locked ? 0 : cacheChancePerAction,
            xp: 0,
            minCount: 0,
            maxCount: 0,
          ),
        );
        continue;
      }
      final nodes = [
        for (final n in NodeId.inZone(zoneId))
          if (n.definition.feeds(entry.id)) n,
      ];
      final locked = level < entry.unlockLevel;
      entities.add(
        ZoneDiscovery(
          id: entry.id,
          name: def.name,
          iconAsset: def.iconAsset,
          unlockLevel: entry.unlockLevel,
          locked: locked,
          // the share of the zone's nodes this entity stands in
          chance: locked || NodeId.inZone(zoneId).isEmpty
              ? 0
              : nodes.length / NodeId.inZone(zoneId).length,
          xp: locked || nodes.isEmpty ? 0 : _nodeService.xpOf(nodes.first),
          minCount: nodes.length,
          maxCount: nodes.length,
        ),
      );
    }

    final items = <ZoneDiscovery>[];
    final unlockedItems = WeightedDropTableService.availableAt(
      zone.discoverableItems,
      level,
    );
    for (final entry in zone.discoverableItems) {
      // the NULL entry is the table's "found nothing" filler, not content
      if (entry.id == ItemId.NULL) continue;
      final def = entry.id.definition;
      final locked = level < entry.unlockLevel;
      items.add(
        ZoneDiscovery(
          id: entry.id,
          name: def.name,
          iconAsset: def.iconAsset ?? '',
          unlockLevel: entry.unlockLevel,
          locked: locked,
          chance: locked
              ? 0
              : _explorationService.findChance(entry, unlockedItems),
          // found items pay no exploration xp
          xp: 0,
          minCount: entry.count,
          maxCount: entry.highCount > entry.count
              ? entry.highCount
              : entry.count,
        ),
      );
    }

    // baseline entries first, then in the order they unlock
    int byUnlock(ZoneDiscovery a, ZoneDiscovery b) =>
        a.unlockLevel.compareTo(b.unlockLevel);
    entities.sort(byUnlock);
    items.sort(byUnlock);

    return ZoneDetails(
      zone: zone,
      explorationLevel: level,
      xpPerExplore: zone.xpPerExplore,
      entities: entities,
      items: items,
    );
  }
}

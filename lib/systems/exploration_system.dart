import 'dart:math';

import '../catalogs/entities/entities.dart';
import '../catalogs/items/items.dart';
import '../catalogs/zones/zones.dart';
import '../data/ObjectStack.dart';
import '../data/action_result.dart';
import '../data/combat_tuning.dart';
import '../data/explore_target.dart';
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

/// Owns the explore action (design/EXPLORATION_NODES.md): a fight against
/// the zone's undiscovered nodes and roads, weakest first, and once nothing
/// is left to find, further explorations of the found nodes — repeatable
/// defeats that reveal and raise their entities and pay items, scouting maps
/// and hidden caches. Sits above the
/// services because one explore touches world, player, skill and inventory
/// state at once.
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

  /// Whether exploring rolls a zone's item table at all. Off for now: an
  /// explore turns up entities only, and the explore screen hides its Loot
  /// tab and the zone's Finds table to match. The item roll is kept, and
  /// its tests switch this on to keep it honest.
  static bool itemFindsEnabled = false;

  /// The chance a node's exploration turns up a hidden cache. Its tier follows the node's level,
  /// so harder nodes turn up deeper caches.
  static double cacheChancePerExploration = 0.02;

  /// The chance an exploration turns up a common scouting map of its zone.
  static double mapChancePerExploration = 0.05;

  /// Explores' worth of the zone's xp a node's exploration pays on top,
  /// times the node's weight.
  static const double defeatXpExplores = 10;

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
  /// damage, or a bare hand's.
  double weaponDamage(PlayerData playerState) =>
      _playerDataService.swingDamage(playerState, SkillId.EXPLORATION) ??
      unarmedDamage;

  /// The target the next explore in [zoneId] swings at, at the player's
  /// stats now; null when nothing is worth attacking.
  ExploreTarget? currentTarget(
    PlayerData playerState,
    WorldData worldState,
    ZoneId zoneId,
  ) {
    final zone = worldState.zones[zoneId];
    if (zone == null) return null;
    final level = explorationLevel(playerState);
    return _nodeService.currentTarget(
      zone,
      worldState,
      level: level,
      attack: level,
      weaponDamage: weaponDamage(playerState),
    );
  }

  /// Every target in [zoneId] in the order exploring would take them, for
  /// the target picker: viable ones weakest first, then any beyond the
  /// player.
  ({List<ExploreTarget> order, List<ExploreTarget> stalled}) targetOrder(
    PlayerData playerState,
    WorldData worldState,
    ZoneId zoneId,
  ) {
    final zone = worldState.zones[zoneId];
    if (zone == null) return (order: const [], stalled: const []);
    final level = explorationLevel(playerState);
    final damage = weaponDamage(playerState);
    final all = _nodeService.targets(zone, worldState, level);
    final order = _nodeService.ordered(
      all,
      attack: level,
      weaponDamage: damage,
    );
    return (
      order: order,
      stalled: [
        for (final t in all)
          if (!order.contains(t)) t,
      ],
    );
  }

  /// How a swing at [target] lands for the player now.
  ({double hitChance, int maxHit, double perExplore}) swingAt(
    PlayerData playerState,
    ExploreTarget target,
  ) => _nodeService.swingAt(
    target,
    attack: explorationLevel(playerState),
    weaponDamage: weaponDamage(playerState),
  );

  /// Picks [key] ([ExploreTarget.key]) as [zoneId]'s next target, a
  /// one-off; null goes back to weakest-first.
  void pickTarget(WorldData worldState, ZoneId zoneId, String? key) {
    worldState.zones[zoneId]?.pickedTarget = key;
  }

  /// Runs [numTimesToExplore] explore actions in the player's current zone,
  /// defaulting to one.
  ///
  /// A live explore is one swing — the same roll as combat, Exploration
  /// against the target's defence — at the current target. Every explore
  /// pays the zone's xp, and a defeat pays a lump on top and its rewards.
  ///
  /// With [offline] set the whole batch is settled in one pass off average
  /// damage: targets fall in order, each taking the explores its hitpoints
  /// need. That is what lets hours of offline progress resolve in one
  /// call.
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
    final before = _poolCounts(zone);

    final hits = offline || numTimesToExplore > 1
        ? _spendBatch(
            zone,
            worldState,
            result,
            explores: numTimesToExplore,
            level: level,
            weaponDamage: damage,
            now: now,
            rng: random,
          )
        : _swingOnce(
            zone,
            worldState,
            result,
            level: level,
            weaponDamage: damage,
            now: now,
            rng: random,
          );

    _payRewards(zone, worldState, playerInventory, result, random);
    _collectStock(zone, before, result);

    // the zone's rate for every explore, and a lump for each defeat
    final xpPerExplore = zoneId.definition.xpPerExplore;
    result.xp = xpPerExplore * numTimesToExplore;
    for (final e in result.events) {
      result.xp += e.bonusXp;
    }
    if (result.xp > 0) {
      _playerDataService.applyXp(playerState, {SkillId.EXPLORATION: result.xp});
    }

    if (itemFindsEnabled) {
      _forage(playerState, worldState, playerInventory, result, level, offline);
    }
    return result;
  }

  /// One live swing. Returns the hits it landed (0 or 1).
  double _swingOnce(
    Zone zone,
    WorldData world,
    ExploreResult result, {
    required int level,
    required double weaponDamage,
    required DateTime now,
    required Random rng,
  }) {
    _nodeService.settle(zone, now);
    final target = _nodeService.currentTarget(
      zone,
      world,
      level: level,
      attack: level,
      weaponDamage: weaponDamage,
    );
    final defence = target?.defence ?? _zoneDefence(zone.id);
    final rolled = _encounterService.calculateAttackDamage(
      attackerAttack: level,
      defenderDefense: defence,
      // a swing at nothing still rolls, for the stage
      defenderHp: target == null ? 1 << 30 : target.remaining,
      weaponDamage: weaponDamage,
      rng: rng,
    );
    result.target = target;
    result.damage = rolled;
    result.maxRoll = _encounterService.weaponMaxHit(
      damage: weaponDamage,
      attack: level,
      defense: defence,
    );
    if (target != null) {
      final event = _nodeService.applyDamage(
        zone,
        world,
        target,
        rolled,
        now,
        rng: rng,
      );
      if (event != null) _record(zone.id, result, event);
    }
    return rolled > 0 ? 1 : 0;
  }

  /// [explores] explores settled off average damage: each target falls in
  /// the explores a live explorer takes on average, the last hit's overkill
  /// wasted ([NodeService.exploresToFell]). Returns the hits they landed,
  /// on average.
  double _spendBatch(
    Zone zone,
    WorldData world,
    ExploreResult result, {
    required int explores,
    required int level,
    required double weaponDamage,
    required DateTime now,
    required Random rng,
  }) {
    _nodeService.settle(zone, now);
    // fractional: a target falls in the explores it takes on average, so
    // what one leaves over goes toward the next
    var left = explores.toDouble();
    var hits = 0.0;
    while (left > 1e-9) {
      final target = _nodeService.currentTarget(
        zone,
        world,
        level: level,
        attack: level,
        weaponDamage: weaponDamage,
      );
      if (target == null) break;
      final swing = _nodeService.swingAt(
        target,
        attack: level,
        weaponDamage: weaponDamage,
      );
      if (swing.perExplore <= 0) break;
      // what a live explorer takes to fell it, the last hit's overkill
      // wasted as it is live
      final need = _nodeService.exploresToFell(
        target,
        attack: level,
        weaponDamage: weaponDamage,
      );
      if (!need.isFinite) break;
      final use = min(need, left);
      final dealt = use >= need
          ? target.remaining
          : min(target.remaining - 1, (use * swing.perExplore).floor());
      hits += use * swing.hitChance;
      left -= use;
      final event = _nodeService.applyDamage(
        zone,
        world,
        target,
        dealt,
        now,
        rng: rng,
      );
      if (event != null) {
        _record(zone.id, result, event);
      } else if (use >= need) {
        // nothing fell though its hitpoints were met: stop rather than spin
        break;
      }
    }
    // what is left had nothing worth swinging at: it still swung, for the
    // xp, and lands nowhere
    if (left > 0) {
      hits +=
          left * _encounterService.chanceToHit(level, _zoneDefence(zone.id));
    }
    return hits;
  }

  /// A swing with nothing to aim at meets the zone's own level.
  int _zoneDefence(ZoneId zone) => max(1, zone.definition.explorationLevel);

  void _record(ZoneId zone, ExploreResult result, NodeEvent event) {
    final bonus = bonusXpFor(zone, event);
    result.events.add(
      NodeEvent(
        kind: event.kind,
        node: event.node,
        path: event.path,
        bonusXp: bonus,
        upgrade: event.upgrade,
        levelUp: event.levelUp,
        unlocked: event.unlocked,
      ),
    );
    if (event.kind == ExploreTargetKind.path) result.pathFound = event.path;
  }

  /// The xp defeating a target pays on top of the explore: a few explores'
  /// worth, more for a road. A node's exploration — the first, which finds
  /// it, or any after — pays it in proportion to how hard the node is, so a
  /// slow exploration of a hard node is worth its time.
  double bonusXpFor(ZoneId zone, NodeEvent event) {
    final rate = zone.definition.xpPerExplore;
    if (event.kind == ExploreTargetKind.path) {
      return rate * defeatXpExplores * 2;
    }
    final node = event.node;
    if (node != null) {
      return rate * defeatXpExplores * _nodeService.weight(node);
    }
    return rate * defeatXpExplores;
  }

  /// The hidden cache a defeat of [node] turns up: the tier its level has
  /// reached, so a harder node holds a deeper one.
  EntityId? cacheFor(NodeId node) => cacheForNode(_nodeService, node);

  /// [cacheFor], for callers without a system: the cache of the tier
  /// [node]'s level has reached.
  static EntityId? cacheForNode(NodeService nodes, NodeId node) {
    final tier = HiddenCacheEntityDefinition.tierForZoneLevel(
      nodes.nodeLevel(node),
    );
    for (final id in EntityId.values) {
      final def = id.definition;
      if (def is HiddenCacheEntityDefinition && def.tier == tier) return id;
    }
    return null;
  }

  /// What each node defeat in [result] pays besides its xp, the first
  /// exploration that finds it the same as any after: one of the node's own
  /// drops, and maybe a cache or a scouting map of the zone.
  void _payRewards(
    Zone zone,
    WorldData world,
    InventoryData inventory,
    ExploreResult result,
    Random rng,
  ) {
    final caches = <EntityId, int>{};
    final items = <ItemId, int>{};
    for (final e in result.events) {
      final node = e.node;
      if (node == null) continue;
      if (rng.nextDouble() < cacheChancePerExploration) {
        final cache = cacheFor(node);
        if (cache != null) caches[cache] = (caches[cache] ?? 0) + 1;
      }
      final drop = _nodeDrop(node, zone.nodes[node], rng);
      if (drop != null) items[drop.id] = (items[drop.id] ?? 0) + drop.count;
      if (rng.nextDouble() < mapChancePerExploration) {
        final map = ScoutingMaps.mapOf(zone.id, Rarity.COMMON);
        if (map != null) items[map] = (items[map] ?? 0) + 1;
      }
    }
    for (final MapEntry(:key, :value) in caches.entries) {
      _explorationService.addEntityToZone(key, value, zone.id, world);
      result.caches += value;
      result.entities.add(ObjectStack<EntityId>(id: key, count: value));
    }
    if (items.isEmpty) return;
    final stacks = [
      for (final MapEntry(:key, :value) in items.entries)
        ObjectStack<ItemId>(id: key, count: value),
    ];
    _inventoryService.addItems(inventory, stacks);
    // the zone's running tally of this session's finds, as the screen's
    // Loot tab shows it
    _inventoryService.addItems(zone.discoveredItems, stacks);
    result.items.addAll(stacks);
  }

  /// One drop off a random entity [node] has unlocked at [state], as
  /// killing or gathering it would roll its main table. Equipment is left
  /// out for now: an exploration pays only what stacks. Null when the roll lands
  /// on nothing.
  ObjectStack<ItemId>? _nodeDrop(NodeId node, NodeState? state, Random rng) {
    final fed = _nodeService.unlockedBy(node, state: state);
    if (fed.isEmpty) return null;
    final def = fed[rng.nextInt(fed.length)].definition;
    if (def is! EncounterEntityDefinition) return null;
    final table = def.weightedDropTable;
    if (table.isEmpty) return null;
    final rolled = _dropTableService.roll(table, rng: rng);
    final id = rolled.id.id;
    if (id == ItemId.NULL || rolled.count <= 0) return null;
    if (id.build() is EquipmentItem) return null;
    return ObjectStack<ItemId>(id: id, count: rolled.count);
  }

  Map<EntityId, int> _poolCounts(Zone zone) => {
    for (final e in zone.discoveredEntities)
      if (e is EncounterEntity) e.id: e.count,
  };

  /// What the explores added to each farm pool, as [ExploreResult.entities].
  void _collectStock(Zone zone, Map<EntityId, int> before, ExploreResult r) {
    for (final e in zone.discoveredEntities) {
      if (e is! EncounterEntity) continue;
      final gained = e.count - (before[e.id] ?? 0);
      if (gained > 0)
        r.entities.add(ObjectStack<EntityId>(id: e.id, count: gained));
    }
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
            chance: locked ? 0 : cacheChancePerExploration,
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
          xp: locked || nodes.isEmpty
              ? 0
              : bonusXpFor(
                  zoneId,
                  NodeEvent(
                    kind: ExploreTargetKind.discover,
                    node: nodes.first,
                  ),
                ),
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

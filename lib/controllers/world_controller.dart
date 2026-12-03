import 'package:flutter/widgets.dart';
import 'package:rpg/controllers/action_timing_controller.dart';
import 'package:rpg/controllers/crafting_controller.dart';
import 'package:rpg/controllers/enchanting_controller.dart';
import 'package:rpg/controllers/encounter_controller.dart';
import 'package:rpg/data/entity_details.dart';
import 'package:rpg/data/drop_source.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/data/world_data.dart';
import 'package:rpg/data/player_data.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/data/ObjectStack.dart';
import 'package:rpg/data/inventory_data.dart';
import '../data/bound_action.dart';
import '../data/offline_progress_data.dart';
import '../services/offline_progress_service.dart';
import '../catalogs/dungeons/dungeon_id.dart';
import '../catalogs/zones/zones.dart';
import '../theme/zone_palette.dart';
import '../services/player_data_service.dart';
import '../services/exploration_service.dart';
import '../services/path_discovery_service.dart';
import '../catalogs/entities/entities.dart';
import '../services/entity_screen_router_service.dart';
import '../systems/encounter_system.dart';
import '../systems/exploration_system.dart';
import '../systems/birds_nest_system.dart';
import '../systems/hidden_cache_system.dart';
import '../services/inventory_service.dart';
import '../services/weighted_drop_table_service.dart';
import '../data/chest_loot.dart';
import '../data/zone_details.dart';
import '../data/explore_target.dart';
import '../data/node_view.dart';
import '../data/action_result.dart';
import '../services/node_service.dart';

class WorldController extends ChangeNotifier {
  // controllers
  final ActionTimingController _actionTimingController;
  final EncounterController _encounterController;
  final CraftingController _craftingController;
  final EnchantingController _enchantingController;

  // data
  final PlayerData _playerState;
  final WorldData _worldState;
  final InventoryData _inventoryState;
  final OfflineProgressData _offlineProgressData;

  // the world map as a graph; travel cost is a computation, not a lookup
  final ZoneTravelGraph _travelGraph = ZoneTravelGraph();

  // services
  final ExplorationService _explorationService;
  final OfflineProgressService _offlineProgressService;
  final EntityScreenRouterService _entityScreenRouterService;
  final PlayerDataService _playerDataService;

  // systems
  final EncounterSystem _encounterSystem;
  final ExplorationSystem _explorationSystem;
  final HiddenCacheSystem _hiddenCacheSystem;
  final PathDiscoveryService _pathDiscoveryService;

  WorldController({
    required WorldData worldState,
    required ExplorationService explorationService,
    required PlayerData playerState,
    required InventoryData inventoryState,
    required EntityScreenRouterService entityScreenRouterService,
    required PlayerDataService playerDataService,
    required EncounterSystem encounterSystem,
    required ExplorationSystem explorationSystem,
    required ActionTimingController actionTimingController,
    required EncounterController encounterController,
    required CraftingController craftingController,
    required EnchantingController enchantingController,
    required OfflineProgressData offlineProgressData,
    required OfflineProgressService offlineProgressService,
    HiddenCacheSystem? hiddenCacheSystem,
    PathDiscoveryService? pathDiscoveryService,
  }) : _pathDiscoveryService = pathDiscoveryService ?? PathDiscoveryService(),
       _hiddenCacheSystem =
           hiddenCacheSystem ??
           HiddenCacheSystem(
             explorationService: explorationService,
             payout: BirdsNestSystem(
               inventoryService: InventoryService(),
               dropTableService: WeightedDropTableService(),
             ),
           ),
       _playerDataService = playerDataService,
       _offlineProgressData = offlineProgressData,
       _offlineProgressService = offlineProgressService,
       _inventoryState = inventoryState,
       _explorationService = explorationService,
       _worldState = worldState,
       _playerState = playerState,
       _entityScreenRouterService = entityScreenRouterService,
       _encounterSystem = encounterSystem,
       _explorationSystem = explorationSystem,
       _actionTimingController = actionTimingController,
       _encounterController = encounterController,
       _craftingController = craftingController,
       _enchantingController = enchantingController;

  // world data (entity counts, removals) is mutated by other domains
  // (encounter kills/catches). those controllers are wired to call this
  // in GameSessionFactory
  void refresh() {
    notifyListeners();
  }

  /// What's standing in the zone on screen. The viewed zone, not the current
  /// one: the map can walk you into a place to look at before you decide to
  /// make the trip, and the list has to show that place's things.
  List<Entity> viewedZoneEntities() {
    _settle(viewedZoneId);
    return _explorationService.getZoneEntities(viewedZoneId, _worldState);
  }

  /// The viewed zone's dungeons still shut: its permanent entrances, kept
  /// off [viewedZoneEntities] until every node there is fully explored
  /// ([NodeService.dungeonOpen]). Empty once they're open.
  List<DungeonEntity> viewedZoneLockedDungeons() {
    final z = _worldState.zones[viewedZoneId];
    if (z == null || NodeService.dungeonOpen(z)) return const [];
    return z.permanentEntities.whereType<DungeonEntity>().toList();
  }

  // ---- exploration nodes (design/EXPLORATION_NODES.md) ----

  NodeService get _nodes => _explorationSystem.nodeService;

  /// Brings [zone]'s nodes and farm pools up to now: regen is lazy, worked
  /// out whenever the zone is read.
  void _settle(ZoneId zone) {
    final z = _worldState.zones[zone];
    if (z != null) _nodes.settle(z, DateTime.now());
  }

  /// The Places found count: how many of [zone]'s nodes are fully
  /// explored ([NodeService.isCompleted]), out of how many. Roads don't
  /// count.
  ({int found, int total}) nodesFoundIn(ZoneId zone) {
    final z = _worldState.zones[zone];
    if (z == null) return (found: 0, total: 0);
    final (:done, :total) = NodeService.exploredCount(z);
    return (found: done, total: total);
  }

  /// [zone]'s nodes as the Explore tab draws them: found ones with their
  /// stock, rumours, hidden ones and the ones still locked, in catalog order.
  List<NodeView> nodeViews(ZoneId zone) {
    final z = _worldState.zones[zone];
    if (z == null) return const [];
    final now = DateTime.now();
    _nodes.settle(z, now);
    final level = playerExplorationLevel;
    final targets = {
      for (final t in _nodes.targets(z, _worldState, level))
        if (t.node != null) t.node!: t,
    };
    final current = zone == _playerState.currentZoneId || zone == viewedZoneId
        ? _explorationSystem.currentTarget(_playerState, _worldState, zone)
        : null;
    return [
      for (final n in NodeId.inZone(zone))
        _nodeView(z, n, targets[n], current, level, now),
    ];
  }

  NodeView _nodeView(
    Zone z,
    NodeId n,
    ExploreTarget? target,
    ExploreTarget? current,
    int level,
    DateTime now,
  ) {
    final state = z.nodes[n];
    final isCurrent = current?.node == n;
    if (state == null || !state.discovered) {
      final unlock = _nodes.unlockLevel(n);
      final awaits = NodeService.awaitsOtherNodes(z, n);
      return NodeView(
        node: n,
        kind: unlock > level || awaits
            ? NodeTileKind.locked
            : n.definition.hidden && !isCurrent
            ? NodeTileKind.hidden
            : NodeTileKind.rumour,
        target: target,
        isCurrentTarget: isCurrent,
        unlockLevel: unlock,
        awaitsOtherNodes: awaits && unlock <= level,
        regenPerMinute: _nodes.regenPerMinute(n),
        rates: _nodeRates(n, null),
      );
    }
    // a node holds nothing: what it shows standing is the zone's pool of
    // the entity it is drawn as
    final entity = n.definition.entity;
    final pool = _nodes.poolFor(z, entity);
    return NodeView(
      node: n,
      kind: NodeTileKind.found,
      stock: pool?.count ?? 0,
      // exploring a found node stocks one of its entities
      target: target ?? _nodes.nodeTarget(z, n),
      cap: _nodes.capOfType(z, entity),
      regenProgress: _nodes.regenProgressOfType(z, entity, now),
      nextRegenAt: _nodes.nextRegenOfType(z, entity),
      isCurrentTarget: isCurrent,
      unlockLevel: _nodes.unlockLevel(n),
      regenPerMinute: _nodes.regenPerMinute(n, state: state),
      rates: _nodeRates(n, state),
      progress: NodeService.isDungeon(n)
          ? null
          : NodeService.progressOf(n, state),
      nodeLevel: NodeService.levelOf(n, state),
    );
  }

  /// What [n] adds a minute for each entity it feeds: 0 for one its
  /// progress bar has yet to unlock, raised by its levels. Known only once
  /// unlocked here: never on a node still to find.
  List<NodeEntityRate> _nodeRates(NodeId n, NodeState? state) => [
    for (final e in _nodes.fedBy(n))
      (
        entity: e,
        perMinute: _nodes.rateOf(n, e, state: state),
        known: _nodes.isUnlocked(n, e, state: state),
      ),
  ];

  /// How full [node]'s progress bar is in [zone] toward its next level,
  /// 0..1: each exploration fills a step.
  double nodeProgress(ZoneId zone, NodeId node) =>
      NodeService.progressOf(node, _worldState.zones[zone]?.nodes[node]);

  /// [node]'s level in [zone]: 1 once found, up one for each full bar.
  int nodeLevelOf(ZoneId zone, NodeId node) =>
      NodeService.levelOf(node, _worldState.zones[zone]?.nodes[node]);

  /// How many explorations [node] in [zone] has had toward its next level, of
  /// [NodeService.explorationsToFill].
  int nodeExplorationsThisLevel(ZoneId zone, NodeId node) =>
      NodeService.explorationsThisLevel(
        node,
        _worldState.zones[zone]?.nodes[node],
      );

  /// The entity [node]'s next exploration in [zone] lands on.
  EntityId? nodeNextExplored(ZoneId zone, NodeId node) =>
      NodeService.nextExplored(
        node,
        state: _worldState.zones[zone]?.nodes[node],
      );

  /// [node]'s rates as its encounter screen shows them, in authored order:
  /// what it adds for each entity, the upgrades exploring has rolled, and
  /// the zone's pool each one feeds.
  List<NodeRateView> nodeRates(ZoneId zone, NodeId node) {
    final z = _worldState.zones[zone];
    if (z == null) return const [];
    _nodes.settle(z, DateTime.now());
    final state = z.nodes[node];
    final found = state?.discovered ?? false;
    return [
      for (final e in _nodes.fedBy(node))
        () {
          final zoneRate = _nodes.typeRegenPerMinute(z, e);
          final up = NodeService.rateUpgradesEnabled
              ? state?.upgrades[e]
              : null;
          return NodeRateView(
            entity: e,
            known: found && _nodes.isUnlocked(node, e, state: state),
            rate: _nodes.rateOf(node, e, state: state),
            baseRate: _nodes.baseRateOf(node, e),
            unlocked: _nodes.isUnlocked(node, e, state: state),
            unlockAt: _nodes.unlockAt(node, e) ?? 0,
            bonus: up?.bonus ?? 0,
            upgrades: up?.count ?? 0,
            rarity: up?.best ?? Rarity.COMMON,
            zoneRate: zoneRate,
            zoneRateIfFound: found
                ? zoneRate
                : zoneRate +
                      _nodes.rateOf(
                        node,
                        e,
                        state: NodeService.nextState(state),
                      ),
            standing: _nodes.poolFor(z, e)?.count ?? 0,
            cap: _nodes.capOfType(z, e),
          );
        }(),
    ];
  }

  /// What [zone] keeps of [node]; null before any explore touched it.
  NodeState? nodeState(ZoneId zone, NodeId node) =>
      _worldState.zones[zone]?.nodes[node];

  /// How many times [node] in [zone] has been explored.
  int explorationsOf(ZoneId zone, NodeId node) =>
      _worldState.zones[zone]?.nodes[node]?.explorations ?? 0;

  /// Every entity type some node in [zone] feeds, found or not, in catalog
  /// order: the Encounters grid's full roster, the unfound ones drawn as
  /// silhouettes. Dungeon entrances feed nothing, so they're not here.
  List<EntityId> zoneEncounterRoster(ZoneId zone) =>
      {for (final n in NodeId.inZone(zone)) ..._nodes.fedBy(n)}.toList();

  /// One card per entity type found in [zone], for the Farm section: its
  /// farm pool, how many nodes feed it, and their regen between them.
  List<FarmGroupView> farmGroups(ZoneId zone) {
    final z = _worldState.zones[zone];
    if (z == null) return const [];
    _nodes.settle(z, DateTime.now());
    final seen = <EntityId>{};
    final out = <FarmGroupView>[];
    for (final entity in _nodes.fedEntities(z)) {
      if (!seen.add(entity)) continue;
      final found = _nodes.foundNodesOf(z, entity);
      if (found.isEmpty) continue;
      final pool = _nodes.poolFor(z, entity);
      if (pool == null) continue;
      out.add(
        FarmGroupView(
          pool: pool,
          nodes: found.length,
          regenPerMinute: _nodes.typeRegenPerMinute(z, entity),
        ),
      );
    }
    return out;
  }

  /// The farm pool [entity] is worked through in [zone], once a node of it
  /// is found.
  EncounterEntity? farmPool(ZoneId zone, EntityId entity) {
    final z = _worldState.zones[zone];
    return z == null ? null : _nodes.poolFor(z, entity);
  }

  /// What the next explore in [zone] swings at; null when it stocks.
  ExploreTarget? exploreTarget(ZoneId zone) =>
      _explorationSystem.currentTarget(_playerState, _worldState, zone);

  /// [zone]'s targets in the order exploring takes them, and any beyond the
  /// player, for the target picker.
  ({List<ExploreTarget> order, List<ExploreTarget> stalled}) exploreTargetOrder(
    ZoneId zone,
  ) => _explorationSystem.targetOrder(_playerState, _worldState, zone);

  /// What exploring [zone] as a whole takes on next — weakest first, with
  /// no target picked by hand; null when it would stock.
  ExploreTarget? zoneExploreTarget(ZoneId zone) {
    final order = exploreTargetOrder(zone).order;
    return order.isEmpty ? null : order.first;
  }

  /// How the player's swing lands on [target].
  ({double hitChance, int maxHit, double perExplore}) swingAt(
    ExploreTarget target,
  ) => _explorationSystem.swingAt(_playerState, target);

  /// What one explore deals before the multiplier: compass or bare hand.
  double get exploreWeaponDamage =>
      _explorationSystem.weaponDamage(_playerState);

  /// The explore target on [node] in [zone] right now: its discovery while
  /// it is still to find, its stock once found. Null for a node still out
  /// of reach, or a dungeon entrance already found.
  ExploreTarget? targetOn(ZoneId zone, NodeId node) {
    final z = _worldState.zones[zone];
    if (z == null) return null;
    for (final t in _nodes.targets(z, _worldState, playerExplorationLevel)) {
      if (t.node == node) return t;
    }
    return _nodes.nodeTarget(z, node);
  }

  /// The target the player picked by hand in [zone], or null for
  /// weakest-first.
  String? pickedExploreTarget(ZoneId zone) =>
      _worldState.zones[zone]?.pickedTarget;

  /// What the running explore is on, for the dock's activity tile: its zone
  /// and the node or road picked there, both null when the zone is explored
  /// as a whole. Null when nothing is being explored.
  ({ZoneId zone, NodeId? node, ZoneId? path})? exploringPick() {
    final zone = _exploreZoneId;
    if (zone == null || !_actionTimingController.isRunningAction(doExplore)) {
      return null;
    }
    final key = pickedExploreTarget(zone);
    final parts = key?.split(':');
    if (parts == null || parts.length != 2) {
      return (zone: zone, node: null, path: null);
    }
    return switch (parts[0]) {
      'node' => (
        zone: zone,
        node: NodeId.values.asNameMap()[parts[1]],
        path: null,
      ),
      'path' => (
        zone: zone,
        node: null,
        path: ZoneId.values.asNameMap()[parts[1]],
      ),
      _ => (zone: zone, node: null, path: null),
    };
  }

  /// Picks [key] as [zone]'s next target — a one-off; null goes back to
  /// weakest-first.
  void pickExploreTarget(ZoneId zone, String? key) {
    _explorationSystem.pickTarget(_worldState, zone, key);
    notifyListeners();
  }

  /// The explore xp each explore in [zone] pays.
  double xpPerExplore(ZoneId zone) => zone.definition.xpPerExplore;

  /// The node the explore encounter screen is showing.
  NodeId? viewedExploreNode;

  /// Opens the explore encounter screen on [node] — a rumour in the zone on
  /// screen.
  void viewExploreNode(NodeId? node) {
    viewedExploreNode = node;
    notifyListeners();
  }

  /// Starts exploring with [node]'s target picked: the explore encounter
  /// screen's action button. A one-off — once it is found, exploring falls
  /// back on the zone, weakest first.
  void exploreNode(NodeId node) {
    final target = targetOn(viewedZoneId, node);
    if (target != null) pickExploreTarget(viewedZoneId, target.key);
    startExplore();
  }

  /// The explore target on the road to [to] from [zone], while it is still
  /// to find.
  ExploreTarget? pathTargetTo(ZoneId zone, ZoneId to) {
    final z = _worldState.zones[zone];
    if (z == null) return null;
    for (final t in _nodes.targets(z, _worldState, playerExplorationLevel)) {
      if (t.path == to) return t;
    }
    return null;
  }

  /// Starts exploring with the road to [to] picked, as [exploreNode] does
  /// for a node.
  void explorePath(ZoneId to) {
    final target = pathTargetTo(viewedZoneId, to);
    if (target != null) pickExploreTarget(viewedZoneId, target.key);
    startExplore();
  }

  /// The zone screen's Explore button: explores the zone itself, weakest
  /// first, dropping any target picked on an explore encounter.
  void exploreZone() {
    pickExploreTarget(viewedZoneId, null);
    startExplore();
  }

  /// Whether the zone on screen is being explored as a whole, with no
  /// target picked by hand.
  bool isExploringZoneViewed() =>
      isExploringViewed() && pickedExploreTarget(viewedZoneId) == null;

  // ---- the last live explore, for the screen ----

  /// The latest live explore's result, for its hit number and any defeat.
  ExploreResult? lastExploreResult;

  /// Counts live explores, so a screen can tell a new one from a rebuild.
  int exploreSequence = 0;

  // ---- hidden caches ----

  /// How many [cache]s wait in the zone on screen.
  int hiddenCachesWaiting(EntityId cache) =>
      _hiddenCacheSystem.waiting(cache, viewedZoneId, _worldState);

  /// Opens up to [max] of the [cache]s waiting in the zone on screen (all
  /// when null) into the bag and returns the haul.
  List<ChestLoot> openHiddenCaches(EntityId cache, {int? max}) {
    final loot = _hiddenCacheSystem.open(
      cache: cache,
      zoneId: viewedZoneId,
      worldState: _worldState,
      playerInventory: _inventoryState,
      max: max,
    );
    notifyListeners();
    return loot;
  }

  /// Whether the zone on screen's explorer's chest waits to be opened.
  bool get explorersChestWaiting =>
      _hiddenCacheSystem.explorersChestWaiting(viewedZoneId, _worldState);

  /// Whether the zone on screen's explorer's chest has been opened.
  bool get explorersChestClaimed =>
      _worldState.zones[viewedZoneId]?.explorersChestClaimed ?? false;

  /// How many of [zone]'s nodes are fully explored, out of how many.
  ({int done, int total}) nodesExploredIn(ZoneId zone) {
    final z = _worldState.zones[zone];
    return z == null ? (done: 0, total: 0) : NodeService.exploredCount(z);
  }

  /// Opens the zone on screen's explorer's chest into the bag and returns
  /// the haul.
  List<ChestLoot> openExplorersChest() {
    final loot = _hiddenCacheSystem.openExplorersChest(
      zoneId: viewedZoneId,
      worldState: _worldState,
      playerInventory: _inventoryState,
    );
    notifyListeners();
    return loot;
  }

  // ---- paths between zones ----

  /// The paths waiting to be opened in [zone]: those exploring there has
  /// turned up, or for a town the roads its signpost lists at the player's
  /// level. Each is the neighbour the path leads to.
  List<ZoneId> openablePaths(ZoneId zone) => _pathDiscoveryService
      .openablePaths(zone, _worldState, playerExplorationLevel);

  /// How many of [zone]'s roads the player has found, out of how many it
  /// has.
  ({int known, int total}) zoneRoadCount(ZoneId zone) =>
      _pathDiscoveryService.roadCount(zone, _worldState);

  /// The roads out of [zone] the player has found, by the neighbour each
  /// leads to.
  List<ZoneId> knownRoadsFrom(ZoneId zone) => [
    for (final to in ZoneTravelGraph.neighbours(zone))
      if (_worldState.isRoadKnown(zone, to)) to,
  ];

  /// Every road out of [zone] with where the player stands on it, for the
  /// Info tab: found, waiting as a path, there to find now, or still above
  /// the player's level.
  List<({ZoneId to, int level, bool known, bool pending, bool locked})>
  zoneRoads(ZoneId zone) {
    final level = playerExplorationLevel;
    final pending = openablePaths(zone);
    return [
      for (final to in ZoneTravelGraph.neighbours(zone))
        (
          to: to,
          level: ZoneTravelGraph.discoveryLevelOf(zone, to),
          known: _worldState.isRoadKnown(zone, to),
          pending: pending.contains(to),
          locked: ZoneTravelGraph.discoveryLevelOf(zone, to) > level,
        ),
    ]..sort((a, b) => a.level.compareTo(b.level));
  }

  /// The roads out of wild [zone] not yet found, for its exploration tab:
  /// each with the nodes it wants found ([PathDiscoveryService.nodesToOpen])
  /// against those found, its discovery level, and whether it can be
  /// opened now. Cheapest first.
  List<({ZoneId to, int level, int need, int found, bool open, bool locked})>
  roadsToOpen(ZoneId zone) {
    final level = playerExplorationLevel;
    final open = openablePaths(zone);
    final found = PathDiscoveryService.nodesFound(zone, _worldState);
    return [
      for (final to in ZoneTravelGraph.neighbours(zone))
        if (!_worldState.isRoadKnown(zone, to))
          (
            to: to,
            level: ZoneTravelGraph.discoveryLevelOf(zone, to),
            need: PathDiscoveryService.nodesToOpen(zone, to),
            found: found,
            open: open.contains(to),
            locked: ZoneTravelGraph.discoveryLevelOf(zone, to) > level,
          ),
    ]..sort((a, b) {
      final byNeed = a.need.compareTo(b.need);
      return byNeed != 0 ? byNeed : a.level.compareTo(b.level);
    });
  }

  /// The road the last opened path revealed, waiting for the map to draw
  /// it in: (where it was found, where it leads). The map screen plays the
  /// reveal and clears it with [consumePathReveal].
  (ZoneId, ZoneId)? pendingPathReveal;

  /// Bumped each time a path is opened, so the shell can tell a new reveal
  /// from a rebuild and bring the map into view for it.
  int pathRevealSequence = 0;

  /// Takes the waiting reveal, leaving none.
  (ZoneId, ZoneId)? consumePathReveal() {
    final reveal = pendingPathReveal;
    pendingPathReveal = null;
    return reveal;
  }

  /// Opens the path in [from] that leads to [to]: the road joins the map and
  /// the zone at its end is found, and the map is asked to play the reveal.
  /// False when no such path is waiting.
  bool openPath(ZoneId from, ZoneId to) {
    final opened = _pathDiscoveryService.openPath(
      from,
      to,
      _worldState,
      playerExplorationLevel,
    );
    if (opened) {
      pendingPathReveal = (from, to);
      pathRevealSequence++;
      notifyListeners();
    }
    return opened;
  }

  /// Whether the player has found [zone]: a road to it is known, or it is
  /// where every player starts.
  bool isZoneKnown(ZoneId zone) =>
      zone == _playerState.currentZoneId ||
      _worldState.knownZones.contains(zone);

  /// Whether the road between [a] and [b] has been found.
  bool isRoadKnown(ZoneId a, ZoneId b) => _worldState.isRoadKnown(a, b);

  /// The roads the player has found, the only ones routes run along.
  Set<(ZoneId, ZoneId)> get knownRoads => _worldState.discoveredRoads;

  /// The path the last live explore turned up, for flashing its tile.
  ZoneId? lastFoundPath;

  // ---- explore find flash ----

  /// Counts the live explores that turned something up, so a tile can tell
  /// a new find from a rebuild. Offline settles never bump it: the player
  /// wasn't watching.
  int exploreFindSequence = 0;

  /// What the latest find turned up, and when. A tile built just after the
  /// find (a discovery's first appearance) flashes off the time.
  Set<EntityId> lastFoundEntityIds = const {};
  DateTime? lastFoundAt;

  // ---- explore session finds ----

  // whether the explore finds on screen still belong to the player's
  // current activity. the action loop runs one action at a time, so any
  // other action running means the explore session is over
  bool _exploreSessionActive = false;

  /// The zone the running explore belongs to. A zone is a place, not a kind
  /// of place: an explore started in one zone is not this zone's explore,
  /// and must not fill this zone's timer or claim its finds.
  ZoneId? _exploreZoneId;

  bool _isExploreSessionActive() {
    if (_exploreSessionActive &&
        _actionTimingController.isRunning &&
        !_actionTimingController.isRunningAction(doExplore)) {
      _exploreSessionActive = false;
    }
    return _exploreSessionActive && _exploreZoneId == viewedZoneId;
  }

  /// True when the explore loop is running, and running on the zone the
  /// player is standing in. This is the action's own truth — what starting,
  /// continuing and carrying an explore across a trip all turn on.
  bool _isExploringHere() {
    return _actionTimingController.isRunningAction(doExplore) &&
        _exploreZoneId == _playerState.currentZoneId;
  }

  /// True when the running explore belongs to the zone on screen. The same
  /// question [_isExploringHere] asks, from the reader's side rather than
  /// the player's: a zone you are only looking at fills no timer of its own.
  bool _isExploringViewed() {
    return _actionTimingController.isRunningAction(doExplore) &&
        _exploreZoneId == viewedZoneId;
  }

  /// Whether the zone on screen is the one being explored right now — what
  /// its action button reads to show the action as running.
  bool isExploringViewed() => _isExploringViewed();

  /// Items turned up by the current explore session in the zone on screen.
  /// Mirrors the encounter screen's session drops: an ended session shows
  /// nothing, and neither does a zone you are only looking at.
  List<ObjectStack> viewedZoneItems() {
    if (!_isExploreSessionActive()) {
      return [];
    }
    return _explorationService.getZoneItems(viewedZoneId, _worldState);
  }

  ZoneDefinition viewedZoneDefinition() {
    return viewedZoneId.definition;
  }

  // ---- explore screen card data ----

  /// Estimated xp for fully consuming ONE count of [e].
  double xpPerUnit(EncounterEntity e) {
    return _encounterSystem.xpPerUnit(e);
  }

  /// The number an entity card shows beside its skill icon: a combat
  /// entity's level, or a gathering node's defence — the difficulty the
  /// player's skill is rolled against when working it.
  int entityLevel(EncounterEntity e) {
    return e is CombatEntity ? e.level : e.defence;
  }

  /// The combat level a dungeon's tile shows: its toughest fight, the
  /// highest-level creature on any of its floors. Null for a dungeon with
  /// nothing to fight in it.
  int? dungeonLevel(DungeonEntity e) => _dungeonLevel(e.dungeonId);

  static int? _dungeonLevel(DungeonId id) {
    int? highest;
    for (final entry in id.definition.entries) {
      for (final ref in entry.entities) {
        final def = ref.entityId.definition;
        if (def is! CombatEntityDefinition) continue;
        if (highest == null || def.level > highest) highest = def.level;
      }
    }
    return highest;
  }

  /// The entities that can drop [item], for its "Dropped by" list: the
  /// known ones first, most standing first, then the ones still to find.
  /// Known is ever found ([WorldData.seenEntities]), a zone's permanent
  /// fixture, or one that stands in no zone (a dungeon's monsters).
  List<DropSource> dropSources(ItemId item) {
    final standing = <EntityId, int>{};
    // a permanent entity is always on its zone's screen, so always known
    final permanent = <EntityId, ZoneId>{};
    // the zone with the most of it standing, to open its screen in
    final bestZone = <EntityId, (ZoneId, int)>{};
    for (final zone in _worldState.zones.values) {
      for (final e in zone.permanentEntities) {
        permanent.putIfAbsent(e.id, () => zone.id);
      }
      for (final e in [...zone.permanentEntities, ...zone.discoveredEntities]) {
        final count = e is EncounterEntity ? e.count : 1;
        if (count <= 0) continue;
        standing[e.id] = (standing[e.id] ?? 0) + count;
        final best = bestZone[e.id];
        if (best == null || count > best.$2) bestZone[e.id] = (zone.id, count);
      }
    }

    final sources = [
      for (final id in DropSources.entitiesDropping(item))
        if (id.definition case final EncounterEntityDefinition def)
          DropSource(
            entity: id,
            zone:
                bestZone[id]?.$1 ?? permanent[id] ?? DropSources.homeZoneOf(id),
            level: def is CombatEntityDefinition ? def.level : def.defence,
            standing: standing[id] ?? 0,
            known:
                _worldState.seenEntities.contains(id) ||
                permanent.containsKey(id) ||
                standing.containsKey(id) ||
                DropSources.homeZoneOf(id) == null,
            visitable: bestZone.containsKey(id) || permanent.containsKey(id),
          ),
    ];
    sources.sort((a, b) {
      if (a.known != b.known) return a.known ? -1 : 1;
      return b.standing.compareTo(a.standing);
    });
    return sources;
  }

  /// Everything the entity details popup shows for [e]: its own stats, its
  /// drop table odds, and the combat rolls both ways against the player's
  /// current stats.
  EntityDetails entityDetails(EncounterEntity e) {
    return _encounterSystem.buildEntityDetails(
      playerState: _playerState,
      entity: e,
      // what working this entity costs per action from here, boost and all:
      // the info tab is read mid-fight, so the rate it quotes has to be the
      // one the button being held is actually producing. Not the interval
      // the action running on some other screen is using.
      actionInterval: _actionTimingController.boostedActionDurationFor(
        e.entityType,
      ),
    );
  }

  /// dev/testing helper: force an entity's remaining count in this zone
  void devSetEntityCount(EntityId id, int count) {
    _explorationService.setEntityCount(id, count, _playerState, _worldState);
    notifyListeners();
  }

  /// Level required to interact with [id] (herb and fishing spot gates); 0
  /// when ungated.
  int requiredLevelFor(EntityId id) {
    final def = id.definition;
    return def is EncounterEntityDefinition ? def.requiredLevel : 0;
  }

  /// The gathering skill whose tool [id] needs and the player hasn't
  /// equipped — an axe for a tree, a pickaxe for ore, a rod for a fishing
  /// spot. Null when nothing is missing.
  SkillId? missingToolFor(EntityId id) {
    if (_encounterSystem.hasRequiredTool(_playerState, id)) return null;
    return _encounterSystem.requiredToolSkill(id);
  }

  /// Whether the player meets [id]'s level requirement, read the way the
  /// action reads it - see [EncounterSystem.unlockLevel]. True for ungated
  /// entities.
  bool meetsEntityRequirement(EntityId id) {
    final def = id.definition;
    if (def is! EncounterEntityDefinition || def.requiredLevel <= 0) {
      return true;
    }
    return _encounterSystem.meetsLevelRequirement(_playerState, id);
  }

  // ---- the zone on screen ----

  ZoneId get currentZoneId => _playerState.currentZoneId;

  /// The zone the screens are showing — see [PlayerData.currentZoneViewId].
  ZoneId get viewedZoneId => _playerState.currentZoneViewId;

  /// Whether the place on screen is the place the player is standing in.
  /// False is what turns the action button into a travel button.
  bool get isViewingCurrentZone => viewedZoneId == currentZoneId;

  // ---- the map's colour preview ----

  /// The zone picked on the world map, whose palette the whole app wears
  /// while the map is the screen in view. UI state only: never saved.
  ZoneId? _mapPreviewZone;

  /// Whether the world map itself is on screen — its tab is showing and
  /// nothing is pushed over it. Kept by the shell, which owns both facts.
  bool _mapInView = false;

  /// The zone whose palette the app is drawn in: the map's picked zone
  /// while the map is in view, otherwise the zone the screens are showing.
  /// Gating on [_mapInView] rather than clearing the pick means leaving the
  /// map hands the colours back, and coming back with the same zone still
  /// picked puts them on again.
  ZoneId get themeZoneId =>
      (_mapInView ? _mapPreviewZone : null) ?? viewedZoneId;

  /// The map's selection changed: [zone] is the zone now picked, or null for
  /// nothing (or a landmark, which belongs to no zone).
  void previewOnMap(ZoneId? zone) {
    if (_mapPreviewZone == zone) return;
    _mapPreviewZone = zone;
    if (_mapInView) notifyListeners();
  }

  /// The dungeon on screen — its own list, or a floor of it being fought —
  /// whose colours the app wears in place of the zone's. Kept by the shell.
  DungeonId _dungeonInView = DungeonId.NULL;

  /// The palette the app is drawn in: a dungeon in view's own, when it has
  /// one, otherwise [themeZoneId]'s.
  ZonePalette get themePalette =>
      _dungeonInView.definition.palette ?? themeZoneId.definition.palette;

  /// See [_dungeonInView]; [DungeonId.NULL] for none.
  void setDungeonInView(DungeonId dungeon) {
    if (_dungeonInView == dungeon) return;
    _dungeonInView = dungeon;
    notifyListeners();
  }

  /// Whether the map screen is the one on screen. See [setMapInView].
  bool get mapInView => _mapInView;

  /// See [_mapInView].
  void setMapInView(bool inView) {
    if (_mapInView == inView) return;
    _mapInView = inView;
    // a path opened elsewhere waits for the map to come into view to be
    // drawn in, so coming into view is news for it
    if (inView && pendingPathReveal != null) {
      notifyListeners();
      return;
    }
    if (_mapPreviewZone != null) notifyListeners();
  }

  /// Points the screens at [zone] without moving the player. Deliberately
  /// does not touch the running action: looking somewhere is free.
  void setViewedZone(ZoneId zone) {
    if (_playerState.currentZoneViewId == zone) return;
    _playerDataService.setViewedZone(zone, _playerState);
    notifyListeners();
  }

  // ---- zone travel ----

  ZoneDefinition zoneDefinition(ZoneId zoneId) {
    return zoneId.definition;
  }

  /// The roads the player has found, for drawing the travel paths on the
  /// map. A road nobody has found is not drawn at all.
  List<(ZoneId, ZoneId)> travelEdges() {
    return [
      for (final (a, b) in ZoneTravelGraph.travelEdges())
        if (_worldState.isRoadKnown(a, b)) (a, b),
    ];
  }

  /// Whether a road the player has found leads from their zone to [target].
  /// Walking it is free — only boosting the walk spends stamina.
  bool canReach(ZoneId target) {
    return ZoneTravelGraph.isReachable(
      _playerState.currentZoneId,
      target,
      known: knownRoads,
    );
  }

  /// The quickest route over known roads from the player's zone to
  /// [target], both ends included; empty when unreachable.
  List<ZoneId> travelPathTo(ZoneId target) {
    return ZoneTravelGraph.travelPath(
      _playerState.currentZoneId,
      target,
      known: knownRoads,
    );
  }

  /// Hops along the cheapest route from the player's zone to [target]; 0 when
  /// they are already there, -1 when unreachable.
  int travelHopsTo(ZoneId target) {
    return ZoneTravelGraph.travelHops(
      _playerState.currentZoneId,
      target,
      known: knownRoads,
    );
  }

  /// The player's Exploration level, for stating an unmet zone gate.
  int get playerExplorationLevel {
    return _explorationSystem.explorationLevel(_playerState);
  }

  /// The player's level in [skill], gear and buffs included — the same total
  /// the zone gates are checked against.
  int skillLevelFor(SkillId skill) {
    return _playerDataService.getStatTotals(_playerState)[skill] ?? 0;
  }

  /// Whether the player meets [target]'s skill gate (the mine's mining
  /// requirement, say). Exploration no longer gates a zone: finding the road
  /// to it does, and that is [isZoneKnown].
  bool meetsZoneSkillRequirement(ZoneId target) {
    final def = target.definition;
    if (def.requiredSkill == SkillId.NULL || def.requiredLevel <= 0) {
      return true;
    }
    final level =
        _playerDataService.getStatTotals(_playerState)[def.requiredSkill] ?? 0;
    return level >= def.requiredLevel;
  }

  /// A found zone opens once its skill gate, if any, is met.
  bool meetsZoneRequirement(ZoneId target) {
    return meetsZoneSkillRequirement(target);
  }

  /// What's standing in [zoneId]: permanent structures plus the entities
  /// exploring there has turned up. Any zone, not just the one the player
  /// is in, so the map can preview a place before you walk to it.
  List<Entity> zoneEntities(ZoneId zoneId) {
    return _explorationService.getZoneEntities(zoneId, _worldState);
  }

  /// The lowest and highest combat level among the fights [zoneId] holds:
  /// the creatures and dungeons standing there and every one exploring can
  /// turn up, a dungeon at its toughest fight. Read off
  /// the catalog, not the save, so the map can tell you how hard a place
  /// fights before you have found anything in it. Null for a zone with
  /// nothing to fight.
  ({int min, int max})? zoneCombatLevelRange(ZoneId zoneId) {
    final def = zoneId.definition;
    int? lo;
    int? hi;
    for (final id in [
      ...def.permanentEntities,
      for (final e in def.discoverableEntities) e.id,
    ]) {
      final level = switch (id.definition) {
        final CombatEntityDefinition c => c.level,
        // a dungeon counts at the level its tile shows: its toughest fight
        final DungeonEntityDefinition d => _dungeonLevel(d.dungeonId),
        _ => null,
      };
      if (level == null) continue;
      if (lo == null || level < lo) lo = level;
      if (hi == null || level > hi) hi = level;
    }
    return lo == null ? null : (min: lo, max: hi!);
  }

  /// Everything the zone detail screen shows for [zoneId].
  ZoneDetails zoneDetails(ZoneId zoneId) {
    return _explorationSystem.buildZoneDetails(_playerState, zoneId);
  }

  /// How long the trip to [target] takes before the speed stat and any boost
  /// cut it.
  Duration travelTimeTo(ZoneId target) {
    return _travelGraph.travelTime(
      _playerState.currentZoneId,
      target,
      known: knownRoads,
    );
  }

  /// Whether the player could set off for [target] right now: the zone is
  /// found, its skill gate is met and a known road leads there. Stamina never stands in the way: walking is
  /// free, and only boosting the walk spends it.
  bool canTravelTo(ZoneId target) {
    if (target == _playerState.currentZoneId) return false;
    if (!isZoneKnown(target)) return false;
    if (!meetsZoneRequirement(target)) return false;
    return canReach(target);
  }

  /// Moves the player to [target] at once. Returns false when the level
  /// requirement isn't met or no road leads there. Travel is free.
  ///
  /// The instant trip. The one the player takes with the travel button runs
  /// on the action loop instead — see [startTravelTo] — and both end in
  /// [_arriveAt]. This one is what the action queue walks with, since a
  /// queue running unattended has nobody to hold the button down.
  bool travelToZone(ZoneId target) {
    if (target == _playerState.currentZoneId) return true;
    if (!canTravelTo(target)) return false;

    _arriveAt(target);
    return true;
  }

  /// Puts the player in [target] and settles what the move means for
  /// anything that was running. The instant trip and the walked one arrive
  /// the same way.
  void _arriveAt(ZoneId target) {
    // an explore runs on whatever zone the player is standing in, so it
    // follows them: walking into a new zone carries the session over rather
    // than ending it, and the loop keeps turning without a second tap.
    final wasExploring = _isExploringHere();
    _playerDataService.setCurrentZone(target, _playerState);

    if (wasExploring) {
      // the session is the new zone's now, so the timer belongs to it
      _exploreZoneId = target;
      // finds still belong to the zone they were made in: the new zone
      // starts on a clean sheet rather than showing what an older visit
      // turned up there
      _explorationService.clearCurrentZoneItems(_playerState, _worldState);
    } else {
      // not exploring: any earlier session is over and its finds go with it
      _exploreSessionActive = false;
      _exploreZoneId = null;
    }
    notifyListeners();
  }

  // ---- travelling as an action ----

  /// Where the running walk is headed. Lives only as long as the trip: the
  /// loop holds the action itself, and this is what the action needs to know
  /// when it fires.
  ZoneId? _travelTarget;

  /// True while the loop is walking the player somewhere.
  bool get isTravelling =>
      _actionTimingController.isRunningAction(doTravelArrive);

  /// Where the running walk is headed; null when nothing is walking.
  ZoneId? get travelTarget => isTravelling ? _travelTarget : null;

  /// Starts walking to [target]. The walk itself is free; holding the button
  /// boosts it, and the boost is what spends stamina.
  ///
  /// Getting there is the whole of it. Arriving does not start whatever the
  /// screen was showing, held button or not: a trip is a decision, and what
  /// to do at the other end is the next one. Coming out of a walk already
  /// swinging would also mean the walk could never be used to simply go
  /// somewhere and look.
  ///
  /// Pressing the button again mid-trip is a boost, not a second departure:
  /// a walk already headed for [target] is left alone and reports success.
  bool startTravelTo(ZoneId target) {
    if (isTravelling && _travelTarget == target) {
      // the finger came back down on the trip already under way
      return true;
    }

    // changing your mind about where you were going: the trip in progress
    // is given up and the new one starts from where the player still stands
    if (isTravelling) cancelTravel();

    if (!canTravelTo(target)) return false;

    _actionTimingController.stop();

    _travelTarget = target;

    // walking offers no stance, and the road has no picker to put one back,
    // so a strong stance carried out of a fight would otherwise keep
    // boosting strength the whole way there. travel always boosts on speed.
    _playerDataService.resetStanceToFast(_playerState);

    _actionTimingController.bindOnFireFunction(
      doTravelArrive,
      activityIconId: SkillId.EXPLORATION,
      // no item paces a road: the graph does
      actionSkill: null,
      intervalOverride: travelTimeTo(target),
      boundAction: BoundAction.travel(zoneId: target),
    );

    _actionTimingController.start();
    notifyListeners();
    return true;
  }

  /// Gives up on a trip. The player never left, so they are still standing
  /// where they set out from. Any stamina a boost already burned on the way
  /// stays spent: it bought speed while the walk ran.
  ///
  /// This is what a relaunch mid-walk does: a walk the player wasn't there
  /// for is not replayed.
  void cancelTravel() {
    _travelTarget = null;
    _actionTimingController.stop();
    notifyListeners();
  }

  /// The end of the walk: you are there, and that is all that happens.
  ///
  /// The loop repeats whatever is bound to it, so arriving stops it outright
  /// rather than leaving the road bound to be walked a second time. Nothing
  /// is started in its place — not the screen the trip was launched from,
  /// and not even with the button still held. [ActionTimingService.stop]
  /// empties the boost on its way through, so a finger that never came off
  /// the button is holding nothing by the time the player is standing here.
  ///
  /// [count] is ignored for the same reason the loop is stopped: a batch
  /// settled after time away is still one arrival.
  void doTravelArrive(
    int count, {
    bool offline = false,
    DateTime? at,
    Duration? span,
  }) {
    final target = _travelTarget;
    _travelTarget = null;

    if (target != null) _arriveAt(target);
    _actionTimingController.stop();
  }

  /// Watches for a trip being displaced by something else taking the loop —
  /// the stop button, or an action started from another screen — so the
  /// trip is let go of. Nothing here fires for an arrival: [doTravelArrive] lets go of
  /// the trip before it stops the loop.
  ///
  /// Wired to the timing loop in [GameSessionFactory], the way the encounter
  /// controller's frame hook is — this is the only signal that reaches every
  /// path that can stop an action.
  void onActionTimingFrame() {
    if (_travelTarget == null) return;
    if (isTravelling) return;
    cancelTravel();
  }

  /// How far along the road the player is, 0..1. Zero unless walking, so a
  /// screen's travel bar is empty whenever nothing is travelling.
  double travelProgress() {
    if (!isTravelling) return 0.0;
    return _actionTimingController.actionProgress;
  }

  /// How long the running walk takes, boost and all. Idle, it quotes what
  /// the trip to the zone on screen would take from a standing start, so the
  /// bar under the travel button reads as the trip that button is offering
  /// rather than as nothing at all.
  Duration travelInterval() {
    if (isTravelling) {
      return _actionTimingController.getCurrentActionDuration();
    }
    return _actionTimingController.idleActionDurationFor(
      null,
      intervalOverride: travelTimeTo(viewedZoneId),
    );
  }

  /// Whether the progress bars belong to travel rather than to the screen's
  /// own action.
  ///
  /// True whenever the button is offering a trip — the place on screen is
  /// not the place the player is standing in, so there is nothing here to
  /// work yet and an action bar under that button would sit at zero forever
  /// without saying why. The bar shows the road instead, empty, quoting what
  /// the trip will take.
  ///
  /// And true while a trip is actually running, wherever the player has
  /// navigated to since: the loop is walking, so no screen's own action is
  /// filling anything.
  bool get isShowingTravel => isTravelling || !isViewingCurrentZone;

  // fires a single time when the explore button is pressed
  // binds doExplore to the periodic loop
  void startExplore() {
    // if already exploring this zone, continue the current explore action.
    // an explore belonging to a different zone is not this one's, so it
    // falls through and starts a fresh session here
    if (_isExploringHere()) {
      return;
    }

    // stop action timing
    _actionTimingController.stop();

    // exploring after doing something else is a new session, so the
    // previous session's finds are cleared. resuming an explore the
    // player only paused keeps them
    if (!_isExploreSessionActive()) {
      _explorationService.clearCurrentZoneItems(_playerState, _worldState);
    }
    _exploreSessionActive = true;
    _exploreZoneId = _playerState.currentZoneId;

    // exploring offers no stance, so nothing on this screen could put one
    // back: a strong or defensive stance carried in from a fight would
    // otherwise keep boosting that skill for the whole explore session
    _playerDataService.resetStanceToFast(_playerState);

    // bind explore action to action timing controller
    _actionTimingController.bindOnFireFunction(
      doExplore,
      activityIconId: SkillId.EXPLORATION,
      // nothing is equipped to explore with, so this runs at the default
      actionSkill: SkillId.EXPLORATION,
      boundAction: BoundAction.explore(zoneId: _playerState.currentZoneId),
    );

    // start action timing
    _actionTimingController.start();
  }

  /// How far the player is through the current explore action, 0..1. Zero
  /// unless exploring is the action running — working an entity leaves the
  /// explore screen's timer empty rather than mirroring that entity's.
  double exploreProgress() {
    if (!_isExploringViewed()) return 0.0;
    return _actionTimingController.actionProgress;
  }

  /// The interval the explore timer fills over: live while exploring here,
  /// and what starting an explore in this zone would cost otherwise.
  Duration exploreInterval() {
    if (_isExploringViewed()) {
      return _actionTimingController.getCurrentActionDuration();
    }
    return _actionTimingController.idleActionDurationFor(SkillId.EXPLORATION);
  }

  /// Explores an hour at the rate the explore action is working at, boost
  /// included, the way the bench and fight screens quote theirs. 0 with no
  /// interval.
  double exploresPerHour() {
    final seconds =
        _actionTimingController
            .boostedActionDurationFor(SkillId.EXPLORATION)
            .inMicroseconds /
        1e6;
    return seconds <= 0 ? 0 : 3600 / seconds;
  }

  // function bound to action button in startExplore.
  // This executes periodically. [count] is how many explores the tick is
  // settling at once - one during normal play, and however many the player
  // was away for when the loop is catching up on offline progress.
  void doExplore(
    int count, {
    bool offline = false,
    DateTime? at,
    Duration? span,
  }) {
    final result = _explorationSystem.explore(
      playerState: _playerState,
      worldState: _worldState,
      playerInventory: _inventoryState,
      numTimesToExplore: count,
      offline: offline,
      at: at,
    );
    // a no-op unless the timing system is settling time away
    _offlineProgressService.recordExplore(_offlineProgressData, result);
    if (!offline) {
      lastExploreResult = result;
      exploreSequence++;
    }
    if (!offline && (result.entities.isNotEmpty || result.pathFound != null)) {
      lastFoundEntityIds = {for (final s in result.entities) s.id};
      lastFoundPath = result.pathFound;
      lastFoundAt = DateTime.now();
      exploreFindSequence++;
    }
    // a road that fell is drawn in on the map, as opening a path tile was
    final opened = result.pathFound;
    if (!offline && opened != null) {
      pendingPathReveal = (_playerState.currentZoneId, opened);
      pathRevealSequence++;
    }
    notifyListeners();
  }

  void stopExplore() {
    // stop action timing
    _actionTimingController.stop();
    notifyListeners();
  }

  /// Re-pushes the entity screen for the saved [PlayerData.currentEntityViewId]
  /// when rebuilding navigation after an app relaunch. Unlike
  /// [navigateToEntity] this doesn't reset session drop logs — from the
  /// player's perspective they never left the screen. Returns false
  /// (pushing nothing) when the entity is no longer in the current zone,
  /// so the caller can stop at the nearest restorable ancestor.
  bool restoreEntityView(BuildContext context) {
    final entityId = _playerState.currentEntityViewId;
    final present = _explorationService
        .getCurrentZoneEntities(_playerState, _worldState)
        .any((e) => e.id == entityId);
    if (!present) return false;

    _entityScreenRouterService.navigateToEntity(entityId, context);
    return true;
  }

  void navigateToEntity(EntityId entityId, BuildContext context) {
    _entityScreenRouterService.navigateToEntity(entityId, context);

    // todo: move this. break paradigm of only mutating data in services.
    _playerState.currentEntityViewId = entityId;

    // finished encounter/crafting/enchanting sessions clear their
    // drops on navigation
    _encounterController.onEntityViewChanged();
    _craftingController.onEntityViewChanged();
    _enchantingController.onEntityViewChanged();
  }
}

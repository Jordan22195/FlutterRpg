import 'dart:math';

import '../catalogs/entities/entities.dart';
import '../catalogs/zones/zones.dart';
import '../data/combat_tuning.dart';
import '../data/explore_target.dart';
import '../data/world_data.dart';
import 'encounter_service.dart';

/// A zone's named nodes (design/EXPLORATION_NODES.md): what each one's
/// stats are, how it fills back up, and the pool of targets exploring
/// spends its damage on.
///
/// Every number here is derived — from the zone's level and the entity's own
/// stats — rather than authored, so content only names the areas. The
/// constants are placeholders the spec leaves to tuning.
///
/// Nodes hold nothing: each is a set of regen rates. The zone's farm pool
/// for an entity type (its [EncounterEntity] in [Zone.discoveredEntities])
/// is what stands, and what the encounter screen and the action loop work,
/// unchanged. [settle] grows it at the zone's total rate for the type — the
/// sum over its found nodes — up to [capHours] of that rate.
class NodeService {
  final EncounterService _encounterService;

  NodeService({EncounterService? encounterService})
    : _encounterService = encounterService ?? EncounterService();

  // ---- tuning (placeholders, see the spec) ----

  /// On-level explores a weight-1 node takes to explore once, bare-handed.
  /// Sets every node's hitpoints, so the first one in a zone falls in a
  /// couple of explores at 3s an explore.
  static const double exploresPerDiscovery = 2;

  /// A dungeon entrance's weight.
  static const double dungeonWeight = 3;

  /// The share of the time a lone node keeps an on-level player busy: its
  /// regen period is the time to kill one over this.
  static const double singleNodeUptime = 0.4;

  /// The action interval regen periods are measured against.
  static const double referenceActionSeconds = 3;

  /// How much of a node's own regen revealing an entity stands at once.
  static const Duration discoveryGrant = Duration(hours: 1);

  /// Whether explorations roll rate upgrades, and whether upgrades already
  /// rolled count toward a rate. Off: a node's levels raise its rates
  /// instead ([levelRateStep]). Saved upgrades are kept, so turning this
  /// back on restores them.
  static bool rateUpgradesEnabled = false;

  /// What each exploration adds to the rate of the entity it lands on, as a
  /// share of that entity's base: a full bar adds it once to every entity,
  /// so a node's rates are up this much a level.
  static const double levelRateStep = 0.1;

  /// The chance an exploration rolls an upgrade on one of the node's rates.
  static const double upgradeChance = 0.125;

  /// How likely each upgrade rarity is, once an upgrade rolls.
  static const Map<Rarity, double> upgradeOdds = {
    Rarity.COMMON: 60,
    Rarity.UNCOMMON: 25,
    Rarity.RARE: 10,
    Rarity.EPIC: 4,
    Rarity.LEGENDARY: 1,
  };

  /// What an upgrade of each rarity adds to the rate, as a share of its
  /// base. Upgrades stack with no diminishing returns.
  static const Map<Rarity, double> upgradeBonus = {
    Rarity.COMMON: 0.02,
    Rarity.UNCOMMON: 0.05,
    Rarity.RARE: 0.10,
    Rarity.EPIC: 0.25,
    Rarity.LEGENDARY: 0.50,
  };

  /// Below this chance to land a swing, a target is not worth attacking:
  /// weakest-first passes it over.
  static const double stallHitChance = 0.05;

  // ---- what a zone holds ----

  /// The zone's nodes, in catalog order.
  List<NodeId> nodesIn(ZoneId zone) => NodeId.inZone(zone);

  /// Whether [node] holds a dungeon entrance: found once, no stock.
  static bool isDungeon(NodeId node) => node.definition.entities.any(
    (e) => e.definition is DungeonEntityDefinition,
  );

  /// Whether [node] counts as found in [zone] for the Places found count
  /// the dungeon gate and the road gate: fully explored, its first bar filled
  /// so every entity it feeds is revealed ([isFilled]). A dungeon entrance,
  /// explored only once, counts once found.
  static bool isCompleted(Zone zone, NodeId node) {
    final state = zone.nodes[node];
    if (state == null || !state.discovered) return false;
    return isDungeon(node) || isFilled(node, state);
  }

  /// Whether every node in [zone] that isn't a dungeon entrance is fully
  /// explored ([isCompleted]): what opens the zone's dungeon, whether that
  /// stands as a node or as a permanent entrance. True for a zone with no
  /// such nodes.
  static bool dungeonOpen(Zone zone) =>
      NodeId.inZone(zone.id).every((n) => isDungeon(n) || isCompleted(zone, n));

  /// Whether [node] in [zone] still waits on the zone's other nodes: a
  /// dungeon entrance can't be found until [dungeonOpen].
  static bool awaitsOtherNodes(Zone zone, NodeId node) =>
      isDungeon(node) && !dungeonOpen(zone);

  /// The Exploration level [node] opens at: its own, set on its definition.
  int unlockLevel(NodeId node) => node.definition.unlockLevel;

  /// The level the node is pitched at: the zone's own, or later for an
  /// entity that opens later there.
  int nodeLevel(NodeId node) {
    final zoneLevel = node.definition.zone.definition.explorationLevel;
    return max(zoneLevel, unlockLevel(node));
  }

  static int _entityHp(EntityId id) {
    final def = id.definition;
    return def is EncounterEntityDefinition ? def.hitpoints : 1;
  }

  static bool _isHerb(EntityId id) => id.definition is HerbEntityDefinition;

  /// How much harder than the zone's plainest node this one is to find: a
  /// cow field is harder than a rat loft. Off the hitpoints of the entity
  /// it is drawn as (its first) against the zone's weakest non-herb one, so
  /// what else it feeds never slows the find.
  double weight(NodeId node) {
    if (isDungeon(node)) return dungeonWeight;
    final entity = node.definition.entity;
    if (_isHerb(entity)) return 1;
    var weakest = 0;
    for (final n in NodeId.inZone(node.definition.zone)) {
      final id = n.definition.entity;
      if (isDungeon(n) || _isHerb(id)) continue;
      final hp = _entityHp(id);
      if (weakest == 0 || hp < weakest) weakest = hp;
    }
    if (weakest <= 0) return 1;
    final w = pow(_entityHp(entity) / weakest, 0.7).toDouble();
    return w.clamp(1.0, 6.0);
  }

  /// A bare-handed, on-level explore's expected damage at [level]: what
  /// the zone's hitpoints are measured in.
  double onLevelDamage(int level) {
    final l = max(level, 1);
    final hit = _encounterService.chanceToHit(l, l);
    final maxHit = _encounterService.weaponMaxHit(
      damage: unarmedDamage,
      attack: l,
      defense: l,
    );
    return hit * (1 + maxHit) / 2;
  }

  /// Hitpoints of [node]'s next exploration: its first's, at the
  /// difficulty its [state]'s level has reached ([difficultyOf]).
  int exploreHp(NodeId node, {NodeState? state}) =>
      _hpAt(node, difficultyOf(node, state: state));

  /// Hitpoints of [node]'s first exploration, the one that finds it.
  int discoveryHp(NodeId node) => _hpAt(node, nodeLevel(node));

  int _hpAt(NodeId node, int level) => max(
    1,
    (exploresPerDiscovery * weight(node) * onLevelDamage(level)).round(),
  );

  /// The level [node] is explored at: its own [nodeLevel], one higher for
  /// each level its [state] has gained past the first. Finding it is at
  /// its own.
  int difficultyOf(NodeId node, {NodeState? state}) =>
      nodeLevel(node) + levelOf(node, state) - 1;

  /// The defence [node] has: its difficulty ([difficultyOf]), so an
  /// on-level explorer lands at parity, as against a monster of their own
  /// level.
  int defenceOf(NodeId node, {NodeState? state}) =>
      difficultyOf(node, state: state);

  /// Hours of the zone's total rate a farm pool fills to before regen
  /// stops: what stands is capped at a day's growth.
  static const double capHours = 24;

  /// Seconds for an on-level player to take one of [entity] down: hits to
  /// clear its hitpoints at parity, or a single pick for a herb.
  double _onLevelKillSeconds(EntityId entity) {
    final def = entity.definition;
    if (def is! EncounterEntityDefinition || def is HerbEntityDefinition) {
      return referenceActionSeconds;
    }
    final attack = max(
      1,
      def is CombatEntityDefinition ? def.level : max(def.defence, 1),
    );
    final hit = _encounterService.chanceToHit(attack, def.defence);
    final maxHit = _encounterService.computeMaxHit(
      attack: attack,
      defense: def.defence,
    );
    final perAction = hit * (1 + maxHit) / 2;
    if (perAction <= 0) return referenceActionSeconds;
    return max(1, def.hitpoints / perAction) * referenceActionSeconds;
  }

  /// Per minute, what one unscaled node adds for [entity]: set off the time
  /// to kill one, never flat, so an on-level player is regen-bound on a
  /// lone node and every extra node adds income.
  double _baseRate(EntityId entity) {
    final seconds = (_onLevelKillSeconds(entity) / singleNodeUptime).clamp(
      5.0,
      1800.0,
    );
    return 60 / seconds;
  }

  /// The entities [node] adds regen to; none for a dungeon entrance.
  Iterable<EntityId> fedBy(NodeId node) =>
      isDungeon(node) ? const [] : node.definition.entities.toSet();

  /// Per minute, what [node] adds for [entity] at its base: unlocked,
  /// with no levels or upgrades.
  double baseRateOf(NodeId node, EntityId entity) {
    if (isDungeon(node)) return 0;
    var sum = 0.0;
    for (final r in node.definition.rates) {
      if (r.entity == entity) sum += _baseRate(entity) * r.scale;
    }
    return sum;
  }

  /// Per minute, what [node] adds to its zone's rate for [entity] at its
  /// [state] — a null state reads as just found: 0 until its progress bar
  /// unlocks the entity ([isUnlocked]), then its base raised by the
  /// explorations that have landed on it ([rateMultiplierOf]) and any upgrades
  /// rolled on it.
  double rateOf(NodeId node, EntityId entity, {NodeState? state}) {
    if (!isUnlocked(node, entity, state: state)) return 0;
    final bonus = rateUpgradesEnabled
        ? (state?.upgrades[entity]?.bonus ?? 0)
        : 0.0;
    return baseRateOf(node, entity) *
        (rateMultiplierOf(node, entity, state: state) + bonus);
  }

  static List<EntityId> _fed(NodeId node) =>
      isDungeon(node) ? const [] : node.definition.entities.toSet().toList();

  /// How many explorations fill [node]'s progress bar: one for each entity it
  /// feeds. A full bar levels the node up and starts over, with no cap.
  static int explorationsToFill(NodeId node) => max(1, _fed(node).length);

  /// How many of the explorations at [state] have landed on [entity]: the
  /// explorations walk [node]'s entities in authored order, one each, bar
  /// after bar, starting with the one that finds the node. The first to
  /// land reveals it.
  static int explorationsOn(NodeId node, EntityId entity, {NodeState? state}) {
    final i = _fed(node).indexOf(entity);
    if (i < 0) return 0;
    final n = explorationsToFill(node);
    final s = state?.explorations ?? 0;
    return s ~/ n + (s % n > i ? 1 : 0);
  }

  /// The entity [node]'s next exploration at [state] lands on; null for a node
  /// that feeds nothing.
  static EntityId? nextExplored(NodeId node, {NodeState? state}) {
    final fed = _fed(node);
    if (fed.isEmpty) return null;
    return fed[(state?.explorations ?? 0) % fed.length];
  }

  /// What [node]'s base rate for [entity] is multiplied by at [state]: up
  /// [levelRateStep] for each exploration that has landed on it.
  static double rateMultiplierOf(
    NodeId node,
    EntityId entity, {
    NodeState? state,
  }) => 1 + levelRateStep * explorationsOn(node, entity, state: state);

  /// [node]'s level at [state]: 1 once found, up one for each full bar.
  static int levelOf(NodeId node, NodeState? state) =>
      1 + (state?.explorations ?? 0) ~/ explorationsToFill(node);

  /// How many explorations [node] at [state] has had toward its next level.
  static int explorationsThisLevel(NodeId node, NodeState? state) =>
      (state?.explorations ?? 0) % explorationsToFill(node);

  /// How full [node]'s progress bar is at [state] toward its next level,
  /// 0..1.
  static double progressOf(NodeId node, NodeState? state) =>
      explorationsThisLevel(node, state) / explorationsToFill(node);

  /// [state] one exploration on: found, with one more exploration. What a
  /// screen reads to show what the next exploration reveals.
  static NodeState nextState(NodeState? state) =>
      NodeState(discovered: true, explorations: (state?.explorations ?? 0) + 1);

  /// Whether [node] has filled its bar at least once at [state]: every
  /// entity it feeds is unlocked.
  static bool isFilled(NodeId node, NodeState? state) =>
      (state?.explorations ?? 0) >= explorationsToFill(node);

  /// The share of its first bar at which [node] unlocks [entity]: one
  /// entity an exploration in authored order, the last on the full bar, so
  /// five unlock at 20, 40, 60, 80 and 100%. The exploration that finds the
  /// node reveals the first.
  /// Null for an entity it does not feed.
  double? unlockAt(NodeId node, EntityId entity) {
    final fed = _fed(node);
    final i = fed.indexOf(entity);
    return i < 0 ? null : (i + 1) / fed.length;
  }

  /// Whether [node] at [state] adds [entity] to its zone yet: once an
  /// exploration has landed on it. A null state reads as unexplored.
  bool isUnlocked(NodeId node, EntityId entity, {NodeState? state}) =>
      explorationsOn(node, entity, state: state) > 0;

  /// The entities [node] at [state] adds to its zone so far, in authored
  /// order.
  List<EntityId> unlockedBy(NodeId node, {NodeState? state}) => [
    for (final e in fedBy(node))
      if (isUnlocked(node, e, state: state)) e,
  ];

  /// How many of [zone]'s nodes are fully explored, out of how many it has:
  /// a node counts once found and, unless it is a dungeon entrance (which
  /// is explored only once), once its progress bar is full.
  static ({int done, int total}) exploredCount(Zone zone) {
    final all = NodeId.inZone(zone.id);
    final done = all.where((n) => isCompleted(zone, n)).length;
    return (done: done, total: all.length);
  }

  /// Whether every node in [zone] is fully explored ([exploredCount]). A
  /// zone with no nodes never is.
  static bool isFullyExplored(Zone zone) {
    final (:done, :total) = exploredCount(zone);
    return total > 0 && done == total;
  }

  /// Per minute, everything [node] adds between its entities, with its
  /// [state]'s upgrades.
  double regenPerMinute(NodeId node, {NodeState? state}) {
    var sum = 0.0;
    for (final e in fedBy(node)) {
      sum += rateOf(node, e, state: state);
    }
    return sum;
  }

  /// How often [node] alone adds one, across its entities: the period of
  /// [regenPerMinute]. Zero for a dungeon entrance.
  Duration periodOf(NodeId node, {NodeState? state}) {
    final rate = regenPerMinute(node, state: state);
    return rate <= 0
        ? Duration.zero
        : Duration(microseconds: (60e6 / rate).round());
  }

  /// The rarity [node]'s rate for [entity] shows in [zone]: the rarest
  /// upgrade exploring has rolled on it, or common with none.
  Rarity rarityOf(Zone zone, NodeId node, EntityId entity) =>
      rateUpgradesEnabled
      ? zone.nodes[node]?.upgrades[entity]?.best ?? Rarity.COMMON
      : Rarity.COMMON;

  // ---- regen and the farm pool ----

  /// The farm pool for [entity] in [zone], made on first need.
  EncounterEntity? poolFor(Zone zone, EntityId entity, {bool create = false}) {
    for (final e in zone.discoveredEntities) {
      if (e.id == entity && e is EncounterEntity) return e;
    }
    if (!create) return null;
    final built = entity.build();
    if (built is! EncounterEntity) return null;
    built.count = 0;
    zone.discoveredEntities.add(built);
    return built;
  }

  /// The found nodes in [zone] that feed [entity] — have unlocked it — in
  /// catalog order.
  List<NodeId> foundNodesOf(Zone zone, EntityId entity) => [
    for (final n in NodeId.inZone(zone.id))
      if (!isDungeon(n) &&
          (zone.nodes[n]?.discovered ?? false) &&
          isUnlocked(n, entity, state: zone.nodes[n]))
        n,
  ];

  /// Every entity some found node in [zone] has unlocked, in catalog order.
  List<EntityId> fedEntities(Zone zone) {
    final out = <EntityId>{};
    for (final n in NodeId.inZone(zone.id)) {
      final state = zone.nodes[n];
      if (state?.discovered ?? false) {
        out.addAll(unlockedBy(n, state: state));
      }
    }
    return out.toList();
  }

  /// Whether [entity] is a farm pool here that nodes keep filling — what
  /// lets farming it wait for regen rather than stop.
  bool isNodeBacked(Zone zone, EncounterEntity entity) =>
      identical(poolFor(zone, entity.id), entity) &&
      foundNodesOf(zone, entity.id).isNotEmpty;

  /// The zone's rate for [entity], per minute: what its found nodes add
  /// between them.
  double typeRegenPerMinute(Zone zone, EntityId entity) {
    var sum = 0.0;
    for (final n in foundNodesOf(zone, entity)) {
      sum += rateOf(n, entity, state: zone.nodes[n]);
    }
    return sum;
  }

  /// How long [zone] takes to grow one more [entity]; null with no found
  /// node feeding it.
  Duration? typePeriod(Zone zone, EntityId entity) {
    final rate = typeRegenPerMinute(zone, entity);
    if (rate <= 0) return null;
    return Duration(microseconds: (60e6 / rate).round());
  }

  /// How many of [entity] stand in [zone] before regen stops: [capHours]
  /// of its rate. Stocking can still bank past it.
  int capOfType(Zone zone, EntityId entity) {
    final rate = typeRegenPerMinute(zone, entity);
    if (rate <= 0) return 0;
    return max(1, (rate * 60 * capHours).floor());
  }

  /// Brings every farm pool in [zone] that nodes feed up to [now], at the
  /// zone's rate for it, up to its cap.
  void settle(Zone zone, DateTime now) {
    for (final entity in fedEntities(zone)) {
      final pool = poolFor(zone, entity, create: true);
      if (pool != null) _regen(zone, entity, pool, now);
    }
  }

  /// Whole periods since the pool's clock, up to the cap. Below the cap the
  /// clock moves on by exactly the periods added, so a part-period already
  /// waited is kept; at or over the cap regen is paused and the clock just
  /// follows [now].
  void _regen(Zone zone, EntityId entity, EncounterEntity pool, DateTime now) {
    final clock = zone.regenClocks[entity];
    final period = typePeriod(zone, entity);
    final cap = capOfType(zone, entity);
    if (clock == null || period == null || pool.count >= cap) {
      zone.regenClocks[entity] = now;
      return;
    }
    final waited = now.difference(clock);
    if (waited.isNegative) {
      zone.regenClocks[entity] = now;
      return;
    }
    final periods = waited.inMicroseconds ~/ period.inMicroseconds;
    if (periods <= 0) return;
    final add = min(periods, cap - pool.count);
    pool.count += add;
    zone.regenClocks[entity] = pool.count >= cap
        ? now
        : clock.add(period * add);
  }

  /// When the next of [entity] grows in [zone], or null when its pool is
  /// at or over its cap (or nothing feeds it).
  DateTime? nextRegenOfType(Zone zone, EntityId entity) {
    final pool = poolFor(zone, entity);
    final period = typePeriod(zone, entity);
    final clock = zone.regenClocks[entity];
    if (pool == null || period == null || clock == null) return null;
    if (pool.count >= capOfType(zone, entity)) return null;
    return clock.add(period);
  }

  /// How far the next of [entity] is through growing back, 0..1. Null when
  /// its pool is at or over its cap, so nothing is regrowing.
  double? regenProgressOfType(Zone zone, EntityId entity, DateTime now) {
    final at = nextRegenOfType(zone, entity);
    final period = typePeriod(zone, entity);
    if (at == null || period == null || period <= Duration.zero) return null;
    final left = at.difference(now).inMicroseconds;
    return (1 - left / period.inMicroseconds).clamp(0.0, 1.0);
  }

  /// An offline farm segment of [span] on [pool]: the regen the zone would
  /// grow over the span is lent to the pool up front, ignoring the cap, so
  /// the batch can kill up to stock plus regen — the spec's closed form,
  /// `stock + min(kill rate, regen) × time`. Returns what was lent, for
  /// [endRegenWindow].
  int beginRegenWindow(Zone zone, EncounterEntity pool, Duration span) {
    if (!isNodeBacked(zone, pool)) return 0;
    final period = typePeriod(zone, pool.id);
    if (period == null || period <= Duration.zero) return 0;
    final lent = span.inMicroseconds ~/ period.inMicroseconds;
    pool.count += lent;
    return lent;
  }

  /// Closes a window [beginRegenWindow] opened: the regen that was not
  /// killed stays, up to the cap — and stock already over the cap from
  /// stocking is kept, less what was killed.
  void endRegenWindow(Zone zone, EncounterEntity pool, int lent, DateTime end) {
    if (foundNodesOf(zone, pool.id).isEmpty) return;
    final cap = capOfType(zone, pool.id);
    // count is start + lent - killed: what is left of the start alone is
    // count - lent, and regen fills only up to the cap
    pool.count = max(pool.count - lent, min(cap, pool.count));
    if (pool.count < 0) pool.count = 0;
    zone.regenClocks[pool.id] = end;
  }

  // ---- the target pool ----

  /// Every target exploring [zone] can spend damage on at [level]: its
  /// undiscovered nodes.
  /// Nodes whose entity opens above [level] are left out.
  List<ExploreTarget> targets(Zone zone, WorldData world, int level) {
    final out = <ExploreTarget>[];
    for (final n in NodeId.inZone(zone.id)) {
      if (unlockLevel(n) > level) continue;
      final state = zone.nodes[n];
      if (state?.discovered ?? false) continue;
      if (awaitsOtherNodes(zone, n)) continue;
      out.add(
        ExploreTarget(
          kind: ExploreTargetKind.discover,
          node: n,
          maxHp: discoveryHp(n),
          damage: state?.damage ?? 0,
          defence: defenceOf(n),
        ),
      );
    }
    // roads are no targets: each opens off a tile once enough nodes here
    // are found (PathDiscoveryService.nodesToOpen)
    return out;
  }

  /// The nodes still out of reach at [level]: each with the level it opens.
  List<({NodeId node, int level})> lockedNodes(Zone zone, int level) => [
    for (final n in NodeId.inZone(zone.id))
      if (unlockLevel(n) > level && !(zone.nodes[n]?.discovered ?? false))
        (node: n, level: unlockLevel(n)),
  ];

  /// How a swing at [target] lands for an explorer with [attack] and a tool
  /// dealing [weaponDamage]: the same rolls as combat.
  ({double hitChance, int maxHit, double perExplore}) swingAt(
    ExploreTarget target, {
    required int attack,
    required double weaponDamage,
  }) {
    final hit = _encounterService.chanceToHit(attack, target.defence);
    final maxHit = _encounterService.weaponMaxHit(
      damage: weaponDamage,
      attack: attack,
      defense: target.defence,
    );
    return (hitChance: hit, maxHit: maxHit, perExplore: hit * (1 + maxHit) / 2);
  }

  /// Explores [target] has left at the explorer's stats; infinite when no
  /// swing can land.
  double exploresLeft(
    ExploreTarget target, {
    required int attack,
    required double weaponDamage,
  }) {
    final s = swingAt(target, attack: attack, weaponDamage: weaponDamage);
    if (s.perExplore <= 0) return double.infinity;
    return target.remaining / s.perExplore;
  }

  /// Explores a live explorer takes, on average, to fell [target]: each
  /// swing misses, or lands 1 to its max hit evenly, and the one that fells
  /// it wastes what it had to spare, as a live swing does (no node
  /// overflow). Above [exploresLeft], which spends damage exactly, by
  /// about the overkill of the last hit. Infinite when no swing can land.
  double exploresToFell(
    ExploreTarget target, {
    required int attack,
    required double weaponDamage,
  }) {
    final s = swingAt(target, attack: attack, weaponDamage: weaponDamage);
    final p = s.hitChance;
    final m = max(1, s.maxHit);
    final hp = target.remaining;
    if (p <= 0) return double.infinity;
    if (hp <= 0) return 0;
    // e[h]: expected swings to deal h more, where e[h <= 0] = 0, and
    // e[h] = 1 + (1 - p) e[h] + (p / m) Σ_{d=1..m} e[h - d]
    final e = List<double>.filled(hp + 1, 0);
    var window = 0.0; // Σ e[h - d] for d = 1..m, over h - d >= 1
    for (var h = 1; h <= hp; h++) {
      window += e[h - 1];
      if (h - m - 1 >= 1) window -= e[h - m - 1];
      e[h] = (1 + p / m * window) / p;
    }
    return e[hp];
  }

  /// [targets] in the order exploring takes them: roads first, then the
  /// weakest — fewest explores left at the explorer's stats — with catalog
  /// order breaking ties. Targets under [stallHitChance] are left out.
  List<ExploreTarget> ordered(
    List<ExploreTarget> targets, {
    required int attack,
    required double weaponDamage,
  }) {
    final viable = [
      for (final (i, t) in targets.indexed)
        if (swingAt(t, attack: attack, weaponDamage: weaponDamage).hitChance >=
            stallHitChance)
          (
            i: i,
            t: t,
            left: exploresLeft(t, attack: attack, weaponDamage: weaponDamage),
          ),
    ];
    viable.sort((a, b) {
      if (a.t.priority != b.t.priority) return a.t.priority ? -1 : 1;
      final c = a.left.compareTo(b.left);
      return c != 0 ? c : a.i.compareTo(b.i);
    });
    return [for (final v in viable) v.t];
  }

  /// Whether any target in [targets] is beyond the explorer: under
  /// [stallHitChance], so weakest-first passes it over.
  bool anyStalled(
    List<ExploreTarget> targets, {
    required int attack,
    required double weaponDamage,
  }) => targets.any(
    (t) =>
        swingAt(t, attack: attack, weaponDamage: weaponDamage).hitChance <
        stallHitChance,
  );

  /// The target on [node] once found: exploring it defeats it again and
  /// again, at [exploreHp] each time, revealing or raising its entities. Null while it is
  /// still to find, and for a dungeon entrance, which feeds nothing.
  ExploreTarget? nodeTarget(Zone zone, NodeId node) {
    final state = zone.nodes[node];
    if (state == null || !state.discovered || isDungeon(node)) return null;
    return ExploreTarget(
      kind: ExploreTargetKind.explore,
      node: node,
      maxHp: exploreHp(node, state: state),
      damage: state.damage,
      defence: defenceOf(node, state: state),
    );
  }

  /// Every found node in [zone] that can be explored again, as targets.
  List<ExploreTarget> nodeTargets(Zone zone) => [
    for (final n in NodeId.inZone(zone.id))
      if (nodeTarget(zone, n) case final t?) t,
  ];

  /// The target the next explore in [zone] swings at: the player's pick
  /// while it stands — a found node stands for good — else the first of
  /// [ordered], and once nothing is left to find, the found node the
  /// explorer explores fastest. Null when nothing at all is worth
  /// attacking.
  ExploreTarget? currentTarget(
    Zone zone,
    WorldData world, {
    required int level,
    required int attack,
    required double weaponDamage,
  }) {
    final all = targets(zone, world, level);
    final picked = zone.pickedTarget;
    if (picked != null) {
      for (final t in all) {
        if (t.key == picked) return t;
      }
      for (final n in NodeId.inZone(zone.id)) {
        if ('node:${n.name}' != picked) continue;
        final found = nodeTarget(zone, n);
        if (found != null) return found;
      }
      zone.pickedTarget = null;
    }
    final order = ordered(all, attack: attack, weaponDamage: weaponDamage);
    if (order.isNotEmpty) return order.first;
    final found = ordered(
      nodeTargets(zone),
      attack: attack,
      weaponDamage: weaponDamage,
    );
    return found.isEmpty ? null : found.first;
  }

  /// Deals [damage] to [target] in [zone]. Returns what fell, or null while
  /// it still stands. A node is explored ([_explore]); a road is opened both
  /// ways.
  NodeEvent? applyDamage(
    Zone zone,
    WorldData world,
    ExploreTarget target,
    int damage,
    DateTime now, {
    Random? rng,
  }) {
    if (damage <= 0) return null;
    final node = target.node;
    if (node != null) {
      return _explore(zone, world, node, damage, now, rng ?? Random());
    }
    final to = target.path!;
    final dealt = (zone.pathDamage[to] ?? 0) + damage;
    if (dealt < target.maxHp) {
      zone.pathDamage[to] = dealt;
      return null;
    }
    zone.pathDamage.remove(to);
    world.discoverRoad(zone.id, to);
    world.zones[to]?.pathDamage.remove(zone.id);
    if (zone.pickedTarget == target.key) zone.pickedTarget = null;
    return NodeEvent(kind: ExploreTargetKind.path, path: to);
  }

  /// Deals [damage] toward exploring [node] once more. When the
  /// exploration falls it fills the node's progress bar a step and lands on
  /// the next of its entities ([nextExplored]), raising that one's rate (the
  /// zone brought up to [now] at the old rates first). The first to land on
  /// an entity reveals it, standing [discoveryGrant] of its rate at once.
  /// The first exploration of all also finds the node, so it reveals the
  /// node's first entity. The step that fills the bar levels the node up.
  /// With [rateUpgradesEnabled], one upgrade may also land on a random rate.
  /// A dungeon entrance is only ever found: its one exploration places it.
  NodeEvent? _explore(
    Zone zone,
    WorldData world,
    NodeId node,
    int damage,
    DateTime now,
    Random rng,
  ) {
    final state = zone.nodes.putIfAbsent(node, NodeState.new);
    final finding = !state.discovered;
    if (!finding && isDungeon(node)) return null;
    state.damage += damage;
    if (state.damage < exploreHp(node, state: state)) return null;
    state.damage = 0;
    // every exploration raises the rates: the time before it grows at the
    // old ones
    settle(zone, now);
    final kind = finding
        ? ExploreTargetKind.discover
        : ExploreTargetKind.explore;
    if (finding) {
      state.discovered = true;
      if (isDungeon(node)) {
        // a dungeon entrance has no stock, so exploring falls back on the
        // zone. any other picked node goes on being explored once found: the
        // same key now reads as its exploration target
        if (zone.pickedTarget == 'node:${node.name}') zone.pickedTarget = null;
        _placeDungeon(zone, world, node);
        return NodeEvent(kind: kind, node: node);
      }
    }
    final before = unlockedBy(node, state: state).toSet();
    final level = levelOf(node, state);
    state.explorations++;
    final unlocked = [
      for (final e in unlockedBy(node, state: state))
        if (!before.contains(e)) e,
    ];
    for (final e in unlocked) {
      _standEntity(zone, world, node, e, now);
    }
    final upgrade = rateUpgradesEnabled ? rollUpgrade(node, rng) : null;
    if (upgrade != null) applyUpgrade(state, upgrade);
    return NodeEvent(
      kind: kind,
      node: node,
      upgrade: upgrade,
      levelUp: levelOf(node, state) > level,
      unlocked: unlocked,
    );
  }

  /// An upgrade for one of [node]'s rates, picked evenly, at
  /// [upgradeChance]; null when none rolls.
  RateUpgrade? rollUpgrade(NodeId node, Random rng) {
    final fed = fedBy(node).toList();
    if (fed.isEmpty || rng.nextDouble() >= upgradeChance) return null;
    final total = upgradeOdds.values.fold<double>(0, (s, w) => s + w);
    var roll = rng.nextDouble() * total;
    var rarity = Rarity.COMMON;
    for (final MapEntry(:key, :value) in upgradeOdds.entries) {
      roll -= value;
      if (roll < 0) {
        rarity = key;
        break;
      }
    }
    return RateUpgrade(
      entity: fed[rng.nextInt(fed.length)],
      rarity: rarity,
      bonus: upgradeBonus[rarity]!,
    );
  }

  /// Adds [upgrade] to [state]'s rate for its entity.
  void applyUpgrade(NodeState state, RateUpgrade upgrade) {
    final up = state.upgrades.putIfAbsent(upgrade.entity, RateUpgrades.new);
    up.bonus += upgrade.bonus;
    up.count++;
    if (upgrade.rarity.index > up.best.index) up.best = upgrade.rarity;
  }

  /// Makes a found dungeon entrance stand in the zone.
  void _placeDungeon(Zone zone, WorldData world, NodeId node) {
    for (final entity in node.definition.entities) {
      world.seenEntities.add(entity);
      if (!zone.discoveredEntities.any((e) => e.id == entity)) {
        zone.discoveredEntities.add(entity.build());
      }
    }
  }

  /// Makes [entity], just unlocked on [node], stand in [zone]: seen, its
  /// pool and regen clock made, and [foundGrant] of it at once.
  void _standEntity(
    Zone zone,
    WorldData world,
    NodeId node,
    EntityId entity,
    DateTime now,
  ) {
    world.seenEntities.add(entity);
    final pool = poolFor(zone, entity, create: true);
    // a clock left from before it was fed (an older save's) would pay a
    // backlog: one only this node feeds starts growing now
    if (foundNodesOf(zone, entity).length <= 1) {
      zone.regenClocks[entity] = now;
    } else {
      zone.regenClocks.putIfAbsent(entity, () => now);
    }
    if (pool != null) pool.count += foundGrant(node, entity);
  }

  /// What revealing [entity] on [node] — on the find, or later along its
  /// bar — stands of it on the spot: [discoveryGrant] of its base rate.
  int foundGrant(NodeId node, EntityId entity) =>
      (baseRateOf(node, entity) *
              discoveryGrant.inMicroseconds /
              Duration.microsecondsPerMinute)
          .floor();
}

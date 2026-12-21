import 'dart:math';

import '../catalogs/entities/entities.dart';
import '../catalogs/zones/zones.dart';
import '../data/combat_tuning.dart';
import '../data/world_data.dart';
import 'encounter_service.dart';

/// A zone's named nodes (design/EXPLORATION_NODES.md): what each one's
/// stats are, what is on its table, and how the zone's farm pools fill
/// back up off them.
///
/// A node is a drop table of entities. Exploring it is an action like a
/// fishing cast: it misses, or rolls [discoveriesFor] entries off the
/// table: its damage over an on-level bare-handed hit, taken fractionally,
/// times a bonus for out-levelling the node. Each roll is a discovery: the node's rate for
/// that entity rises by its base rate, so it is always base × discoveries
/// up to [NodeState.discoveryCap], and the zone stands a minute of the rate
/// at once, up to the pool's cap.
///
/// The zone's farm pool for an entity (its [EncounterEntity] in
/// [Zone.discoveredEntities]) is what stands, and what the encounter screen
/// and the action loop work, unchanged. [settle] grows it at the zone's
/// total rate for the entity — the sum over its nodes — up to [capHours]
/// of that rate.
class NodeService {
  final EncounterService _encounterService;

  NodeService({EncounterService? encounterService})
    : _encounterService = encounterService ?? EncounterService();

  // ---- tuning ----

  /// The share of the time a lone node keeps an on-level player busy: its
  /// base regen period is the time to kill one over this.
  static const double singleNodeUptime = 0.4;

  /// The action interval regen periods are measured against.
  static const double referenceActionSeconds = 3;

  /// How many discoveries of an entity it takes for a node to reach its
  /// full rate: an unscaled entry's regen at [singleNodeUptime]. Each
  /// discovery adds this share of it, so a node grows over many actions
  /// rather than a few (2026-12-05: a whole full rate per roll put Root
  /// Cellar's rats at 25/min within half a minute).
  /// It is also where an entry caps ([NodeState.discoveryCap]).
  static const double discoveriesToFullRate = 100;

  /// How much of the entity's new rate a discovery stands at once, rounded
  /// up to a whole one.
  static const Duration discoveryGrant = Duration(minutes: 1);

  /// Hours of the zone's total rate a farm pool fills to before regen
  /// stops.
  static const double capHours = 8;

  /// The zone's xp per explore a successful action pays by default, as a
  /// multiple, over the chance to land one at parity. It was 6 explores'
  /// worth — about what an on-level explorer earned an action before
  /// actions could miss — until 2026-12-08, when exploration xp was halved
  /// to 3.
  static const double xpPerSuccess = 3 / 0.7;

  /// How hard out-levelling a node pays (design/EXPLORATION_NODES.md §3):
  /// discoveries scale by (level ÷ defence) to this power, so twice the
  /// node's level is about 1.4× before the damage the level also adds.
  /// Linear (1) was rejected on 2026-12-20 as making old zones trivial.
  static const double outLevelExponent = 0.5;

  // ---- what a zone holds ----

  /// The zone's nodes, in catalog order.
  List<NodeId> nodesIn(ZoneId zone) => NodeId.inZone(zone);

  /// Whether [node] holds a dungeon entrance. Such a node is never
  /// explored: the zone's dungeon stands, locked, until [dungeonOpen].
  static bool isDungeon(NodeId node) => node.definition.entities.any(
    (e) => e.definition is DungeonEntityDefinition,
  );

  /// The nodes of [zone] that can be explored: every one but a dungeon
  /// entrance, in catalog order.
  static List<NodeId> explorable(ZoneId zone) => [
    for (final n in NodeId.inZone(zone))
      if (!isDungeon(n)) n,
  ];

  /// The distinct entities on [node]'s table, in authored order; none for a
  /// dungeon entrance.
  static List<EntityId> entitiesOf(NodeId node) =>
      isDungeon(node) ? const [] : node.definition.entities.toSet().toList();

  /// Every entry on [node]'s table, in authored order: one per row, so an
  /// entity written twice is two entries; none for a dungeon entrance.
  static List<NodeEntry> entriesOf(NodeId node) =>
      isDungeon(node) ? const [] : node.definition.entries;

  /// Whether [node] in [zone] is fully explored: every entry on its table
  /// at [NodeState.discoveryCap] (design/EXPLORATION_NODES.md §5).
  static bool isCompleted(Zone zone, NodeId node) {
    if (isDungeon(node)) return false;
    final state = zone.nodes[node];
    if (state == null) return false;
    return entriesOf(node).every(state.isCapped);
  }

  /// Whether every entry on [node]'s table in [zone] has been discovered at
  /// least once. What the Places found count reads.
  static bool isUncovered(Zone zone, NodeId node) {
    if (isDungeon(node)) return false;
    final state = zone.nodes[node];
    if (state == null) return false;
    return entriesOf(node).every(state.isFound);
  }

  /// The [zonePercent] that opens a zone's dungeon
  /// (design/EXPLORATION_NODES.md §6).
  static const int dungeonPercent = 75;

  /// Whether [zone]'s dungeon is open: its [zonePercent] at
  /// [dungeonPercent]. True for a zone with nothing to explore.
  static bool dungeonOpen(Zone zone) =>
      explorable(zone.id).isEmpty || zonePercent(zone) >= dungeonPercent;

  /// How many of [zone]'s explorable nodes are uncovered, out of how many
  /// it has.
  static ({int done, int total}) exploredCount(Zone zone) {
    final all = explorable(zone.id);
    final done = all.where((n) => isUncovered(zone, n)).length;
    return (done: done, total: all.length);
  }

  /// How far [entry] on [node] in [zone] is explored, 0..1
  /// ([NodeState.progressAt]).
  static double entryProgress(Zone zone, NodeId node, NodeEntry entry) =>
      zone.nodes[node]?.progressAt(entry) ?? 0;

  /// How far [node] in [zone] is explored, 0..1: the mean of its entries'
  /// progress. 0 for a dungeon entrance.
  static double nodeProgress(Zone zone, NodeId node) {
    final entries = entriesOf(node);
    if (entries.isEmpty) return 0;
    final state = zone.nodes[node];
    if (state == null) return 0;
    final sum = entries.fold<double>(0, (s, e) => s + state.progressAt(e));
    return sum / entries.length;
  }

  /// How far [zone] is explored, 0..1: the mean progress of every entry on
  /// every explorable node, each entry weighted the same, so a node with
  /// more entities counts for more. 0 for a zone with none.
  static double zoneProgress(Zone zone) {
    var sum = 0.0;
    var count = 0;
    for (final n in explorable(zone.id)) {
      final state = zone.nodes[n];
      for (final e in entriesOf(n)) {
        count++;
        if (state != null) sum += state.progressAt(e);
      }
    }
    return count == 0 ? 0 : sum / count;
  }

  /// [zoneProgress] as a whole percent, rounded down, so a gate shown as
  /// met is met. What the road and dungeon gates compare against.
  static int zonePercent(Zone zone) =>
      (zoneProgress(zone) * 100 + 1e-9).floor().clamp(0, 100);

  /// Whether every node in [zone] is uncovered. A zone with no nodes never
  /// is.
  static bool isFullyExplored(Zone zone) {
    final (:done, :total) = exploredCount(zone);
    return total > 0 && done == total;
  }

  /// The Exploration level [node] opens at: below it the node can't be
  /// explored.
  int unlockLevel(NodeId node) => node.definition.unlockLevel;

  /// The level the node is pitched at: the zone's own, or later for a node
  /// that opens later there.
  int nodeLevel(NodeId node) {
    final zoneLevel = node.definition.zone.definition.explorationLevel;
    return max(zoneLevel, unlockLevel(node));
  }

  /// The defence an explore of [node] rolls against: its own if set, else
  /// its [nodeLevel], so an on-level explorer lands at parity.
  int defenceOf(NodeId node) =>
      node.definition.defence ?? max(1, nodeLevel(node));

  /// The damage one roll off [node]'s table costs: its own if set, else
  /// an on-level, bare-handed max hit, so a landed action at parity rolls
  /// one entry and a compass or levels roll more.
  int hpOf(NodeId node) {
    final set = node.definition.hp;
    if (set != null) return max(1, set);
    final d = defenceOf(node);
    return max(
      1,
      _encounterService.weaponMaxHit(
        damage: unarmedDamage,
        attack: d,
        defense: d,
      ),
    );
  }

  /// The Exploration xp a successful action on [node] pays, however many
  /// entries it rolls: its own if set, else [xpPerSuccess] of its zone's
  /// xp per explore.
  double xpOf(NodeId node) =>
      node.definition.xp ??
      (node.definition.zone.definition.xpPerExplore * xpPerSuccess)
          .roundToDouble();

  // ---- the table ----

  /// The row [entry] stands for on [node]'s table; null when the table
  /// has no such entry.
  static NodeRate? rowOf(NodeId node, NodeEntry entry) {
    for (final e in node.definition.entryRates) {
      if (e.entry == entry) return e.rate;
    }
    return null;
  }

  /// The chance one roll off [node]'s table lands on [entry]: its weight
  /// over the table's.
  double chanceAt(NodeId node, NodeEntry entry) {
    if (isDungeon(node)) return 0;
    final total = node.definition.rates.fold<double>(0, (s, r) => s + r.scale);
    final mine = rowOf(node, entry)?.scale ?? 0;
    return total <= 0 ? 0 : mine / total;
  }

  /// The chance one roll off [node]'s table lands on any entry for
  /// [entity].
  double chanceOf(NodeId node, EntityId entity) => [
    for (final e in entriesOf(node))
      if (e.entity == entity) chanceAt(node, e),
  ].fold(0.0, (s, c) => s + c);

  /// One roll off [node]'s table.
  NodeEntry rollEntry(NodeId node, Random rng) {
    final rows = node.definition.entryRates;
    final total = rows.fold<double>(0, (s, r) => s + r.rate.scale);
    var roll = rng.nextDouble() * total;
    for (final r in rows) {
      roll -= r.rate.scale;
      if (roll < 0) return r.entry;
    }
    return rows.last.entry;
  }

  /// [count] rolls off [node]'s table settled in one pass: each entry's
  /// share, the remainder handed out by weighted random picks.
  Map<NodeEntry, int> rollEntries(NodeId node, int count, Random rng) {
    final out = <NodeEntry, int>{};
    if (count <= 0 || isDungeon(node)) return out;
    var left = count;
    for (final e in entriesOf(node)) {
      final n = (count * chanceAt(node, e)).floor();
      if (n > 0) out[e] = n;
      left -= n;
    }
    for (var i = 0; i < left; i++) {
      final e = rollEntry(node, rng);
      out[e] = (out[e] ?? 0) + 1;
    }
    return out;
  }

  // ---- the swing ----

  /// The damage one discovery on [node] costs: the mean of an on-level,
  /// bare-handed hit (uniform over 1..[hpOf]), so a landed action at parity
  /// averages one discovery.
  double damagePerDiscovery(NodeId node) => (hpOf(node) + 1) / 2;

  /// What exploring [node] at Exploration [level] multiplies discoveries by:
  /// (level ÷ defence) ^ [outLevelExponent]. Below 1 under the node's level.
  double outLevelFactor(NodeId node, int level) =>
      pow(max(1, level) / defenceOf(node), outLevelExponent).toDouble();

  /// How many discoveries [damage] on [node] at [level] is worth, as a
  /// fraction: its damage over [damagePerDiscovery], times
  /// [outLevelFactor]. 0 for a miss.
  double discoveriesFor(NodeId node, int damage, int level) {
    if (damage <= 0) return 0;
    return damage / damagePerDiscovery(node) * outLevelFactor(node, level);
  }

  /// [x] discoveries as a whole number: its whole part, and one more with
  /// the chance of its fraction (2.4 → 2, and 3 two times in five).
  static int wholeDiscoveries(double x, Random rng) {
    if (x <= 0) return 0;
    final whole = x.floor();
    return whole + (rng.nextDouble() < x - whole ? 1 : 0);
  }

  /// How an explore of [node] lands for an explorer with [attack] and a
  /// tool dealing [weaponDamage]: the chance to land it, its top damage,
  /// and the entries a landed one rolls on average.
  ({double hitChance, int maxHit, double hitsPerLanded}) swingAt(
    NodeId node, {
    required int attack,
    required double weaponDamage,
  }) {
    final defence = defenceOf(node);
    final maxHit = maxHitOn(node, attack: attack, weaponDamage: weaponDamage);
    return (
      hitChance: _encounterService.chanceToHit(attack, defence),
      maxHit: maxHit,
      // damage is uniform over 1..maxHit, and discoveriesFor is linear in it
      hitsPerLanded:
          (maxHit + 1) /
          2 /
          damagePerDiscovery(node) *
          outLevelFactor(node, attack),
    );
  }

  /// The top damage an explore of [node] can roll.
  int maxHitOn(
    NodeId node, {
    required int attack,
    required double weaponDamage,
  }) => _encounterService.weaponMaxHit(
    damage: weaponDamage,
    attack: attack,
    defense: defenceOf(node),
  );

  // ---- rates ----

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

  /// Per minute, the base rate of an unscaled entry for [entity]: set off
  /// the time to kill one.
  double _baseRate(EntityId entity) {
    final seconds = (_onLevelKillSeconds(entity) / singleNodeUptime).clamp(
      5.0,
      1800.0,
    );
    return 60 / seconds;
  }

  /// Per minute, what each discovery of [entry] on [node] adds to the
  /// zone's rate for its entity: the entity's full rate, times the row's
  /// scale, over [discoveriesToFullRate].
  double baseRateAt(NodeId node, NodeEntry entry) {
    if (isDungeon(node)) return 0;
    final row = rowOf(node, entry);
    if (row == null) return 0;
    return _baseRate(entry.entity) * row.scale / discoveriesToFullRate;
  }

  /// Per minute, what [entry] on [node] adds to its zone's rate at the
  /// node's [state]: its base times its own discoveries, 0 while
  /// undiscovered.
  double rateAt(NodeId node, NodeEntry entry, {NodeState? state}) =>
      baseRateAt(node, entry) *
      (state?.discoveriesAt(entry) ?? 0).clamp(0, NodeState.discoveryCap);

  /// Per minute, what one discovery on each of [node]'s entries for
  /// [entity] adds between them.
  double baseRateOf(NodeId node, EntityId entity) => [
    for (final e in entriesOf(node))
      if (e.entity == entity) baseRateAt(node, e),
  ].fold(0.0, (s, r) => s + r);

  /// Per minute, what [node] adds to its zone's rate for [entity] at its
  /// [state]: the sum of its entries' rates for it.
  double rateOf(NodeId node, EntityId entity, {NodeState? state}) => [
    for (final e in entriesOf(node))
      if (e.entity == entity) rateAt(node, e, state: state),
  ].fold(0.0, (s, r) => s + r);

  /// The entities [node] at [state] has discovered, in authored order.
  List<EntityId> discoveredOn(NodeId node, {NodeState? state}) => [
    for (final e in entitiesOf(node))
      if (state?.isDiscovered(e) ?? false) e,
  ];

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

  /// The nodes in [zone] that have discovered [entity], in catalog order.
  List<NodeId> foundNodesOf(Zone zone, EntityId entity) => [
    for (final n in explorable(zone.id))
      if (zone.nodes[n]?.isDiscovered(entity) ?? false) n,
  ];

  /// Every entity some node in [zone] has discovered, in catalog order.
  List<EntityId> fedEntities(Zone zone) {
    final out = <EntityId>{};
    for (final n in explorable(zone.id)) {
      out.addAll(discoveredOn(n, state: zone.nodes[n]));
    }
    return out.toList();
  }

  /// Whether [entity] is a farm pool here that nodes keep filling — what
  /// lets farming it wait for regen rather than stop.
  bool isNodeBacked(Zone zone, EncounterEntity entity) =>
      identical(poolFor(zone, entity.id), entity) &&
      foundNodesOf(zone, entity.id).isNotEmpty;

  /// The zone [pool] is the node-backed farm pool of, wherever the player
  /// stands: each zone keeps its own pool instances, so this is the one
  /// zone holding this very instance. [hint] is checked first, as the zone
  /// it is most often in. Null for anything nodes do not fill, such as a
  /// dungeon's members or a fishing spot.
  Zone? zoneOfPool(WorldData world, EncounterEntity pool, {ZoneId? hint}) {
    final first = hint == null ? null : world.zones[hint];
    if (first != null && isNodeBacked(first, pool)) return first;
    for (final zone in world.zones.values) {
      if (identical(zone, first)) continue;
      if (isNodeBacked(zone, pool)) return zone;
    }
    return null;
  }

  /// Brings every zone's farm pools up to [now], but [except]: regen runs
  /// in every zone, not only the one the player stands in. The player's own
  /// zone is left out on coming back to the app, because the offline
  /// catch-up settles it over the gap itself, lending the regen to the farm
  /// it runs; settling it to now first would grow that regen twice.
  void settleAll(WorldData world, DateTime now, {ZoneId? except}) {
    for (final MapEntry(:key, :value) in world.zones.entries) {
      if (key == except) continue;
      settle(value, now);
    }
  }

  /// The zone's rate for [entity], per minute: the sum over its nodes.
  double typeRegenPerMinute(Zone zone, EntityId entity) {
    var sum = 0.0;
    for (final n in foundNodesOf(zone, entity)) {
      sum += rateOf(n, entity, state: zone.nodes[n]);
    }
    return sum;
  }

  /// How long [zone] takes to grow one more [entity]; null with no node
  /// feeding it.
  Duration? typePeriod(Zone zone, EntityId entity) {
    final rate = typeRegenPerMinute(zone, entity);
    if (rate <= 0) return null;
    return Duration(microseconds: (60e6 / rate).round());
  }

  /// How many of [entity] stand in [zone] before regen stops: [capHours]
  /// of its rate. Discoveries stop at it; maps can still bank past it.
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

  /// When the next of any farm pool in [zone] grows back: the soonest
  /// [nextRegenOfType] over the entities its nodes feed. Null when every
  /// pool is at or over its cap, so nothing in the zone is regrowing.
  DateTime? nextRegenInZone(Zone zone) {
    DateTime? soonest;
    for (final entity in fedEntities(zone)) {
      final at = nextRegenOfType(zone, entity);
      if (at != null && (soonest == null || at.isBefore(soonest))) {
        soonest = at;
      }
    }
    return soonest;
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
  /// the batch can kill up to stock plus regen. Returns what was lent, for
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
  /// killed stays, up to the cap — and stock already over the cap is kept,
  /// less what was killed.
  void endRegenWindow(Zone zone, EncounterEntity pool, int lent, DateTime end) {
    if (foundNodesOf(zone, pool.id).isEmpty) return;
    final cap = capOfType(zone, pool.id);
    pool.count = max(pool.count - lent, min(cap, pool.count));
    if (pool.count < 0) pool.count = 0;
    zone.regenClocks[pool.id] = end;
  }

  // ---- selection ----

  /// The key [Zone.pickedTarget] saves [node] under.
  static String keyOf(NodeId node) => 'node:${node.name}';

  /// The node [key] names, or null.
  static NodeId? nodeOfKey(String? key) {
    const prefix = 'node:';
    if (key == null || !key.startsWith(prefix)) return null;
    return NodeId.byName(key.substring(prefix.length));
  }

  /// The node the player picked in [zone], while they can explore it at
  /// [level]; null with none picked. What the exploration screen draws as
  /// selected, and what its Explore dock waits on
  /// (design/EXPLORATION_NODES.md §7).
  NodeId? pickedNode(Zone zone, int level) {
    final picked = nodeOfKey(zone.pickedTarget);
    if (picked != null &&
        picked.definition.zone == zone.id &&
        !isDungeon(picked) &&
        unlockLevel(picked) <= level) {
      return picked;
    }
    return null;
  }

  /// The node exploring [zone] works on at [level]: the [pickedNode], else
  /// the first that opens at [level], so an action already running (or an
  /// older save's) still has somewhere to go. Null when none opens. The
  /// screen only starts an explore once a node is picked.
  NodeId? selectedNode(Zone zone, int level) {
    final picked = pickedNode(zone, level);
    if (picked != null) return picked;
    for (final n in explorable(zone.id)) {
      if (unlockLevel(n) <= level) return n;
    }
    return null;
  }

  // ---- discovering ----

  /// One discovery of [entry] on [node] in [zone]: its count up one while
  /// under [NodeState.discoveryCap], so the entry's rate rises by its base,
  /// and [discoveryGrant] of the entry's rate stood at once in its entity's
  /// pool, rounded up, but never past the pool's [capOfType]. A capped
  /// entry still grants. Settle the zone first: the time before grew at the
  /// old rate. Returns what it stood.
  int discover(
    Zone zone,
    WorldData world,
    NodeId node,
    NodeEntry entry,
    DateTime now,
  ) {
    final entity = entry.entity;
    final wasFed = typeRegenPerMinute(zone, entity) > 0;
    final state = zone.nodes.putIfAbsent(node, NodeState.new);
    if (!state.isCapped(entry)) {
      state.discoveries[entry] = state.discoveriesAt(entry) + 1;
    }
    world.seenEntities.add(entity);
    final pool = poolFor(zone, entity, create: true);
    // a clock left from before anything fed it (an older save's) would pay
    // a backlog: the first discovery starts it growing now. It is also the
    // entity uncovered here, new until the player opens it
    if (!wasFed) {
      zone.regenClocks[entity] = now;
      zone.unseenFinds.add(entity);
    } else {
      zone.regenClocks.putIfAbsent(entity, () => now);
    }
    if (pool == null) return 0;
    final room = max(0, capOfType(zone, entity) - pool.count);
    final grant = min(grantFor(rateAt(node, entry, state: state)), room);
    pool.count += grant;
    return grant;
  }

  /// What a discovery stands for a node rate of [ratePerMinute]:
  /// [discoveryGrant] of it, rounded up.
  static int grantFor(double ratePerMinute) =>
      (ratePerMinute *
              discoveryGrant.inMicroseconds /
              Duration.microsecondsPerMinute)
          .ceil();
}

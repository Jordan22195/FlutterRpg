import 'package:rpg/catalogs/entities/entity_id.dart';
import 'package:rpg/catalogs/rarity.dart';

/// what exploring has added to one of a node's rates: every upgrade it has
/// rolled, summed into [bonus], and the rarest of them, which is the
/// rarity the rate shows.
class RateUpgrades {
  /// The rate's multiplier above its base, summed over every upgrade: 0.37
  /// grows it 37% faster. No diminishing returns.
  double bonus;

  /// The rarest upgrade rolled on it.
  Rarity best;

  /// How many upgrades it has rolled.
  int count;

  RateUpgrades({this.bonus = 0, this.best = Rarity.COMMON, this.count = 0});

  Map<String, dynamic> toJson() => {
    'bonus': bonus,
    'best': best.name,
    'count': count,
  };

  static RateUpgrades? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final rawBonus = json['bonus'];
    final rawBest = json['best'];
    final rawCount = json['count'];
    return RateUpgrades(
      bonus: rawBonus is num && rawBonus > 0 ? rawBonus.toDouble() : 0,
      best: rawBest is String
          ? Rarity.values.asNameMap()[rawBest] ?? Rarity.COMMON
          : Rarity.COMMON,
      count: rawCount is int && rawCount > 0 ? rawCount : 0,
    );
  }
}

/// What a zone remembers about one of its nodes: whether it has been found,
/// the explore damage dealt toward finding it (or, once found, toward its
/// next exploration), and the upgrades exploring has rolled on its rates.
///
/// A node holds no entities: it is a set of regen rates, and what stands
/// lives on the zone's farm pools. Only this is saved; the node's name,
/// rates and derived stats come off the catalog (`NodeId`), so a tuning
/// change reaches every save.
class NodeState {
  /// Whether exploring has found it.
  bool discovered;

  /// Explore damage dealt toward finding the node, or toward its next
  /// exploration once found. Kept across target switches, so exploring something
  /// else never wastes it.
  int damage;

  /// The upgrades each of its rates has rolled, by entity. A rate with no
  /// entry has none.
  final Map<EntityId, RateUpgrades> upgrades;

  /// How many times it has been explored: the first exploration finds
  /// it, and each one reveals or raises one of its entities.
  int explorations;

  NodeState({
    this.discovered = false,
    this.damage = 0,
    Map<EntityId, RateUpgrades>? upgrades,
    this.explorations = 0,
  }) : upgrades = upgrades ?? <EntityId, RateUpgrades>{};

  /// Folds a retired node's [other] state into this one, its successor:
  /// found if either was, the explorations and the upgrades on the rates this
  /// node keeps (in [keep]) added together, the further damage kept.
  void absorb(NodeState other, Iterable<EntityId> keep) {
    discovered = discovered || other.discovered;
    damage = damage > other.damage ? damage : other.damage;
    explorations += other.explorations;
    final kept = keep.toSet();
    for (final MapEntry(:key, :value) in other.upgrades.entries) {
      if (!kept.contains(key)) continue;
      final mine = upgrades[key];
      if (mine == null) {
        upgrades[key] = value;
        continue;
      }
      mine
        ..bonus += value.bonus
        ..count += value.count
        ..best = value.best.index > mine.best.index ? value.best : mine.best;
    }
  }

  Map<String, dynamic> toJson() => {
    if (discovered) 'found': true,
    'damage': damage,
    // saved under its old name, so older saves keep their count
    if (explorations > 0) 'surveys': explorations,
    if (upgrades.isNotEmpty)
      'upgrades': {
        for (final MapEntry(:key, :value) in upgrades.entries)
          key.name: value.toJson(),
      },
  };

  /// Null for anything that is not a node state at all; a field that is
  /// missing or no longer parses falls back to its default. A save from
  /// when nodes held stock has its `stock` and `lastUpdated` ignored: the
  /// farm pool's own count already carried what stood.
  static NodeState? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final rawDamage = json['damage'];
    final rawExplorations = json['surveys'];
    final upgrades = <EntityId, RateUpgrades>{};
    final rawUpgrades = json['upgrades'];
    if (rawUpgrades is Map) {
      final byName = EntityId.values.asNameMap();
      for (final MapEntry(:key, :value) in rawUpgrades.entries) {
        final entity = key is String ? byName[key] : null;
        final up = RateUpgrades.tryFromJson(value);
        if (entity != null && up != null) upgrades[entity] = up;
      }
    }
    return NodeState(
      // a save from when nodes had tiers marks a found one by its tier
      discovered: json['found'] == true || json['rarity'] is String,
      damage: rawDamage is int && rawDamage > 0 ? rawDamage : 0,
      upgrades: upgrades,
      explorations: rawExplorations is int && rawExplorations > 0
          ? rawExplorations
          : 0,
    );
  }
}

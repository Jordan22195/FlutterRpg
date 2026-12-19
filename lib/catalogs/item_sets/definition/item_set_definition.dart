import 'dart:math';

import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/utilities/util.dart';

/// A named group of equipment that pays a bonus when all of it is worn.
///
/// A set lists its own [pieces]: an item never names its set, because
/// item and set definitions are both `const` enums, and a cycle between two
/// constants is a compile error. Ask `ItemSetId.of` which set an item is in.
///
/// Not to be confused with a `GearSet`, which is a saved loadout.
class ItemSetDefinition {
  final String name;

  /// Every piece of the set, in the order the UI lists them. Any number of
  /// pieces, each in at most one set (item_set_test checks this).
  final List<ItemId> pieces;

  final Map<SkillId, int>? _bonus;

  /// A set with no [bonus] of its own is worth a minor piece of its tier
  /// (see [minorPieceBonus]).
  const ItemSetDefinition({
    required this.name,
    required this.pieces,
    Map<SkillId, int>? bonus,
  }) : _bonus = bonus;

  /// Flat stat points added to the player's gear stats while every one of
  /// [pieces] is worn. Nothing at all for a partial set.
  Map<SkillId, int> get bonus =>
      _bonus ?? (_derived[this] ??= minorPieceBonus(pieces));

  static final _derived = Expando<Map<SkillId, int>>();

  /// The tier the set sits on: the tier most of its pieces share, the
  /// higher one on a tie.
  static int tierOf(List<ItemId> pieces) {
    final counts = <int, int>{};
    for (final piece in pieces) {
      final tier = (piece.definition as EquipmentItemDefinition).fibTier;
      counts[tier] = (counts[tier] ?? 0) + 1;
    }
    return counts.entries
        .reduce(
          (a, b) => b.value > a.value || (b.value == a.value && b.key > a.key)
              ? b
              : a,
        )
        .key;
  }

  /// What a common minor piece (a slot with no rung offset: head, hands,
  /// back and the like) carries at the set's [tierOf]: that rung's budget,
  /// split the way a piece's stats are ([Util.weightedShare]). The split
  /// is the pieces' own stat weights, each piece counted once whatever its
  /// weights add up to, so a set of attack pieces pays attack.
  static Map<SkillId, int> minorPieceBonus(List<ItemId> pieces) {
    final share = <SkillId, double>{};
    for (final piece in pieces) {
      final def = piece.definition as EquipmentItemDefinition;
      final total = def.totalWeight;
      for (final MapEntry(key: skill, value: weight)
          in def.statWeights.entries) {
        share[skill] = (share[skill] ?? 0) + weight / total;
      }
    }
    final budget = Util.fib(tierOf(pieces));
    final sum = share.values.fold(0.0, (a, b) => a + b);
    return {
      // the same rounding as Util.weightedShare, on a fractional weight
      for (final MapEntry(key: skill, value: s) in share.entries)
        skill: max(1, (budget * s / sum).round()),
    };
  }
}

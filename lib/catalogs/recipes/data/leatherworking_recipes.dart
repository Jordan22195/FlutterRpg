import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/recipes/crafting_recipe.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/services/weighted_drop_table_service.dart';

/// Leatherworking, at the Tannery. Tanning a beast's hide into leather, then
/// stitching leather into armour that leans on the offence — two attack to
/// one defence, where plate is all defence.
///
/// Laid out the way Blacksmithing is: the unit of content is the *tier*. A
/// tier ([LeatherTier]) names its hide, its leather and its material; a
/// piece states how far over the tier's level its shape sits and how much
/// leather it eats. Every stitching recipe is one (tier, piece) pair, so the
/// whole ladder is [_tiers] × [_pieces].
///
/// Recipe ids are the save format: `tan_<hide>` and
/// `stitch_<material>_<piece>`, both lowercased.
final List<CraftingRecipe> leatherworkingRecipes = [
  for (final tier in _tiers) ...[
    _tan(tier, tier.tier.hide),
    for (final piece in _pieces) _stitch(tier, piece),
  ],
  // the named hides beasts dropped before hides went generic: no longer
  // dropped, but a stack a save still holds tans like the tier it sat at
  for (final MapEntry(key: hide, value: tier) in _legacyHides.entries)
    _tan(_tiers[tier.index], hide),
];

/// Every legacy hide, and the tier its leather is.
const _legacyHides = <ItemId, LeatherTier>{
  ItemId.COW_HIDE: LeatherTier.ROUGH,
  ItemId.WOLF_PELT: LeatherTier.ROUGH,
  ItemId.BEAR_HIDE: LeatherTier.TANNED,
  ItemId.HIPPO_HIDE: LeatherTier.TANNED,
  ItemId.ANIMAL_PELT: LeatherTier.THICK,
  ItemId.MURKJAW_HIDE: LeatherTier.THICK,
  ItemId.CROCODILE_HIDE: LeatherTier.THICK,
  ItemId.SERPENT_SCALE: LeatherTier.RUGGED,
  ItemId.SABERTOOTH_PELT: LeatherTier.RUGGED,
};

/// The bottom three tiers sit twenty levels apart, with nine pieces to fill
/// the gap: three levels a rung puts the tail of each past the head of the
/// next.
const _stretchedRungs = <int>[1, 3, 6, 8, 10, 13, 15, 18, 21];

/// Ten levels apart from Rugged up: a little over a level a rung.
const _tightRungs = <int>[1, 2, 3, 5, 6, 7, 8, 10, 11];

/// Ancient opens at 90 and Primal at 95: five levels of room.
const _ancientRungs = <int>[1, 1, 2, 2, 3, 3, 4, 5, 6];

/// Primal opens at 95, four under the cap that Mythic opens at.
const _primalRungs = <int>[1, 1, 1, 2, 2, 2, 3, 3, 4];

/// Mythic opens at the cap (99), so every piece is there with it — a recipe
/// past 99 is one nobody can reach.
const _cappedRungs = <int>[0, 0, 0, 0, 0, 0, 0, 0, 0];

/// A leather tier: where it opens and what it pays.
class _Tier {
  const _Tier({
    required this.tier,
    required this.tanXp,
    required this.xpPerLeather,
    required this.rungs,
  });

  final LeatherTier tier;

  /// The level the tier opens at: its tan, and the floor every piece's rung
  /// is measured from. The level its gear asks to be worn, so the skill and
  /// the gear open together the way Blacksmithing's do.
  int get baseLevel => tier.material.parameters.skillLevelRequirement;

  final double tanXp;

  /// What one leather pays stitched into the tier's first shape. Each rung
  /// up pays a little more a leather (see [_xpPerLeatherAt]).
  final double xpPerLeather;

  final List<int> rungs;
}

/// A shape, and what it costs in leather. Shared by every tier.
class _Piece {
  const _Piece({
    required this.suffix,
    required this.rung,
    required this.leather,
  });

  /// The [ItemId] suffix, e.g. `COIF` in `ROUGH_LEATHER_COIF`. Lowercased,
  /// it is also the end of the recipe id.
  final String suffix;

  /// Which of the nine rungs the shape sits on, 1-based.
  final int rung;

  final int leather;
}

const _tiers = <_Tier>[
  _Tier(
    tier: LeatherTier.ROUGH,
    tanXp: 3,
    xpPerLeather: 3,
    rungs: _stretchedRungs,
  ),
  _Tier(
    tier: LeatherTier.TANNED,
    tanXp: 5,
    xpPerLeather: 5,
    rungs: _stretchedRungs,
  ),
  _Tier(
    tier: LeatherTier.THICK,
    tanXp: 7.5,
    xpPerLeather: 7.5,
    rungs: _stretchedRungs,
  ),
  _Tier(
    tier: LeatherTier.RUGGED,
    tanXp: 10,
    xpPerLeather: 10,
    rungs: _tightRungs,
  ),
  _Tier(
    tier: LeatherTier.HARDENED,
    tanXp: 12.5,
    xpPerLeather: 12.5,
    rungs: _tightRungs,
  ),
  _Tier(
    tier: LeatherTier.WILD,
    tanXp: 15,
    xpPerLeather: 15,
    rungs: _tightRungs,
  ),
  _Tier(
    tier: LeatherTier.ANCIENT,
    tanXp: 17.5,
    xpPerLeather: 17.5,
    rungs: _ancientRungs,
  ),
  _Tier(
    tier: LeatherTier.PRIMAL,
    tanXp: 20,
    xpPerLeather: 20,
    rungs: _primalRungs,
  ),
  _Tier(
    tier: LeatherTier.MYTHIC,
    tanXp: 22.5,
    xpPerLeather: 22.5,
    rungs: _cappedRungs,
  ),
];

/// Every shape a tier is stitched into, in the order it opens: the
/// Blacksmithing order for the shapes the two share, the cloak last.
const _pieces = <_Piece>[
  _Piece(suffix: 'COIF', rung: 1, leather: 1),
  _Piece(suffix: 'BRACERS', rung: 2, leather: 1),
  _Piece(suffix: 'CHEST', rung: 3, leather: 3),
  _Piece(suffix: 'GLOVES', rung: 4, leather: 1),
  _Piece(suffix: 'BELT', rung: 5, leather: 1),
  _Piece(suffix: 'PANTS', rung: 6, leather: 3),
  _Piece(suffix: 'BOOTS', rung: 7, leather: 1),
  _Piece(suffix: 'SPAULDERS', rung: 8, leather: 2),
  _Piece(suffix: 'CLOAK', rung: 9, leather: 1),
];

/// How much more a leather pays stitched into the top rung than the bottom.
const _topRungXpBonus = 0.5;

double _xpPerLeatherAt(_Tier tier, int rung) =>
    tier.xpPerLeather *
    (1 + _topRungXpBonus * (rung - 1) / (tier.rungs.length - 1));

CraftingRecipe _tan(_Tier tier, ItemId hide) => CraftingRecipe(
  id: 'tan_${hide.name.toLowerCase()}',
  // a legacy hide names itself, so it reads apart from the tier's own tan
  name: hide == tier.tier.hide
      ? tier.tier.leather.definition.name
      : '${tier.tier.leather.definition.name} (${hide.definition.name})',
  skill: SkillId.LEATHERWORKING,
  levelRequirement: tier.baseLevel,
  xp: tier.tanXp,
  inputs: {hide: 1},
  output: [WeightedDropTableEntry(id: tier.tier.leather, count: 1, weight: 1)],
  // leather has no rarity, so a good tan pays out in leather instead
  rollsBonusOutput: true,
);

CraftingRecipe _stitch(_Tier tier, _Piece piece) {
  final item = _itemFor(tier, piece);
  return CraftingRecipe(
    id:
        'stitch_${tier.tier.material.name.toLowerCase()}_'
        '${piece.suffix.toLowerCase()}',
    name: item.definition.name,
    skill: SkillId.LEATHERWORKING,
    levelRequirement: tier.baseLevel + tier.rungs[piece.rung - 1],
    // kept to a tenth, so the recipe reads cleanly
    xp: (_xpPerLeatherAt(tier, piece.rung) * piece.leather * 10).round() / 10,
    inputs: {tier.tier.leather: piece.leather},
    output: [WeightedDropTableEntry(id: item, count: 1, weight: 1)],
  );
}

/// The piece a (tier, shape) pair stitches. Throws rather than silently
/// dropping a recipe, so a missing item fails loudly at startup.
ItemId _itemFor(_Tier tier, _Piece piece) {
  final name = '${tier.tier.material.name}_${piece.suffix}';
  return ItemId.byName(name) ??
      (throw StateError(
        'leatherworking wants to stitch $name, which is not in the item '
        'catalog',
      ));
}

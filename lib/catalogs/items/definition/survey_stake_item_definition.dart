import 'package:rpg/catalogs/items/definition/item_definition.dart';
import 'package:rpg/catalogs/rarity.dart';
import 'package:rpg/catalogs/items/item_id.dart';
import 'package:rpg/catalogs/zones/zone_id.dart';

/// A Survey Stake (design/ZONE_NODES.md §7.4): dropped by surveying a found
/// node, used from the bag on one entity of its zone, whose rate there grows
/// by [bonusFor] of its base, for good. Stakes stack without limit.
///
/// Like a scouting map it names no zone itself (a zone reference would be a
/// const cycle); [SurveyStakes] reads the zone off the id.
class SurveyStakeItemDefinition extends ItemDefinition {
  /// What a stake of [quality] adds to its entity's zone rate, as a share
  /// of the base. Kept in step with `NodeService.upgradeBonus` by a test.
  static double bonusFor(Rarity quality) => switch (quality) {
    Rarity.JUNK || Rarity.COMMON => 0.02,
    Rarity.UNCOMMON => 0.05,
    Rarity.RARE => 0.10,
    Rarity.EPIC => 0.25,
    Rarity.LEGENDARY => 0.50,
  };

  /// The use line each rarity's stakes carry in their description;
  /// [bonusFor] is the source of truth, and a test holds them together.
  static const String commonUseText =
      'Using it grows one of its rates there by 2%, for good.';
  static const String uncommonUseText =
      'Using it grows one of its rates there by 5%, for good.';
  static const String rareUseText =
      'Using it grows one of its rates there by 10%, for good.';
  static const String epicUseText =
      'Using it grows one of its rates there by 25%, for good.';
  static const String legendaryUseText =
      'Using it grows one of its rates there by 50%, for good.';

  /// The use line a stake of [quality] carries in its description.
  static String useTextFor(Rarity quality) => switch (quality) {
    Rarity.JUNK || Rarity.COMMON => commonUseText,
    Rarity.UNCOMMON => uncommonUseText,
    Rarity.RARE => rareUseText,
    Rarity.EPIC => epicUseText,
    Rarity.LEGENDARY => legendaryUseText,
  };

  const SurveyStakeItemDefinition({
    required super.name,
    required super.value,
    super.description,
    super.iconAsset,
    super.quality,
  });

  @override
  SurveyStakeItemDefinition copyWith({
    String? name,
    int? value,
    String? description,
    String? iconAsset,
    double? xpValue,
    Rarity? quality,
  }) {
    return SurveyStakeItemDefinition(
      name: name ?? this.name,
      value: value ?? this.value,
      description: description ?? this.description,
      iconAsset: iconAsset ?? this.iconAsset,
      quality: quality ?? this.quality,
    );
  }
}

/// Which zone each Survey Stake claims, and each zone's stake of a rarity.
/// Ids are `SURVEY_STAKE_<ZONE>`, with `_<RARITY>` after it for the rarer
/// ones.
class SurveyStakes {
  SurveyStakes._();

  static const String _prefix = 'SURVEY_STAKE_';

  static final Map<ItemId, ZoneId> _zones = () {
    final out = <ItemId, ZoneId>{};
    for (final id in ItemId.values) {
      if (id.definition is! SurveyStakeItemDefinition) continue;
      var rest = id.name.substring(_prefix.length);
      final quality = id.definition.quality;
      if (quality != Rarity.COMMON && rest.endsWith('_${quality.name}')) {
        rest = rest.substring(0, rest.length - quality.name.length - 1);
      }
      final zone = ZoneId.byName(rest);
      if (zone != null) out[id] = zone;
    }
    return out;
  }();

  static final Map<ZoneId, Map<Rarity, ItemId>> _byZone = () {
    final out = <ZoneId, Map<Rarity, ItemId>>{};
    for (final MapEntry(:key, :value) in _zones.entries) {
      (out[value] ??= {})[key.definition.quality] = key;
    }
    return out;
  }();

  /// [zone]'s stake of [quality]; null when the zone has none.
  static ItemId? stakeOf(ZoneId zone, Rarity quality) =>
      _byZone[zone]?[quality];

  /// Whether [id] is a Survey Stake.
  static bool isStake(ItemId id) => id.definition is SurveyStakeItemDefinition;

  /// The zone [id] claims; null when it is not a stake.
  static ZoneId? zoneFor(ItemId id) => _zones[id];
}

import 'package:rpg/catalogs/items/definition/item_definition.dart';
import 'package:rpg/catalogs/rarity.dart';
import 'package:rpg/catalogs/items/item_id.dart';
import 'package:rpg/catalogs/zones/zone_id.dart';

/// A map that, used from the bag, adds entities to its zone: every farm a
/// found node there feeds grows by [duration] of the zone's rate for it, at
/// once and past the cap.
///
/// It names no zone itself. A definition is const and a zone's table holds
/// shop shelves that hold these maps, so a zone reference here would be a
/// const cycle; [ScoutingMaps] is where an id is matched to its zone.
class ScoutingMapItemDefinition extends ItemDefinition {
  /// How much of the zone's growth a map of [quality] is worth: an hour
  /// common (raised from 5 minutes, 2026-12-12), 30 minutes uncommon, an
  /// hour rare, 4 hours epic, 12 hours legendary.
  static Duration durationFor(Rarity quality) => switch (quality) {
    Rarity.JUNK || Rarity.COMMON => const Duration(hours: 1),
    Rarity.UNCOMMON => const Duration(minutes: 30),
    Rarity.RARE => const Duration(hours: 1),
    Rarity.EPIC => const Duration(hours: 4),
    Rarity.LEGENDARY => const Duration(hours: 12),
  };

  /// The use line each rarity's maps carry in their description;
  /// [durationFor] is the source of truth, and a test holds them together.
  static const String commonUseText =
      "Using it grows an hour's worth of every farm found there, at once.";
  static const String uncommonUseText =
      "Using it grows 30 minutes' worth of every farm found there, at once.";
  static const String rareUseText =
      "Using it grows an hour's worth of every farm found there, at once.";
  static const String epicUseText =
      "Using it grows 4 hours' worth of every farm found there, at once.";
  static const String legendaryUseText =
      "Using it grows 12 hours' worth of every farm found there, at once.";

  /// The use line a map of [quality] carries in its description.
  static String useTextFor(Rarity quality) => switch (quality) {
    Rarity.JUNK || Rarity.COMMON => commonUseText,
    Rarity.UNCOMMON => uncommonUseText,
    Rarity.RARE => rareUseText,
    Rarity.EPIC => epicUseText,
    Rarity.LEGENDARY => legendaryUseText,
  };

  /// How much of its zone's growth this map is worth.
  Duration get duration => durationFor(quality);

  const ScoutingMapItemDefinition({
    required super.name,
    required super.value,
    super.description,
    super.iconAsset,
    super.quality,
  });

  @override
  ScoutingMapItemDefinition copyWith({
    String? name,
    int? value,
    String? description,
    String? iconAsset,
    double? xpValue,
    Rarity? quality,
  }) {
    return ScoutingMapItemDefinition(
      name: name ?? this.name,
      value: value ?? this.value,
      description: description ?? this.description,
      iconAsset: iconAsset ?? this.iconAsset,
      quality: quality ?? this.quality,
    );
  }
}

/// Which zone each scouting map reveals.
class ScoutingMaps {
  ScoutingMaps._();

  static const Map<ZoneId, ItemId> _common = {
    ZoneId.SOUTHWOOD_FOREST: ItemId.SCOUTING_MAP_SOUTHWOOD_FOREST,
    ZoneId.DARKWOOD_FOREST: ItemId.SCOUTING_MAP_DARKWOOD_FOREST,
    ZoneId.FOREST_MINE: ItemId.SCOUTING_MAP_FOREST_MINE,
    ZoneId.TUTORIAL_FARM: ItemId.SCOUTING_MAP_TUTORIAL_FARM,
    ZoneId.SWAMP: ItemId.SCOUTING_MAP_SWAMP,
    ZoneId.MAPLEWATER_LAKE: ItemId.SCOUTING_MAP_MAPLEWATER_LAKE,
  };

  /// Every map of each mapped zone, keyed by rarity. The rarer ids are named
  /// `<common id>_<RARITY>`.
  static final Map<ZoneId, Map<Rarity, ItemId>> _byZone = {
    for (final e in _common.entries)
      e.key: {
        Rarity.COMMON: e.value,
        for (final id in ItemId.values)
          if (id.name.startsWith('${e.value.name}_') &&
              id.definition is ScoutingMapItemDefinition)
            id.definition.quality: id,
      },
  };

  static final Map<ItemId, ZoneId> _zones = {
    for (final z in _byZone.entries)
      for (final id in z.value.values) id: z.key,
  };

  /// [zone]'s map of [quality]; null when the zone has no map of it.
  static ItemId? mapOf(ZoneId zone, Rarity quality) => _byZone[zone]?[quality];

  /// Whether [id] is a scouting map.
  static bool isMap(ItemId id) => id.definition is ScoutingMapItemDefinition;

  /// The zone [id] reveals; null when it is not a map.
  static ZoneId? zoneFor(ItemId id) => _zones[id];
}

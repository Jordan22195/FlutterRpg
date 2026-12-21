import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/services/weighted_drop_table_service.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/zones/map_node_type.dart';
import 'package:rpg/theme/zone_palette.dart';

import 'dungeon_key.dart';

export 'dungeon_key.dart';

class ZoneDefinition {
  final String name;
  final List<EntityId> _permanentEntities;

  /// The places that stand in this zone for good. A firepit in the
  /// definition stands for every fire slot (see [FireSlots]).
  List<EntityId> get permanentEntities => FireSlots.expand(_permanentEntities);
  final List<WeightedDropTableEntry<EntityId>> _discoverableEntities;

  /// What this zone can turn up. An entity that sets its own
  /// [EncounterEntityDefinition.discoveryLevel] is gated by that, whatever
  /// the zone's entry says; every other entry keeps the zone's level.
  List<WeightedDropTableEntry<EntityId>> get discoverableEntities => [
    for (final e in _discoverableEntities)
      switch (e.id.definition) {
        EncounterEntityDefinition(:final discoveryLevel?) => e.copyWith(
          unlockLevel: discoveryLevel,
        ),
        _ => e,
      },
  ];
  // items are on a separate drop table and have a chance to drop when
  // an exploration action happens.
  final List<WeightedDropTableEntry<ItemId>> discoverableItems;
  final String iconAsset;

  /// What this place is on the world map, which is what its map token draws.
  /// Wilderness is the default: somewhere you explore, fight and gather.
  final MapNodeType type;

  /// Skill level gate for entering the zone; NULL/0 means unrestricted.
  /// Separate from (and additional to) [explorationLevel].
  final SkillId requiredSkill;
  final int requiredLevel;

  /// The zone's base difficulty, as an Exploration level. It gates entry
  /// and is the baseline every discoverable's [WeightedDropTableEntry
  /// .unlockLevel] and the find-count curve are measured against. 0 means
  /// unrestricted.
  final int explorationLevel;

  /// Average Exploration xp one explore action in this zone is worth. The
  /// per-entity award divides this pool by drop weight, so rare finds pay
  /// more while the expected rate stays exactly this number — extra finds
  /// grant no xp, which keeps a zone's xp/hr flat however far it has been
  /// outlevelled.
  final double xpPerExplore;

  /// The colours every screen in this zone draws with: backgrounds, text,
  /// and the accent on the primary action button. Not saved — it's looked
  /// up from the definition each time the zone is shown.
  final ZonePalette palette;

  /// What opens the zone's dungeon: a key one monster here drops. Null for
  /// a zone with no dungeon, or one whose dungeon stands open from the start
  /// (the dev zones).
  final DungeonKey? dungeonKey;

  const ZoneDefinition({
    required this.name,
    required List<WeightedDropTableEntry<EntityId>> discoverableEntities,
    required List<EntityId> permanentEntities,
    this.discoverableItems = const [],
    required this.iconAsset,
    this.type = MapNodeType.WILDERNESS,
    this.requiredSkill = SkillId.NULL,
    this.requiredLevel = 0,
    this.explorationLevel = 0,
    this.xpPerExplore = 0,
    this.palette = ZonePalette.meadow,
    this.dungeonKey,
  }) : _discoverableEntities = discoverableEntities,
       _permanentEntities = permanentEntities;

  /// Every entity id this zone's content declares, permanent or discoverable
  /// (including entries still gated behind an unlockLevel — the gate decides
  /// what can be *rolled*, not what a save may keep). A discovered entity
  /// outside this set is content the zone no longer has, and the load drops it.
  Set<EntityId> get definedEntityIds => {
    ...permanentEntities,
    ...discoverableEntities.map((e) => e.id),
  };
}

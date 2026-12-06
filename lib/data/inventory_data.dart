import '../catalogs/items/items.dart';
import 'equipment_data.dart';
import 'skill_data.dart';

class InventoryData {
  /// Stackable items (materials, food, ...), stored as counts.
  Map<ItemId, int> itemMap = {};

  /// Unique equipment instances (armor/weapons). Each carries its own
  /// quality and enchantment, so they never stack.
  List<EquipmentItem> equipment = [];

  /// Every item the player has ever had come into the bag, kept after the
  /// item itself is sold, eaten or salvaged, with each rarity a piece of
  /// gear has come in at. Stackables carry no rarity, so theirs is empty.
  /// It is what a dungeon's unique loot reads as collected. Saves from
  /// before it was kept are seeded on load from what they hold
  /// (GameSessionFactory.create).
  Map<ItemId, Set<Rarity>> obtained;

  /// The gear indicators still to be seen: one `tile|ITEM|rarity` entry per
  /// piece that came in at a rarity never held before, for each gear tile it
  /// can be worn on (see [gearTilesFor]). Opening a tile's picker clears its
  /// entries ([clearNewGear]). Saves from before it was kept start empty.
  Set<String> newGear;

  InventoryData({
    required this.itemMap,
    List<EquipmentItem>? equipment,
    Map<ItemId, Set<Rarity>>? obtained,
    Set<String>? newGear,
  }) : equipment = equipment ?? [],
       obtained = obtained ?? {},
       newGear = newGear ?? {};

  /// The gathering skills that each have a tool tile on the gear screen.
  static const List<SkillId> toolSkills = [
    SkillId.WOODCUTTING,
    SkillId.MINING,
    SkillId.FISHING,
    SkillId.HERBALISM,
    SkillId.EXPLORATION,
  ];

  /// The gear-screen tiles [item] can be worn on, as keys: the slot's name
  /// (weapons of either hand share the weapon tile, rings both ring tiles)
  /// or `TOOL_<skill>` for each tool tile it serves.
  static List<String> gearTilesFor(EquipmentItem item) {
    switch (item.armorSlot) {
      case ArmorSlots.WEAPON_1H || ArmorSlots.WEAPON_2H:
        return [ArmorSlots.WEAPON_1H.name];
      case ArmorSlots.FINGER || ArmorSlots.FINGER_2:
        return [ArmorSlots.FINGER.name, ArmorSlots.FINGER_2.name];
      case ArmorSlots.TOOL:
        return [
          for (final skill in toolSkills)
            if (item.skillRequirement == skill ||
                (item.statWeights[skill] ?? 0) > 0)
              'TOOL_${skill.name}',
        ];
      default:
        return [item.armorSlot.name];
    }
  }

  /// Logs [id] as obtained, at [rarity] when it is gear. True when that
  /// rarity of gear had never come in before.
  bool recordObtained(ItemId id, [Rarity? rarity]) {
    if (id == ItemId.NULL) return false;
    final rarities = obtained[id] ??= {};
    return rarity != null && rarities.add(rarity);
  }

  /// Logs a piece of gear as obtained, and flags its tiles when it is a
  /// rarity of it never held before.
  void recordGearObtained(EquipmentItem item) {
    if (!recordObtained(item.id, item.quality)) return;
    for (final tile in gearTilesFor(item)) {
      newGear.add('$tile|${item.id.name}|${item.quality.name}');
    }
  }

  /// The key under which [item] is flagged on [tile].
  static String newGearKey(String tile, EquipmentItem item) =>
      '$tile|${item.id.name}|${item.quality.name}';

  /// Clears every indicator on [tile].
  void clearNewGear(String tile) =>
      newGear.removeWhere((key) => key.startsWith('$tile|'));

  Map<String, dynamic> toJson() {
    return {
      'items': itemMap.map(
        (key, count) => MapEntry(
          key.name, // enum → string
          count,
        ),
      ),
      'equipment': equipment.map((e) => e.toJson()).toList(),
      'obtained': {
        for (final MapEntry(key: id, value: rarities) in obtained.entries)
          id.name: [for (final r in rarities) r.name],
      },
      'newGear': newGear.toList(),
    };
  }

  /// An item id the catalog has since retired is skipped rather than
  /// thrown on, the way `Zone.fromJson` already skips retired entities.
  /// Without this, removing an id takes down every save that holds one —
  /// and a bare `firstWhere` throws `StateError`, which the bootstrap's
  /// `FormatException` fallback in main.dart would not even catch.
  factory InventoryData.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as Map<String, dynamic>? ?? {};

    final itemMap = <ItemId, int>{};
    for (final entry in rawItems.entries) {
      final id = ItemId.byName(entry.key);
      final count = entry.value;
      if (id == null || count is! int) continue;
      itemMap[id] = count;
    }

    // tolerated when missing: older saves stored equipment as counts
    // in the item map (migrated in GameSessionFactory.create)
    final rawEquipment = json['equipment'];
    final equipment = <EquipmentItem>[];
    if (rawEquipment is List) {
      for (final entry in rawEquipment) {
        if (entry is! Map<String, dynamic>) continue;
        try {
          equipment.add(WeaponItem.equipmentFromJson(entry));
        } on FormatException {
          continue;
        }
      }
    }

    // tolerated when missing: older saves never kept it. a bare list of
    // names is the first form it took, before rarities were kept: those
    // items stay obtained, at no rarity known
    final obtained = <ItemId, Set<Rarity>>{};
    final rawObtained = json['obtained'];
    if (rawObtained is List) {
      for (final name in rawObtained) {
        final id = name is String ? ItemId.byName(name) : null;
        if (id != null) obtained[id] = {};
      }
    } else if (rawObtained is Map<String, dynamic>) {
      for (final MapEntry(key: name, value: raw) in rawObtained.entries) {
        final id = ItemId.byName(name);
        if (id == null) continue;
        obtained[id] = {
          if (raw is List)
            for (final r in raw)
              if (r is String) ?Rarity.values.asNameMap()[r],
        };
      }
    }

    return InventoryData(
      itemMap: itemMap,
      equipment: equipment,
      obtained: obtained,
      newGear: {
        if (json['newGear'] is List)
          for (final k in json['newGear'] as List)
            if (k is String) k,
      },
    );
  }
}

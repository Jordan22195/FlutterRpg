import 'package:flutter/foundation.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/data/ObjectStack.dart';
import 'package:rpg/data/equipment_data.dart';
import 'package:rpg/data/inventory_data.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/data/buff_data.dart';
import 'package:rpg/services/inventory_service.dart';
import 'package:rpg/data/player_data.dart';
import 'package:rpg/data/scouting_result.dart';
import 'package:rpg/data/world_data.dart';
import 'package:rpg/systems/exploration_system.dart';
import 'package:rpg/data/chest_loot.dart';
import 'package:rpg/systems/birds_nest_system.dart';
import 'package:rpg/systems/potion_system.dart';

class InventoryController extends ChangeNotifier {
  final InventoryData _inventoryData;
  final BuffData _buffState;

  final InventoryService _inventoryService;
  final PotionSystem _potionSystem;
  final ExplorationSystem _explorationSystem;
  final PlayerData _playerState;
  final WorldData _worldState;
  final BirdsNestSystem? _birdsNestSystem;

  /// The player's unboosted explore interval right now, which a scouting
  /// map's duration is counted in.
  final Duration Function() _exploreInterval;

  /// Called after a scouting map has added entities to a zone, so whatever
  /// shows the world follows. Wired in GameSessionFactory, since the world
  /// controller is built after this one.
  VoidCallback? onZoneScouted;

  /// Called with how many of a chest (nest, geode, cache) were just opened
  /// from the bag. Wired to the encounter controller, so a chest opened off
  /// the gathering loot window leaves that window too.
  void Function(ItemId id, int opened)? onChestsOpened;

  InventoryController({
    required InventoryData inventoryData,
    required BuffData buffState,
    required InventoryService inventoryService,
    required PotionSystem potionSystem,
    required ExplorationSystem explorationSystem,
    required PlayerData playerState,
    required WorldData worldState,
    required Duration Function() exploreInterval,
    BirdsNestSystem? birdsNestSystem,
  }) : _birdsNestSystem = birdsNestSystem,
       _exploreInterval = exploreInterval,
       _inventoryData = inventoryData,
       _buffState = buffState,
       _inventoryService = inventoryService,
       _potionSystem = potionSystem,
       _explorationSystem = explorationSystem,
       _playerState = playerState,
       _worldState = worldState;

  // inventory data is mutated by other domains (encounter drops, crafting,
  // equipment). those controllers are wired to call this in GameSessionFactory
  void refresh() {
    notifyListeners();
  }

  List<ObjectStack> getObjectStackList() {
    return _inventoryService.getObjectStackList(_inventoryData);
  }

  /// Whether [id] has ever come into the bag, whether or not it's still
  /// there.
  bool hasObtained(ItemId id) => _inventoryData.obtained.containsKey(id);

  /// The rarities [id] has come into the bag at, or null when it never
  /// has. Empty for one with no rarity of its own, or had before rarities
  /// were kept.
  Set<Rarity>? obtainedRarities(ItemId id) => _inventoryData.obtained[id];

  /// Whether the bag holds a piece of gear that is new for the gear tile
  /// [tile], or for any tile when null — worn yet or not.
  bool hasNewGear({String? tile}) {
    if (_inventoryData.newGear.isEmpty) return false;
    return _inventoryData.equipment.any((item) {
      return [
        for (final t in InventoryData.gearTilesFor(item))
          if (tile == null || t == tile) t,
      ].any(
        (t) =>
            _inventoryData.newGear.contains(InventoryData.newGearKey(t, item)),
      );
    });
  }

  /// Whether [item] is flagged new on the gear tile [tile]: it came in at a
  /// rarity never held before and the tile's picker has not been opened
  /// since.
  bool isNewGear(String tile, EquipmentItem item) =>
      _inventoryData.newGear.contains(InventoryData.newGearKey(tile, item));

  /// Opening a gear tile's picker: its indicator is seen.
  void markGearSeen(String tile) {
    _inventoryData.clearNewGear(tile);
    notifyListeners();
  }

  int getItemCount(ItemId id) {
    return _inventoryService.getItemCount(_inventoryData, id);
  }

  // dev/testing helper: force a stack to a specific count
  void devSetItemCount(ItemId id, int count) {
    _inventoryService.setItemCount(_inventoryData, id, count);
    notifyListeners();
  }

  int getEquipmentCount(EquipmentItem item) {
    return _inventoryService.getEquipmentCount(_inventoryData, item);
  }

  // dev/testing helper: force the equipment stack matching this item's
  // identity to a specific count
  void devSetEquipmentCount(EquipmentItem item, int count) {
    _inventoryService.setEquipmentCount(_inventoryData, item, count);
    notifyListeners();
  }

  // dev/testing helper: force the quality of the whole equipment stack
  // matching this item's identity. returns the stack it landed on, which is
  // a different instance when the new quality merged it into an existing one
  EquipmentItem? devSetEquipmentQuality(EquipmentItem item, Rarity quality) {
    final stack = _inventoryService.setEquipmentQuality(
      _inventoryData,
      item,
      quality,
    );
    if (stack != null) notifyListeners();
    return stack;
  }

  ItemDefinition? getItemDefinition(ItemId id) {
    return id.definition;
  }

  /// Whether [id] is a potion at all — true for something drinkable in
  /// principle, whether or not the player is holding one.
  bool isDrinkable(ItemId id) => _potionSystem.isDrinkable(id);

  /// Drinks one [id] out of the inventory, putting its buff up. False when
  /// [id] is not a potion or there is none left to drink.
  bool drinkPotion(ItemId id) {
    final drank = _potionSystem.drink(id, _inventoryData, _buffState);
    if (drank) notifyListeners();
    return drank;
  }

  /// Whether [id] is something the player can use from the bag: a scouting
  /// map, in principle, whether or not they are holding one.
  bool isUsable(ItemId id) => ScoutingMaps.isMap(id);

  /// Whether [id] is a bird's nest, opened from the bag like a chest.
  bool isOpenable(ItemId id) =>
      _birdsNestSystem != null && BirdsNestSystem.isNest(id);

  /// Opens up to [max] of [id] (all held when null) and returns the haul.
  List<ChestLoot> openNests(ItemId id, {int? max}) {
    final before = getItemCount(id);
    final loot =
        _birdsNestSystem?.open(id, _inventoryData, max: max) ?? const [];
    final opened = before - getItemCount(id);
    if (opened > 0) onChestsOpened?.call(id, opened);
    if (loot.isNotEmpty) notifyListeners();
    return loot;
  }

  /// What scouting map [id] would add if used now: its duration of its
  /// zone's rates; null when [id] is not a map.
  ({Duration duration, int finds})? scoutingPreview(ItemId id) =>
      _explorationSystem.previewScoutingMap(id: id, worldState: _worldState);

  /// Uses one [id] from the bag. For a scouting map that discovers its
  /// zone's entities and returns what turned up; null when [id] is not a map,
  /// there is none left, or its zone has nothing to find (the map is kept).
  ScoutingResult? useItem(ItemId id) {
    final result = _explorationSystem.useScoutingMap(
      id: id,
      playerState: _playerState,
      worldState: _worldState,
      inventory: _inventoryData,
      exploreInterval: _exploreInterval(),
    );
    if (result == null) return null;
    notifyListeners();
    onZoneScouted?.call();
    return result;
  }

  List<ItemId> getFoodItems() {
    return _inventoryService.getFoodItemsSortedByHealing(_inventoryData);
  }

  // unique equipment instances in the inventory (unequipped)
  List<EquipmentItem> getEquipmentList() {
    return List.unmodifiable(_inventoryData.equipment);
  }

  List<EquipmentItem> getSlotItemList(ArmorSlots slot) {
    return _inventoryService.getEquipmentForSlot(slot, _inventoryData);
  }

  List<EquipmentItem> getSlotItemListForSkill(
    ArmorSlots slot,
    SkillId skillId,
  ) {
    return _inventoryService.getEquipmentForSlotAndSkill(
      slot,
      _inventoryData,
      skillId,
    );
  }
}

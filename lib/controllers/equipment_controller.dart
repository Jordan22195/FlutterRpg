import 'package:flutter/foundation.dart';
import '../catalogs/item_sets/item_sets.dart';
import '../catalogs/items/items.dart';
import '../data/equipment_data.dart';
import '../data/gear_set.dart';
import '../data/inventory_data.dart';
import '../data/player_data.dart';
import '../data/skill_data.dart';
import '../services/equipment_service.dart';
import '../services/player_data_service.dart';
import '../services/skill_service.dart';
import '../systems/equipment_system.dart';

class EquipmentController extends ChangeNotifier {
  // data
  final PlayerData _playerState;
  final InventoryData _inventoryState;

  // services
  final EquipmentService _equipmentService;
  final PlayerDataService _playerDataService;
  final SkillService _skillService;

  // systems
  final EquipmentSystem _equipmentSystem;

  EquipmentController({
    required PlayerData playerState,
    required InventoryData inventoryState,
    required EquipmentService equipmentService,
    required PlayerDataService playerDataService,
    required SkillService skillService,
    required EquipmentSystem equipmentSystem,
  }) : _playerState = playerState,
       _inventoryState = inventoryState,
       _equipmentService = equipmentService,
       _playerDataService = playerDataService,
       _skillService = skillService,
       _equipmentSystem = equipmentSystem;

  /// The levels the player has earned, which is what a piece's requirement
  /// is measured against — deliberately not [getStatTotals], so gear cannot
  /// count its own bonus toward its own requirement.
  Map<SkillId, int> get _skillLevels => {
    for (final entry in _playerState.skillData.entries)
      entry.key: _skillService.getLevel(entry.value),
  };

  /// What [item] asks of the player before it can be worn, or null when it
  /// asks nothing. For showing the gate in the UI; [canEquip] applies it.
  ({SkillId skill, int level})? requirementFor(EquipmentItem item) =>
      _equipmentService.requirementFor(item);

  /// Whether the player is skilled enough to wear [item] right now.
  bool canEquip(EquipmentItem item) =>
      _equipmentService.meetsRequirement(item, _skillLevels);

  /// The piece [item] would replace if worn; null when that place is empty.
  EquipmentItem? counterpartFor(EquipmentItem item) =>
      _equipmentService.counterpartFor(item, _playerState.equipmentData);

  /// Whether [item] is the very piece being worn.
  bool isEquipped(EquipmentItem item) =>
      _equipmentService.isEquipped(item, _playerState.equipmentData);

  EquipmentItem? getItemInSlot(ArmorSlots slot) {
    return _equipmentService.getItemInSlot(slot, _playerState.equipmentData);
  }

  /// Combined effective bonuses from all equipped armor, weapons, and tools.
  Map<SkillId, int> getStatTotals() {
    return _equipmentService.getStatTotals(_playerState.equipmentData);
  }

  /// How many pieces of each set are worn, for every set with one on.
  Map<ItemSetId, int> wornSetPieces() =>
      _equipmentService.wornSetPieces(_playerState.equipmentData);

  /// The ids of every armour and weapon piece worn.
  Set<ItemId> wornItemIds() => {
    for (final item in _playerState.equipmentData.armorEquipment.values)
      if (item != null) item.id,
  };

  /// Every stat the player has, split by where it comes from: levels earned,
  /// gear worn, potions drunk, and the stance. The total is the number the
  /// game itself plays by, not a re-added sum, so the readout cannot drift
  /// from the stats being used.
  ({
    Map<SkillId, int> skills,
    Map<SkillId, int> gear,
    Map<SkillId, int> buffs,
    Map<SkillId, int> stance,
    Map<SkillId, int> total,
  })
  getStatBreakdown() => _playerDataService.getStatBreakdown(_playerState);

  /// The player's combat level with what they are wearing — the number a
  /// creature's level is read against.
  int getCombatLevel() => _playerDataService.combatLevel(_playerState);

  /// [toSlot] picks between the slots the item accepts, for gear with more
  /// than one home (rings); without it the first empty one wins. False when
  /// the piece asks for a level the player has not earned.
  bool equipItem(EquipmentItem item, {ArmorSlots? toSlot}) {
    final equipped = _equipmentSystem.equipItem(
      item,
      _playerState.equipmentData,
      _inventoryState,
      skillLevels: _skillLevels,
      toSlot: toSlot,
    );
    notifyListeners();
    return equipped;
  }

  // the tool equipped for a gathering skill
  EquipmentItem? getToolForSkill(SkillId skill) {
    return _equipmentService.getToolForSkill(skill, _playerState.equipmentData);
  }

  /// False when the tool asks for a level the player has not earned.
  bool equipToolForSkill(SkillId skill, EquipmentItem item) {
    final equipped = _equipmentSystem.equipTool(
      skill,
      item,
      _playerState.equipmentData,
      _inventoryState,
      skillLevels: _skillLevels,
    );
    notifyListeners();
    return equipped;
  }

  // the equipped weapon; combat entities use this as their 'tool'
  EquipmentItem? getEquipedWeapon() {
    return getItemInSlot(ArmorSlots.WEAPON_2H) ??
        getItemInSlot(ArmorSlots.WEAPON_1H);
  }

  void setEquipedFood(ItemId itemId) {
    _equipmentService.setEquipedFood(itemId, _playerState.equipmentData);
    notifyListeners();
  }

  void unequipSlot(ArmorSlots slot) {
    _equipmentSystem.unequipSlot(
      slot,
      _playerState.equipmentData,
      _inventoryState,
    );
    notifyListeners();
  }

  void unequipToolForSkill(SkillId skill) {
    _equipmentSystem.unequipTool(
      skill,
      _playerState.equipmentData,
      _inventoryState,
    );
    notifyListeners();
  }

  List<GearSet> get gearSets =>
      List.unmodifiable(_playerState.equipmentData.gearSets);

  bool get canSaveGearSet =>
      _playerState.equipmentData.gearSets.length < EquipmentService.maxGearSets;

  /// Whether the set at [index] is exactly what is worn right now.
  bool isWearingGearSet(int index) => _equipmentService.isWearingGearSet(
    _playerState.equipmentData.gearSets[index],
    _playerState.equipmentData,
  );

  String defaultGearSetName() =>
      _equipmentService.defaultGearSetName(_playerState.equipmentData);

  /// Saves what is worn as a new set; null when the list is full.
  GearSet? saveGearSet({String? name, required bool includeTools}) {
    final set = _equipmentService.saveGearSet(
      _playerState.equipmentData,
      name: name,
      includeTools: includeTools,
    );
    notifyListeners();
    return set;
  }

  /// Replaces the set at [index] with what is worn now.
  void overwriteGearSet(int index, {required bool includeTools}) {
    _equipmentService.overwriteGearSet(
      index,
      _playerState.equipmentData,
      includeTools: includeTools,
    );
    notifyListeners();
  }

  void renameGearSet(int index, String name) {
    _equipmentService.renameGearSet(index, name, _playerState.equipmentData);
    notifyListeners();
  }

  void deleteGearSet(int index) {
    _equipmentService.deleteGearSet(index, _playerState.equipmentData);
    notifyListeners();
  }

  /// Changes into the set at [index]. Returns the pieces it had to leave
  /// out — see [EquipmentSystem.applyGearSet].
  List<GearSetSkip> swapToGearSet(int index) {
    final sets = _playerState.equipmentData.gearSets;
    if (index < 0 || index >= sets.length) return const [];
    final skipped = _equipmentSystem.applyGearSet(
      sets[index],
      _playerState.equipmentData,
      _inventoryState,
      skillLevels: _skillLevels,
    );
    notifyListeners();
    return skipped;
  }
}

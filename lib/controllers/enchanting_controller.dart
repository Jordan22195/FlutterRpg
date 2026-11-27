import 'package:flutter/foundation.dart';

import '../catalogs/enchantments/enchantments.dart';
import '../catalogs/entities/entities.dart';
import '../catalogs/items/items.dart';
import '../data/ObjectStack.dart';
import '../data/bound_action.dart';
import '../data/action_result.dart';
import '../data/inventory_data.dart';
import '../data/offline_progress_data.dart';
import '../data/player_data.dart';
import '../data/skill_data.dart';
import '../services/inventory_service.dart';
import '../services/offline_progress_service.dart';
import '../services/player_data_service.dart';
import '../systems/enchanting_system.dart';
import 'action_timing_controller.dart';

/// What one press of the bench's action button does.
enum EnchantRepeat {
  /// One action, then the bench stops.
  single,

  /// Re-rolls the same piece over and over: each enchant lands on the piece
  /// the last one made, until the player stops or the materials run out.
  /// Disenchanting destroys its piece, so there it works the stack instead.
  auto,

  /// Works through the selected stack a piece at a time, stopping after its
  /// last piece.
  stack,
}

class EnchantingController extends ChangeNotifier {
  /// Pseudo recipe id for the disenchant action in the recipe picker.
  static const String disenchantRecipeId = 'disenchant';

  // controllers
  final ActionTimingController _actionTimingController;

  // data
  final PlayerData _playerState;
  final InventoryData _inventoryState;
  final OfflineProgressData _offlineProgressData;

  // catalogs
  final EnchantmentCatalog _enchantmentCatalog;

  // services
  final InventoryService _inventoryService;
  final PlayerDataService _playerDataService;
  final OfflineProgressService _offlineProgressService;

  // systems
  final EnchantingSystem _enchantingSystem;

  // session selection: which action (enchant tier or disenchant) and
  // which inventory stack it targets
  String _selectedRecipeId = '';
  String _selectedTargetInstanceId = '';

  // identity of the stack the running action started on; enchanting can
  // hand the selected instanceId to a *different* (enchanted) stack, and
  // the loop must not silently continue onto it
  String _runningTargetStackKey = '';

  // what a press does: one action (the default), re-roll one piece, or
  // work the stack. session-only, like the selection
  EnchantRepeat _repeat = EnchantRepeat.single;

  // the session grid's entry for the piece auto is re-rolling, so each new
  // roll replaces the last rather than reading as another piece made
  EquipmentItem? _rerollSessionEntry;

  // results of the current bench session (materials gained, items
  // enchanted), shown in the screen's results grid. session-only
  final InventoryData _sessionResults = InventoryData(itemMap: {});

  EnchantingController({
    required ActionTimingController actionTimingController,
    required PlayerData playerState,
    required InventoryData inventoryState,
    required EnchantmentCatalog enchantmentCatalog,
    required InventoryService inventoryService,
    required EnchantingSystem enchantingSystem,
    required PlayerDataService playerDataService,
    required OfflineProgressData offlineProgressData,
    required OfflineProgressService offlineProgressService,
  }) : _actionTimingController = actionTimingController,
       _offlineProgressData = offlineProgressData,
       _offlineProgressService = offlineProgressService,
       _playerState = playerState,
       _inventoryState = inventoryState,
       _enchantmentCatalog = enchantmentCatalog,
       _inventoryService = inventoryService,
       _playerDataService = playerDataService,
       _enchantingSystem = enchantingSystem;

  /// Material items shown in the bench header, in tier order.
  static const List<ItemId> materials = [
    ItemId.ENCHANTING_DUST,
    ItemId.ENCHANTING_ESSENCE,
    ItemId.ENCHANTING_RUNE,
    ItemId.ENCHANTING_PRISM,
    ItemId.SOUL_SHARD,
  ];

  int materialCount(ItemId id) {
    return _inventoryService.getItemCount(_inventoryState, id);
  }

  /// Everything the bench can work on: what the player is wearing first,
  /// then the inventory's stacks. Worn gear is enchanted in place, so it
  /// leads the picker rather than having to be taken off first.
  List<EquipmentItem> equipmentList() {
    return List.unmodifiable(
      _enchantingSystem.benchTargets(_playerState, _inventoryState),
    );
  }

  /// Whether [item] is on the player rather than in the inventory, so the
  /// picker can say so.
  bool isEquipped(EquipmentItem item) {
    return _enchantingSystem.isEquipped(_playerState, item.instanceId);
  }

  List<EnchantRecipe> recipes() => _enchantmentCatalog.recipes;

  // ---- selection (selecting only selects; Action starts the work) ----

  String get selectedRecipeId => _selectedRecipeId;

  bool get disenchantSelected => _selectedRecipeId == disenchantRecipeId;

  EnchantRecipe? get selectedRecipe =>
      _enchantmentCatalog.recipeById(_selectedRecipeId);

  EquipmentItem? get selectedTarget {
    return _enchantingSystem.findTarget(
      _playerState,
      _inventoryState,
      _selectedTargetInstanceId,
    );
  }

  void selectRecipe(String recipeId) {
    _selectedRecipeId = recipeId;
    notifyListeners();
  }

  void selectTarget(EquipmentItem item) {
    _selectedTargetInstanceId = item.instanceId;
    notifyListeners();
  }

  /// What a press of the action button does; see [EnchantRepeat].
  EnchantRepeat get repeat => _repeat;

  /// Switches what a press does. Takes effect as the next action lands, so
  /// a running bench switched to single finishes the action under way and
  /// stops.
  void setRepeat(EnchantRepeat value) {
    if (_repeat == value) return;
    _repeat = value;
    notifyListeners();
  }

  bool recipeAvailable(EnchantRecipe recipe) {
    return _enchantingSystem.recipeRequirementsMet(
      recipe,
      _playerState,
      _inventoryState,
    );
  }

  ObjectStack<ItemId>? previewDisenchant(EquipmentItem item) {
    return _enchantingSystem.previewDisenchant(item, _playerState);
  }

  // ---- session results ----

  List<ObjectStack> sessionResults() {
    return _inventoryService.getObjectStackList(_sessionResults);
  }

  List<EquipmentItem> sessionEquipment() {
    return List.unmodifiable(_sessionResults.equipment);
  }

  /// The piece the latest enchant produced this session, as it rolled; null
  /// until the bench has enchanted something.
  EquipmentItem? get lastEnchanted => _lastEnchanted;
  EquipmentItem? _lastEnchanted;

  // called when the player navigates to view an entity. if the bench
  // action is not running the session is over, so its results clear
  void onEntityViewChanged() {
    if (!_actionTimingController.isRunningAction(doEnchantingAction)) {
      _inventoryService.clearItems(_sessionResults);
      _lastEnchanted = null;
      notifyListeners();
    }
  }

  // whether the current selection could perform at least one action
  bool selectionReady() {
    final target = selectedTarget;
    if (target == null) return false;
    if (disenchantSelected) return true;
    final recipe = selectedRecipe;
    return recipe != null && recipeAvailable(recipe);
  }

  // ---- the periodic action ----

  // starts the bench when the action button is pressed: one action on
  // single, a loop on auto and stack
  void startEnchantingAction() {
    startEnchantingActionFor(_selectedRecipeId, _selectedTargetInstanceId);
  }

  /// Starts the bench on [recipeId] against [targetInstanceId] directly.
  /// The selection lives only on this controller, so a resume has to put it
  /// back before it can start anything. Returns true when the action is
  /// running when this returns.
  bool startEnchantingActionFor(String recipeId, String targetInstanceId) {
    _selectedRecipeId = recipeId;
    _selectedTargetInstanceId = targetInstanceId;
    if (!selectionReady()) return false;

    // already running this bench's action: let it continue
    if (_actionTimingController.isRunningAction(doEnchantingAction)) {
      return true;
    }

    _actionTimingController.stop();

    _runningTargetStackKey = selectedTarget?.stackKey ?? '';
    _rerollSessionEntry = null;

    // the bench offers no stance and shows no picker, so one carried in
    // from an encounter starts fast here
    _playerDataService.resetStanceToFast(_playerState);

    _actionTimingController.bindOnFireFunction(
      doEnchantingAction,
      activityIconId: EntityId.ENCHANTING_BENCH,
      activityCount: () => selectedTarget?.count ?? 0,
      // bench work is done by hand, so it runs at the default interval
      actionSkill: SkillId.ENCHANTING,
      boundAction: BoundAction.enchant(
        recipeId: recipeId,
        targetInstanceId: targetInstanceId,
      ),
    );

    _actionTimingController.start();
    return true;
  }

  /// Whether enchanting is the action running — what the bench's action
  /// button reads to show the action as running. There is one bench, so
  /// running anywhere is running here.
  bool isEnchanting() =>
      _actionTimingController.isRunningAction(doEnchantingAction);

  /// How far the bench is through its current action, 0..1 — zero unless
  /// enchanting is the action running.
  double enchantProgress() {
    if (!_actionTimingController.isRunningAction(doEnchantingAction))
      return 0.0;
    return _actionTimingController.actionProgress;
  }

  /// The interval the bench's timer fills over: live while enchanting, and
  /// what starting here would cost otherwise.
  Duration enchantInterval() {
    if (_actionTimingController.isRunningAction(doEnchantingAction)) {
      return _actionTimingController.getCurrentActionDuration();
    }
    return _actionTimingController.idleActionDurationFor(SkillId.ENCHANTING);
  }

  // function bound to the action button. each action disenchants or
  // enchants ONE item. on auto and stack it executes periodically: a live
  // fire is one action, and an offline settle hands over a whole stretch as
  // one fire of [count], which the bench works through an action at a time.
  // on single, the one action lands and the bench stops, however long a
  // stretch the fire covers
  void doEnchantingAction(
    int count, {
    bool offline = false,
    DateTime? at,
    Duration? span,
  }) {
    if (_repeat != EnchantRepeat.single) {
      for (var i = 0; i < count; i++) {
        if (!_enchantOne(at: at)) break;
      }
    } else {
      if (count > 0) _enchantOne(at: at);
      _actionTimingController.stop();
    }
    notifyListeners();
  }

  /// One item off the selected stack. False once the loop has stopped, so a
  /// batch ends where its stack or its materials did.
  bool _enchantOne({DateTime? at}) {
    final target = selectedTarget;
    if (target == null || target.stackKey != _runningTargetStackKey) {
      _actionTimingController.stop();
      return false;
    }

    // what this action produced, reported when the timing system is
    // settling time away and ignored otherwise
    final EncounterActionResult result;

    if (disenchantSelected) {
      result = _enchantingSystem.disenchant(
        target.instanceId,
        _playerState,
        _inventoryState,
        at: at,
      );
      _inventoryService.addItems(_sessionResults, result.items);
    } else {
      final recipe = selectedRecipe;
      result = recipe == null
          ? EncounterActionResult()
          : _enchantingSystem.enchant(
              recipe.id,
              target.instanceId,
              _playerState,
              _inventoryState,
              at: at,
            );
      if (result.equipment.isEmpty) {
        _actionTimingController.stop();
        return false;
      }
      final made = result.equipment.first;
      _lastEnchanted = made.copy();
      if (_repeat == EnchantRepeat.auto) {
        // the piece just made is the next one rolled: the session grid shows
        // its latest roll, and the bench follows it
        _replaceRerollSessionEntry(made);
        _followEnchantedPiece(made, recipe!.id);
      } else {
        // session grid gets its own copy: sharing one object between two
        // inventories would double-count when stacks merge
        _inventoryService.addEquipment(_sessionResults, made.copy());
      }
    }

    _offlineProgressService.record(_offlineProgressData, result);

    // stop when the stack ran out, the next action can't be afforded, or
    // (working a stack) the selection now points at the piece just enchanted
    // (the last of its stack, or a worn piece enchanted in place): the next
    // fire would only hit the guard above, so stopping now saves an empty
    // timer fill. auto has already moved the selection onto that piece
    if (!selectionReady() ||
        selectedTarget?.stackKey != _runningTargetStackKey) {
      _actionTimingController.stop();
      return false;
    }
    return true;
  }

  /// Swaps the session grid's entry for the piece being re-rolled for its
  /// newest roll.
  void _replaceRerollSessionEntry(EquipmentItem made) {
    final previous = _rerollSessionEntry;
    if (previous != null) {
      for (final stack in _sessionResults.equipment) {
        if (stack.canStackWith(previous)) {
          _inventoryService.takeOneEquipment(_sessionResults, stack.instanceId);
          break;
        }
      }
    }
    final entry = made.copy();
    _inventoryService.addEquipment(_sessionResults, entry);
    _rerollSessionEntry = entry;
  }

  /// Points the selection, the stack-key guard and the saved action at the
  /// piece [made] just became. Worn gear keeps its instance; a piece back in
  /// the bag may have merged into a stack of identical rolls, so it is found
  /// by what it now is rather than by the object the enchant returned.
  void _followEnchantedPiece(EquipmentItem made, String recipeId) {
    var instanceId = made.instanceId;
    if (!_enchantingSystem.isEquipped(_playerState, instanceId)) {
      for (final stack in _inventoryState.equipment) {
        if (stack.canStackWith(made)) {
          instanceId = stack.instanceId;
          break;
        }
      }
    }
    _selectedTargetInstanceId = instanceId;
    _runningTargetStackKey = made.stackKey;
    _actionTimingController.retargetBoundAction(
      BoundAction.enchant(recipeId: recipeId, targetInstanceId: instanceId),
    );
  }
}

import 'package:flutter/foundation.dart';
import 'package:rpg/catalogs/enchantments/enchantments.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/recipes/recipes.dart';
import 'package:rpg/controllers/action_timing_controller.dart';
import 'package:rpg/data/inventory_data.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/data/ObjectStack.dart';
import 'package:rpg/services/crafting_service.dart';
import '../services/inventory_service.dart';
import '../services/player_data_service.dart';
import 'package:rpg/catalogs/items/items.dart';
import '../systems/crafting_system.dart';
import '../systems/firemaking_system.dart';
import '../data/bound_action.dart';
import '../data/offline_progress_data.dart';
import '../services/offline_progress_service.dart';
import '../data/player_data.dart';
import '../data/crafting_state.dart';
import '../data/recipe_details.dart';
import '../data/world_data.dart';
import '../data/buff_data.dart';

class CraftingController extends ChangeNotifier {
  // controllers
  final ActionTimingController _actionTimingController;

  // data
  final PlayerData _playerState;
  final InventoryData _inventoryState;
  final CraftingState _craftingState;
  final WorldData _worldState;
  final BuffData _buffState;
  final OfflineProgressData _offlineProgressData;

  // catalogs
  final RecipeCatalog _recipeCatalog;

  //services
  final InventoryService _inventoryService;
  final CraftingService _craftingService;
  final PlayerDataService _playerDataService;
  final OfflineProgressService _offlineProgressService;

  // systems
  final CraftingSystem _craftingSystem;
  final FiremakingSystem _firemakingSystem;

  CraftingController({
    required ActionTimingController actionTimingController,
    required InventoryData inventoryData,
    required InventoryService inventoryService,
    required CraftingSystem craftingSystem,
    required FiremakingSystem firemakingSystem,
    required WorldData worldState,
    required BuffData buffState,
    required CraftingService craftingService,
    required CraftingState craftingState,
    required PlayerData playerState,
    required RecipeCatalog reciepeCatalog,
    required PlayerDataService playerDataService,
    required OfflineProgressData offlineProgressData,
    required OfflineProgressService offlineProgressService,
  }) : _actionTimingController = actionTimingController,
       _playerDataService = playerDataService,
       _offlineProgressData = offlineProgressData,
       _offlineProgressService = offlineProgressService,
       _firemakingSystem = firemakingSystem,
       _inventoryState = inventoryData,
       _inventoryService = inventoryService,
       _craftingSystem = craftingSystem,
       _worldState = worldState,
       _craftingService = craftingService,
       _playerState = playerState,
       _recipeCatalog = reciepeCatalog,
       _craftingState = craftingState,
       _buffState = buffState;

  int getItemCountInPlayerInventory(ItemId itemId) {
    return _inventoryService.getItemCount(_inventoryState, itemId);
  }

  // the selection the viewed station holds for [skill]. a station offering
  // several skills keeps one selection per skill.
  //
  // a saved selection the catalog no longer ships under this skill - a
  // recipe that was retired, or moved to another skill (the gold bases went
  // from jewelcrafting to blacksmithing) - reads as nothing selected, rather
  // than as the empty stand-in recipeById hands back, which has no output
  String selectedRecipeIdFor(SkillId skill) {
    final id =
        _craftingState.selectedRecipeByEntity[_playerState
            .currentEntityViewId]?[skill] ??
        "";
    if (id.isEmpty || !_recipeCatalog.hasRecipe(id)) return "";
    final recipe = _recipeCatalog.recipeById(id);
    return recipe.skill == skill ? id : "";
  }

  /// How many fires a zone may hold at once for the player's Firemaking.
  int fireCap() => _craftingSystem.fireCap(_playerState);

  /// The Firemaking level the next fire opens at, or null at the top.
  int? nextFireCapLevel() => FireSlots.nextCapLevel(
    _playerDataService.getSkillLevel(SkillId.FIREMAKING, _playerState),
  );

  // the selection belonging to the crafting entity the player is viewing,
  // for that station's own skill
  String get selectedRecipeId =>
      selectedRecipeIdFor(getCraftingEntitySkillId());

  String get activeRecipeId {
    final id = _craftingState.activeRecipeId;
    return _recipeCatalog.hasRecipe(id) ? id : "";
  }

  CraftingRecipe getRecipe(String recipeId) {
    return _recipeCatalog.recipeById(recipeId);
  }

  // recipes for the crafting entity the player is viewing
  List<CraftingRecipe> availableRecipes() {
    return availableRecipesFor(getCraftingEntitySkillId());
  }

  List<CraftingRecipe> availableRecipesFor(SkillId skill) {
    if (skill == SkillId.NULL) {
      return _recipeCatalog.recipes;
    }
    return _recipeCatalog.recipesForSkill(skill);
  }

  /// Every ingredient, against the skills with a recipe that takes it, in
  /// skill order. Built once: the catalog is fixed for the session. The
  /// enchanting bench's tiers count too: they are recipes of their own
  /// catalog, and what they eat (dust, essence, ...) is a material all the
  /// same.
  late final Map<ItemId, List<SkillId>> _skillsByInput = () {
    final sets = <ItemId, Set<SkillId>>{};
    for (final recipe in _recipeCatalog.recipes) {
      for (final input in recipe.inputs.keys) {
        (sets[input] ??= <SkillId>{}).add(recipe.skill);
      }
    }
    for (final recipe in EnchantmentCatalog().recipes) {
      for (final input in recipe.inputs.keys) {
        (sets[input] ??= <SkillId>{}).add(SkillId.ENCHANTING);
      }
    }
    return {
      for (final e in sets.entries)
        e.key: e.value.toList()..sort((a, b) => a.index.compareTo(b.index)),
    };
  }();

  /// The skills that craft with [item] — what a drop table tags a material
  /// with, so the player can see what it is for. Empty when no recipe
  /// takes it.
  List<SkillId> skillsUsing(ItemId item) =>
      _skillsByInput[item] ?? const <SkillId>[];

  /// The recipes that take [item] as an input, lowest level first: an
  /// item's "Used in" list.
  List<CraftingRecipe> recipesUsing(ItemId item) => [
    for (final r in _recipeCatalog.recipes)
      if (r.inputs.containsKey(item)) r,
  ]..sort((a, b) => a.levelRequirement.compareTo(b.levelRequirement));

  /// The recipes whose output can be [item], lowest level first: an item's
  /// "Made from" list.
  List<CraftingRecipe> recipesMaking(ItemId item) => [
    for (final r in _recipeCatalog.recipes)
      if (r.output.any((e) => e.id == item)) r,
  ]..sort((a, b) => a.levelRequirement.compareTo(b.levelRequirement));

  /// True when the station on screen is the one the crafting session
  /// belongs to. Keyed on the zone as well as the id: the same firepit id
  /// stands in several zones, and only the one being worked owns the
  /// session's output and progress.
  bool _isViewingSessionStation() {
    return _craftingState.craftingEntityId ==
            _playerState.currentEntityViewId &&
        _craftingState.craftingZoneId == _playerState.currentZoneViewId;
  }

  // items crafted during the current crafting session. stations that are
  // not the session's station show an empty list
  List<ObjectStack> craftedItems() {
    if (!_isViewingSessionStation()) {
      return [];
    }
    return _inventoryService.getObjectStackList(_craftingState.craftedItems);
  }

  // unique equipment crafted during the current session (with quality)
  List<EquipmentItem> craftedEquipment() {
    if (!_isViewingSessionStation()) {
      return [];
    }
    return List.unmodifiable(_craftingState.craftedItems.equipment);
  }

  /// True when the crafting loop is running at the station on screen. A
  /// craft running at a different bench is not this screen's.
  bool _isCraftingHere() {
    return _isViewingSessionStation() &&
        _actionTimingController.isRunningAction(doCraftingAction);
  }

  /// Whether the station on screen is the one crafting right now — what its
  /// action button reads to show the action as running.
  bool isCraftingHere() => _isCraftingHere();

  /// How far this station is through its current craft, 0..1 — zero unless
  /// the craft running is this station's.
  double craftProgress() {
    if (!_isCraftingHere()) return 0.0;
    return _actionTimingController.actionProgress;
  }

  /// The interval the station's timer fills over: live while it is the one
  /// working, and what starting a craft here would cost otherwise.
  Duration craftInterval() {
    if (_isCraftingHere()) {
      return _actionTimingController.getCurrentActionDuration();
    }
    // crafting is done by hand, so nothing equipped sets the pace
    return _actionTimingController.idleActionDurationFor(null);
  }

  // called when the player navigates to view an entity. if no crafting
  // action is running the previous session is over, so its crafted items
  // are cleared; a still-running session keeps them
  void onEntityViewChanged() {
    if (!_actionTimingController.isRunningAction(doCraftingAction)) {
      _inventoryService.clearItems(_craftingState.craftedItems);
      notifyListeners();
    }
  }

  // function bound to action button. executes periodically. [count] is how
  // many crafts the tick is settling at once - one during normal play, and
  // however many the player was away for when the loop is catching up on
  // offline progress.
  void doCraftingAction(
    int count, {
    bool offline = false,
    DateTime? at,
    Duration? span,
  }) {
    final result = _craftingSystem.craftActiveRecipe(
      _craftingState,
      _playerState,
      _inventoryState,
      _buffState,
      _worldState,
      craftCount: count,
      offline: offline,
      at: at,
    );
    // a no-op unless the timing system is settling time away
    _offlineProgressService.record(_offlineProgressData, result);
    // a cook tick that lit the fire stopped there rather than running the
    // whole stretch it was given, so a settle charges it one interval and
    // cuts the rest around the fire it lit
    if (result.handedOff) {
      _offlineProgressService.recordEarlyStop(_offlineProgressData);
    }
    if (!_craftingSystem.recipeRequirementsMet(
      _craftingState.activeRecipeId,
      _playerState,
      _inventoryState,
      _craftingState,
      at: at,
    )) {
      _actionTimingController.stop();
    }
    notifyListeners();
  }

  void selectRecipe(String recipeId) {
    // selections are stored per crafting entity, then per skill. the skill
    // comes from the recipe, so callers never have to pass it.
    final recipe = _recipeCatalog.recipeById(recipeId);
    final skill = recipe.skill;
    (_craftingState.selectedRecipeByEntity[_playerState.currentEntityViewId] ??=
            {})[skill] =
        recipeId;

    // player can view a recipe while crafting another
    // active recipe is what is being crafted.
    // selected recipe is what is being viewed

    // recipe becomes selected when tapped in the screen
    // recipe becomes active when action button is pressed

    notifyListeners();
  }

  // todo move this logic to the enoucnter system
  // fires a single time when action button is pressed
  // binds doEncounterAction to the periodic loop
  void startCraftingAction() {
    final selected = selectedRecipeId;
    if (selected.isEmpty) {
      return;
    }
    startCraftingActionFor(selected, _playerState.currentEntityViewId);
  }

  // starts crafting [recipeId] at [stationEntityId] directly (used by the
  // craft button via startCraftingAction and by the action queue).
  // returns true when the action is running when this returns
  bool startCraftingActionFor(String recipeId, EntityId stationEntityId) {
    // same recipe with its action already running: let it continue.
    // (a stopped action on the same recipe falls through and restarts)
    if (recipeId == _craftingState.activeRecipeId &&
        _actionTimingController.isRunningAction(doCraftingAction)) {
      return true;
    }

    // starting a crafting action on a new selection.
    // stop the timing controller.
    _actionTimingController.stop();

    // crafting a new recipe starts a new session: crafted items shown in
    // the crafting screen belong to the previous session. a different
    // station, the same station in a different zone, or simply a different
    // recipe at the same station is a new session, so the previous one's
    // output is cleared
    if (_craftingState.craftingEntityId != stationEntityId ||
        _craftingState.craftingZoneId != _playerState.currentZoneId ||
        _craftingState.activeRecipeId != recipeId) {
      _inventoryService.clearItems(_craftingState.craftedItems);
      _craftingState.craftingEntityId = stationEntityId;
      _craftingState.craftingZoneId = _playerState.currentZoneId;
      // the clear above is a state change on its own: notify now rather
      // than relying on the first tick's notify, which leaves the old
      // session's items on screen until a craft actually fires
      notifyListeners();
    }

    _craftingService.setActiveRecipe(recipeId, _craftingState, _recipeCatalog);

    // check action conditions are met
    if (!_craftingSystem.recipeRequirementsMet(
      _craftingState.activeRecipeId,
      _playerState,
      _inventoryState,
      _craftingState,
    )) {
      return false;
    }

    // bench work offers no stance, and this screen has no picker to put one
    // back, so a stance carried in from an encounter starts fast here
    _playerDataService.resetStanceToFast(_playerState);

    // bind Encounter action to action timing controller.
    // icon is the crafting station; the badge counts how many more
    // crafts the inventory can support.
    _actionTimingController.bindOnFireFunction(
      doCraftingAction,
      activityIconId: stationEntityId,
      activityCount: () =>
          getMaxNumberCraftsForRecipe(_craftingState.activeRecipeId),
      // crafting is done at the station by hand: nothing is equipped to
      // set the pace, so it runs at the default interval
      actionSkill: null,
      boundAction: BoundAction.craft(
        zoneId: _craftingState.craftingZoneId,
        entityId: stationEntityId,
        recipeId: recipeId,
      ),
    );

    // start action timing
    _actionTimingController.start();
    return true;
  }

  /// Everything the info tab shows for [recipeId] — xp, materials against
  /// the inventory on hand, and the craft's odds.
  RecipeDetails recipeDetails(String recipeId) {
    return _craftingSystem.buildRecipeDetails(
      _playerState,
      _inventoryState,
      recipeId,
    );
  }

  /// The chance one cook of [recipeId] burns at the player's current level,
  /// or null for a recipe that cannot burn (anything but cooking).
  double? burnChance(String recipeId) {
    final recipe = getRecipe(recipeId);
    if (recipe.skill != SkillId.COOKING ||
        !recipe.output.any((e) => e.id == ItemId.BURNT_FOOD)) {
      return null;
    }
    for (final o in recipeDetails(recipeId).outcomes) {
      if (o.itemId == ItemId.BURNT_FOOD) return o.chance;
    }
    return null;
  }

  /// Crafts an hour of [recipeId] at the rate the bench is working at, boost
  /// included, the way the fight screens quote theirs. 0 with no interval.
  double craftsPerHour(String recipeId) {
    final skill = _craftingSystem
        .buildRecipeDetails(_playerState, _inventoryState, recipeId)
        .skill;
    final seconds =
        _actionTimingController.boostedActionDurationFor(skill).inMicroseconds /
        1e6;
    return seconds <= 0 ? 0 : 3600 / seconds;
  }

  int getMaxNumberCraftsForRecipe(String recipeId) {
    return _craftingSystem.craftableCount(recipeId, _inventoryState);
  }

  /// Whether the player's level in the recipe's skill meets its requirement.
  /// A recipe that fails this can never be crafted, so the picker locks it.
  bool meetsRecipeLevelRequirement(String recipeId) {
    return _craftingSystem.checkRecipeLevelRequirement(recipeId, _playerState);
  }

  /// Whether the inventory holds enough of every input for a single craft.
  /// Unlike the level requirement this is a temporary shortfall, so the
  /// recipe stays selectable and is only flagged.
  bool hasMaterialsForRecipe(String recipeId) {
    return getMaxNumberCraftsForRecipe(recipeId) > 0;
  }

  /// The crafting station the player is looking at.
  EntityId get stationEntityId => _playerState.currentEntityViewId;

  SkillId getCraftingEntitySkillId() {
    final entityId = _playerState.currentEntityViewId;
    final def = entityId.definition;
    if (def is CraftingEntityDefinition) {
      return def.craftingSkill;
    }
    return SkillId.NULL;
  }

  String skillName() {
    return getCraftingEntitySkillId().name;
  }

  String entityIconAsset() {
    return _playerState.currentEntityViewId.definition.iconAsset;
  }

  // ---- firepits ----

  /// The fire burning in the firepit being viewed, or null when it is cold.
  /// The fire burning in the firepit being viewed — in the viewed zone, so
  /// a firepit read from a zone away shows its own fire rather than the one
  /// burning in the same pit back home.
  FireItem? activeFire() {
    return _firemakingSystem.activeFire(
      _playerState.currentEntityViewId,
      _playerState.currentZoneViewId,
      _buffState,
    );
  }

  /// Whether the viewed firepit's fire can cook on it.
  bool canCook() => activeFire()?.canCook ?? false;

  /// The cookfire the viewed firepit has picked to cook over, or null when
  /// its fire selection is empty or cannot cook.
  CraftingRecipe? cookFireRecipe() => _craftingSystem.cookFireRecipeAt(
    _playerState.currentEntityViewId,
    _craftingState,
  );

  /// Whether a cook at the viewed firepit could light its selected cookfire
  /// right now: the level is met and the logs are on hand.
  bool canRelight() => _craftingSystem.canRelight(
    _playerState.currentEntityViewId,
    _craftingState,
    _playerState,
    _inventoryState,
  );

  /// Puts out the viewed firepit's fire. A cooking action running on it stops
  /// on its next tick, when its requirements re-check fails.
  ///
  /// You have to be standing there. A firepit read from a zone away is
  /// something you are looking at, not something you can reach into — and
  /// with the zones apart, the pit in hand is not the pit on screen.
  void putOutFire() {
    if (_playerState.currentZoneViewId != _playerState.currentZoneId) return;
    _firemakingSystem.extinguish(
      _playerState.currentEntityViewId,
      _playerState.currentZoneId,
      _buffState,
    );
    notifyListeners();
  }
}

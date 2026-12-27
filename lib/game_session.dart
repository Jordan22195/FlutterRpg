import 'package:flutter/widgets.dart';
import 'package:rpg/catalogs/recipes/recipes.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/catalogs/enchantments/enchantments.dart';
import 'package:rpg/controllers/action_queue_controller.dart';
import 'package:rpg/controllers/action_timing_controller.dart';
import 'package:rpg/controllers/buff_controller.dart';
import 'package:rpg/controllers/crafting_controller.dart';
import 'package:rpg/controllers/enchanting_controller.dart';
import 'package:rpg/services/enchanting_service.dart';
import 'package:rpg/systems/enchanting_system.dart';
import 'package:rpg/systems/offline_progress_system.dart';
import 'package:rpg/systems/offline_report_probe.dart';
import 'package:rpg/systems/activity_history_system.dart';
import 'package:rpg/services/activity_history_service.dart';
import 'package:rpg/controllers/activity_history_controller.dart';
import 'package:rpg/controllers/level_up_controller.dart';
import 'package:rpg/data/skill_unlocks.dart';
import 'package:rpg/data/activity_history_data.dart';
import 'package:rpg/controllers/encounter_controller.dart';
import 'package:rpg/controllers/equipment_controller.dart';
import 'package:rpg/controllers/inventory_controller.dart';
import 'package:rpg/controllers/player_data_controller.dart';
import 'package:rpg/data/buff_data.dart';
import 'package:rpg/data/crafting_state.dart';
import 'package:rpg/data/dungeon_run.dart';
import 'package:rpg/data/encounter_data.dart';
import 'package:rpg/controllers/dungeon_controller.dart';
import 'package:rpg/systems/dungeon_system.dart';
import 'package:rpg/data/equipment_data.dart';
import 'package:rpg/data/offline_progress_data.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/services/offline_progress_service.dart';
import 'package:rpg/services/buff_service.dart';
import 'package:rpg/services/combat_auto_eat_service.dart';
import 'package:rpg/services/entity_screen_router_service.dart';
import 'package:rpg/services/crafting_service.dart';
import 'package:rpg/services/dungeon_service.dart';
import 'package:rpg/services/encounter_service.dart';
import 'package:rpg/services/equipment_service.dart';
import 'package:rpg/services/inventory_service.dart';
import 'package:rpg/services/player_data_service.dart';
import 'package:rpg/services/shop_service.dart';
import 'package:rpg/services/node_service.dart';
import 'package:rpg/services/path_discovery_service.dart';
import 'package:rpg/controllers/shop_controller.dart';
import 'package:rpg/controllers/world_controller.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/data/world_data.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/data/player_data.dart';
import 'package:rpg/data/combat_tuning.dart';
import 'package:rpg/services/skill_service.dart';
import 'package:rpg/services/weighted_drop_table_service.dart';
import 'package:rpg/services/exploration_service.dart';
import 'package:rpg/systems/crafting_system.dart';
import 'package:rpg/systems/firemaking_system.dart';
import 'package:rpg/systems/potion_system.dart';
import 'package:rpg/systems/birds_nest_system.dart';
import 'package:rpg/systems/hidden_cache_system.dart';
import 'package:rpg/systems/encounter_system.dart';
import 'package:rpg/systems/exploration_system.dart';
import 'package:rpg/systems/equipment_system.dart';

import 'data/bound_action.dart';
import 'data/debug_settings.dart';
import 'data/dungeon_progress_data.dart';
import 'data/inventory_data.dart';
import 'data/ui_state.dart';
import 'data/time_stats_data.dart';
import 'package:rpg/controllers/time_stats_controller.dart';
import 'package:rpg/services/time_stats_service.dart';
import 'package:rpg/systems/time_stats_system.dart';
import 'package:rpg/controllers/potion_controller.dart';
import 'package:rpg/controllers/settings_controller.dart';

class SaveGameData {
  final String slotId;
  final String contentPackId;
  final int saveVersion;
  final int contentPackVersion;
  final PlayerData playerData;
  final InventoryData inventoryData;
  final WorldData worldData;
  final CraftingState craftingState;
  final EncounterData encounterData;
  final DungeonRun dungeonRun;
  final DungeonProgressData dungeonProgress;
  final UiState uiState;
  final ActionTimingData actionTimingData;
  final DebugSettings debugSettings;

  /// Where the save's time went - see [TimeStatsData].
  final TimeStatsData timeStats;

  /// What the save has done, one entry per run of an action - see
  /// [ActivityHistoryData].
  final ActivityHistoryData activityHistory;

  SaveGameData({
    required this.slotId,
    required this.contentPackId,
    required this.saveVersion,
    required this.contentPackVersion,
    required this.playerData,
    required this.inventoryData,
    required this.worldData,
    required this.craftingState,
    required this.encounterData,
    DungeonRun? dungeonRun,
    DungeonProgressData? dungeonProgress,
    UiState? uiState,
    ActionTimingData? actionTimingData,
    DebugSettings? debugSettings,
    TimeStatsData? timeStats,
    ActivityHistoryData? activityHistory,
  }) : timeStats = timeStats ?? TimeStatsData.fresh(),
       activityHistory = activityHistory ?? ActivityHistoryData(),
       dungeonRun = dungeonRun ?? DungeonRun(),
       dungeonProgress = dungeonProgress ?? DungeonProgressData(),
       uiState = uiState ?? UiState(),
       actionTimingData = actionTimingData ?? ActionTimingData(),
       debugSettings = debugSettings ?? DebugSettings();

  Map<String, dynamic> toJson() {
    return {
      'slotId': slotId,
      'contentPackId': contentPackId,
      'saveVersion': saveVersion,
      'contentPackVersion': contentPackVersion,
      'playerData': playerData.toJson(),
      'inventoryData': inventoryData.toJson(),
      'worldData': worldData.toJson(),
      'craftingState': craftingState.toJson(),
      'encounterData': encounterData.toJson(),
      'dungeonRun': dungeonRun.toJson(),
      'dungeonProgress': dungeonProgress.toJson(),
      'uiState': uiState.toJson(),
      'actionTimingData': actionTimingData.toJson(),
      'debugSettings': debugSettings.toJson(),
      'timeStats': timeStats.toJson(),
      'activityHistory': activityHistory.toJson(),
    };
  }

  factory SaveGameData.fromJson(Map<String, dynamic> json) {
    if (json['slotId'] is! String || (json['slotId'] as String).isEmpty) {
      throw FormatException('SaveGameData.slotId is missing or invalid.');
    }
    if (json['contentPackId'] is! String ||
        (json['contentPackId'] as String).isEmpty) {
      throw FormatException(
        'SaveGameData.contentPackId is missing or invalid.',
      );
    }
    if (json['saveVersion'] is! int) {
      throw FormatException('SaveGameData.saveVersion is missing or invalid.');
    }
    if (json['contentPackVersion'] is! int) {
      throw FormatException(
        'SaveGameData.contentPackVersion is missing or invalid.',
      );
    }
    if (json['playerData'] is! Map<String, dynamic>) {
      throw FormatException('SaveGameData.playerData is missing or invalid.');
    }
    if (json['inventoryData'] is! Map<String, dynamic>) {
      throw FormatException(
        'SaveGameData.inventoryData is missing or invalid.',
      );
    }
    if (json['worldData'] is! Map<String, dynamic>) {
      throw FormatException('SaveGameData.worldData is missing or invalid.');
    }
    if (json['craftingState'] is! Map<String, dynamic>) {
      throw FormatException(
        'SaveGameData.craftingState is missing or invalid.',
      );
    }
    if (json['encounterData'] is! Map<String, dynamic>) {
      throw FormatException(
        'SaveGameData.encounterData is missing or invalid.',
      );
    }

    return SaveGameData(
      slotId: json['slotId'] as String,
      contentPackId: json['contentPackId'] as String,
      saveVersion: json['saveVersion'] as int,
      contentPackVersion: json['contentPackVersion'] as int,
      playerData: PlayerData.fromJson(
        json['playerData'] as Map<String, dynamic>,
      ),
      inventoryData: InventoryData.fromJson(
        json['inventoryData'] as Map<String, dynamic>,
      ),
      worldData: WorldData.fromJson(json['worldData'] as Map<String, dynamic>),
      craftingState: CraftingState.fromJson(
        json['craftingState'] as Map<String, dynamic>,
      ),
      encounterData: EncounterData.fromJson(
        json['encounterData'] as Map<String, dynamic>,
      ),
      // optional: saves from before dungeons have no run; default to an
      // inactive one
      dungeonRun: json['dungeonRun'] is Map<String, dynamic>
          ? DungeonRun.fromJson(json['dungeonRun'] as Map<String, dynamic>)
          : DungeonRun(),
      // optional: saves from before floors became permanent have none;
      // default to nothing unlocked and no key paid
      dungeonProgress: json['dungeonProgress'] is Map<String, dynamic>
          ? DungeonProgressData.fromJson(
              json['dungeonProgress'] as Map<String, dynamic>,
            )
          : DungeonProgressData(),
      // optional: saves from before screen restore have no ui state;
      // default to opening on the map tab
      uiState: json['uiState'] is Map<String, dynamic>
          ? UiState.fromJson(json['uiState'] as Map<String, dynamic>)
          : UiState(),
      // optional: saves from before the action loop was persisted have no
      // timing state; default to an idle loop
      actionTimingData: json['actionTimingData'] is Map<String, dynamic>
          ? ActionTimingData.fromJson(
              json['actionTimingData'] as Map<String, dynamic>,
            )
          : ActionTimingData(),
      // optional: saves from before the settings screen have no debug
      // settings; default to everything off
      debugSettings: json['debugSettings'] is Map<String, dynamic>
          ? DebugSettings.fromJson(
              json['debugSettings'] as Map<String, dynamic>,
            )
          : DebugSettings(),
      // optional: a save from before time stats, or with an unreadable
      // block, starts its clock now as a new save would
      timeStats: TimeStatsData.tryFromJson(json['timeStats']),
      // optional: a save from before the activity log starts an empty one
      activityHistory: ActivityHistoryData.fromJson(json['activityHistory']),
    );
  }
}

/// The content pack a save was created against.
///
/// Item, entity, zone and dungeon definitions now hang off their id enums, so
/// there is nothing to bundle for them. What remains are the two catalogs
/// still keyed by `String` id — recipes and enchantments, whose ids are
/// written into save data — plus the pack identity that `SaveGameData`
/// records.
class GameCatalogBundle {
  final String id;
  final int version;
  final RecipeCatalog recipeCatalog;
  final EnchantmentCatalog enchantmentCatalog;

  GameCatalogBundle({
    required this.id,
    required this.version,
    required this.recipeCatalog,
    required this.enchantmentCatalog,
  });
}

class GameSessionFactory {
  /// The tools every new save starts with in the inventory (unequipped).
  static const List<ItemId> starterTools = [
    ItemId.STONE_AXE,
    ItemId.STONE_PICKAXE,
    ItemId.SIMPLE_FISHING_ROD,
  ];

  GameCatalogBundle catalog1() {
    return GameCatalogBundle(
      id: "1",
      version: 1,
      recipeCatalog: RecipeCatalog(),
      enchantmentCatalog: EnchantmentCatalog(),
    );
  }

  // builds a fresh save for first runs, new save slots, or when the
  // stored save cannot be parsed. the app passes [starterTools] so the
  // player begins with [GameSessionFactory.starterTools] in the bag; tests
  // that use a new game as a blank fixture leave it off.
  SaveGameData newGame(
    GameCatalogBundle catalogs, {
    String slotId = 'slot_1',
    bool starterTools = false,
  }) {
    final zones = <ZoneId, Zone>{};
    for (final zoneId in ZoneId.values) {
      if (zoneId == ZoneId.NULL) continue;
      final def = zoneId.definition;
      zones[zoneId] = Zone(
        id: zoneId,
        name: def.name,
        permanentEntities: def.permanentEntities
            .map((id) => id.build())
            .toList(),
        discoveredEntities: [],
      );
    }

    // hitpoints starts at level 10; all other skills start at level 1
    final skillData = {
      for (final s in SkillId.values) s: SkillData(name: s.name, xp: 0),
    };
    final hpSkill = skillData[SkillId.HITPOINTS]!;
    hpSkill.xp = hpSkill.xpTable[10];

    // a new player starts with a basic axe, pickaxe and rod in the bag
    final inventory = InventoryData(itemMap: {});
    for (final id
        in starterTools ? GameSessionFactory.starterTools : const <ItemId>[]) {
      final tool = id.build() as EquipmentItem;
      inventory.equipment.add(tool);
      inventory.recordObtained(tool.id, tool.quality);
    }

    return SaveGameData(
      slotId: slotId,
      contentPackId: catalogs.id,
      saveVersion: 1,
      contentPackVersion: catalogs.version,
      playerData: PlayerData(
        currentZoneId: ZoneId.TUTORIAL_FARM,
        currentEntityViewId: EntityId.NULL,
        buffData: BuffData(),
        skillData: skillData,
        equipmentData: EquipmentData(),
        // a new player starts at full health
        hitpoints: 10 * hitpointsPerStatPoint,
        // matches max stamina at stamina level 1 (10 per level)
        stamina: 10,
      ),
      inventoryData: inventory,
      worldData: WorldData(zones: zones),
      craftingState: CraftingState(),
      encounterData: EncounterData(),
    );
  }

  GameSession create({
    required SaveGameData save,
    required GameCatalogBundle catalogs,
    required TickerProvider vsync,
  }) {
    // migration: saves created before a skill was added have no entry for
    // it. PlayerDataService.applyXp silently drops xp for a missing skill,
    // so backfill before anything can award any
    for (final skillId in SkillId.values) {
      save.playerData.skillData.putIfAbsent(
        skillId,
        () => SkillData(name: skillId.name, xp: 0),
      );
    }

    // migration: saves created before a zone was added have no entry for
    // it in world data; build the missing zones from their definitions
    for (final zoneId in ZoneId.values) {
      if (zoneId == ZoneId.NULL) continue;
      if (save.worldData.zones.containsKey(zoneId)) continue;
      final def = zoneId.definition;
      save.worldData.zones[zoneId] = Zone(
        id: zoneId,
        name: def.name,
        permanentEntities: def.permanentEntities
            .map((id) => id.build())
            .toList(),
        discoveredEntities: [],
      );
    }

    // migration: fires used to be a second entity standing next to the
    // firepit. they are zone buffs owned by the firepit now, so any campfire
    // entity left in a save is dropped. Zone.fromJson already skips the ones
    // whose entity id no longer parses; this catches any that do.
    const retiredFireEntityNames = {'BASIC_CAMPIRE', 'OAK_CAMPFIRE'};
    for (final zone in save.worldData.zones.values) {
      zone.discoveredEntities.removeWhere(
        (e) => retiredFireEntityNames.contains(e.id.name),
      );
    }

    // migration: recipe selections were one per station before a station
    // could offer more than one skill. file each under the skill its recipe
    // trains, which needs the catalog the data layer has no reference to.
    for (final entry in save.craftingState.legacySelections.entries) {
      final skill = catalogs.recipeCatalog.recipeById(entry.value).skill;
      if (skill == SkillId.NULL) continue;
      (save.craftingState.selectedRecipeByEntity[entry.key] ??= {})[skill] =
          entry.value;
    }
    save.craftingState.legacySelections.clear();

    // migration: permanent entities added to a zone definition after the
    // save serialized that zone are synced in on load
    // (Zone.fromJson already restored the shops, with their shelves; the
    // rest are built here, and the whole list is kept in definition order)
    for (final zone in save.worldData.zones.values) {
      final def = zone.id.definition;
      final existing = [...zone.permanentEntities];
      zone.permanentEntities
        ..clear()
        ..addAll([
          for (final entityId in def.permanentEntities)
            existing.firstWhere(
              (e) => e.id == entityId,
              orElse: () => entityId.build(),
            ),
          ...existing.where((e) => !def.permanentEntities.contains(e.id)),
        ]);
    }

    // save repair: an entity must not be both permanent and discovered.
    // (entities discovered before they were promoted to permanent are
    // duplicated in older saves.) the permanent entry wins; the
    // discovered duplicate - the one carrying a discovery count - is
    // dropped. also collapses accidental duplicates within each list
    for (final zone in save.worldData.zones.values) {
      final permanentIds = <EntityId>{};
      zone.permanentEntities.retainWhere((e) => permanentIds.add(e.id));

      final discoveredIds = <EntityId>{};
      zone.discoveredEntities.retainWhere(
        (e) => !permanentIds.contains(e.id) && discoveredIds.add(e.id),
      );
    }

    // migration: equipment used to be stored as stackable counts in the
    // item map; convert those counts into unique equipment instances
    final legacyEquipmentIds = save.inventoryData.itemMap.keys
        .where((id) => id.definition is EquipmentItemDefinition)
        .toList();
    for (final id in legacyEquipmentIds) {
      final count = save.inventoryData.itemMap.remove(id) ?? 0;
      if (count <= 0) continue;
      final item = id.build();
      if (item is EquipmentItem) {
        item.count = count;
        save.inventoryData.equipment.add(item);
      }
    }

    // migration: merge identical equipment into stacks (saves from before
    // stacking stored each piece as its own entry)
    final loadedEquipment = save.inventoryData.equipment.toList();
    save.inventoryData.equipment.clear();
    for (final item in loadedEquipment) {
      var merged = false;
      for (final stack in save.inventoryData.equipment) {
        if (stack.canStackWith(item)) {
          stack.count += item.count;
          merged = true;
          break;
        }
      }
      if (!merged) {
        save.inventoryData.equipment.add(item);
      }
    }

    // the obtained log: whatever the save holds was obtained, at the
    // rarity it holds it at, so a save from before the log was kept starts
    // with its bag and its worn gear already collected. a union, so later
    // loads add nothing new
    final inventory = save.inventoryData;
    final equipped = save.playerData.equipmentData;
    inventory.itemMap.keys.forEach(inventory.recordObtained);
    for (final piece in [
      ...inventory.equipment,
      ...equipped.armorEquipment.values.nonNulls,
      ...equipped.equipedTools.values.nonNulls,
    ]) {
      inventory.recordObtained(piece.id, piece.quality);
    }

    // a save written during the 200ms respawn window restores the flag
    // with no respawn pending; clear it so the ui isn't stuck spinning
    save.encounterData.respawning = false;

    // the encounter's entity is the zone's own instance in play, but the two
    // are saved apart and load as two objects. rejoin them, or the relaunch
    // resume - which matches by instance - reads the zone's as a new
    // encounter and clears the drops the session had gathered
    final bound = save.actionTimingData.boundAction;
    final fighting = save.encounterData.entity;
    if (bound != null &&
        bound.kind == BoundActionKind.ENCOUNTER &&
        fighting != null) {
      final zone = save.worldData.zones[bound.zoneId];
      final placed = zone == null
          ? null
          : [
              ...zone.permanentEntities,
              ...zone.discoveredEntities,
            ].whereType<EncounterEntity>().where((e) => e.id == fighting.id);
      if (placed != null && placed.isNotEmpty) {
        save.encounterData.entity = placed.first;
      }
    }

    // migration: hitpoints has a level-10 floor; saves created before the
    // floor existed get bumped up (and healed to the new minimum max hp)
    final hpSkill = save.playerData.skillData[SkillId.HITPOINTS];
    if (hpSkill != null && hpSkill.xp < hpSkill.xpTable[10]) {
      hpSkill.xp = hpSkill.xpTable[10];
      final floor = 10 * hitpointsPerStatPoint;
      if (save.playerData.hitpoints < floor) {
        save.playerData.hitpoints = floor;
      }
    }

    // session-scoped data: offline progress is recalculated on resume, so
    // the report it collects never has to survive a save
    final offlineProgressData = OfflineProgressData();

    // services
    final buffService = BuffService();
    final craftingService = CraftingService();
    final encounterService = EncounterService();
    final equipmentService = EquipmentService();
    final inventoryService = InventoryService();
    final skillService = SkillService(debugSettings: save.debugSettings);
    final weightedDropTableService = WeightedDropTableService();
    final explorationService = ExplorationService(
      inventoryService: inventoryService,
    );
    ActionTimingService actionTimingService = ActionTimingService();
    final playerDataService = PlayerDataService(
      buffService: buffService,
      equpmentService: equipmentService,
      skillService: skillService,
    );
    final entityScreenRouterService = EntityScreenRouterService();
    final enchantingService = EnchantingService();
    final enchantmentCatalog = EnchantmentCatalog();
    final shopService = ShopService(inventoryService: inventoryService);
    final offlineProgressService = OfflineProgressService(inventoryService);
    final combatAutoEatService = CombatAutoEatService(
      inventoryService: inventoryService,
      playerDataService: playerDataService,
    );

    // systems
    final firemakingSystem = FiremakingSystem(buffService: buffService);
    final birdsNestSystem = BirdsNestSystem(
      inventoryService: inventoryService,
      dropTableService: weightedDropTableService,
    );
    final potionSystem = PotionSystem(
      buffService: buffService,
      inventoryService: inventoryService,
    );
    final craftingSystem = CraftingSystem(
      playerState: save.playerData,
      inventoryData: save.inventoryData,
      craftingState: save.craftingState,
      worldState: save.worldData,
      recipeCatalog: catalogs.recipeCatalog,
      playerDataService: playerDataService,
      craftingService: craftingService,
      inventoryService: inventoryService,
      weightedDropTableService: weightedDropTableService,
      firemakingSystem: firemakingSystem,
    );
    // one node service for both: exploring finds and raises a zone's
    // nodes, and farming draws on them
    final nodeService = NodeService(encounterService: encounterService);
    final encounterSystem = EncounterSystem(
      encounterService: encounterService,
      explorationService: explorationService,
      playerDataService: playerDataService,
      dropTableService: weightedDropTableService,
      inventoryService: inventoryService,
      autoEatService: combatAutoEatService,
      nodeService: nodeService,
    );
    final explorationSystem = ExplorationSystem(
      explorationService: explorationService,
      playerDataService: playerDataService,
      dropTableService: weightedDropTableService,
      inventoryService: inventoryService,
      nodeService: nodeService,
      encounterService: encounterService,
    );

    // migration: a save from before exploration nodes may hold paths it had
    // turned up and not opened. A road opens the moment its target falls
    // now, so each is opened as it loads.
    for (final zone in save.worldData.zones.values) {
      for (final to in [...zone.pendingPaths]) {
        save.worldData.discoverRoad(zone.id, to);
      }
      zone.pendingPaths.clear();
    }

    // migration: a save from before roads were discovered keeps every zone
    // the old level gates had opened — the roads to each zone its
    // Exploration level reached count as found — so the update hides only
    // what lies beyond. see PathDiscoveryService.migrateRoads
    if (save.worldData.needsRoadMigration) {
      PathDiscoveryService.migrateRoads(
        save.worldData,
        explorationLevel: explorationSystem.explorationLevel(save.playerData),
        currentZone: save.playerData.currentZoneId,
      );
    }

    // migration: a save from before dungeon keys opened its dungeons on
    // exploration. A dungeon it could already enter keeps its key: one
    // with any run or clear on record, or whose zone was explored to the
    // old gate. see design/EXPLORATION_NODES.md §6, "Dungeon key"
    if (save.worldData.needsDungeonKeyMigration) {
      final progress = save.dungeonProgress;
      for (final zone in save.worldData.zones.values) {
        if (zone.id.definition.dungeonKey == null) continue;
        final entered = zone.permanentEntities
            .whereType<DungeonEntity>()
            .map((e) => e.dungeonId)
            .any(
              (d) =>
                  (progress.runs[d]?.isNotEmpty ?? false) ||
                  (progress.cleared[d]?.isNotEmpty ?? false),
            );
        if (entered ||
            NodeService.zonePercent(zone) >= NodeService.legacyDungeonPercent) {
          save.worldData.dungeonKeys.add(zone.id);
        }
      }
      save.worldData.needsDungeonKeyMigration = false;
    }

    // migration: a save from before dungeon kills were recorded as seen
    // knows the monsters of every floor it has cleared
    for (final MapEntry(key: dungeon, value: floors)
        in save.dungeonProgress.runs.entries) {
      final entries = dungeon.definition.entries;
      for (final floor in floors.keys) {
        if (floor >= entries.length) continue;
        for (final ref in entries[floor].entities) {
          save.worldData.seenEntities.add(ref.entityId);
        }
      }
    }

    final equipmentSystem = EquipmentSystem(
      inventoryService: inventoryService,
      equipmentService: equipmentService,
    );
    final enchantingSystem = EnchantingSystem(
      enchantingService: enchantingService,
      inventoryService: inventoryService,
      playerDataService: playerDataService,
      equipmentService: equipmentService,
      enchantmentCatalog: enchantmentCatalog,
    );
    final dungeonSystem = DungeonSystem(
      inventoryService: inventoryService,
      playerDataService: playerDataService,
      dropTableService: weightedDropTableService,
    );
    // migration: a dungeon run carries the floors it was built with; any
    // the definition has changed since are rebuilt from it
    dungeonSystem.reconcileRun(save.dungeonRun);
    final dungeonService = DungeonService();
    final timeStatsService = TimeStatsService();
    // the save's activity log: told of every action result through the
    // offline progress service every action already reports to, of every
    // potion drunk, and of the active time the stats clock and the offline
    // settle charge
    final activityHistoryService = ActivityHistoryService();
    final activityHistorySystem = ActivityHistorySystem(
      service: activityHistoryService,
      data: save.activityHistory,
      player: save.playerData,
      timing: save.actionTimingData,
      dungeonRun: save.dungeonRun,
      offlineProgressData: offlineProgressData,
    );
    offlineProgressService.observer = activityHistorySystem;
    potionSystem.onDrink = activityHistorySystem.onPotionDrunk;
    encounterSystem.onEat = (food, count) {
      activityHistorySystem.onFoodEaten(food, count);
      offlineProgressService.recordFood(offlineProgressData, food, count);
    };
    ActionTimingSystem actionSpeedSystem = ActionTimingSystem(
      actionTimingService: actionTimingService,
      playerDataService: playerDataService,
      equipmentService: equipmentService,
    );
    final offlineProgressSystem = OfflineProgressSystem(
      actionTimingService: actionTimingService,
      actionTimingSystem: actionSpeedSystem,
      playerDataService: playerDataService,
      skillService: skillService,
      buffService: buffService,
      offlineProgressService: offlineProgressService,
      offlineProgressData: offlineProgressData,
      potionSystem: potionSystem,
      inventoryData: save.inventoryData,
      timeStatsService: timeStatsService,
      timeStatsData: save.timeStats,
      activityHistory: activityHistorySystem,
    );

    //controllers
    ActionTimingController actionTimingController = ActionTimingController(
      vsync: vsync,
      actionTimingService: actionTimingService,
      playerState: save.playerData,
      actionSpeedSystem: actionSpeedSystem,
      offlineProgressSystem: offlineProgressSystem,
      actionTimingState: save.actionTimingData,
      offlineProgressData: offlineProgressData,
      offlineProgressService: offlineProgressService,
    );
    final playerDataController = PlayerDataController(
      playerData: save.playerData,
      playerDataService: playerDataService,
      actionTimingController: actionTimingController,
    );
    final inventoryController = InventoryController(
      inventoryData: save.inventoryData,
      buffState: save.playerData.buffData,
      inventoryService: inventoryService,
      potionSystem: potionSystem,
      explorationSystem: explorationSystem,
      playerState: save.playerData,
      worldState: save.worldData,
      exploreInterval: () =>
          actionSpeedSystem.intervalFor(SkillId.EXPLORATION, save.playerData),
      birdsNestSystem: birdsNestSystem,
    );
    final potionController = PotionController(
      playerState: save.playerData,
      inventoryData: save.inventoryData,
      actionTimingState: save.actionTimingData,
      potionSystem: potionSystem,
      buffService: buffService,
      inventoryService: inventoryService,
    );
    final encounterController = EncounterController(
      playerData: save.playerData,
      encounterState: save.encounterData,
      dungeonRun: save.dungeonRun,
      dungeonService: dungeonService,
      encounterService: encounterService,
      worldState: save.worldData,
      explorationService: explorationService,
      actionTimingController: actionTimingController,
      dropTableService: weightedDropTableService,
      playerDataService: playerDataService,
      inventoryState: save.inventoryData,
      inventoryService: inventoryService,
      encounterSystem: encounterSystem,
      dungeonSystem: dungeonSystem,
      dungeonProgress: save.dungeonProgress,
      offlineProgressData: offlineProgressData,
      offlineProgressService: offlineProgressService,
    );
    final buffController = BuffController(
      playerState: save.playerData,
      buffService: buffService,
      actionTimingState: save.actionTimingData,
      offlineProgressSystem: offlineProgressSystem,
      potionSystem: potionSystem,
      inventoryData: save.inventoryData,
      // the tick drinking a potion changes the bag, and the potions screen
      // and inventory both have to follow it
      onAutoDrink: potionController.refresh,
    );
    final craftingController = CraftingController(
      actionTimingController: actionTimingController,
      inventoryData: save.inventoryData,
      inventoryService: inventoryService,
      craftingSystem: craftingSystem,
      firemakingSystem: firemakingSystem,
      worldState: save.worldData,
      buffState: save.playerData.buffData,
      craftingService: craftingService,
      craftingState: save.craftingState,
      playerState: save.playerData,
      reciepeCatalog: catalogs.recipeCatalog,
      playerDataService: playerDataService,
      offlineProgressData: offlineProgressData,
      offlineProgressService: offlineProgressService,
    );
    final equipmentController = EquipmentController(
      playerState: save.playerData,
      inventoryState: save.inventoryData,
      equipmentService: equipmentService,
      playerDataService: playerDataService,
      skillService: skillService,
      equipmentSystem: equipmentSystem,
    );
    final enchantingController = EnchantingController(
      actionTimingController: actionTimingController,
      playerState: save.playerData,
      inventoryState: save.inventoryData,
      enchantmentCatalog: enchantmentCatalog,
      inventoryService: inventoryService,
      enchantingSystem: enchantingSystem,
      playerDataService: playerDataService,
      offlineProgressData: offlineProgressData,
      offlineProgressService: offlineProgressService,
    );
    final worldController = WorldController(
      worldState: save.worldData,
      explorationService: explorationService,
      playerState: save.playerData,
      inventoryState: save.inventoryData,
      entityScreenRouterService: entityScreenRouterService,
      playerDataService: playerDataService,
      encounterSystem: encounterSystem,
      explorationSystem: explorationSystem,
      actionTimingController: actionTimingController,
      encounterController: encounterController,
      craftingController: craftingController,
      enchantingController: enchantingController,
      offlineProgressData: offlineProgressData,
      offlineProgressService: offlineProgressService,
      hiddenCacheSystem: HiddenCacheSystem(
        explorationService: explorationService,
        payout: birdsNestSystem,
      ),
    );
    final dungeonController = DungeonController(
      dungeonRun: save.dungeonRun,
      dungeonProgress: save.dungeonProgress,
      encounterController: encounterController,
      playerState: save.playerData,
      inventoryState: save.inventoryData,
      dungeonSystem: dungeonSystem,
      dungeonService: dungeonService,
      inventoryService: inventoryService,
    );
    final shopController = ShopController(
      playerState: save.playerData,
      worldState: save.worldData,
      inventoryState: save.inventoryData,
      explorationService: explorationService,
      inventoryService: inventoryService,
      shopService: shopService,
    );
    final actionQueueController = ActionQueueController(
      actionTimingController: actionTimingController,
      encounterController: encounterController,
      craftingController: craftingController,
      worldController: worldController,
      playerState: save.playerData,
      worldState: save.worldData,
      explorationService: explorationService,
      recipeCatalog: catalogs.recipeCatalog,
    );

    // encounter, crafting, and equipment actions mutate inventory data;
    // forward their change notifications so inventory listeners rebuild
    encounterController.addListener(inventoryController.refresh);
    craftingController.addListener(inventoryController.refresh);
    equipmentController.addListener(inventoryController.refresh);
    enchantingController.addListener(inventoryController.refresh);
    shopController.addListener(inventoryController.refresh);
    // dungeon combat mutates inventory (drops, key consumption, food)
    dungeonController.addListener(inventoryController.refresh);
    // explore finds land in the player inventory as well as the zone list
    worldController.addListener(inventoryController.refresh);
    inventoryController.onZoneScouted = worldController.refresh;
    inventoryController.onChestsOpened = encounterController.consumeSessionDrop;

    // encounter actions mutate world data (entity counts, removals);
    // forward so world listeners (explore screen) rebuild
    encounterController.addListener(worldController.refresh);

    // those same actions award skill xp on player data, and equipping
    // changes stat totals; forward so skill readouts (skills grid, skill
    // detail screen, status bars) rebuild as the xp lands
    encounterController.addListener(playerDataController.refresh);
    craftingController.addListener(playerDataController.refresh);
    // firemaking changes the buff list as it crafts, so the buff row must
    // not wait for the next expiry tick to show it
    craftingController.addListener(buffController.refresh);
    // drinking a potion does the same thing from the inventory side, and a
    // buff row that lags a second behind the tap reads as a missed tap
    inventoryController.addListener(buffController.refresh);
    // a potion's stat bonus lands the moment it is drunk, so the skill
    // readouts have to follow it too
    inventoryController.addListener(playerDataController.refresh);
    // toggling auto-drink can drink one on the spot, and the tick's drinks
    // land here; the inventory fans out to the buff row and the readouts.
    // never the other way round: the buff controller is already told about
    // every inventory change, and listening back would loop
    potionController.addListener(inventoryController.refresh);
    enchantingController.addListener(playerDataController.refresh);
    dungeonController.addListener(playerDataController.refresh);
    equipmentController.addListener(playerDataController.refresh);

    // the action timing loop notifies every frame while running; the
    // encounter controller uses it to drive enemy attacks. dungeon cards
    // run through that same encounter loop, so there is nothing extra here
    actionTimingController.addListener(encounterController.onActionTimingFrame);
    // and the world controller watches the same signal for a trip being
    // displaced by something else taking the loop, so an abandoned walk
    // is let go of
    actionTimingController.addListener(worldController.onActionTimingFrame);
    // starting anything that is not a dungeon floor walks away from the one
    // that was running, and a floor walked away from goes back to the top.
    // the bind is the choke point every activity passes through - exploring,
    // crafting, enchanting and travelling never touch the encounter paths
    actionTimingController.onBoundActionChanged = (bound) {
      if (bound?.kind == BoundActionKind.DUNGEON_SLOT) return;
      encounterController.releaseDungeonFloor();
    };

    // a floor that laps or resets is rebuilt under the dungeon list, which
    // only redraws when its own controller says so
    encounterController.onDungeonFloorChanged = dungeonController.refresh;

    // the pause on a cleared floor runs out inside the loop's own frame, so
    // the next floor starts on the frame that would have moved it on
    actionTimingController.onHoldExpired =
        encounterController.finishIntermission;

    // a farm pool waiting on regen holds the action interval still
    actionTimingController.isStalled = encounterController.isWaitingOnRegen;

    final settingsController = SettingsController(
      debugSettings: save.debugSettings,
      playerDataController: playerDataController,
    );

    final timeStatsController = TimeStatsController(
      system: TimeStatsSystem(
        service: timeStatsService,
        data: save.timeStats,
        player: save.playerData,
        timing: save.actionTimingData,
        activityHistory: activityHistorySystem,
      ),
    );
    final activityHistoryController = ActivityHistoryController(
      system: activityHistorySystem,
      service: activityHistoryService,
      recipeCatalog: catalogs.recipeCatalog,
      enchantmentCatalog: enchantmentCatalog,
    );

    // level-ups: a pop and a tap for every level, a ribbon and NEW marks
    // for what it unlocks. levels an offline settle brings are the offline
    // dialog's to report, so the settle takes them as already seen
    final levelUpController = LevelUpController(
      playerData: playerDataController,
      unlocksFor: (skill) => unlocksForSkill(skill, catalogs),
      marks: save.playerData.newUnlocks,
    );
    // levels an offline settle brings are the offline dialog's to show, but
    // what they unlock still gets its NEW marks
    actionTimingController.onOfflineSettled = levelUpController.absorbOffline;

    // what the settle did around the action - dungeon clears, chests,
    // roads, buffs, what it spent - read as a before/after comparison
    offlineProgressSystem.probe = OfflineReportProbe(
      inventory: save.inventoryData,
      buffs: () => save.playerData.buffData,
      dungeonRun: save.dungeonRun,
      dungeonProgress: save.dungeonProgress,
      currentZone: () => save.playerData.currentZoneId,
      levelOf: playerDataController.getSkillLevel,
      describe: () {
        final key = activityHistorySystem.currentKey();
        if (key == null) return null;
        return (
          headline: activityHistoryController.headline(
            ActivityLogEntry(key: key, startedAt: DateTime.now()),
          ),
          skill: key.skill,
        );
      },
      isExploring: () =>
          activityHistorySystem.currentKey()?.kind == BoundActionKind.EXPLORE,
      zonePercent: worldController.zonePercent,
      openablePaths: worldController.openablePaths,
    );

    return GameSession(
      saveGameData: save,
      offlineProgressData: offlineProgressData,
      catalogBundle: catalogs,
      playerDataController: playerDataController,
      actionTimingController: actionTimingController,
      inventoryController: inventoryController,
      potionController: potionController,
      encounterController: encounterController,
      buffController: buffController,
      craftingController: craftingController,
      equipmentController: equipmentController,
      enchantingController: enchantingController,
      worldController: worldController,
      actionQueueController: actionQueueController,
      shopController: shopController,
      dungeonController: dungeonController,
      settingsController: settingsController,
      timeStatsController: timeStatsController,
      activityHistoryController: activityHistoryController,
      levelUpController: levelUpController,
      buffService: buffService,
      craftingService: craftingService,
      encounterService: encounterService,
      equipmentService: equipmentService,
      inventoryService: inventoryService,
      playerDataService: playerDataService,
      skillService: skillService,
      weightedDropTableService: weightedDropTableService,
      explorationService: explorationService,
      shopService: shopService,
      craftingSystem: craftingSystem,
      firemakingSystem: firemakingSystem,
      potionSystem: potionSystem,
      birdsNestSystem: birdsNestSystem,
      encounterSystem: encounterSystem,
      explorationSystem: explorationSystem,
      equipmentSystem: equipmentSystem,
      dungeonSystem: dungeonSystem,
      actionTimingSystem: actionSpeedSystem,
      offlineProgressSystem: offlineProgressSystem,
    );
  }
}

class GameSession {
  // game state data
  SaveGameData saveGameData;

  /// The buffer offline settles report into. Session-scoped, so it is not
  /// part of [saveGameData].
  OfflineProgressData offlineProgressData;

  // catalogs
  GameCatalogBundle catalogBundle;

  // controllers
  PlayerDataController playerDataController;
  ActionTimingController actionTimingController;
  InventoryController inventoryController;
  PotionController potionController;
  EncounterController encounterController;
  BuffController buffController;
  CraftingController craftingController;
  EquipmentController equipmentController;
  EnchantingController enchantingController;
  WorldController worldController;
  ActionQueueController actionQueueController;
  ShopController shopController;
  DungeonController dungeonController;
  SettingsController settingsController;
  TimeStatsController timeStatsController;
  ActivityHistoryController activityHistoryController;
  LevelUpController levelUpController;

  // services
  BuffService buffService;
  CraftingService craftingService;
  EncounterService encounterService;
  EquipmentService equipmentService;
  InventoryService inventoryService;
  PlayerDataService playerDataService;
  SkillService skillService;
  WeightedDropTableService weightedDropTableService;
  ExplorationService explorationService;
  ShopService shopService;

  // systems
  CraftingSystem craftingSystem;
  FiremakingSystem firemakingSystem;
  PotionSystem potionSystem;
  BirdsNestSystem birdsNestSystem;
  EncounterSystem encounterSystem;
  ExplorationSystem explorationSystem;
  EquipmentSystem equipmentSystem;
  DungeonSystem dungeonSystem;
  ActionTimingSystem actionTimingSystem;
  OfflineProgressSystem offlineProgressSystem;

  GameSession({
    // data
    required this.saveGameData,
    required this.offlineProgressData,

    // catalogs
    required this.catalogBundle,

    // controllers
    required this.playerDataController,
    required this.actionTimingController,
    required this.inventoryController,
    required this.potionController,
    required this.encounterController,
    required this.buffController,
    required this.craftingController,
    required this.equipmentController,
    required this.enchantingController,
    required this.worldController,
    required this.actionQueueController,
    required this.shopController,
    required this.dungeonController,
    required this.settingsController,
    required this.timeStatsController,
    required this.activityHistoryController,
    required this.levelUpController,

    // services
    required this.buffService,
    required this.craftingService,
    required this.encounterService,
    required this.equipmentService,
    required this.inventoryService,
    required this.playerDataService,
    required this.skillService,
    required this.weightedDropTableService,
    required this.explorationService,
    required this.shopService,

    // systems
    required this.craftingSystem,
    required this.firemakingSystem,
    required this.potionSystem,
    required this.birdsNestSystem,
    required this.encounterSystem,
    required this.explorationSystem,
    required this.equipmentSystem,
    required this.dungeonSystem,
    required this.actionTimingSystem,
    required this.offlineProgressSystem,
  });

  /// Rebinds and restarts whatever action the save was running.
  ///
  /// The loop fires a closure, which no save can hold, so the timing state
  /// comes back with [ActionTimingData.running] set and nothing bound to
  /// fire. This re-runs the controller's own start path for the recorded
  /// [BoundAction], which is what actually rebinds it.
  ///
  /// Call after the screens have been restored: a dungeon card's screen
  /// restores without starting anything, because starting is what stamps
  /// [PlayerData.lastActionTime] — and this is the path that puts the gap
  /// back afterwards.
  void resumeBoundAction() {
    final timing = saveGameData.actionTimingData;
    final bound = timing.boundAction;
    if (!timing.running || bound == null) return;

    // something is already firing, so this would start a second action
    // over it. nothing in the screen restore starts an action any more, so
    // this is a backstop rather than the usual case
    if (actionTimingController.isTicking) return;

    // every start path below stops the loop first, which resets progress and
    // boost, and stamps lastActionTime to now so a deliberate pause never
    // pays out offline progress. a resume is the opposite case on both
    // counts: the momentum was real and the gap is exactly what is owed. so
    // they are taken now and put back once the action is running again.
    final progress = timing.actionProgressPercentComplete;
    final boost = timing.percentOfMaxBoost;
    final locked = timing.boostLocked;
    final offlineSince = saveGameData.playerData.lastActionTime;

    switch (bound.kind) {
      case BoundActionKind.EXPLORE:
        worldController.startExplore();
      case BoundActionKind.ENCOUNTER:
        final entity = explorationService.getEntity(
          bound.entityId,
          bound.zoneId,
          saveGameData.worldData,
        );
        if (entity is! EncounterEntity) return;
        encounterController.startEncounterActionFor(entity);
      case BoundActionKind.CRAFT:
        craftingController.startCraftingActionFor(
          bound.recipeId,
          bound.entityId,
        );
      case BoundActionKind.ENCHANT:
        enchantingController.startEnchantingActionFor(
          bound.recipeId,
          bound.targetInstanceId,
        );
      case BoundActionKind.DUNGEON_SLOT:
        dungeonController.resumeSlot(bound.dungeonSlot);
      case BoundActionKind.TRAVEL:
        // the one action a relaunch doesn't put back. a walk taken while the
        // app was shut is a walk the player never got to boost or turn back
        // from, so the trip is given up rather than replayed against a
        // clock they weren't watching.
        worldController.cancelTravel();
        return;
    }

    // the action could not be restarted - the entity is gone, the materials
    // ran out, the card is locked. the player comes back idle
    if (!actionTimingController.isTicking) return;

    timing.actionProgressPercentComplete = progress;
    timing.percentOfMaxBoost = boost;
    timing.boostLocked = locked;
    saveGameData.playerData.lastActionTime = offlineSince;
  }

  void dispose() {
    // the queue listens to the action timing controller; drop the
    // listener before the timing controller goes away
    actionQueueController.dispose();
    playerDataController.dispose();
    actionTimingController.dispose();
    inventoryController.dispose();
    encounterController.dispose();
    buffController.dispose();
    craftingController.dispose();
    equipmentController.dispose();
    worldController.dispose();
    shopController.dispose();
    dungeonController.dispose();
    settingsController.dispose();
    timeStatsController.dispose();
    activityHistoryController.dispose();
    levelUpController.dispose();
  }
}

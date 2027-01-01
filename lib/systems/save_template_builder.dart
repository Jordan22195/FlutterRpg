import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/save_template.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/equipment_data.dart';
import 'package:rpg/data/skill_category.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/services/buff_service.dart';
import 'package:rpg/services/equipment_service.dart';
import 'package:rpg/services/inventory_service.dart';
import 'package:rpg/services/node_service.dart';
import 'package:rpg/services/path_discovery_service.dart';
import 'package:rpg/services/player_data_service.dart';
import 'package:rpg/services/skill_service.dart';

/// Makes a new save from a [SaveTemplate]: a new game with the template's
/// levels, zones, gear and bag put on it through the game's own services, so
/// it only ever holds what a player could.
class SaveTemplateBuilder {
  final GameSessionFactory _factory = GameSessionFactory();
  final SkillService _skills = SkillService();
  final EquipmentService _equipment = EquipmentService();
  final InventoryService _inventory = InventoryService();
  final NodeService _nodes = NodeService();
  final PathDiscoveryService _paths = PathDiscoveryService();

  SaveGameData build(
    SaveTemplate template, {
    required String slotId,
    DateTime? now,
  }) {
    final at = now ?? DateTime.now();
    final save = _factory.newGame(_factory.catalog1(), slotId: slotId);
    _setLevels(save, template);
    _openWorld(save, template, at);
    _fillBag(save, template);
    _wear(save, template);
    // last: gear raises both
    _restore(save);
    return save;
  }

  void _setLevels(SaveGameData save, SaveTemplate template) {
    for (final skill in kSkillsByCategory.values.expand((s) => s)) {
      // hitpoints has a floor every save starts at
      if (skill == SkillId.HITPOINTS && template.level < 10) continue;
      _skills.setLevel(template.level, save.playerData.skillData[skill]!);
    }
  }

  /// Opens every road the level can, exploring each zone as far as its next
  /// road needs, then explores what was reached and stocks it.
  void _openWorld(SaveGameData save, SaveTemplate template, DateTime at) {
    final world = save.worldData;
    var opened = true;
    while (opened) {
      opened = false;
      for (final from in _reached(save)) {
        for (final to in _paths.eligiblePaths(from, world, template.level)) {
          _explore(
            save,
            from,
            PathDiscoveryService.percentToOpen(from, to),
            at,
          );
          if (_paths.openPath(from, to, world, template.level)) opened = true;
        }
      }
    }

    for (final id in _reached(save)) {
      final zone = world.zones[id]!;
      _explore(save, id, id == template.zone ? template.zoneExplored : 100, at);
      for (final entity in _nodes.fedEntities(zone)) {
        _nodes.poolFor(zone, entity)?.count = _nodes.capOfType(zone, entity);
        zone.regenClocks[entity] = at;
      }
      // the save has been here before: nothing in it is a new find
      zone.unseenFinds.clear();
      // the zone being stood in still has its key to win on the way up; at
      // the top there is nothing left to unlock
      if (id.definition.dungeonKey != null &&
          (id != template.zone || template.zoneExplored >= 100)) {
        world.dungeonKeys.add(id);
      }
    }

    save.playerData.currentZoneId = template.zone;
    save.uiState.mapZone = template.zone;
  }

  Set<ZoneId> _reached(SaveGameData save) => {
    for (final z in save.worldData.knownZones)
      if (!ZoneTravelGraph.isFreeZone(z)) z,
  };

  /// Raises every entry in [id] evenly until the zone reads [percent].
  void _explore(SaveGameData save, ZoneId id, int percent, DateTime at) {
    final zone = save.worldData.zones[id]!;
    for (var n = 1; n <= NodeState.discoveryCap; n++) {
      if (NodeService.zonePercent(zone) >= percent) return;
      for (final node in NodeService.explorable(id)) {
        for (final entry in NodeService.entriesOf(node)) {
          final state = zone.nodes[node];
          if (state == null || !state.isFound(entry)) {
            _nodes.discover(zone, save.worldData, node, entry, at);
          } else if (state.discoveriesAt(entry) < n) {
            state.discoveries[entry] = n;
          }
        }
      }
    }
  }

  void _fillBag(SaveGameData save, SaveTemplate template) {
    final bag = save.inventoryData;
    void add(ItemId id, int count) {
      _inventory.setItemCount(bag, id, count);
      bag.recordObtained(id);
    }

    add(ItemId.COINS, template.coins);
    add(template.food, SaveTemplate.foodCount);
    for (final id in template.potions) {
      add(id, SaveTemplate.potionCount);
    }
    for (final id in template.materials) {
      add(id, SaveTemplate.materialCount);
    }
    for (final id in template.spares) {
      _inventory.addEquipment(bag, id.build() as EquipmentItem);
    }
    // it has always had them: no "new" marks on the gear screen
    bag.newGear.clear();
  }

  void _wear(SaveGameData save, SaveTemplate template) {
    final gear = save.playerData.equipmentData;
    for (final id in template.worn) {
      final item = id.build() as EquipmentItem;
      if (item.armorSlot == ArmorSlots.TOOL) {
        _equipment.equipTool(item.skillRequirement, item, gear);
      } else {
        _equipment.equipItem(item, gear);
      }
    }
    _equipment.setEquipedFood(template.food, gear);
  }

  void _restore(SaveGameData save) {
    final service = PlayerDataService(
      buffService: BuffService(),
      equpmentService: _equipment,
      skillService: _skills,
    );
    final player = save.playerData;
    player.hitpoints = service.maxHitpoints(player);
    player.stamina = service.getMaxStamina(player);
  }
}

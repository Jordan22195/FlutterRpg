import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/crafting_state.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/services/buff_service.dart';
import 'package:rpg/services/crafting_service.dart';
import 'package:rpg/services/equipment_service.dart';
import 'package:rpg/services/inventory_service.dart';
import 'package:rpg/services/player_data_service.dart';
import 'package:rpg/services/skill_service.dart';
import 'package:rpg/services/weighted_drop_table_service.dart';
import 'package:rpg/systems/crafting_system.dart';
import 'package:rpg/systems/firemaking_system.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  CraftingSystem buildSystem(SaveGameData save, GameCatalogBundle catalogs) {
    final buffService = BuffService();
    final equipmentService = EquipmentService();
    final skillService = SkillService();
    return CraftingSystem(
      playerState: save.playerData,
      inventoryData: save.inventoryData,
      craftingState: save.craftingState,
      worldState: save.worldData,
      recipeCatalog: catalogs.recipeCatalog,
      playerDataService: PlayerDataService(
        buffService: buffService,
        equpmentService: equipmentService,
        skillService: skillService,
      ),
      craftingService: CraftingService(),
      inventoryService: InventoryService(),
      weightedDropTableService: WeightedDropTableService(),
      firemakingSystem: FiremakingSystem(buffService: buffService),
    );
  }

  void craft(CraftingSystem system, SaveGameData save, String recipeId) {
    final state = CraftingState()..activeRecipeId = recipeId;
    system.craftActiveRecipe(
      state,
      save.playerData,
      save.inventoryData,
      save.playerData.buffData,
      save.worldData,
    );
  }

  test('a Tannery stands beside every Anvil', () {
    final tannery = EntityId.TANNERY.definition as CraftingEntityDefinition;
    expect(tannery.craftingSkill, SkillId.LEATHERWORKING);
    for (final zone in ZoneId.values) {
      final here = zone.definition.permanentEntities;
      if (here.contains(EntityId.ANVIL)) {
        expect(here, contains(EntityId.TANNERY), reason: zone.name);
      }
    }
  });

  test('tanning a Light Hide makes Rough Leather and pays xp', () {
    final factory = GameSessionFactory();
    final catalogs = factory.catalog1();
    final save = factory.newGame(catalogs);
    final system = buildSystem(save, catalogs);
    final skill = save.playerData.skillData[SkillId.LEATHERWORKING]!;
    final before = skill.xp;
    save.inventoryData.itemMap[ItemId.THIN_HIDE] = 1;

    craft(system, save, 'tan_thin_hide');

    expect(save.inventoryData.itemMap[ItemId.THIN_HIDE], isNull);
    expect(save.inventoryData.itemMap[ItemId.ROUGH_LEATHER], greaterThan(0));
    expect(skill.xp, greaterThan(before));
  });

  test('stitched leather splits two attack to one defence', () {
    final factory = GameSessionFactory();
    final catalogs = factory.catalog1();
    final save = factory.newGame(catalogs);
    final system = buildSystem(save, catalogs);
    final skill = save.playerData.skillData[SkillId.LEATHERWORKING]!;
    skill.xp = skill.xpTable[5];
    save.inventoryData.itemMap[ItemId.ROUGH_LEATHER] = 1;

    craft(system, save, 'stitch_rough_leather_boots');

    expect(save.inventoryData.itemMap[ItemId.ROUGH_LEATHER], isNull);
    expect(save.inventoryData.equipment.single.id, ItemId.ROUGH_LEATHER_BOOTS);
    for (final tier in LeatherTier.values) {
      final chest =
          ItemId.byName('${tier.material.name}_CHEST')!.definition
              as EquipmentItemDefinition;
      expect(chest.statWeights, {SkillId.ATTACK: 2, SkillId.DEFENCE: 1});
      final stats = chest.statsAt(Rarity.COMMON);
      expect(
        stats[SkillId.ATTACK]!,
        greaterThanOrEqualTo(2 * stats[SkillId.DEFENCE]! - 1),
        reason: tier.name,
      );
    }
  });
}

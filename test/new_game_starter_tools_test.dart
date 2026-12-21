import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/game_session.dart';

void main() {
  test('a new save starts with a stone axe, stone pickaxe and simple rod', () {
    final factory = GameSessionFactory();
    final save = factory.newGame(factory.catalog1(), starterTools: true);
    final ids = save.inventoryData.equipment.map((e) => e.id).toList();
    expect(ids, [
      ItemId.STONE_AXE,
      ItemId.STONE_PICKAXE,
      ItemId.SIMPLE_FISHING_ROD,
    ]);
    // in the bag, not worn
    expect(save.playerData.equipmentData.equipedTools, isEmpty);
    for (final id in ids) {
      expect(save.inventoryData.obtained.containsKey(id), isTrue);
    }
  });

  test('a new game used as a fixture starts with an empty bag', () {
    final factory = GameSessionFactory();
    final save = factory.newGame(factory.catalog1());
    expect(save.inventoryData.equipment, isEmpty);
  });
}

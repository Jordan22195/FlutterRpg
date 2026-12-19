import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/dungeons/dungeon_id.dart';
import 'package:rpg/catalogs/entities/definition/combat_entity_definition.dart';
import 'package:rpg/catalogs/entities/entity_id.dart';
import 'package:rpg/catalogs/entities/loot_class.dart';
import 'package:rpg/data/item_drop_type.dart';

bool _cooked(String name) => name.startsWith('COOKED_');

void main() {
  test('no dungeon chest holds cooked food', () {
    for (final dungeon in DungeonId.values) {
      for (final roll in dungeon.definition.chestRolls) {
        final cooked = roll.entries.flattened
            .map((d) => d.id.name)
            .where(_cooked);
        expect(cooked, isEmpty, reason: dungeon.name);
      }
    }
  });

  test('no dungeon boss drops cooked food', () {
    for (final id in EntityId.values) {
      if (id.definition case final CombatEntityDefinition def
          when def.isDungeonBoss) {
        final drops = {
          for (final d in def.itemDrops.flattened) d.id.name,
          for (final roll in def.rolledBonusDrops)
            for (final d in roll.entries.flattened) d.id.name,
        };
        expect(drops.where(_cooked), isEmpty, reason: id.name);
      }
    }
  });

  test('a humanoid that is not a dungeon boss still carries cooked food', () {
    final lines = LootClass.HUMANOID.itemDrops(5, boss: false);
    // the food is the first nested table; potions are the second
    final food = lines.whereType<NestedDrop>().first.table;
    expect(food.map((d) => d.id.name), everyElement(startsWith('COOKED_')));
  });
}

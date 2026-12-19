import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/entities/definition/combat_entity_definition.dart';
import 'package:rpg/catalogs/entities/entity_id.dart';
import 'package:rpg/catalogs/items/item_id.dart';
import 'package:rpg/catalogs/zones/nodes/node_id.dart';
import 'package:rpg/catalogs/zones/zone_id.dart';
import 'package:rpg/data/item_drop_type.dart';

CombatEntityDefinition _def(EntityId id) =>
    id.definition as CombatEntityDefinition;

Set<ItemId> _main(EntityId id) => {
  for (final d in _def(id).itemDrops.flattened) d.id,
};

Set<ItemId> _bonus(EntityId id) => {
  for (final roll in _def(id).rolledBonusDrops)
    for (final d in roll.entries.flattened) d.id,
};

const _goblins = [
  EntityId.GOBLIN,
  EntityId.GOBLIN_UNCOMMON,
  EntityId.GOBLIN_RARE,
  EntityId.GOBLIN_SCOUT,
  EntityId.GOBLIN_SEARGENT,
];

void main() {
  test('no monster drops the Goblin Queen key', () {
    for (final id in EntityId.values) {
      if (id.definition is! CombatEntityDefinition) continue;
      expect(
        _bonus(id),
        isNot(contains(ItemId.GOBLIN_QUEEN_KEY)),
        reason: id.name,
      );
      expect(
        _main(id),
        isNot(contains(ItemId.GOBLIN_QUEEN_KEY)),
        reason: id.name,
      );
    }
  });

  test('a Southwood goblin has a short table: one dagger, one potion, '
      'no iron', () {
    for (final id in const [
      EntityId.GOBLIN,
      EntityId.GOBLIN_UNCOMMON,
      EntityId.GOBLIN_RARE,
    ]) {
      final main = _def(id).itemDrops.flattened;
      expect(main.length, lessThanOrEqualTo(14), reason: id.name);
      expect(
        main.where((d) => d.id == ItemId.COPPER_DAGGER),
        hasLength(1),
        reason: id.name,
      );
      expect(
        main.where((d) => d.id.name.endsWith('_POTION')),
        hasLength(1),
        reason: id.name,
      );
      expect(_main(id), isNot(contains(ItemId.IRON_BAR)), reason: id.name);
      expect(_main(id), contains(ItemId.COINS), reason: id.name);
    }
  });

  test('the forest wolf drops a fang', () {
    expect(_main(EntityId.FOREST_WOLF), contains(ItemId.FANG));
  });

  test('the giant bat drops no meat and no feather', () {
    expect(_main(EntityId.GROTTO_BAT), isNot(contains(ItemId.GAMEY_MEAT)));
    expect(_bonus(EntityId.GROTTO_BAT), isNot(contains(ItemId.SMALL_FEATHER)));
  });

  test('the slime always drops its ichor', () {
    expect(_def(EntityId.GROTTO_SLIME).reagentDrop!.chance, 1.0);
  });

  test('the Goblin Camp is switched off', () {
    expect(
      ZoneId.SOUTHWOOD_FOREST.definition.definedEntityIds,
      isNot(contains(EntityId.GOBLIN_CAMP)),
    );
    expect(
      NodeId.retiredSuccessor['SOUTHWOOD_GOBLIN_CAMP'],
      NodeId.SOUTHWOOD_GOBLIN_TRAIL,
    );
  });

  test('every goblin and bear has a name of its own', () {
    final names = [
      for (final id in [..._goblins, EntityId.BEAR, EntityId.BEAR_UNCOMMON])
        id.definition.name,
    ];
    expect(names.toSet(), hasLength(names.length));
    expect(_def(EntityId.GOBLIN_SEARGENT).name, 'Goblin Sergeant');
  });

  test('the grotto boss pays forest-tier stacks of at most 30', () {
    final main = _def(EntityId.GROTTO_FUNGAL_MONSTER).itemDrops.flattened;
    expect(main.map((d) => d.id), isNot(contains(ItemId.MAPLE_LOGS)));
    for (final d in main) {
      expect(d.highCount, lessThanOrEqualTo(30), reason: d.id.name);
    }
  });

  test('the Wolf Den bear and wolf bosses pay a bulk stack of meat', () {
    for (final id in const [EntityId.CAVE_BEAR, EntityId.DEN_ALPHA_WOLF]) {
      final meat = _def(id).itemDrops.flattened
          .where(
            (d) =>
                d.id == ItemId.MARBLED_MEAT ||
                d.id == ItemId.COOKED_MARBLED_MEAT,
          )
          .toList();
      expect(meat.map((d) => d.id), [ItemId.MARBLED_MEAT], reason: id.name);
      for (final d in meat) {
        expect(d.count, greaterThanOrEqualTo(20), reason: id.name);
      }
    }
  });
}

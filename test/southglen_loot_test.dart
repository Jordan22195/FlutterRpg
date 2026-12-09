import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/entities/definition/combat_entity_definition.dart';
import 'package:rpg/catalogs/entities/entity_id.dart';
import 'package:rpg/catalogs/items/item_id.dart';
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

/// Every drop that always lands, by item, with its count range.
Map<ItemId, (int, int)> _guaranteed(EntityId id) => {
  for (final roll in _def(id).rolledBonusDrops)
    if (roll.chance >= 1 && roll.entries.length == 1)
      roll.entries.single.id: (
        roll.entries.single.count,
        roll.entries.single.highCount,
      ),
};

void main() {
  test('the field rat drops a rat tail', () {
    expect(_main(EntityId.FIELD_RAT), contains(ItemId.RAT_TAIL));
  });

  test('a chicken always drops its meat and feather, never scrawny meat', () {
    expect(_main(EntityId.CHICKEN), isNot(contains(ItemId.SCRAWNY_MEAT)));
    expect(
      _guaranteed(EntityId.CHICKEN).keys,
      containsAll([ItemId.CHICKEN_MEAT, ItemId.SMALL_FEATHER]),
    );
  });

  test('a cow drops cow meat, not gamey meat', () {
    expect(_main(EntityId.COW), contains(ItemId.COW_MEAT));
    expect(_main(EntityId.COW), isNot(contains(ItemId.GAMEY_MEAT)));
  });

  test('the scarecrow drops no gems or ichor, and its shield more often', () {
    final bonus = _bonus(EntityId.ROTWOOD_SCARECROW);
    expect(bonus, isNot(contains(ItemId.TOPAZ)));
    expect(bonus, isNot(contains(ItemId.SMALL_ICHOR)));
    final main = _def(EntityId.ROTWOOD_SCARECROW).itemDrops.flattened;
    final total = main.fold<double>(0, (s, d) => s + d.weight);
    final shield = main.singleWhere((d) => d.id == ItemId.WOOD_SHIELD);
    expect(shield.weight / total, greaterThan(0.05));
  });

  test('Big Red has one raw chicken line, the big stack', () {
    final lines = _def(
      EntityId.BIG_RED,
    ).itemDrops.flattened.where((d) => d.id == ItemId.CHICKEN_MEAT).toList();
    expect(lines, hasLength(1));
    expect(lines.single.count, greaterThan(1));
  });

  test('Bo drops no lean meat and a big pile of light hides', () {
    expect(_main(EntityId.COW_BOSS), isNot(contains(ItemId.LEAN_MEAT)));
    final (low, high) = _guaranteed(EntityId.COW_BOSS)[ItemId.THIN_HIDE]!;
    expect(low, greaterThanOrEqualTo(5));
    expect(high, greaterThanOrEqualTo(10));
  });
}

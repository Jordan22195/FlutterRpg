import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/entities/definition/combat_entity_definition.dart';
import 'package:rpg/catalogs/entities/entity_id.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/data/item_drop_type.dart';

CombatEntityDefinition _def(EntityId id) =>
    id.definition as CombatEntityDefinition;

List<ItemDropType> _main(EntityId id) => _def(id).itemDrops.flattened;

Set<ItemId> _all(EntityId id) => {
  for (final d in _main(id)) d.id,
  for (final roll in _def(id).rolledBonusDrops)
    for (final d in roll.entries.flattened) d.id,
};

void main() {
  test('the mud crab drops the generic meat only, and no peat or low '
      'marsh reagents', () {
    final all = _all(EntityId.MUD_CRAB);
    expect(all, isNot(contains(ItemId.CRAB_MEAT)));
    expect(all, isNot(contains(ItemId.PEAT_CLOD)));
    expect(all, isNot(contains(ItemId.SMALL_SHELL)));
    expect(all, isNot(contains(ItemId.SMALL_VENOM)));
  });

  test('the mire hippo drops no hippo rump', () {
    expect(_all(EntityId.MIRE_HIPPO), isNot(contains(ItemId.HIPPO_RUMP)));
  });

  test('Mudmouth gear drops sit on tier 2', () {
    for (final id in const [EntityId.MIRE_HIPPO, EntityId.CROCODILE]) {
      for (final item in _all(id)) {
        if (item.definition case final EquipmentItemDefinition gear) {
          expect(gear.fibTier, 2, reason: '${id.name} ${item.name}');
        }
      }
    }
  });

  test('each Silt Warrens boss hauls its meat raw only, and no 1-2 '
      'meat line', () {
    for (final (boss, raw, cooked) in const [
      (EntityId.OLD_MUDCLAW, ItemId.CRAB_MEAT, ItemId.COOKED_CRAB_MEAT),
      (EntityId.WALLOW_BULL, ItemId.HIPPO_RUMP, ItemId.COOKED_HIPPO_RUMP),
      (EntityId.MUDMAW, ItemId.HEARTY_MEAT, ItemId.COOKED_HEARTY_MEAT),
    ]) {
      final main = _main(boss);
      final line = main.singleWhere((d) => d.id == raw);
      expect(line.lowCount, 20, reason: boss.name);
      expect(line.highCount, 40, reason: boss.name);
      expect(main.map((d) => d.id), isNot(contains(cooked)), reason: boss.name);
      final meats = main.where(
        (d) => d.id.name.endsWith('_MEAT') || d.id.name.endsWith('RUMP'),
      );
      expect(meats, hasLength(1), reason: boss.name);
    }
  });

  test('Old Mudclaw has no low marsh reagent roll', () {
    expect(_all(EntityId.OLD_MUDCLAW), isNot(contains(ItemId.SMALL_SHELL)));
  });
}

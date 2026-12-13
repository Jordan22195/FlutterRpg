import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/entities/definition/combat_entity_definition.dart';
import 'package:rpg/catalogs/entities/entity_id.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/data/equipment_data.dart';
import 'package:rpg/data/item_drop_type.dart';

CombatEntityDefinition _def(EntityId id) =>
    id.definition as CombatEntityDefinition;

Set<ItemId> _main(EntityId id) => {
  for (final d in _def(id).itemDrops.flattened) d.id,
};

Set<ItemId> _bonus(EntityId id) => {
  for (final r in _def(id).rolledBonusDrops)
    for (final d in r.entries.flattened) d.id,
};

const _enchanting = {
  ItemId.ENCHANTING_ESSENCE,
  ItemId.ENCHANTING_RUNE,
  ItemId.ENCHANTING_PRISM,
};

const _bosses = [
  EntityId.THE_GRAVEKEEPER,
  EntityId.THE_SHROUDED_WRAITH,
  EntityId.THE_UNDYING_ABBOT,
];

void main() {
  group('Mistgrave ghosts', () {
    test('leave no rotten flesh', () {
      for (final id in [
        EntityId.WAILING_BANSHEE,
        EntityId.MIST_WRAITH,
        EntityId.THE_SHROUDED_WRAITH,
      ]) {
        expect(_main(id), isNot(contains(ItemId.ROTTEN_FLESH)), reason: '$id');
      }
    });

    test('the banshee has a single enchanting line', () {
      expect(_main(EntityId.WAILING_BANSHEE).intersection(_enchanting), {
        ItemId.ENCHANTING_RUNE,
      });
    });
  });

  group('the Fallen Monk', () {
    test('keeps a short table with steel and one potion', () {
      final main = _main(EntityId.FALLEN_MONK);
      expect(main.length, lessThanOrEqualTo(9));
      expect(main, contains(ItemId.STEEL_BAR));
      expect(main, isNot(contains(ItemId.MITHRIL_BAR)));
      expect(main, contains(ItemId.GRAND_HERBALISM_POTION));
      final potions = main.where((i) => i.name.endsWith('_POTION'));
      expect(potions, hasLength(1));
    });
  });

  group('the Haunted Ruins bosses', () {
    test('drop no gear but their own pieces', () {
      for (final id in _bosses) {
        final def = _def(id);
        expect(def.dropsClassBonus, isFalse, reason: '$id');
        final gear = {
          ..._main(id),
          ..._bonus(id),
        }.where((i) => i.definition is EquipmentItemDefinition);
        expect(gear, isNotEmpty, reason: '$id');
        for (final g in gear) {
          final eq = g.definition as EquipmentItemDefinition;
          expect(eq.catalogSecondaries, isNotNull, reason: '$id $g');
        }
      }
    });

    test('the Gravekeeper drops no flesh and hauls coins', () {
      final main = _main(EntityId.THE_GRAVEKEEPER);
      expect(main, isNot(contains(ItemId.ROTTEN_FLESH)));
      final coins = _def(
        EntityId.THE_GRAVEKEEPER,
      ).itemDrops.flattened.singleWhere((d) => d.id == ItemId.COINS);
      expect(coins.lowCount, 1000);
    });

    test('the Shrouded Wraith hauls runes and rolls no extra prism', () {
      final rune = _def(
        EntityId.THE_SHROUDED_WRAITH,
      ).itemDrops.flattened.singleWhere((d) => d.id == ItemId.ENCHANTING_RUNE);
      expect(rune.lowCount, 10);
      expect(
        _bonus(EntityId.THE_SHROUDED_WRAITH),
        isNot(contains(ItemId.ENCHANTING_PRISM)),
      );
    });

    test('the Undying Abbot hauls prisms and drops no soul shard', () {
      final prism = _def(
        EntityId.THE_UNDYING_ABBOT,
      ).itemDrops.flattened.singleWhere((d) => d.id == ItemId.ENCHANTING_PRISM);
      expect(prism.lowCount, 3);
      expect({
        ..._main(EntityId.THE_UNDYING_ABBOT),
        ..._bonus(EntityId.THE_UNDYING_ABBOT),
      }, isNot(contains(ItemId.SOUL_SHARD)));
    });
  });
}

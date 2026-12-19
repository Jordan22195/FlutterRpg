import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/entities/definition/combat_entity_definition.dart';
import 'package:rpg/catalogs/entities/entity_id.dart';
import 'package:rpg/catalogs/items/item_id.dart';
import 'package:rpg/catalogs/dungeons/dungeon_id.dart';
import 'package:rpg/catalogs/zones/nodes/node_id.dart';
import 'package:rpg/catalogs/zones/zone_id.dart';
import 'package:rpg/data/item_drop_type.dart';

CombatEntityDefinition _def(EntityId id) =>
    id.definition as CombatEntityDefinition;

Set<ItemId> _main(EntityId id) => {
  for (final d in _def(id).itemDrops.flattened) d.id,
};

Set<ItemId> _all(EntityId id) => {
  ..._main(id),
  for (final roll in _def(id).rolledBonusDrops)
    for (final d in roll.entries.flattened) d.id,
};

void main() {
  test('the toad and turtle drop the generic meat, not their own', () {
    expect(_main(EntityId.RIVER_TOAD), contains(ItemId.GAMEY_MEAT));
    expect(_main(EntityId.RIVER_TOAD), isNot(contains(ItemId.TOAD_LEGS)));
    expect(_main(EntityId.SNAPPING_TURTLE), contains(ItemId.LEAN_MEAT));
    expect(
      _main(EntityId.SNAPPING_TURTLE),
      isNot(contains(ItemId.TURTLE_MEAT)),
    );
  });

  test('the water strider drops no meat', () {
    expect(_main(EntityId.WATER_STRIDER), isNot(contains(ItemId.GAMEY_MEAT)));
  });

  test(
    'the Mudlurc Fisher has a short table: one fish, one potion, its rod',
    () {
      final main = _def(EntityId.MUDLURC_FISHER).itemDrops.flattened;
      expect(main.length, lessThanOrEqualTo(8));
      expect(main.where((d) => d.id.name.endsWith('_POTION')), hasLength(1));
      expect(main.map((d) => d.id), contains(ItemId.COPPER_FISHING_ROD));
      // the potion is a main-table line, not a second roll
      expect(_def(EntityId.MUDLURC_FISHER).bonusDrops, isEmpty);
    },
  );

  test('the Reedmaze bosses pay their meat raw only, and no marbled', () {
    for (final (boss, raw, cooked) in const [
      (EntityId.OLD_CROAKER, ItemId.TOAD_LEGS, ItemId.COOKED_TOAD_LEGS),
      (EntityId.OLD_SNAPJAW, ItemId.TURTLE_MEAT, ItemId.COOKED_TURTLE_MEAT),
    ]) {
      final main = _def(boss).itemDrops.flattened;
      final line = main.singleWhere((d) => d.id == raw);
      expect(line.count, greaterThanOrEqualTo(20), reason: boss.name);
      expect(_all(boss), isNot(contains(cooked)), reason: boss.name);
      expect(_all(boss), isNot(contains(ItemId.MARBLED_MEAT)));
    }
  });

  group('the new Reedwater monsters', () {
    test('the river boar drops meat, hide and its junk, and no copper', () {
      final all = _all(EntityId.RIVER_BOAR);
      expect(all, containsAll([ItemId.BRISTLE_TUFT, ItemId.CHIPPED_TUSK]));
      expect(all.where((i) => i.name.startsWith('COPPER_')), isEmpty);
      expect(_def(EntityId.RIVER_BOAR).hideDrop, isNotNull);
    });

    test('the minor water elemental drops motes, no ichor, no lake sponge', () {
      final all = _all(EntityId.MINOR_WATER_ELEMENTAL);
      expect(all, contains(ItemId.MOTE_OF_WATER));
      expect(all, contains(ItemId.WATERLOGGED_REED));
      expect(all, isNot(contains(ItemId.LAKE_SPONGE)));
      expect(all.where((i) => i.name.endsWith('_ICHOR')), isEmpty);
    });

    test('both stand in Reedwater Vale, each with a spot of its own', () {
      final ids = ZoneId.REEDWATER_VALE.definition.definedEntityIds;
      expect(
        ids,
        containsAll([EntityId.RIVER_BOAR, EntityId.MINOR_WATER_ELEMENTAL]),
      );
      final lead = {
        for (final n in NodeId.values)
          if (n.definition.zone == ZoneId.REEDWATER_VALE)
            n: n.definition.rates.first.entity,
      };
      expect(lead[NodeId.REEDWATER_BOAR_WALLOW], EntityId.RIVER_BOAR);
      expect(
        lead[NodeId.REEDWATER_SPRING_EDDY],
        EntityId.MINOR_WATER_ELEMENTAL,
      );
    });

    test('the Reedmaze ends on the Wellspring, its elemental the boss', () {
      final entries = DungeonId.REEDMAZE.definition.entries;
      // added last, so a save's floor progress keeps its place
      expect(entries.first.name, 'The Reedbeds');
      final last = entries.last;
      expect(last.name, 'The Wellspring');
      expect(
        last.entities.map((r) => r.entityId),
        contains(EntityId.MINOR_WATER_ELEMENTAL),
      );
      final boss = last.entities.last.entityId;
      expect(boss, EntityId.WELLSPRING_ELEMENTAL);
      expect(_def(boss).isDungeonBoss, isTrue);
      expect(_all(boss), contains(ItemId.RIVERMIST_HELM));
      expect(_all(boss), isNot(contains(ItemId.EDDYGLASS_CUFFS)));
    });
  });
}

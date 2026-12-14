import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/dungeons/dungeons.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/data/item_drop_type.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/services/weighted_drop_table_service.dart';

void main() {
  group('layered drop tables', () {
    final service = WeightedDropTableService();

    test('a guaranteed roll always fires; a chance roll fires ~its rate', () {
      final rng = Random(1);
      final rolls = [
        DropRoll(entries: [ItemDropType(id: ItemId.COINS)]),
        DropRoll(
          chance: 0.25,
          entries: [ItemDropType(id: ItemId.GOBLIN_QUEEN_KEY)],
        ),
      ];

      var coins = 0;
      var keys = 0;
      const n = 4000;
      for (var i = 0; i < n; i++) {
        final out = service.rollBonus(rolls, rng: rng);
        coins += out.where((s) => s.id.id == ItemId.COINS).length;
        keys += out.where((s) => s.id.id == ItemId.GOBLIN_QUEEN_KEY).length;
      }

      expect(coins, n); // guaranteed
      expect(keys / n, closeTo(0.25, 0.05));
    });

    test('empty rolls are skipped', () {
      final out = service.rollBonus(<DropRoll>[DropRoll(entries: const [])]);
      expect(out, isEmpty);
    });
  });

  group('goblin key drop', () {
    test('no goblin drops the Goblin Queen key: a merchant sells it', () {
      for (final id in [
        EntityId.GOBLIN,
        EntityId.GOBLIN_UNCOMMON,
        EntityId.GOBLIN_RARE,
        EntityId.GOBLIN_EPIC,
      ]) {
        final def = id.definition as CombatEntityDefinition;
        expect(
          [
            ...def.itemDrops.flattened,
            for (final roll in def.bonusDrops) ...roll.entries.flattened,
          ].map((d) => d.id),
          isNot(contains(ItemId.GOBLIN_QUEEN_KEY)),
          reason: id.name,
        );
      }
      // the key is bought, not looted
      final sold = [
        for (final id in EntityId.values)
          if (id.definition case ShopEntityDefinition(:final shopStockPool))
            for (final entry in shopStockPool) entry.itemId,
      ];
      expect(sold, contains(ItemId.GOBLIN_QUEEN_KEY));
    });
  });

  group('Goblin Queen boss', () {
    final service = WeightedDropTableService();

    test('is a stat-check combat boss', () {
      final def = EntityId.GOBLIN_QUEEN.definition as CombatEntityDefinition;
      expect(def.entityType, SkillId.ATTACK);
      expect(def.hitpoints, greaterThan(100));
    });

    test('every kill pays her hoard, and her uniques on a chance', () {
      final def = EntityId.GOBLIN_QUEEN.definition as CombatEntityDefinition;
      final rng = Random(7);

      const uniques = {ItemId.GOBLIN_CROWN, ItemId.GOBLIN_SCEPTER};
      final seen = <ItemId>{};
      for (var i = 0; i < 400; i++) {
        final main = service.roll(def.weightedDropTable, rng: rng);
        // the main table is the hoard, never a unique
        expect(uniques, isNot(contains(main.id.id)));
        for (final s in service.rollBonus(def.bonusDrops, rng: rng)) {
          seen.add(s.id.id);
        }
      }
      // both uniques turn up across enough kills, and nothing but them
      // rides her bonus rolls
      expect(seen, uniques);
    });
  });

  group('dungeon definitions', () {
    test('the lair is a keyed landmark', () {
      final d = DungeonId.GOBLIN_QUEEN_LAIR.definition;
      expect(d.type, DungeonType.LANDMARK);
      expect(d.isKeyed, isTrue);
      expect(d.keyItemId, ItemId.GOBLIN_QUEEN_KEY);
      expect(DungeonId.landmarks, contains(DungeonId.GOBLIN_QUEEN_LAIR));
    });

    test('entries are ordered and the boss is the last member of the last', () {
      final d = DungeonId.GOBLIN_QUEEN_LAIR.definition;
      expect(d.entries, isNotEmpty);
      for (final entry in d.entries) {
        expect(entry.entities, isNotEmpty);
      }
      expect(d.entries.last.entities.last.entityId, EntityId.GOBLIN_QUEEN);
    });

    test('every entry is named and holds something', () {
      for (final id in DungeonId.values) {
        if (id == DungeonId.NULL) continue;
        final d = id.definition;
        expect(d.entries, isNotEmpty, reason: '${id.name} has no cards');
        for (final entry in d.entries) {
          expect(
            entry.name,
            isNotEmpty,
            reason: '${id.name} has an unnamed card',
          );
          expect(entry.entities, isNotEmpty, reason: '${entry.name} is empty');
        }
      }
    });

    test('every member is a depleting encounter entity', () {
      for (final id in DungeonId.values) {
        if (id == DungeonId.NULL) continue;
        for (final entry in id.definition.entries) {
          for (final ref in entry.entities) {
            final def = ref.entityId.definition;
            // the kill path casts the definition to an encounter definition
            // without a guard, and a card that never depletes never clears
            expect(
              def,
              isA<EncounterEntityDefinition>(),
              reason: '${ref.entityId} in ${id.name}/${entry.name}',
            );
            expect(
              def,
              isNot(isA<FishingEntityDefinition>()),
              reason: '${ref.entityId} never depletes',
            );
            expect(ref.count, greaterThan(0));
          }
        }
      }
    });
  });
}

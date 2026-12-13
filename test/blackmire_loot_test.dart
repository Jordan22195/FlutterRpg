import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/dungeons/dungeons.dart';
import 'package:rpg/catalogs/entities/combat_archetype.dart';
import 'package:rpg/catalogs/entities/definition/combat_entity_definition.dart';
import 'package:rpg/catalogs/entities/entity_id.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/zones/nodes/node_id.dart';
import 'package:rpg/catalogs/zones/zone_id.dart';
import 'package:rpg/data/item_drop_type.dart';

CombatEntityDefinition _def(EntityId id) =>
    id.definition as CombatEntityDefinition;

void main() {
  group('the mire flytrap', () {
    test('turns up in Blackmire Swamp, on a spot of its own', () {
      expect(
        ZoneId.SWAMP.definition.discoverableEntities.map((e) => e.id),
        contains(EntityId.MIRE_FLYTRAP),
      );
      final spot = NodeId.BLACKMIRE_FLYTRAP_BOG.definition;
      expect(spot.zone, ZoneId.SWAMP);
      expect(spot.entities.first, EntityId.MIRE_FLYTRAP);
    });

    test('is an L55 bog plant with its own junk and a venom part', () {
      final def = _def(EntityId.MIRE_FLYTRAP);
      expect(def.level, 55);
      expect(def.archetype, mireFlytrap);
      expect(def.archetype.reagentFamily, ReagentFamily.VENOM);
      final main = {for (final d in def.itemDrops.flattened) d.id};
      expect(main, containsAll([ItemId.STICKY_NECTAR, ItemId.SNAPTRAP_LEAF]));
      for (final junk in [ItemId.STICKY_NECTAR, ItemId.SNAPTRAP_LEAF]) {
        expect(junk.definition.quality, Rarity.JUNK);
      }
    });

    test('has its art on disk', () {
      for (final path in [
        'assets/images/entities/mire_flytrap.png',
        'assets/icons/items/sticky_nectar.png',
        'assets/icons/items/snaptrap_leaf.png',
        'assets/icons/items/thornpetal_circlet.png',
        'assets/icons/items/snaretendril_bracers.png',
      ]) {
        expect(File(path).existsSync(), isTrue, reason: path);
      }
    });
  });

  group('the Fenmaw Bloom', () {
    final fen = DungeonId.DROWNED_FEN.definition;

    test('ends the Reedbank in the Murder King\'s place', () {
      final reedbank = fen.entries.first;
      expect(reedbank.entities.last.entityId, EntityId.FENMAW_BLOOM);
      expect(_def(EntityId.FENMAW_BLOOM).isDungeonBoss, isTrue);
      final placed = {
        for (final d in DungeonId.values)
          for (final card in d.definition.entries)
            for (final e in card.entities) e.entityId,
      };
      expect(placed, isNot(contains(EntityId.MURDER_KING)));
    });

    test('drops its two plant pieces, which replaced the crowquill pair', () {
      expect(
        fen.uniques,
        containsAll([ItemId.THORNPETAL_CIRCLET, ItemId.SNARETENDRIL_BRACERS]),
      );
      expect(fen.uniques, isNot(contains(ItemId.CROWQUILL_CROWN)));
      expect(fen.uniques, isNot(contains(ItemId.CROWQUILL_BRACERS)));
      final rolled = {
        for (final r in _def(EntityId.FENMAW_BLOOM).rolledBonusDrops)
          for (final d in r.entries) d.id,
      };
      expect(
        rolled,
        containsAll([ItemId.THORNPETAL_CIRCLET, ItemId.SNARETENDRIL_BRACERS]),
      );
    });

    test('hauls the swamp\'s combat herb in bulk', () {
      final mirecap = _def(
        EntityId.FENMAW_BLOOM,
      ).itemDrops.flattened.singleWhere((d) => d.id == ItemId.MIRECAP);
      expect(mirecap.lowCount, 20);
      expect(mirecap.highCount, 40);
    });
  });

  group('Blackmire fixes', () {
    Set<ItemId> all(EntityId id) => {
      for (final d in _def(id).itemDrops.flattened) d.id,
      for (final r in _def(id).rolledBonusDrops)
        for (final d in r.entries.flattened) d.id,
    };

    test('mudlurcs drop tanned leather, one potion, and no shell', () {
      for (final id in const [EntityId.MUDLURC, EntityId.MUDLURC_WARRIOR]) {
        final ids = all(id);
        expect(ids.where((i) => i.name.startsWith('THICK_LEATHER')), isEmpty);
        expect(
          ids.where((i) => i.name.startsWith('TANNED_LEATHER')),
          isNotEmpty,
          reason: id.name,
        );
        expect(ids.where((i) => i.name.endsWith('_SHELL')), isEmpty);
        expect(ids.where((i) => i.name.endsWith('_POTION')), hasLength(1));
        expect(
          _def(id).itemDrops.where((d) => d.id == ItemId.FISHBONE_DAGGER),
          hasLength(1),
          reason: id.name,
        );
      }
    });

    test('the fungal monster drops no minor potions', () {
      expect(
        all(EntityId.FUNGAL_MONSTER).where((i) => i.name.startsWith('MINOR_')),
        isEmpty,
      );
    });

    test(
      'the moss golem is short: steel, no mithril, no gear, one gem roll',
      () {
        final ids = all(EntityId.MOSS_GOLEM);
        expect(ids, isNot(contains(ItemId.MITHRIL_BAR)));
        expect(ids, isNot(contains(ItemId.MITHRIL_ORE)));
        expect(
          ids.where((i) => i.definition is EquipmentItemDefinition),
          isEmpty,
        );
        expect(ids.where((i) => i.name.endsWith('_POTION')), isEmpty);
        final gemRolls = _def(EntityId.MOSS_GOLEM).rolledBonusDrops.where(
          (r) => r.entries.any((e) => e.id == ItemId.TOPAZ),
        );
        expect(gemRolls, hasLength(1));
      },
    );

    test('the primordial ooze hauls runes', () {
      final rune = _def(
        EntityId.PRIMORDIAL_OOZE,
      ).itemDrops.flattened.singleWhere((d) => d.id == ItemId.ENCHANTING_RUNE);
      expect(rune.lowCount, 5);
    });

    test('names are distinct', () {
      expect(EntityId.MUDLURC_WARRIOR.definition.name, 'Mudlurc Warrior');
      expect(EntityId.SLIME.definition.name, 'Bog Slime');
    });
  });

  group('the Mossheart Colossus', () {
    final fen = DungeonId.DROWNED_FEN.definition;

    test('ends the Drowned Fen in the Murkjaw Matriarch\'s place', () {
      expect(
        fen.entries.last.entities.last.entityId,
        EntityId.MOSSHEART_COLOSSUS,
      );
      final def = _def(EntityId.MOSSHEART_COLOSSUS);
      expect(def.isDungeonBoss, isTrue);
      expect(def.archetype, mossGolem);
      expect(def.level, 89);
    });

    test('drops its two moss pieces, which replaced the matriarch\'s', () {
      expect(
        fen.uniques,
        containsAll([ItemId.MOSSBOUND_LEGGUARDS, ItemId.MOSSHEART_CHARM]),
      );
      expect(fen.uniques, isNot(contains(ItemId.MURKJAW_LEGGUARDS)));
      expect(fen.uniques, isNot(contains(ItemId.MURKJAW_FANG_CHARM)));
      for (final path in [
        'assets/icons/items/mossbound_legguards.png',
        'assets/icons/items/mossheart_charm.png',
      ]) {
        expect(File(path).existsSync(), isTrue, reason: path);
      }
    });

    test('hauls coal in bulk and a gem every kill', () {
      final def = _def(EntityId.MOSSHEART_COLOSSUS);
      expect(
        def.itemDrops.flattened
            .singleWhere((d) => d.id == ItemId.COAL)
            .lowCount,
        20,
      );
      final gem = def.rolledBonusDrops.singleWhere(
        (r) => r.entries.any((e) => e.id == ItemId.TOPAZ),
      );
      expect(gem.chance, 1.0);
    });
  });
}

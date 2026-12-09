import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/drop_tables.dart';
import 'package:rpg/catalogs/rarity.dart';
import 'package:rpg/services/weighted_drop_table_service.dart';
import 'package:rpg/catalogs/dungeons/dungeons.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/entities/entity_id.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/zones/zone_id.dart';
import 'package:rpg/data/item_drop_type.dart';
import 'package:rpg/data/skill_data.dart';

/// Every item a drop list can land on, nested tables flattened.
Set<ItemId> idsIn(List<ItemDropType> drops) => {
  for (final d in drops)
    if (d is NestedDrop) ...idsIn(d.table) else d.id,
};

EncounterEntityDefinition combat(EntityId id) =>
    id.definition as EncounterEntityDefinition;

void main() {
  test('skeleton and zombie both leave an ichor part; only the zombie '
      'rots', () {
    expect(
      idsIn(combat(EntityId.ZOMBIE).itemDrops),
      contains(ItemId.ROTTEN_FLESH),
    );
    expect(
      idsIn(combat(EntityId.SKELETON).itemDrops),
      isNot(contains(ItemId.ROTTEN_FLESH)),
    );
    for (final id in [EntityId.SKELETON, EntityId.ZOMBIE]) {
      expect(
        (combat(id) as CombatEntityDefinition).archetype.reagentFamily,
        ReagentFamily.ICHOR,
      );
    }
  });

  test('the skeleton\'s gear comes from the class roll alone, at common', () {
    final def = combat(EntityId.SKELETON) as CombatEntityDefinition;
    expect(
      idsIn(
        def.itemDrops,
      ).where((i) => i.definition is EquipmentItemDefinition),
      isEmpty,
    );
    final gear = [
      for (final roll in def.rolledBonusDrops)
        for (final d in roll.entries)
          if (d.id.definition is EquipmentItemDefinition) d,
    ];
    expect(gear.map((d) => d.id), contains(ItemId.COPPER_SHIELD));
    expect(gear.map((d) => d.rarity).toSet(), {Rarity.COMMON});
  });

  test('the zombie alone rolls tattered cloth, as a rare bonus', () {
    final rolled = {
      for (final roll in combat(EntityId.ZOMBIE).bonusDrops)
        ...idsIn(roll.entries),
    };
    expect(rolled, {
      ItemId.TATTERED_HOOD,
      ItemId.TATTERED_CLOAK,
      ItemId.TATTERED_WRAPS,
      ItemId.TATTERED_SHOES,
    });
    expect(combat(EntityId.SKELETON).bonusDrops, isEmpty);
  });

  test('tattered cloth sits on the second rung, one focus a piece', () {
    for (final id in [
      ItemId.TATTERED_HOOD,
      ItemId.TATTERED_CLOAK,
      ItemId.TATTERED_WRAPS,
      ItemId.TATTERED_SHOES,
    ]) {
      final def = id.definition as EquipmentItemDefinition;
      expect(def.fibLevel, 2, reason: id.name);
      expect(def.catalogSecondaries, hasLength(4), reason: id.name);
    }
    // the four rags lean four different ways
    expect({
      for (final id in [
        ItemId.TATTERED_HOOD,
        ItemId.TATTERED_CLOAK,
        ItemId.TATTERED_WRAPS,
        ItemId.TATTERED_SHOES,
      ])
        (id.definition as EquipmentItemDefinition).catalogSecondaries!.first,
    }, hasLength(4));
  });

  test('the wraith haunts the darkwood and sheds ichor, not rags', () {
    expect(
      (combat(EntityId.WRAITH) as CombatEntityDefinition)
          .archetype
          .reagentFamily,
      ReagentFamily.ICHOR,
    );
    // the zombie's rags are tier 2, a rung under what a level-89 wraith drops
    expect(combat(EntityId.WRAITH).bonusDrops, isEmpty);
    final found = ZoneId.DARKWOOD_FOREST.definition.discoverableEntities.any(
      (e) => e.id == EntityId.WRAITH,
    );
    expect(found, isTrue);
  });

  test('the uncommon bear drops what a bear does, and more of it', () {
    // what each writes or inherits: the class lines and junk are derived
    // the same for both (monster_loot_rules_test.dart covers them)
    final base =
        (combat(EntityId.BEAR) as CombatEntityDefinition).baseItemDrops;
    final uncommon = (combat(EntityId.BEAR_UNCOMMON) as CombatEntityDefinition)
        .baseItemDrops;
    // every bear drops its tier's hide on the kill (hideDrop); the uncommon
    // writes a bulk stack of it on top, which a plain bear has no line for
    final hide = (EntityId.BEAR_UNCOMMON.definition as CombatEntityDefinition)
        .hideDrop!
        .entries
        .single
        .id;
    expect(idsIn(uncommon), {...idsIn(base), hide});
    for (final drop in uncommon.where((d) => d.id != hide)) {
      final plain = base.firstWhere((d) => d.id == drop.id);
      expect(drop.lowCount, greaterThan(plain.lowCount), reason: '${drop.id}');
    }
  });

  test('the spider den runs three floors, each ending on its own boss', () {
    final floors = DungeonId.SPIDER_DEN.definition.entries;
    expect(floors.map((f) => f.name), [
      'Webbed Thicket',
      'Cocoon Hollow',
      "Broodmother's Lair",
    ]);
    expect(floors.map((f) => f.entities.last.entityId), [
      EntityId.THICKET_WEAVER,
      EntityId.THICKET_ZOMBIE,
      EntityId.SPIDER_BROODMOTHER,
    ]);
    expect(
      floors.first.entities.map((e) => (e.entityId, e.count)),
      containsAll([
        (EntityId.GIANT_SPIDER_UNCOMMON, 12),
        (EntityId.GIANT_BAT_UNCOMMON, 6),
      ]),
    );
  });

  test('black weapons match steel, and a wraith can drop the greatsword', () {
    const pairs = {
      ItemId.BLACK_DAGGER: ItemId.STEEL_DAGGER,
      ItemId.BLACK_SWORD: ItemId.STEEL_SWORD,
      ItemId.BLACK_GREATSWORD: ItemId.STEEL_GREATSWORD,
    };
    pairs.forEach((black, steel) {
      final b = black.definition as WeaponItemDefinition;
      final m = steel.definition as WeaponItemDefinition;
      expect(b.materialRung, m.materialRung, reason: black.name);
      expect(b.weaponType, m.weaponType, reason: black.name);
      for (final r in Rarity.values) {
        expect(b.damageAt(r), m.damageAt(r), reason: '${black.name} $r');
      }
    });
    expect(
      idsIn(combat(EntityId.WRAITH).itemDrops),
      contains(ItemId.BLACK_GREATSWORD),
    );
  });

  test('cocoon hollow fields uncommon skeletons, and they drop something', () {
    final hollow = DungeonId.SPIDER_DEN.definition.entries[1];
    expect(
      hollow.entities.map((e) => e.entityId),
      contains(EntityId.SKELETON_UNCOMMON),
    );
    expect(combat(EntityId.SKELETON_UNCOMMON).itemDrops, isNotEmpty);
  });

  test('every giant bat and zombie variant drops what its common does', () {
    for (final (base, variants) in [
      (EntityId.GIANT_BAT, [EntityId.GIANT_BAT_UNCOMMON]),
      // the Cocooned Zombie writes its own bulk purse, as a boss does
      (EntityId.ZOMBIE, [EntityId.ZOMBIE_UNCOMMON]),
    ]) {
      // the written table; class lines follow each variant's own rung
      final ids = idsIn((combat(base) as CombatEntityDefinition).baseItemDrops);
      for (final v in variants) {
        expect(
          idsIn((combat(v) as CombatEntityDefinition).baseItemDrops),
          ids,
          reason: v.name,
        );
      }
    }
    // the rags are the overworld zombies' — a boss owns its own pieces
    // only (design/DUNGEON_LOOT_GUIDE.md)
    expect(
      combat(
        EntityId.THICKET_ZOMBIE,
      ).bonusDrops.expand((r) => r.entries).map((e) => e.id),
      isNot(contains(anyOf(tatteredClothDropTable.map((e) => e.id).toList()))),
    );
    expect(
      combat(
        EntityId.ZOMBIE,
      ).bonusDrops.expand((r) => r.entries).map((e) => e.id),
      containsAll(tatteredClothDropTable.map((e) => e.id)),
    );
  });

  test(
    'the spider den bosses drop the cloak and ring; the chest gives some at rare',
    () {
      ids(List<DropRoll> rolls) =>
          rolls.expand((r) => r.entries).map((e) => e.id);
      expect(
        ids(combat(EntityId.THICKET_WEAVER).bonusDrops),
        contains(ItemId.WEBBED_CLOAK),
      );
      expect(
        ids(combat(EntityId.THICKET_ZOMBIE).bonusDrops),
        contains(ItemId.VENOMFANG_RING),
      );
      // the bosses' pieces in the chest come at rare, their top; the chest's
      // own leggings at both of the band's
      final rare = DungeonId.SPIDER_DEN.definition.chestRolls
          .expand((r) => r.entries)
          .where((e) => e.rarity == Rarity.RARE)
          .map((e) => e.id)
          .toSet();
      expect(rare, {
        ItemId.WEBBED_CLOAK,
        ItemId.SPIDER_SILK_NECKLACE,
        ItemId.BROODSILK_LEGGINGS,
      });
    },
  );

  test(
    'the spider den chest hauls the darkwood in bulk, and its own leggings',
    () {
      final rolls = DungeonId.SPIDER_DEN.definition.chestRolls;
      final bulk = [
        for (final r in rolls)
          for (final e in r.entries)
            if (e.rarity == Rarity.COMMON) e,
      ];
      expect(
        bulk.map((e) => e.id),
        containsAll([
          ItemId.WILLOW_LOGS,
          ItemId.COAL,
          ItemId.PIKE,
          ItemId.SALMON,
          ItemId.DUSKTHORN,
          ItemId.THICK_VENOM,
          ItemId.THICK_FEATHER,
          ItemId.ROTTEN_FLESH,
        ]),
      );
      for (final e in bulk) {
        expect((e.lowCount, e.highCount), (20, 80), reason: e.id.name);
      }
      // nothing above the band: no epic necklace any more
      expect(
        rolls.expand((r) => r.entries).where((e) => e.rarity == Rarity.EPIC),
        isEmpty,
      );
      expect(
        rolls.expand((r) => r.entries).map((e) => e.id),
        contains(ItemId.BROODSILK_LEGGINGS),
      );
    },
  );
}

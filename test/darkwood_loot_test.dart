import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/entities/combat_archetype.dart';
import 'package:rpg/catalogs/entities/definition/combat_entity_definition.dart';
import 'package:rpg/catalogs/entities/entity_id.dart';
import 'package:rpg/catalogs/entities/loot_class.dart';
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

bool _isMeat(ItemId id) =>
    MeatTier.values.any((t) => t.meat == id) || id.name.endsWith('_MEAT');

void main() {
  test('every bat follows its archetype: guano and wings, no meat, no '
      'feather', () {
    for (final id in EntityId.values) {
      if (id.definition case CombatEntityDefinition(
        :final archetype,
      ) when archetype == giantBat) {
        expect(_all(id).where(_isMeat), isEmpty, reason: id.name);
        expect(
          _all(id).where((i) => i.name.endsWith('_FEATHER')),
          isEmpty,
          reason: id.name,
        );
      }
    }
  });

  test('spiders drop no meat and always their venom', () {
    for (final id in const [
      EntityId.GIANT_SPIDER,
      EntityId.GIANT_SPIDER_UNCOMMON,
    ]) {
      expect(_all(id).where(_isMeat), isEmpty, reason: id.name);
      expect(_def(id).reagentDrop!.chance, 1.0, reason: id.name);
    }
  });

  test(
    'the Thicket Weaver drops no meat, silk in bulk and a pile of venom',
    () {
      const weaver = EntityId.THICKET_WEAVER;
      expect(_all(weaver).where(_isMeat), isEmpty);
      expect(
        _main(weaver).singleWhere((d) => d.id == ItemId.SILK).count,
        greaterThanOrEqualTo(20),
      );
      expect(
        _def(weaver).reagentDrop!.entries.single.count,
        greaterThan(CombatEntityDefinition.bossReagentHigh),
      );
    },
  );

  test('skeletons are short: no flesh, no gear on the main table', () {
    for (final id in const [
      EntityId.SKELETON,
      EntityId.SKELETON_UNCOMMON,
      EntityId.RESTLESS_SKELETON,
    ]) {
      final main = _main(id);
      expect(main.map((d) => d.id), isNot(contains(ItemId.ROTTEN_FLESH)));
      expect(
        main.where((d) => d.id.definition is EquipmentItemDefinition),
        isEmpty,
        reason: id.name,
      );
      expect(main.length, lessThanOrEqualTo(5), reason: id.name);
    }
  });

  test('a zombie has one rotten flesh line', () {
    for (final id in const [
      EntityId.ZOMBIE,
      EntityId.ZOMBIE_UNCOMMON,
      EntityId.THICKET_ZOMBIE,
    ]) {
      expect(
        _main(id).where((d) => d.id == ItemId.ROTTEN_FLESH),
        hasLength(1),
        reason: id.name,
      );
    }
  });

  test('the Cocooned Zombie drops its cocoonmail once, and a bulk purse', () {
    const boss = EntityId.THICKET_ZOMBIE;
    final ringRolls = _def(boss).rolledBonusDrops.where(
      (r) => r.entries.any((e) => e.id == ItemId.COCOONMAIL),
    );
    expect(ringRolls, hasLength(2)); // its two rarities, once each
    expect(
      _main(boss).singleWhere((d) => d.id == ItemId.COINS).count,
      greaterThanOrEqualTo(200),
    );
  });

  test('the Broodmother pays silk in bulk', () {
    expect(
      _main(
        EntityId.SPIDER_BROODMOTHER,
      ).singleWhere((d) => d.id == ItemId.SILK).count,
      greaterThanOrEqualTo(20),
    );
  });

  test('the Spider Den regulars have names of their own', () {
    final names = [
      for (final id in const [
        EntityId.GROTTO_BAT,
        EntityId.GIANT_BAT,
        EntityId.GIANT_BAT_UNCOMMON,
        EntityId.GIANT_SPIDER,
        EntityId.GIANT_SPIDER_UNCOMMON,
        EntityId.SKELETON,
        EntityId.SKELETON_UNCOMMON,
        EntityId.ZOMBIE,
        EntityId.ZOMBIE_UNCOMMON,
      ])
        id.definition.name,
    ];
    expect(names.toSet(), hasLength(names.length));
  });

  test('the metal gear roll carries no uniques and no compass or rod', () {
    for (var rung = 0; rung <= 13; rung++) {
      for (final d in LootClass.metalGearFor(rung)) {
        final def = d.id.definition as EquipmentItemDefinition;
        expect(def.catalogSecondaries, isNull, reason: d.id.name);
        expect(d.id.name, isNot(contains('COMPASS')));
        expect(d.id.name, isNot(contains('FISHING_ROD')));
      }
    }
  });
}

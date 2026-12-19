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

bool _isShell(ItemId id) => id.name.endsWith('_SHELL');

void main() {
  test('the shore crab drops no shell or ambergris, and a broken carapace', () {
    final all = _all(EntityId.SHORE_CRAB);
    expect(all.where(_isShell), isEmpty);
    expect(all, isNot(contains(ItemId.AMBERGRIS)));
    expect(all, contains(ItemId.BROKEN_CARAPACE));
    expect(ItemId.BROKEN_CARAPACE.definition.quality, Rarity.JUNK);
  });

  test('the naga table is short: no shell, weapons or potion spread', () {
    final all = _all(EntityId.NAGA);
    expect(all.where(_isShell), isEmpty);
    expect(_main(EntityId.NAGA).length, lessThanOrEqualTo(8));
    expect(
      _main(
        EntityId.NAGA,
      ).where((d) => d.id.definition is EquipmentItemDefinition),
      isEmpty,
    );
    expect(all.where((i) => i.name.endsWith('_POTION')), hasLength(1));
  });

  test('the tidal elemental is the minor water elemental scaled: motes, no '
      'reagent part', () {
    final def = _def(EntityId.TIDAL_ELEMENTAL);
    expect(def.archetype, minorWaterElemental);
    expect(def.reagentDrop, isNull);
    expect(_all(EntityId.TIDAL_ELEMENTAL), contains(ItemId.MOTE_OF_WATER));
    expect(_all(EntityId.TIDAL_ELEMENTAL), isNot(contains(ItemId.LAKE_SPONGE)));
  });

  test('the sea serpent drops no metal gear', () {
    for (final item in _all(EntityId.SEA_SERPENT)) {
      expect(item.definition, isNot(isA<EquipmentItemDefinition>()));
    }
  });

  test('the sea serpent sheds barnacles, not sea-worn scales', () {
    final all = _all(EntityId.SEA_SERPENT);
    expect(all, isNot(contains(ItemId.SEA_WORN_SCALE)));
    expect(all, contains(ItemId.BARNACLE_CLUSTER));
  });

  test('elementals carry one line per enchanting item', () {
    for (final id in EntityId.values) {
      if (id.definition case CombatEntityDefinition(
        :final archetype,
        :final itemDrops,
      ) when archetype.lootClass == LootClass.ELEMENTAL) {
        final ids = [for (final d in itemDrops.flattened) d.id];
        expect(ids.toSet().length, ids.length, reason: id.name);
      }
    }
  });

  test('Brinedeep bosses: steel bars, no class gear, bulk hauls', () {
    for (final boss in const [
      EntityId.BRINECRUSHER,
      EntityId.NAGA_TIDECALLER,
      EntityId.LEVIATHAN,
    ]) {
      final all = _all(boss);
      expect(all, isNot(contains(ItemId.MITHRIL_BAR)), reason: boss.name);
      expect(all, isNot(contains(ItemId.ADAMANTITE_BAR)), reason: boss.name);
    }
    expect(_def(EntityId.NAGA_TIDECALLER).dropsClassBonus, isFalse);
    for (final (boss, raw, cooked) in const [
      (EntityId.BRINECRUSHER, ItemId.CRAB_MEAT, ItemId.COOKED_CRAB_MEAT),
      (EntityId.LEVIATHAN, ItemId.PRIME_MEAT, ItemId.COOKED_PRIME_MEAT),
    ]) {
      expect(
        _main(boss).singleWhere((d) => d.id == raw).lowCount,
        20,
        reason: boss.name,
      );
      expect(
        _main(boss).map((d) => d.id),
        isNot(contains(cooked)),
        reason: boss.name,
      );
    }
    final amber = _def(EntityId.NAGA_TIDECALLER).rolledBonusDrops.singleWhere(
      (r) => r.entries.any((e) => e.id == ItemId.AMBERGRIS),
    );
    expect(amber.chance, 1.0);
  });
}

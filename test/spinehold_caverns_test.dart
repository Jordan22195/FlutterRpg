import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/dungeons/dungeons.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/data/item_drop_type.dart';
import 'package:rpg/data/equipment_data.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/services/weighted_drop_table_service.dart';

// Spinehold Caverns (design/DUNGEON_LOOT_GUIDE.md): the first tier-6
// dungeon. Three level-377 bosses, two tier-6 pieces off each, and an
// Attack helm of its own in the chest.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final caverns = DungeonId.SPINEHOLD_CAVERNS.definition;

  EquipmentItemDefinition eq(ItemId id) =>
      id.definition as EquipmentItemDefinition;
  int tierOf(ItemId id) => eq(id).fibLevel - eq(id).fibOffset;
  SkillId lead(ItemId id) => eq(id).catalogSecondaries!.first;
  CombatEntityDefinition combat(EntityId id) =>
      id.definition as CombatEntityDefinition;

  Map<ItemId, Set<Rarity>> gearIn(Iterable<DropRoll> rolls) {
    final out = <ItemId, Set<Rarity>>{};
    for (final roll in rolls) {
      for (final line in roll.entries.flattened) {
        if (line.id.definition is! EquipmentItemDefinition) continue;
        (out[line.id] ??= {}).add(line.rarity);
      }
    }
    return out;
  }

  const owned = {
    EntityId.BRIDGE_TROLL: {ItemId.TROLLHIDE_TREADS, ItemId.TOLLKEEPERS_BELT},
    EntityId.STEEL_SENTINEL: {
      ItemId.SENTINELS_BULWARK,
      ItemId.SENTINELS_GORGET,
    },
    EntityId.GREYSPINE_DRAKE: {
      ItemId.DRAKEFANG_GREATSWORD,
      ItemId.WYRMCREST_RING,
    },
  };
  const helm = ItemId.ARCHWARDENS_HELM;
  const pair = {Rarity.RARE, Rarity.EPIC};

  test('three floors, each ending on its own level-377 boss', () {
    expect(caverns.entries.map((c) => c.name), [
      'The Hollow Arch',
      'The High Gallery',
      "The Drake's Roost",
    ]);
    expect(caverns.entries.map((c) => c.entities.last.entityId), [
      EntityId.BRIDGE_TROLL,
      EntityId.STEEL_SENTINEL,
      EntityId.GREYSPINE_DRAKE,
    ]);
    for (final card in caverns.entries) {
      expect(combat(card.entities.last.entityId).level, 377);
      expect(combat(card.entities.last.entityId).isDungeonBoss, isTrue);
    }
  });

  test('every piece is tier 6 and carries four secondaries', () {
    for (final id in [...owned.values.expand((e) => e), helm]) {
      expect(tierOf(id), 6, reason: id.name);
      expect(eq(id).catalogSecondaries, hasLength(4), reason: id.name);
    }
  });

  test('the pieces and their leads are the ones asked for', () {
    expect(eq(ItemId.TROLLHIDE_TREADS).armorSlot, ArmorSlots.FEET);
    expect(eq(ItemId.TOLLKEEPERS_BELT).armorSlot, ArmorSlots.WAIST);
    expect(eq(ItemId.SENTINELS_BULWARK).armorSlot, ArmorSlots.OFFHAND);
    expect(eq(ItemId.SENTINELS_GORGET).armorSlot, ArmorSlots.NECK);
    expect(
      (ItemId.DRAKEFANG_GREATSWORD.definition as WeaponItemDefinition)
          .weaponType,
      WeaponTypeId.GREATSWORD,
    );
    expect(eq(ItemId.WYRMCREST_RING).armorSlot, ArmorSlots.FINGER);
    expect(eq(helm).armorSlot, ArmorSlots.HEAD);
    expect(eq(helm).statWeights.keys.first, SkillId.ATTACK);

    expect(lead(ItemId.TROLLHIDE_TREADS), SkillId.SPEED);
    expect(lead(ItemId.TOLLKEEPERS_BELT), SkillId.RECOVERY);
    expect(lead(ItemId.SENTINELS_BULWARK), SkillId.STAMINA);
    expect(lead(ItemId.SENTINELS_GORGET), SkillId.STRENGTH);
    expect(lead(ItemId.DRAKEFANG_GREATSWORD), SkillId.SPEED);
    expect(lead(ItemId.WYRMCREST_RING), SkillId.STRENGTH);
    expect(lead(helm), SkillId.SPEED);
  });
}

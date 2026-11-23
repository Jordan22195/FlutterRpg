import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/data/equipment_data.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/game_session.dart';

/// A save must load whatever ids it holds: one the catalog renamed comes
/// back as its new self, one it no longer knows at all is left out — never
/// a load that fails. Goes through GameSessionFactory.create, the real load
/// path, not fromJson alone.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  GameSession reload(
    Map<String, dynamic> Function(Map<String, dynamic>) tamper,
  ) {
    final factory = GameSessionFactory();
    final catalogs = factory.catalog1();
    final save = factory.newGame(catalogs);
    final decoded = tamper(
      jsonDecode(jsonEncode(save.toJson())) as Map<String, dynamic>,
    );
    return factory.create(
      save: SaveGameData.fromJson(decoded),
      catalogs: catalogs,
      vsync: const TestVSync(),
    );
  }

  Map<String, dynamic> piece(String id, {String quality = 'COMMON'}) => {
    'id': id,
    'count': 1,
    'instanceId': 'test-$id',
    'quality': quality,
    'secondaryRolls': quality == 'RARE' ? ['SPEED', 'STAMINA'] : <String>[],
    'enchantName': '',
    'enchantBonus': <String, dynamic>{},
  };

  test('an id the catalog does not know is skipped everywhere', () {
    const bogus = 'NOT_AN_ITEM_ANY_MORE';
    final session = reload((json) {
      final inv = json['inventoryData'] as Map<String, dynamic>;
      (inv['items'] as Map<String, dynamic>)[bogus] = 3;
      (inv['items'] as Map<String, dynamic>)['THIN_HIDE'] = 2;
      (inv['equipment'] as List).add(piece(bogus));
      (inv['obtained'] as Map<String, dynamic>)[bogus] = <String>[];

      final player = json['playerData'] as Map<String, dynamic>;
      final equip = player['equipmentData'] as Map<String, dynamic>;
      (equip['armorEquipment'] as Map<String, dynamic>)['HEAD'] = piece(bogus);
      equip['equipedFood'] = bogus;
      final buffs = player['buffData'] as Map<String, dynamic>;
      (buffs['globalBuffs'] as Map<String, dynamic>)[bogus] = {'id': bogus};
      return json;
    });

    final save = session.saveGameData;
    expect(save.inventoryData.itemMap[ItemId.THIN_HIDE], 2);
    expect(
      save.inventoryData.itemMap.keys.map((i) => i.name),
      isNot(contains(bogus)),
    );
    expect(
      save.inventoryData.equipment.map((e) => e.id.name),
      isNot(contains(bogus)),
    );
    final equipment = save.playerData.equipmentData;
    expect(equipment.armorEquipment[ArmorSlots.HEAD], isNull);
    expect(equipment.equipedFood, ItemId.NULL);
    expect(save.playerData.buffData.globalBuffs, isEmpty);
  });

  test('a renamed leather piece loads as its new id, rolls intact', () {
    final session = reload((json) {
      final inv = json['inventoryData'] as Map<String, dynamic>;
      (inv['equipment'] as List).add(
        piece('LIGHT_LETHER_CHEST', quality: 'RARE'),
      );
      (inv['items'] as Map<String, dynamic>)['COW_HIDE'] = 4;
      final player = json['playerData'] as Map<String, dynamic>;
      final equip = player['equipmentData'] as Map<String, dynamic>;
      (equip['armorEquipment'] as Map<String, dynamic>)['HANDS'] = piece(
        'HEAVY_DEMONHIDE_GLOVES',
        quality: 'RARE',
      );
      return json;
    });

    final save = session.saveGameData;
    final chest = save.inventoryData.equipment.firstWhere(
      (e) => e.id == ItemId.ROUGH_LEATHER_CHEST,
    );
    expect(chest.quality, Rarity.RARE);
    expect(chest.secondaryRolls, containsAll([SkillId.SPEED, SkillId.STAMINA]));

    final gloves =
        save.playerData.equipmentData.armorEquipment[ArmorSlots.HANDS]!;
    expect(gloves.id, ItemId.MYTHIC_HIDE_GLOVES);
    expect(gloves.quality, Rarity.RARE);

    // a legacy hide is kept, and still has a tan to go to
    expect(save.inventoryData.itemMap[ItemId.COW_HIDE], 4);
  });
}

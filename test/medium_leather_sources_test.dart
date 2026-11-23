import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/data/item_drop_type.dart';

// Medium leather is tier 1, a tier no monster rung drops (rungs 0-6 drop
// tier 0, 7-8 tier 2: test/monster_drop_rung_test.dart), so the trading post
// rotates every piece of it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final mediumLeather = {
    for (final id in ItemId.values)
      // the cloak is stitched, never sold or dropped
      if (id.name.startsWith('TANNED_LEATHER_') &&
          id != ItemId.TANNED_LEATHER_CLOAK)
        id,
  };

  test('the trading post sells every medium leather piece', () {
    final shop = EntityId.TRADING_POST.definition as ShopEntityDefinition;
    final sold = {
      for (final e in shop.shopStockPool)
        if (mediumLeather.contains(e.itemId)) e.itemId,
    };
    expect(sold, mediumLeather);
  });

  test('no monster drops medium leather', () {
    for (final id in EntityId.values) {
      final def = id.definition;
      if (def is! CombatEntityDefinition) continue;
      final drops = [
        ...def.itemDrops.flattened,
        for (final roll in def.rolledBonusDrops) ...roll.entries.flattened,
      ];
      expect(
        drops.where((d) => mediumLeather.contains(d.id)),
        isEmpty,
        reason: id.name,
      );
    }
  });
}

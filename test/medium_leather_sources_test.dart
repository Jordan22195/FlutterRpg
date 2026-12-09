import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/data/item_drop_type.dart';

// The trading post rotates every piece of medium (tanned) leather. Since the
// leather tiers moved up, tanned is tier 2 and the rung 7–8 hide beasts drop
// it too (test/monster_drop_rung_test.dart).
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
}

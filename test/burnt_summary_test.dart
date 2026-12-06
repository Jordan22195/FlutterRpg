import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/data/ObjectStack.dart';
import 'package:rpg/widgets/crafting_info_panel.dart';

// 6 raw meat gave 2 cooked and the screen never said why: the cooked tab now
// states how many of the cooks burnt.
void main() {
  test('burntFoodCount sums only burnt food stacks', () {
    expect(
      burntFoodCount([
        ObjectStack(id: ItemId.COOKED_CHICKEN, count: 2),
        ObjectStack(id: ItemId.BURNT_FOOD, count: 4),
      ]),
      4,
    );
    expect(
      burntFoodCount([ObjectStack(id: ItemId.COOKED_CHICKEN, count: 2)]),
      0,
    );
  });
}

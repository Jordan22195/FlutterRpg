import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/definition/equipment_item_definition.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/data/item_drop_type.dart';

/// The gear a monster drops sits on a tier tied to the monster's own rung:
///
/// - monsters on rungs 0–6 drop tier-0 gear
/// - monsters on rungs 7–8 drop tier-2 gear
/// - monsters on rung 9 and up drop gear 6 tiers below their rung
///
/// The item's rung is its [EquipmentItemDefinition.fibTier] — the tier
/// before the slot offset — so a helm and a chestplate from the same
/// monster read the same.
int expectedDropTier(int monsterFib) {
  if (monsterFib <= 6) return 0;
  if (monsterFib <= 8) return 2;
  return monsterFib - 6;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every piece of gear a monster drops is on its rung\'s tier', () {
    final failures = <String>[];
    for (final entityId in EntityId.values) {
      final monster = entityId.definition;
      if (monster is! CombatEntityDefinition) continue;
      final expected = expectedDropTier(monster.fibLevel);
      final drops = <ItemDropType>[
        ...monster.itemDrops.flattened,
        for (final roll in monster.rolledBonusDrops) ...roll.entries.flattened,
      ];
      final seen = <ItemId>{};
      for (final drop in drops) {
        final item = drop.id.definition;
        if (item is! EquipmentItemDefinition) continue;
        if (!seen.add(drop.id)) continue;
        if (item.fibTier != expected) {
          failures.add(
            '${entityId.name} (fib ${monster.fibLevel}) drops '
            '${drop.id.name} at tier ${item.fibTier}, expected $expected',
          );
        }
      }
    }
    expect(
      failures,
      isEmpty,
      reason: '${failures.length} off-tier drops:\n${failures.join('\n')}',
    );
  });
}

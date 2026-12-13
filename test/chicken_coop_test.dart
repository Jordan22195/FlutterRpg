import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/entities/entity_id.dart';
import 'package:rpg/catalogs/zones/nodes/node_id.dart';
import 'package:rpg/catalogs/zones/zone_id.dart';

/// The farm's Chicken Coop: a Southglen node that is mostly chickens.
void main() {
  const coop = NodeId.SOUTHGLEN_CHICKEN_COOP;

  test('the coop is on the farm and headlined by the chicken', () {
    expect(coop.definition.zone, ZoneId.TUTORIAL_FARM);
    expect(NodeId.inZone(ZoneId.TUTORIAL_FARM), contains(coop));
    expect(coop.definition.rates.first.entity, EntityId.CHICKEN);
  });

  test('most of the coop\'s table is chickens', () {
    final rates = coop.definition.rates;
    final total = rates.fold<double>(0, (s, r) => s + r.scale);
    final chickens = rates
        .where((r) => r.entity == EntityId.CHICKEN)
        .fold<double>(0, (s, r) => s + r.scale);
    expect(chickens / total, greaterThanOrEqualTo(0.75));
  });

  test('the coop opens no earlier than the chicken does on the farm', () {
    // no other Southglen node puts the chicken on top
    for (final n in NodeId.inZone(ZoneId.TUTORIAL_FARM)) {
      if (n == coop) continue;
      expect(n.definition.rates.first.entity, isNot(EntityId.CHICKEN));
    }
    expect(coop.definition.unlockLevel, 2);
  });
}

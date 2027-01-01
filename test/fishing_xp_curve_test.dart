import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/data/item_drop_type.dart';
import 'package:rpg/data/skill_data.dart';

import 'support/gathering_curve.dart';
import 'support/pacing_model.dart';

/// Fishing pays for going further out: from the level its zone opens, the
/// deepest water in reach is worth the most xp an hour to a player in the
/// previous tier's skilling set. The xp is on the fish, so what a water is
/// worth is what bites there.
///
/// The Delta Channels and the Murky Marsh are side waters, kept for what
/// else they give, and are off the ladder.
void main() {
  late PacingModel model;

  setUp(() => model = PacingModel());
  tearDown(() => model.dispose());

  const ladder = [
    EntityId.TRANQUIL_POND,
    EntityId.CREEK,
    EntityId.RIVER,
    EntityId.DEEP_POND,
    EntityId.LAKE,
    EntityId.OCEAN,
  ];

  test('the hardest water in reach pays the most xp an hour', () {
    expectHardestPaysBest(gatheringCurve(model, SkillId.FISHING), ladder);
  });

  test('a new water is hard with the tool alone and easy in the set', () {
    expectGearMatters(model, ladder.skip(1).toList());
  });

  // the Lake stands in no real zone yet, so the curve above never meets it
  test('the lake would out-earn the small lake once placed', () {
    for (var level = 60; level < 99; level++) {
      model.setPeer(level);
      double rate(EntityId id) => model.workFor(id, SkillId.FISHING)!.xpPerHour;
      final lake = rate(EntityId.LAKE);
      expect(lake, greaterThan(rate(EntityId.DEEP_POND)), reason: '$level');
      if (level >= 80) {
        expect(rate(EntityId.OCEAN), greaterThan(lake), reason: '$level');
      }
    }
  });

  test('a new fish never lowers what a catch is worth', () {
    for (final id in EntityId.values) {
      final def = id.definition;
      if (def is! FishingEntityDefinition) continue;
      // the fish alone: the marsh's reagents come in as it levels, and pay
      // no xp on purpose
      final fish = [
        for (final e in def.itemDrops.flattened)
          if (e.id.definition.xpValue > 0) e,
      ];
      var last = 0.0;
      for (final level in {for (final f in fish) f.unlockLevel}) {
        final open = fish.where((f) => f.unlockLevel <= level);
        final worth =
            open.fold(0.0, (s, f) => s + f.weight * f.id.definition.xpValue) /
            open.fold(0.0, (s, f) => s + f.weight);
        expect(worth, greaterThan(last), reason: '${id.name} at $level');
        last = worth;
      }
    }
  });

  test('the marsh trades xp for its reagents', () {
    final curve = gatheringCurve(model, SkillId.FISHING);
    for (final rates in curve.values) {
      final marsh = rates[EntityId.MURKY_MARSH];
      if (marsh == null) continue;
      expect(marsh, lessThan(rates[EntityId.RIVER]!));
    }
  });
}

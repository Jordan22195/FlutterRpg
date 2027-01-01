import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/data/skill_data.dart';

import 'support/gathering_curve.dart';
import 'support/pacing_model.dart';

/// Mining pays for the harder vein, the way Woodcutting does for the harder
/// tree: from the level its zone opens, for a player in the previous tier's
/// skilling set.
void main() {
  late PacingModel model;

  setUp(() => model = PacingModel());
  tearDown(() => model.dispose());

  const ladder = [
    EntityId.COPPER,
    EntityId.IRON,
    EntityId.COAL_VEIN,
    EntityId.MITHRIL_VEIN,
    EntityId.ADAMANTITE_VEIN,
    EntityId.RUNITE_VEIN,
    EntityId.DRAGONITE_VEIN,
  ];

  test('the hardest vein in reach pays the most xp an hour', () {
    expectHardestPaysBest(gatheringCurve(model, SkillId.MINING), ladder);
  });

  test('a new vein is hard with the tool alone and easy in the set', () {
    expectGearMatters(model, ladder.skip(1).toList());
  });

  test('a side vein is as hard as its rung and pays the same a point', () {
    EncounterEntityDefinition def(EntityId id) =>
        id.definition as EncounterEntityDefinition;
    for (final (side, rung) in [
      (EntityId.GOLD_VEIN, EntityId.COAL_VEIN),
      (EntityId.GEM_VEIN, EntityId.MITHRIL_VEIN),
    ]) {
      expect(def(side).xpPerHp, def(rung).xpPerHp);
      expect(def(side).defence, def(rung).defence);
    }
  });
}

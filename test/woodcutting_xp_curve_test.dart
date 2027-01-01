import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/data/xp_tuning.dart';

import 'support/gathering_curve.dart';
import 'support/pacing_model.dart';

/// Woodcutting pays for the harder tree: from the level its zone opens, the
/// hardest tree in reach is worth the most xp an hour to a player in the
/// previous tier's skilling set. Ranked on what an hour really pays, damage
/// wasted on the last swing included.
void main() {
  late PacingModel model;

  setUp(() => model = PacingModel());
  tearDown(() => model.dispose());

  const ladder = [
    EntityId.TREE,
    EntityId.OAK_TREE,
    EntityId.WILLOW_TREE,
    EntityId.MAPLE_TREE,
    EntityId.YEW_TREE,
    EntityId.MAGIC_TREE,
  ];

  test('the hardest tree in reach pays the most xp an hour', () {
    expectHardestPaysBest(gatheringCurve(model, SkillId.WOODCUTTING), ladder);
  });

  test('a new tree is hard with the tool alone and easy in the set', () {
    expectGearMatters(model, ladder.skip(1).toList());
  });

  test('a fell pays its hitpoints at the tree\'s own xp', () {
    final oak = EntityId.OAK_TREE.build() as EncounterEntity;
    final def = EntityId.OAK_TREE.definition as EncounterEntityDefinition;
    expect(
      model.session.worldController.entityDetails(oak).xpPerUnit,
      closeTo(
        def.hitpoints * def.xpPerHp * xpRateOf(SkillId.WOODCUTTING),
        1e-9,
      ),
    );
  });

  test('the bog tree works as the willow does', () {
    final bog = EntityId.BOG_TREE.definition as EncounterEntityDefinition;
    final willow = EntityId.WILLOW_TREE.definition as EncounterEntityDefinition;
    expect(bog.xpPerHp, willow.xpPerHp);
    expect(bog.defence, willow.defence);
  });
}

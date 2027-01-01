import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/data/skill_data.dart';

import 'support/gathering_curve.dart';
import 'support/pacing_model.dart';

/// Every herb has its time: a new one need not be the best xp an hour the
/// level it opens, but each one growing in a zone is the best at some level
/// for a player in the previous tier's skilling set
/// (design/GATHERING_PLAN.md).
void main() {
  test('every placed herb is the best xp an hour at some level', () {
    final model = PacingModel();
    final curve = gatheringCurve(model, SkillId.HERBALISM);
    final placed = {for (final rates in curve.values) ...rates.keys};
    expect(placed, hasLength(greaterThan(10)));
    expect(bestBy(curve).values.toSet(), placed);
    model.dispose();
  });
}

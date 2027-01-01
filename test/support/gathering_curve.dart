import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/data/skill_data.dart';

import 'pacing_model.dart';

/// What [skill] can be trained on at each level from 1 to 98, for a peer in
/// the previous tier's skilling set: the xp an hour of every node in a zone
/// that level can stand in (design/GATHERING_PLAN.md).
Map<int, Map<EntityId, double>> gatheringCurve(
  PacingModel model,
  SkillId skill,
) => {
  for (var level = 1; level < 99; level++)
    level: () {
      model.setPeer(level);
      final found = {
        for (final zone in model.reachable()) ...model.supply(zone).keys,
      };
      return {
        for (final id in found)
          if (id.definition case EncounterEntityDefinition(
            entityType: final s,
          ) when s == skill)
            if (model.workFor(id, skill) case final work?) id: work.xpPerHour,
      };
    }(),
};

/// The best thing to work at each level of [curve].
Map<int, EntityId> bestBy(Map<int, Map<EntityId, double>> curve) => {
  for (final MapEntry(key: level, value: rates) in curve.entries)
    level: rates.entries.reduce((a, b) => b.value > a.value ? b : a).key,
};

/// Holds [curve] to paying for the hardest node of [ladder] in reach: at
/// every level it is worth more an hour than each easier one.
void expectHardestPaysBest(
  Map<int, Map<EntityId, double>> curve,
  List<EntityId> ladder,
) {
  for (final MapEntry(key: level, value: rates) in curve.entries) {
    final reached = ladder.where(rates.containsKey).toList();
    for (final lower in reached.take(reached.length - 1)) {
      expect(
        rates[reached.last],
        greaterThan(rates[lower]!),
        reason: 'at $level, ${lower.name} out-earns ${reached.last.name}',
      );
    }
  }
}

/// Holds each of [nodes] to being hard work on the level it opens with the
/// tool alone, and comfortable in that level's own skilling set.
void expectGearMatters(PacingModel model, List<EntityId> nodes) {
  for (final id in nodes) {
    final def = id.definition as EncounterEntityDefinition;
    double hitIn(SkillingSet worn) {
      model
        ..skillingSet = worn
        ..setPeer(def.requiredLevel)
        ..wearSkillingSet(def.entityType);
      return model.session.worldController
          .entityDetails(id.build() as EncounterEntity)
          .playerHitChance;
    }

    expect(hitIn(SkillingSet.none), inInclusiveRange(.45, .65), reason: '$id');
    expect(hitIn(SkillingSet.full), greaterThan(.8), reason: '$id');
  }
  model.skillingSet = SkillingSet.previous;
}

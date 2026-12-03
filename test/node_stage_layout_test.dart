import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/widgets/node_stage.dart';

// A node's stage stands what it feeds on one oval platform, staggered by
// depth, the front row first: every foot on the platform, the lead (the
// entity the node is named for) near the front and never covered, and no
// other hidden.
void main() {
  const size = Size(358, NodeStageLayout.stageHeight);

  /// How much of [p]'s body — the middle of its frame, where the sprite's
  /// pixels are — the nearer placements in [all] cover, 0..1.
  double covered(NodeStagePlacement p, List<NodeStagePlacement> all) {
    Rect body(NodeStagePlacement q) {
      final s = q.sprite.width;
      return Rect.fromLTRB(
        q.foot.dx - s * 0.35,
        q.foot.dy - s * 0.85,
        q.foot.dx + s * 0.35,
        q.foot.dy,
      );
    }

    final mine = body(p);
    var sum = 0.0;
    for (final q in all) {
      if (q.depth <= p.depth) continue;
      final o = mine.intersect(body(q));
      if (o.width > 0 && o.height > 0) sum += o.width * o.height;
    }
    return sum / (mine.width * mine.height);
  }

  for (var n = 1; n <= NodeStageLayout.maxEntities; n++) {
    test('$n on the stage: on the platform, staggered, the lead clear', () {
      final placed = NodeStageLayout.place(n, size);
      expect(placed, hasLength(n));
      final oval = NodeStageLayout.platform(size);
      for (final p in placed) {
        // the foot inside the oval
        final dx = (p.foot.dx - oval.center.dx) / (oval.width / 2);
        final dy = (p.foot.dy - oval.center.dy) / (oval.height / 2);
        expect(dx * dx + dy * dy, lessThan(1));
        // nearer is bigger
        for (final q in placed) {
          if (q.depth > p.depth && q != placed.first && p != placed.first) {
            expect(q.sprite.width, greaterThan(p.sprite.width));
          }
        }
      }
      // the front pair fills first: nothing stands nearer than the first
      // two, and the rest stand behind them
      if (n > 2) {
        final front = placed.take(2).map((p) => p.depth).reduce(math.min);
        for (final p in placed.skip(2)) {
          expect(p.depth, lessThan(front - 0.3));
        }
      }
      // the lead is front and centre and nothing covers it
      final lead = placed.first;
      expect(lead.depth, greaterThanOrEqualTo(0.8));
      expect((lead.foot.dx - size.width / 2).abs(), lessThan(size.width / 8));
      expect(covered(lead, placed), 0);
      for (final p in placed) {
        expect(covered(p, placed), lessThanOrEqualTo(0.45));
      }
    });
  }

  test('past six, the rest are left off', () {
    expect(NodeStageLayout.place(8, size), hasLength(6));
    expect(NodeStageLayout.place(0, size), isEmpty);
  });
}

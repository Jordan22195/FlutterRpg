import 'package:flutter/material.dart';

import 'exploration_style.dart';

/// One goal over the Exploration tab's places: a road out still to find,
/// or the zone's shut dungeon. Its art in a small well, the count so far
/// over what it wants ("3/4", or "42%/50%" with [percent]) above a short
/// [label], and a progress bar: one segment per step, or ten for a
/// percent. Laid three to a row by [ExplorationGoalRow].
class ExplorationGoalCard extends StatelessWidget {
  const ExplorationGoalCard({
    super.key,
    required this.icon,
    required this.label,
    required this.found,
    required this.need,
    this.ready = false,
    this.percent = false,
    this.semanticsLabel,
    this.onTap,
    this.onLongPress,
  });

  /// The goal's art, about 24 across.
  final Widget icon;

  /// "Road ???", "Chest", "Ready"…
  final String label;

  /// How many of [need] steps are done.
  final int found;
  final int need;

  /// Done and waiting to be claimed: ringed and labelled in the active colour.
  final bool ready;

  /// Whether [found] and [need] are percents: shown with a % and drawn on
  /// a ten-segment bar.
  final bool percent;

  /// Segments on the bar for a [percent] goal.
  static const int percentSegments = 10;
  final String? semanticsLabel;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  static const double wellSize = 36;

  double get progress => need <= 0 ? 1 : (found / need).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final c = ExplorationColors.of(context);
    return Semantics(
      button: onTap != null,
      label:
          semanticsLabel ??
          (percent ? '$label, $found% of $need%' : '$label, $found of $need'),
      excludeSemantics: true,
      child: ExplorationTile(
        borderColor: ready ? c.active : null,
        padding: const EdgeInsets.fromLTRB(8, 7, 8, 8),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: wellSize,
                  height: wellSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: c.well, width: 2),
                    gradient: const RadialGradient(
                      center: Alignment(0, -0.2),
                      colors: [Color(0xFF22301E), Color(0xFF0D120B)],
                    ),
                  ),
                  child: SizedBox.square(dimension: 24, child: icon),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      // three cards share a phone's width: a long count
                      // shrinks to fit rather than losing what it is out of
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text.rich(
                          TextSpan(
                            text: percent ? '$found%' : '$found',
                            children: [
                              TextSpan(
                                text: percent ? '/$need%' : '/$need',
                                style: c.pixel(15, color: c.textFaint),
                              ),
                            ],
                          ),
                          key: const ValueKey('goal-count'),
                          maxLines: 1,
                          softWrap: false,
                          style: c.pixel(20, height: 1),
                        ),
                      ),
                      Text(
                        label.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: c.caps(
                          10,
                          color: ready ? c.active : c.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            LeafBar(
              key: const ValueKey('goal-bar'),
              filled: percent
                  ? (progress * percentSegments).floor()
                  : found.clamp(0, need),
              total: percent ? percentSegments : need,
            ),
          ],
        ),
      ),
    );
  }
}

/// [ExplorationGoalCard]s three to a row, any short last row left-aligned.
class ExplorationGoalRow extends StatelessWidget {
  const ExplorationGoalRow({super.key, required this.cards});

  final List<Widget> cards;

  static const int perRow = 3;
  static const double gap = 8;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        for (var i = 0; i < cards.length; i += perRow)
          Row(
            spacing: gap,
            children: [
              for (var j = i; j < i + perRow; j++)
                Expanded(
                  child: j < cards.length ? cards[j] : const SizedBox.shrink(),
                ),
            ],
          ),
      ],
    );
  }
}

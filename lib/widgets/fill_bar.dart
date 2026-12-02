import 'package:flutter/material.dart';

import '../theme/hearth_theme.dart';

class FillBar extends StatelessWidget {
  const FillBar({
    super.key,
    required this.value, // 0..1
    this.height = 6,
    this.borderRadius = 999,

    // Optional overrides
    this.backgroundColor,
    this.foregroundColor,
    this.child,
  });

  final double value;
  final double height;
  final double borderRadius;

  final Color? backgroundColor;
  final Color? foregroundColor;

  /// Optional content drawn centred on top of the fill, so a bar can carry
  /// its own readout (e.g. the hp counter) instead of needing a label
  /// beside it.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    final scheme = Theme.of(context).colorScheme;

    final bg = backgroundColor ?? context.palette.track;

    final fg = foregroundColor ?? scheme.primary;

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final fillWidth = constraints.maxWidth * v;

            return Stack(
              children: [
                Positioned.fill(child: ColoredBox(color: bg)),
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: fillWidth,
                  child: ColoredBox(color: fg),
                ),
                if (child != null) Positioned.fill(child: Center(child: child)),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// A count drawn as a row of segments, one per thing to find: the first
/// [filled] lit in [foregroundColor], the rest on the track. Reads better
/// than a smooth bar while the total is small enough to count.
class SegmentedFillBar extends StatelessWidget {
  const SegmentedFillBar({
    super.key,
    required this.filled,
    required this.total,
    this.height = 6,
    this.gap = 3,
    this.backgroundColor,
    this.foregroundColor,
    this.highlightColor,
    this.shadeColor,
  });

  final int filled;
  final int total;
  final double height;
  final double gap;
  final Color? backgroundColor;
  final Color? foregroundColor;

  /// Chunky, pixel-style segments: a lit segment gets a 2px [highlightColor]
  /// along its top and a 1px [shadeColor] along its foot, an empty one a
  /// dark line along its top, and the corners go square.
  final Color? highlightColor;
  final Color? shadeColor;

  bool get _bevel => highlightColor != null;

  /// Past this many segments the gaps eat the bar: draw it smooth.
  static const int maxSegments = 24;

  double get value => total <= 0 ? 0 : (filled / total).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ?? context.palette.track;
    final fg = foregroundColor ?? Theme.of(context).colorScheme.primary;
    if (total <= 0 || total > maxSegments) {
      return FillBar(
        value: value,
        height: height,
        borderRadius: 2,
        backgroundColor: bg,
        foregroundColor: fg,
      );
    }
    return SizedBox(
      height: height,
      child: Row(
        spacing: gap,
        children: [
          for (var i = 0; i < total; i++)
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: i < filled ? fg : bg,
                  borderRadius: _bevel ? null : BorderRadius.circular(2),
                  border: !_bevel
                      ? null
                      : i < filled
                      ? Border(
                          top: BorderSide(color: highlightColor!, width: 2),
                          bottom: BorderSide(color: shadeColor ?? fg),
                        )
                      : const Border(top: BorderSide(color: Color(0x99000000))),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

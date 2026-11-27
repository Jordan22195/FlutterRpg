import 'package:flutter/material.dart';

import '../theme/hearth_text.dart';
import '../theme/hearth_theme.dart';
import '../utilities/image_resolver.dart';
import 'empty_state.dart';
import 'place_tile.dart';

/// One of a zone's stations or shops, as a short horizontal card: the
/// sprite on the left, the name over a one-line subtitle beside it. Always
/// there, so it carries no "found" state; the whole card is the tap target.
///
/// Two of them sit side by side in a [StationGrid].
class StationCard extends StatelessWidget {
  const StationCard({
    super.key,
    required this.name,
    required this.subtitle,
    this.id,
    this.leading,
    this.subtitleRow,
    this.subtitleColor,
    this.trailing,
    this.borderColor,
    this.dashed = false,
    this.active = false,
    this.onTap,
    this.semanticsLabel,
    this.fallbackIcon = Icons.help_outline,
  });

  /// Whose sprite leads the card; [leading] wins when both are given.
  final Enum? id;

  /// Drawn in place of [id]'s sprite, e.g. the "+" of an empty fire slot.
  final Widget? leading;
  final String name;
  final String subtitle;

  /// Drawn in place of the subtitle text, e.g. a fire's burn time.
  /// [subtitle] is still what a screen reader hears.
  final Widget? subtitleRow;
  final Color? subtitleColor;

  /// At the card's right edge, e.g. what a burning fire is giving.
  final Widget? trailing;

  /// In place of the plain border — a lit fire's warm edge.
  final Color? borderColor;

  /// An empty slot: a dashed outline on a fainter fill.
  final bool dashed;

  /// See [PlaceTile.active].
  final bool active;
  final VoidCallback? onTap;
  final String? semanticsLabel;
  final IconData fallbackIcon;

  static const double height = 54;
  static const double spriteSize = 34;
  static const double _radius = 10;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final image = id == null
        ? null
        : EnumImageProviderLookup.resolveDynamic(id!);
    final fallback = Icon(fallbackIcon, size: 26, color: palette.textMuted);
    final sprite =
        leading ??
        SizedBox.square(
          dimension: spriteSize,
          child: image == null
              ? fallback
              : Image(
                  image: image,
                  fit: BoxFit.contain,
                  // pixel art: smoothing would blur it
                  filterQuality: FilterQuality.none,
                  errorBuilder: (_, _, _) => fallback,
                ),
        );

    final side = active
        ? BorderSide(color: palette.accent, width: 2)
        : dashed
        ? BorderSide.none
        : BorderSide(color: borderColor ?? palette.border);

    Widget card = Material(
      color: palette.surface.withValues(alpha: dashed ? 0.35 : 0.6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_radius),
        side: side,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: height,
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  children: [
                    sprite,
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: HearthText.rowTitle.copyWith(
                              fontSize: 14,
                              height: 1.15,
                              color: palette.text,
                            ),
                          ),
                          const SizedBox(height: 2),
                          subtitleRow ??
                              Text(
                                subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: HearthText.rowMeta.copyWith(
                                  fontSize: 11,
                                  height: 1.15,
                                  color: subtitleColor ?? palette.textMuted,
                                ),
                              ),
                        ],
                      ),
                    ),
                    if (trailing != null) ...[
                      const SizedBox(width: 6),
                      trailing!,
                    ],
                  ],
                ),
              ),
              if (active)
                const Positioned(
                  left: 12,
                  right: 12,
                  bottom: 3,
                  child: ActiveProgressBar(
                    key: ValueKey('station-card-progress'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (dashed) {
      card = CustomPaint(
        foregroundPainter: DashedBorderPainter(
          color: palette.borderStrong,
          radius: _radius,
        ),
        child: card,
      );
    }

    return Semantics(
      button: onTap != null,
      label: semanticsLabel ?? '$name, ${PlaceTile.spoken(subtitle)}',
      excludeSemantics: true,
      child: card,
    );
  }
}

/// Station and shop cards two to a row, 8 apart. An odd one out at the end
/// takes the whole row, so the grid never ends on a gap.
class StationGrid extends StatelessWidget {
  const StationGrid({super.key, required this.cards});

  final List<Widget> cards;

  static const double gap = 8;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final half = (constraints.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final (i, card) in cards.indexed)
              SizedBox(
                width: i == cards.length - 1 && cards.length.isOdd
                    ? constraints.maxWidth
                    : half,
                child: card,
              ),
          ],
        );
      },
    );
  }
}

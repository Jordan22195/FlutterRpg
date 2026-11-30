import 'package:flutter/material.dart';

import '../theme/hearth_text.dart';
import '../theme/hearth_theme.dart';
import '../utilities/image_resolver.dart';
import 'empty_state.dart';
import 'place_tile.dart';

/// One of a zone's stations, shops or nodes, as a short horizontal tile:
/// the sprite on the left, the name over a one-line subtitle beside it; the
/// whole tile is the tap target. A node's rumour wears a silhouette on a
/// dashed edge, a locked one a lock over its sprite.
///
/// Two of them sit side by side in a [StationGrid].
class StationTile extends StatelessWidget {
  const StationTile({
    super.key,
    required this.name,
    required this.subtitle,
    this.id,
    this.leading,
    this.subtitleRow,
    this.subtitleColor,
    this.trailing,
    this.borderColor,
    this.outlineColor,
    this.dashed = false,
    this.silhouette = false,
    this.locked = false,
    this.active = false,
    this.onTap,
    this.onLongPress,
    this.semanticsLabel,
    this.fallbackIcon = Icons.help_outline,
    this.nameStyle,
    this.footBar,
    this.spriteKey,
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

  /// Rings the tile in this, 2px, in place of the plain border — a node's
  /// rarity, or the explore target's gold. [active] still wins.
  final Color? outlineColor;

  /// An empty slot or a rumour: a dashed outline on a fainter fill.
  final bool dashed;

  /// Draws the sprite as a black silhouette: a rumour's entity, not yet seen.
  final bool silhouette;

  /// Shut until a level: dimmed, with a lock over the sprite.
  final bool locked;

  /// See [PlaceTile.active].
  final bool active;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String? semanticsLabel;
  final IconData fallbackIcon;

  /// Overrides the name's style, e.g. a rumour's "? ? ?".
  final TextStyle? nameStyle;

  /// A thin bar along the foot, e.g. a node's regen or the target's HP.
  /// [active]'s action bar takes the place when both are set.
  final Widget? footBar;

  /// Keys the sprite's box, for a test to find it.
  final Key? spriteKey;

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
    Widget sprited(Widget child) => silhouette
        ? Opacity(
            opacity: 0.5,
            child: ColorFiltered(
              colorFilter: const ColorFilter.mode(
                Color(0xFF000000),
                BlendMode.srcIn,
              ),
              child: child,
            ),
          )
        : child;
    Widget sprite =
        leading ??
        SizedBox.square(
          key: spriteKey,
          dimension: spriteSize,
          child: sprited(
            image == null
                ? fallback
                : Image(
                    image: image,
                    fit: BoxFit.contain,
                    // pixel art: smoothing would blur it
                    filterQuality: FilterQuality.none,
                    errorBuilder: (_, _, _) => fallback,
                  ),
          ),
        );
    if (locked) {
      sprite = Stack(
        alignment: Alignment.center,
        children: [
          sprite,
          Icon(
            Icons.lock,
            key: const ValueKey('node-lock'),
            size: 26,
            color: palette.text.withValues(alpha: 0.85),
            shadows: [
              Shadow(blurRadius: 6, color: palette.bg.withValues(alpha: 0.9)),
            ],
          ),
        ],
      );
    }

    final side = active
        ? BorderSide(color: palette.accent, width: 2)
        : outlineColor != null
        ? BorderSide(color: outlineColor!, width: 2)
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
        onLongPress: onLongPress,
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
                            style:
                                nameStyle ??
                                HearthText.rowTitle.copyWith(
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
                )
              else if (footBar != null)
                Positioned(left: 12, right: 12, bottom: 2, child: footBar!),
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
      child: locked ? Opacity(opacity: 0.6, child: card) : card,
    );
  }
}

/// Station, shop and encounter tiles two to a row, 8 apart. An odd one out at the end
/// takes the whole row, so the grid never ends on a gap.
class StationGrid extends StatelessWidget {
  const StationGrid({super.key, required this.tiles});

  final List<Widget> tiles;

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
            for (final (i, tile) in tiles.indexed)
              SizedBox(
                width: i == tiles.length - 1 && tiles.length.isOdd
                    ? constraints.maxWidth
                    : half,
                child: tile,
              ),
          ],
        );
      },
    );
  }
}

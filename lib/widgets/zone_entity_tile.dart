import 'package:flutter/material.dart';

import '../theme/hearth_text.dart';
import '../theme/hearth_theme.dart';
import '../utilities/image_resolver.dart';
import 'empty_state.dart';
import 'icon_renderer.dart';
import 'place_tile.dart';
import 'progress_bars.dart';

/// Something found in a zone, as a tile in the explore screen's 3-column
/// discoveries grid: the sprite large across the top, and everything it
/// says gathered at the foot — the name, then centred under it what it
/// takes (a fight's level, a node's, a lock) beside how many are standing.
class ZoneEntityTile extends StatelessWidget {
  const ZoneEntityTile({
    super.key,
    required this.id,
    required this.name,
    required this.semanticsLabel,
    this.leadingCorner,
    this.count,
    this.countOf,
    this.fallbackSprite,
    this.locked = false,
    this.dimmed = false,
    this.active = false,
    this.onTap,
    this.onLongPress,
    this.outlineColor,
    this.dashed = false,
    this.silhouette = false,
    this.badge,
    this.footBar,
    this.foot,
    this.nameStyle,
  });

  /// Shown after [count] as "count / of": a node's stock against its cap.
  final int? countOf;

  /// Rings the tile in this, 2px, in place of the plain border — a node's
  /// rarity, or the explore target's gold. [active] still wins.
  final Color? outlineColor;

  /// A rumour: a dashed edge on a fainter fill.
  final bool dashed;

  /// Draws the sprite as a black silhouette: a rumour's entity, not yet seen.
  final bool silhouette;

  /// Pinned to the top-right corner, e.g. the tier the target is heading to.
  final Widget? badge;

  /// A thin bar along the foot, e.g. a node's regen or the target's HP.
  /// [active]'s action bar takes the place when both are set.
  final Widget? footBar;

  /// Drawn in place of the level-and-count line, e.g. a rumour's HP.
  final Widget? foot;

  /// Overrides the name's style, e.g. a rumour's "? ? ?".
  final TextStyle? nameStyle;

  /// Whose sprite fills the top.
  final Enum id;
  final String name;
  final String semanticsLabel;

  /// At the foot, left of the count, e.g. a sword and the level a creature
  /// is fought at.
  final Widget? leadingCorner;

  /// At the foot, as a dark pill holding the number alone; none for
  /// something that never runs out.
  final int? count;

  /// Drawn, faded, while [id] has no art yet.
  final Enum? fallbackSprite;

  /// Shut until a level or a tool: dimmed. The corner says why.
  final bool locked;

  /// Spent, like a node with nothing left: dimmed, with no lock.
  final bool dimmed;

  /// See [PlaceTile.active].
  final bool active;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  static const double height = 118;
  static const double spriteSize = 62;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final image = EnumImageProviderLookup.resolveDynamic(id);
    final sprite = fallbackSprite;
    final fallback = sprite == null
        ? Icon(Icons.help_outline, size: 30, color: palette.textMuted)
        : Opacity(
            opacity: 0.5,
            child: Center(child: IconRenderer(id: sprite, size: 32)),
          );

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

    Widget tile = Material(
      // the zone's art shows through, as the station cards' does
      color: palette.surface.withValues(alpha: dashed ? 0.3 : 0.6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: active
            ? BorderSide(color: palette.accent, width: 2)
            : outlineColor != null
            ? BorderSide(color: outlineColor!, width: 2)
            : dashed
            ? BorderSide.none
            : BorderSide(color: palette.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: SizedBox(
          height: height,
          child: Stack(
            children: [
              Positioned(
                top: 6,
                left: 0,
                right: 0,
                child: Center(
                  child: SizedBox.square(
                    key: const ValueKey('zone-entity-sprite'),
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
                  ),
                ),
              ),
              // the name sits just over the level and the count, so all
              // three read together along the tile's foot
              Positioned(
                left: 8,
                right: 8,
                bottom: 30,
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style:
                      nameStyle ??
                      HearthText.rowTitle.copyWith(
                        fontSize: 13,
                        height: 1.15,
                        color: palette.text,
                      ),
                ),
              ),
              if (foot != null)
                Positioned(left: 6, right: 6, bottom: 8, child: foot!),
              // the level and the count side by side, centred under the
              // name
              if (foot == null && (leadingCorner != null || count != null))
                Positioned(
                  left: 6,
                  right: 6,
                  bottom: 7,
                  // scaled down when a long count against its cap would
                  // run past the tile, rather than overflowing it
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      key: const ValueKey('zone-entity-foot'),
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ?leadingCorner,
                        if (leadingCorner != null && count != null)
                          const SizedBox(width: 8),
                        if (count != null)
                          ConstrainedBox(
                            constraints: const BoxConstraints(minWidth: 22),
                            child: CountPill(
                              count: count!,
                              of: countOf,
                              borderColor: palette.border,
                              height: 20,
                              fontSize: 11.5,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              if (active)
                const Positioned(
                  left: 14,
                  right: 14,
                  bottom: 2,
                  child: ActiveProgressBar(
                    key: ValueKey('place-tile-progress'),
                  ),
                )
              else if (footBar != null)
                Positioned(left: 12, right: 12, bottom: 2, child: footBar!),
              if (badge != null) Positioned(top: 4, right: 4, child: badge!),
            ],
          ),
        ),
      ),
    );

    if (dashed) {
      tile = CustomPaint(
        foregroundPainter: DashedBorderPainter(
          color: palette.borderStrong,
          radius: 14,
        ),
        child: tile,
      );
    }

    return Semantics(
      button: true,
      label: [semanticsLabel, if (active) 'active'].join(', '),
      excludeSemantics: true,
      child: locked || dimmed ? Opacity(opacity: 0.6, child: tile) : tile,
    );
  }
}

/// A tile's bottom-left corner: an optional icon before a short line — a
/// sword and a creature's level, "Lv 3" for a node, a lock alone.
class TileCorner extends StatelessWidget {
  const TileCorner({
    super.key,
    this.icon,
    this.text,
    required this.color,
    this.fontSize = 11,
  });

  final Widget? icon;
  final String? text;
  final Color color;

  /// A creature's combat level runs larger than a node's "Lv N".
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) icon!,
        if (icon != null && text != null) const SizedBox(width: 3),
        if (text != null)
          Text(
            text!,
            style: HearthText.rowMeta.copyWith(
              fontSize: fontSize,
              height: 1.0,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
      ],
    );
  }
}

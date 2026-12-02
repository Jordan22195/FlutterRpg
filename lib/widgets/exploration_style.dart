import 'package:flutter/material.dart';

import '../theme/hearth_text.dart';
import '../theme/hearth_theme.dart';
import '../theme/zone_palette.dart';
import 'fill_bar.dart';
import 'pixel_sprites.dart';

/// The Exploration tab's own look, drawn from the zone's [ZonePalette] so
/// it follows the zone like the rest of the screen: see-through tiles
/// bordered in the palette's own border colour, and the palette's accent
/// for the chunky progress bars and the place being explored, as the
/// entity grid fills its bars and rings its active tile. Gold stays in the
/// pixel art and the Exploration skill ring; none of the tab's own chrome
/// uses it.
@immutable
class ExplorationColors {
  ExplorationColors.from(ZonePalette p)
    : progress = p.accent,
      progressHighlight = Color.lerp(p.accent, Colors.white, 0.35)!,
      progressShade = p.accentLip,
      active = p.accent,
      activeHighlight = Color.lerp(p.accent, Colors.white, 0.35)!,
      activeInk = p.onAccent,
      activeChipFill = Color.lerp(
        p.bg,
        Colors.black,
        0.45,
      )!.withValues(alpha: 0.85),
      activeChipBorder = p.accentLip,
      text = p.text,
      textMuted = p.textMuted,
      textFaint = p.chevron,
      heading = p.textSubtitle,
      lockedText = p.textNavInactive,
      unknown = Color.lerp(p.chevron, p.bg, 0.35)!,
      tile = p.surface.withValues(alpha: 0.6),
      lockedTile = p.surface.withValues(alpha: 0.3),
      border = p.border,
      edge = Color.lerp(p.bg, Colors.black, 0.45)!,
      drop = p.titleShadow,
      well = p.borderStrong,
      track = p.track,
      chipFill = Color.lerp(p.bg, Colors.black, 0.45)!.withValues(alpha: 0.85),
      sceneLight = Color.alphaBlend(
        p.scene.withValues(alpha: 0.2),
        p.surface,
      ).withValues(alpha: 0.7),
      sceneDark = Color.lerp(p.bg, Colors.black, 0.25)!.withValues(alpha: 0.7),
      lockedScene = Color.lerp(
        p.bg,
        Colors.black,
        0.35,
      )!.withValues(alpha: 0.5);

  /// The colours for the zone [context] is drawn in.
  static ExplorationColors of(BuildContext context) {
    final p = context.palette;
    return _cache[p] ??= ExplorationColors.from(p);
  }

  static final Expando<ExplorationColors> _cache = Expando();

  /// Progress: every bar on the tab, in the palette's accent, its empty
  /// segments on the palette's [track].
  final Color progress;
  final Color progressHighlight;
  final Color progressShade;

  /// The palette's accent: the place being explored (its 2px border and
  /// compass badge), a goal ready to claim, a "×2" chip.
  final Color active;
  final Color activeHighlight;
  final Color activeInk;
  final Color activeChipFill;
  final Color activeChipBorder;

  final Color text;
  final Color textMuted;
  final Color textFaint;
  final Color heading;
  final Color lockedText;

  /// A "?" standing in for a find not yet seen.
  final Color unknown;

  /// A tile's fill: the zone's art shows through, as on the entity grid.
  final Color tile;
  final Color lockedTile;

  /// A tile's plain 1px border, the palette's own; the active place's is
  /// [active], 2px.
  final Color border;
  final Color edge;
  final Color drop;

  /// The border of an art well and a chip.
  final Color well;
  final Color track;
  final Color chipFill;

  final Color sceneLight;
  final Color sceneDark;
  final Color lockedScene;

  /// Pixel type with the hard drop the panels cast; [text] unless told.
  TextStyle pixel(double size, {Color? color, double? height}) => TextStyle(
    fontFamily: HearthText.pixel,
    fontSize: size,
    height: height,
    fontWeight: FontWeight.w600,
    color: color ?? text,
    fontFeatures: const [FontFeature.tabularFigures()],
    shadows: [Shadow(color: drop, offset: const Offset(0, 2))],
  );

  /// The small caps over a goal; [textMuted] unless told.
  TextStyle caps(double size, {Color? color}) => TextStyle(
    fontFamily: HearthText.body,
    fontSize: size,
    height: 1.1,
    fontWeight: FontWeight.w800,
    letterSpacing: size * 0.1,
    color: color ?? textMuted,
  );
}

/// The Exploration tab's fixed measures.
abstract final class ExplorationStyle {
  /// A tile's corners, as the entity grid's.
  static const double radius = 14;
}

/// A tile on the Exploration tab, drawn as the entity grid's are: the
/// zone's surface laid thin over its art, rounded, with the palette's
/// 1px border.
/// [borderColor] rings it 2px instead (the place being explored, a goal
/// ready to claim); [locked] thins the fill further.
class ExplorationTile extends StatelessWidget {
  const ExplorationTile({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.borderColor,
    this.locked = false,
    this.onTap,
    this.onLongPress,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;
  final bool locked;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final c = ExplorationColors.of(context);
    return Material(
      color: locked ? c.lockedTile : c.tile,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ExplorationStyle.radius),
        side: borderColor != null
            ? BorderSide(color: borderColor!, width: 2)
            : BorderSide(color: c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// A small label laid over a place's scene: its level, or "×2" in the
/// active colour once its rates are doubled.
class SceneChip extends StatelessWidget {
  const SceneChip({super.key, required this.label, this.highlight = false});

  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final c = ExplorationColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: highlight ? c.activeChipFill : c.chipFill,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: highlight ? c.activeChipBorder : c.well),
      ),
      child: Text(
        label,
        style: c
            .pixel(13, height: 1.2, color: highlight ? c.active : c.text)
            .copyWith(shadows: const []),
      ),
    );
  }
}

/// The road goal's signpost, 12 cells square.
final PixelGrid signpostGrid = PixelGrid.fromRows(
  const [
    'aaaaaaaaa...',
    'abbbbbbbba..',
    'abccccccbba.',
    'abbbbbbbba..',
    'aaaaddaaa...',
    '....dd......',
    '..aaddaaaaaa',
    '.abbbbbbbbba',
    'abbcccccccba',
    '.abbbbbbbbba',
    '..aaddaaaaaa',
    '....dd......',
  ],
  const {
    'a': Color(0xFF2A1A0E),
    'b': Color(0xFFC08A4A),
    'c': Color(0xFF7A4E26),
    'd': Color(0xFF6B4423),
  },
);

/// The tab's progress: one chunky segment per step in the zone's progress
/// colour, lit ones bevelled, inside an optional dark [framed] well.
class LeafBar extends StatelessWidget {
  const LeafBar({
    super.key,
    required this.filled,
    required this.total,
    this.height = 5,
    this.gap = 2,
    this.framed = false,
  });

  final int filled;
  final int total;
  final double height;
  final double gap;
  final bool framed;

  @override
  Widget build(BuildContext context) {
    final c = ExplorationColors.of(context);
    final bar = SegmentedFillBar(
      filled: filled,
      total: total,
      height: height,
      gap: gap,
      backgroundColor: c.track,
      foregroundColor: c.progress,
      highlightColor: c.progressHighlight,
      shadeColor: c.progressShade,
    );
    if (!framed) return bar;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.track,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: c.edge, width: 2),
      ),
      child: bar,
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/world_controller.dart';
import '../theme/hearth_theme.dart';
import 'dock_travel_map.dart';
import 'primary_button.dart';

/// The controls fixed to the bottom of an action screen: an optional row
/// (the zone's progress and rings, combat's style switch) over the button
/// row — with an optional banner such as the travel row above both — on the
/// palette's background with a divider along the top.
///
/// A dock with [travelMap] stays a plain dock until a trip is under way.
/// Once the travel button sets one off, the dock grows a band and the world
/// map rises into it, filling the whole dock held on the player; the rows and
/// buttons stay exactly where they are, drawn straight on the map. The map
/// sinks away again when the trip ends.
class ActionDock extends StatelessWidget {
  const ActionDock({
    super.key,
    this.banner,
    this.topRow,
    required this.buttons,
    this.travelMap = false,
  });

  /// A row above everything else, sized to itself — e.g. the road to a zone
  /// the player is not standing in, on a screen with no progress row of its
  /// own to give up for it.
  final Widget? banner;

  /// 44 tall when present.
  final Widget? topRow;

  /// Usually an `ActionButtonRow` with zero padding.
  final Widget buttons;

  /// Shows the walk on the world map behind the dock while a trip runs.
  final bool travelMap;

  static const double topRowHeight = 44;

  /// The clear band the map opens between the rows.
  static const double travelMapBand = 96;

  /// How long the map takes to rise into the dock, and to sink away.
  static const Duration travelMapRise = Duration(milliseconds: 320);

  /// Identifies the band the map opens, for tests that measure it.
  static const Key travelMapBandKey = Key('dock-travel-map-band');

  static const EdgeInsets _pad = EdgeInsets.fromLTRB(16, 12, 16, 12);

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final showMap =
        travelMap &&
        context.select<WorldController, bool>((w) => w.isTravelling);

    final top = [
      if (banner != null) banner!,
      if (banner != null && topRow != null) const SizedBox(height: 12),
      if (topRow != null) SizedBox(height: topRowHeight, child: topRow),
    ];

    // one tree whether or not the map is showing, so a trip starting or
    // ending under a held finger never rebuilds the buttons out from under
    // it: only the map and the band's height change
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.bg,
        border: Border(top: BorderSide(color: palette.divider)),
      ),
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: showMap ? 1 : 0),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : travelMapRise,
        curve: Curves.easeOutCubic,
        builder: (context, rise, _) => Stack(
          children: [
            Positioned.fill(
              child: rise > 0
                  ? Opacity(
                      opacity: rise,
                      child: const DockTravelMap(
                        // the button row is a fixed height, so the band's
                        // middle is a fixed distance up from the bottom
                        focusFromBottom:
                            12 +
                            kActionBarButtonHeight +
                            12 +
                            travelMapBand / 2,
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: top.isEmpty
                      ? EdgeInsets.zero
                      : _pad.copyWith(bottom: 12 * rise),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: top,
                  ),
                ),
                // the window onto the walk: nothing here takes a tap, so a
                // drag reaches the map underneath
                SizedBox(key: travelMapBandKey, height: travelMapBand * rise),
                Padding(padding: _pad, child: buttons),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rpg/controllers/player_data_controller.dart';
import 'package:rpg/controllers/world_controller.dart';
import 'explore_screen.dart';
import 'dungeon_screen.dart';
import 'entity_opener.dart';
import '../catalogs/dungeons/dungeons.dart';
import '../catalogs/zones/zones.dart';
import '../data/skill_data.dart';
import '../services/entity_screen_router_service.dart';
import '../widgets/map_detail_pane.dart';
import '../widgets/map_edge_painter.dart';
import '../widgets/map_node_token.dart';
import '../widgets/pixel_sprites.dart';
import '../widgets/status_row.dart';
import '../theme/hearth_theme.dart';
import '../theme/hearth_text.dart';
import '../utilities/shell_page_route.dart';

/// The world map: a graph of places you can walk between, and what walking
/// there costs.
///
/// The split of duties is the whole design. A node says what a place *is*
/// (its pixel token: wilderness diamond, town shield, skilling round),
/// whether it is shut (the padlock) and whether you're standing in it (the
/// YOU flag). An edge says what the trip costs, once, and the picked
/// place's route is drawn in gold. Every sentence of detail — names of
/// gates, what's in town, the way in — lives in the pane docked underneath,
/// which never covers the map.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen>
    with SingleTickerProviderStateMixin {
  /// A newly opened path drawn in: the road inks itself out from the zone it
  /// was found in, then the zone at its end pops onto the map and is picked,
  /// so the detail pane names it and offers the way in.
  static const Duration revealTime = Duration(milliseconds: 2000);

  // where in the reveal the road is finished and the zone starts appearing
  static const double _drawEnd = 0.65;

  late final AnimationController _revealAnim;

  /// The road being revealed: (where it was found, where it leads).
  (ZoneId, ZoneId)? _reveal;

  /// Below this zoom the map's minor wilderness labels are dropped, so a
  /// zoomed-out overview reads as a shape rather than as a wall of text.
  /// Towns, lairs, where you are and what you've picked keep their names.
  static const double _labelZoomFloor = 0.7;

  final TransformationController _view = TransformationController();
  final GlobalKey _viewport = GlobalKey();
  MapNode? _selected;
  double _scale = 1;

  /// The zone the view is currently framed on, so opening the map and
  /// coming back from a trip both start you looking at where you are
  /// rather than at the map's top-left corner.
  ZoneId? _framedOn;

  @override
  void initState() {
    super.initState();
    _revealAnim = AnimationController(vsync: this, duration: revealTime)
      ..addListener(() => setState(() {}))
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _finishReveal();
      });
    _view.addListener(_onViewChanged);
  }

  @override
  void dispose() {
    _revealAnim.dispose();
    _view.removeListener(_onViewChanged);
    _view.dispose();
    super.dispose();
  }

  void _onViewChanged() {
    final scale = _view.value.getMaxScaleOnAxis();
    if ((scale - _scale).abs() < 0.01) return;
    setState(() => _scale = scale);
  }

  /// Slides the canvas so the player's zone sits in the middle of the
  /// viewport. Only when the zone actually changes, so it never yanks the
  /// map out from under someone who is panning around it.
  ///
  /// Panning only. How far in the player is zoomed is their setting, not
  /// something travelling gets to reset, so the current scale is carried
  /// through and only the translation is recomputed.
  static final Size _paddedSize = Size(
    kWorldMapSize.width + 2 * kWorldMapPadding,
    kWorldMapSize.height + 2 * kWorldMapPadding,
  );

  void _frameCurrentZone(ZoneId zone) {
    if (_framedOn == zone || !mounted) return;
    final box = _viewport.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    _framedOn = zone;
    _frameOn(
      zoneNodeCenter(zone) ??
          Offset(kWorldMapSize.width / 2, kWorldMapSize.height / 2),
    );
  }

  /// Starts drawing in the road [world] has waiting, framed on the stretch
  /// between its two ends. With animations off it lands on the end at once.
  void _startReveal(WorldController world) {
    if (!mounted || _reveal != null) return;
    final reveal = world.consumePathReveal();
    if (reveal == null) return;
    final (from, to) = reveal;
    final a = zoneNodeCenter(from);
    final b = zoneNodeCenter(to);
    if (a != null && b != null) _frameOn((a + b) / 2);
    setState(() => _reveal = reveal);
    if (MediaQuery.disableAnimationsOf(context)) {
      _revealAnim.value = 1;
      _finishReveal();
    } else {
      _revealAnim.forward(from: 0);
    }
  }

  /// The road is in and the zone on the map: pick it, so the pane says
  /// what was found.
  void _finishReveal() {
    final reveal = _reveal;
    if (reveal == null || !mounted) return;
    setState(() => _reveal = null);
    final node = kWorldMapNodes.whereType<ZoneNode>().where(
      (n) => n.id == reveal.$2,
    );
    if (node.isNotEmpty) _select(node.first);
  }

  /// How much of the revealed road is drawn, 0..1.
  double get _revealDraw => Curves.easeInOut.transform(
    (_revealAnim.value / _drawEnd).clamp(0.0, 1.0),
  );

  /// How far the revealed zone's token has popped in, 0..1 (overshooting).
  double get _revealAppear => Curves.elasticOut.transform(
    ((_revealAnim.value - _drawEnd) / (1 - _drawEnd)).clamp(0.0, 1.0),
  );

  /// Pans the canvas so [point] (in unpadded map space) sits in the middle
  /// of the viewport, keeping the zoom.
  void _frameOn(Offset point) {
    final box = _viewport.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final target = point + const Offset(kWorldMapPadding, kWorldMapPadding);

    // the canvas draws at scale*p + translation, so putting `target` under
    // the viewport's centre means translation = centre - scale * target
    final scale = _view.value.getMaxScaleOnAxis();
    _view.value = Matrix4.identity()
      ..translateByDouble(
        _clampAxis(
          box.size.width / 2 - target.dx * scale,
          box.size.width,
          _paddedSize.width * scale,
        ),
        _clampAxis(
          box.size.height / 2 - target.dy * scale,
          box.size.height,
          _paddedSize.height * scale,
        ),
        0,
        1,
      )
      ..scaleByDouble(scale, scale, scale, 1);
  }

  /// Keeps one axis of the framing translation inside the map's bounds: the
  /// map's edge never pulls in past the viewport's edge, and a map smaller
  /// than the viewport is centred instead.
  double _clampAxis(double translation, double viewport, double content) {
    if (content <= viewport) return (viewport - content) / 2;
    return translation.clamp(viewport - content, 0.0);
  }

  /// Opens a zone — any zone, not just the one you're standing in. Looking
  /// at a place costs nothing and moves nobody, so this deliberately leaves
  /// the running action alone: you can read a town while an axe keeps
  /// swinging back home. The trip is offered by the travel button on the
  /// screen this opens, and taken only if the player asks for it.
  void _enterZone(WorldController world, ZoneId zoneId) {
    world.setViewedZone(zoneId);

    // This pushes onto the MAP TAB's nested navigator, so switching
    // tabs and coming back returns to ExploreScreen.
    Navigator.of(context)
        .push(
          ShellPageRoute(
            settings: const RouteSettings(
              name: EntityScreenRouterService.exploreRouteName,
            ),
            builder: (_) => ExploreScreen(),
          ),
        )
        // back out to the map and you are looking at the world again, not at
        // one place in it. leaving the view pointed somewhere the player has
        // walked away from would keep travel buttons on screens that have
        // nothing to do with that zone.
        .then((_) {
          if (mounted) world.setViewedZone(world.currentZoneId);
        });
  }

  // a dungeon's floors are worked on the Action tab, as every entity
  // screen is; pumped on its own, the map opens it over itself
  void _enterLandmark(DungeonId dungeonId) {
    if (EntityOpener.maybeOf(context)?.openDungeon(dungeonId) ?? false) {
      return;
    }
    Navigator.of(context).push(
      ShellPageRoute(
        settings: RouteSettings(
          name: EntityScreenRouterService.dungeonRouteName,
          arguments: dungeonId,
        ),
        builder: (_) => DungeonScreen(dungeonId: dungeonId),
      ),
    );
  }

  /// The skill gate a locked zone shows on its token. Exploration gates no
  /// zone any more — a zone you can see is one whose road you have found —
  /// so the only lock left is a skill's.
  (SkillId, int) _lockGate(WorldController world, ZoneId zoneId) {
    final def = zoneId.definition;
    return (def.requiredSkill, def.requiredLevel);
  }

  /// The hops of the quickest way from where the player stands to the
  /// picked zone, as (from, to) pairs. Empty when nothing (or a landmark,
  /// which isn't on the travel graph) is picked.
  Set<(ZoneId, ZoneId)> _routeLegs(WorldController world) {
    final picked = _selected;
    if (picked is! ZoneNode) return const {};
    final path = world.travelPathTo(picked.id);
    return {for (var i = 0; i < path.length - 1; i++) (path[i], path[i + 1])};
  }

  List<MapEdge> _edges(WorldController world) {
    final edges = <MapEdge>[];
    final route = _routeLegs(world);

    final reveal = _reveal;
    for (final (end, otherEnd) in world.travelEdges()) {
      // the road being revealed is drawn in below, from its found end
      if (reveal != null &&
          ZoneTravelGraph.roadKey(end, otherEnd) ==
              ZoneTravelGraph.roadKey(reveal.$1, reveal.$2)) {
        continue;
      }
      final endCenter = zoneNodeCenter(end);
      final otherCenter = zoneNodeCenter(otherEnd);
      if (endCenter == null || otherCenter == null) continue;

      // orient each edge away from the player: the badge then sits toward
      // the far end and clears the near node's label. It also decides which
      // way the hop is timed, and the road is not symmetric — the climb
      // back up from the mine takes ten times the walk down.
      final endHops = world.travelHopsTo(end);
      final otherHops = world.travelHopsTo(otherEnd);
      final nearIsEnd = endHops >= 0 && (otherHops < 0 || endHops <= otherHops);
      final (near, far) = nearIsEnd ? (end, otherEnd) : (otherEnd, end);

      edges.add(
        MapEdge(
          from: nearIsEnd ? endCenter : otherCenter,
          to: nearIsEnd ? otherCenter : endCenter,
          time: ZoneTravelGraph.edgeTravelTime(near, far),
          onRoute:
              route.contains((end, otherEnd)) ||
              route.contains((otherEnd, end)),
        ),
      );
    }
    if (reveal != null) {
      final from = zoneNodeCenter(reveal.$1);
      final to = zoneNodeCenter(reveal.$2);
      if (from != null && to != null && _revealDraw > 0) {
        edges.add(
          MapEdge(
            from: from,
            to: to,
            time: ZoneTravelGraph.edgeTravelTime(reveal.$1, reveal.$2),
            onRoute: true,
            progress: _revealDraw,
          ),
        );
      }
    }
    return edges;
  }

  bool _showLabel(MapNode node) {
    if (_scale >= _labelZoomFloor) return true;
    if (node.type != MapNodeType.WILDERNESS) return true;
    if (identical(node, _selected) || node.key == _selected?.key) return true;
    if (node is ZoneNode) {
      return context.read<WorldController>().currentZoneId == node.id;
    }
    return false;
  }

  /// [node]'s token, or for the zone a reveal is bringing in, that token
  /// popping in once its road reaches it.
  Widget _revealedTokenFor(WorldController world, MapNode node) {
    final token = _tokenFor(world, node);
    final reveal = _reveal;
    if (reveal == null || node is! ZoneNode || node.id != reveal.$2) {
      return token;
    }
    final appear = _revealAppear;
    if (appear <= 0) return const SizedBox.shrink();
    return Transform.scale(
      key: const ValueKey('map-reveal-token'),
      scale: appear,
      alignment: Alignment(
        0,
        -1 + 2 * MapNodeToken.tokenCenterY / MapNodeToken.slotHeight,
      ),
      child: Opacity(opacity: appear.clamp(0.0, 1.0), child: token),
    );
  }

  Widget _tokenFor(WorldController world, MapNode node) {
    // only zones carry gates and a "you are here"; a landmark is just a
    // door you walk through from wherever you're standing
    final zone = node is ZoneNode ? node.id : null;
    final locked = zone != null && !world.meetsZoneRequirement(zone);
    final (gateSkill, gateLevel) = locked
        ? _lockGate(world, zone)
        : (SkillId.NULL, 0);

    return MapNodeToken(
      key: ValueKey(node.key),
      name: node.name,
      type: node.type,
      isCurrent: zone != null && world.currentZoneId == zone,
      isSelected: _selected?.key == node.key,
      isLocked: locked,
      lockSkill: gateSkill,
      lockLevel: gateLevel,
      showLabel: _showLabel(node),
      onTap: () => _select(node),
    );
  }

  /// Picks [node] (null clears the pick). A picked zone recolours the whole
  /// app — this map, the bars over it and the nav bar under it — in its own
  /// palette, crossfading as the pick moves, so reading about a place
  /// already looks like being there. A landmark belongs to no zone and
  /// leaves the colours as they are.
  void _select(MapNode? node) {
    setState(() => _selected = node);
    context.read<WorldController>().previewOnMap(
      node is ZoneNode ? node.id : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final world = context.watch<WorldController>();
    // stamina changes (ambient recovery, action drain) re-price travel and
    // re-colour the hops the player can no longer pay for
    context.watch<PlayerDataController>();

    // after layout, so the viewport's size is known
    final zone = world.currentZoneId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _frameCurrentZone(zone);
      // a path just opened: draw its road in, once the canvas is laid out
      if (world.mapInView && world.pendingPathReveal != null) {
        _startReveal(world);
      }
    });

    final scheme = Theme.of(context).colorScheme;
    // the terrain runs up behind the status bar, and the status row is drawn
    // over it, as the zone screens draw it over their art
    final topPadding = MediaQuery.paddingOf(context).top;
    final statusBottom = topPadding + StatusRow.height;
    final bg = context.palette.bg;

    return SafeArea(
      top: false,
      child: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  key: _viewport,
                  child: InteractiveViewer(
                    transformationController: _view,
                    constrained: false,
                    minScale: 0.5,
                    maxScale: 2.5,
                    boundaryMargin: EdgeInsets.zero,
                    child: SizedBox.fromSize(
                      size: _paddedSize,
                      child: Stack(
                        children: [
                          // pixel-art terrain: nearest-neighbour keeps it
                          // crisp when the canvas is zoomed. The surface
                          // colour behind it covers any load gap.
                          Positioned.fill(
                            child: ColoredBox(color: scheme.surface),
                          ),
                          Positioned.fill(
                            child: Image.asset(
                              'assets/images/map/world_map.png',
                              fit: BoxFit.fill,
                              filterQuality: FilterQuality.none,
                            ),
                          ),

                          // tapping bare map clears the selection
                          Positioned.fill(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _select(null),
                            ),
                          ),

                          // roads and tokens live in the unpadded space
                          Positioned(
                            left: kWorldMapPadding,
                            top: kWorldMapPadding,
                            width: kWorldMapSize.width,
                            height: kWorldMapSize.height,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Positioned.fill(
                                  child: IgnorePointer(
                                    child: CustomPaint(
                                      painter: MapEdgePainter(
                                        edges: _edges(world),
                                        lineColor: const Color(0xBFF1E4C3),
                                        badgeFill: const Color(0xF0171210),
                                      ),
                                    ),
                                  ),
                                ),

                                // a zone is drawn once its road is found;
                                // the map's art is all there from the start,
                                // but nothing on it is named until then
                                for (final node in kWorldMapNodes)
                                  if (node is! ZoneNode ||
                                      world.isZoneKnown(node.id))
                                    Positioned(
                                      left:
                                          node.center.dx -
                                          MapNodeToken.slotWidth / 2,
                                      top:
                                          node.center.dy -
                                          MapNodeToken.tokenCenterY,
                                      child: _revealedTokenFor(world, node),
                                    ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // a scrim under the status row, so it reads over the
                // terrain, melting into the map below it
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: statusBottom + 48,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            bg.withValues(alpha: 0.92),
                            bg.withValues(alpha: 0.7),
                            bg.withValues(alpha: 0),
                          ],
                          stops: const [0, 0.55, 1],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  top: topPadding,
                  child: const StatusRow(),
                ),

                // with nothing picked, the foot of the map says where you
                // are and lets you step straight back in
                if (_selected == null)
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 12,
                    child: _LocationBar(
                      zone: zone,
                      onEnter: () => _enterZone(world, zone),
                    ),
                  ),
              ],
            ),
          ),

          // no selection, no pane: an empty strip of chrome earns nothing,
          // and the map would rather have the room
          if (_selected != null)
            MapDetailPane(
              node: _selected!,
              onEnter: (zoneId) => _enterZone(world, zoneId),
              onEnterLandmark: _enterLandmark,
            ),
        ],
      ),
    );
  }
}

/// The foot of the map when nothing is picked: the type glyph and name of
/// the place you're standing in, and a way straight back into it.
class _LocationBar extends StatelessWidget {
  const _LocationBar({required this.zone, required this.onEnter});

  final ZoneId zone;
  final VoidCallback onEnter;

  @override
  Widget build(BuildContext context) {
    final def = zone.definition;
    return Container(
      height: 56,
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 0),
      decoration: BoxDecoration(
        color: const Color(0xF2171210),
        border: Border.all(color: PixelSprites.outline, width: 3),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFF0F0B08),
              border: Border(
                bottom: BorderSide(color: def.type.color, width: 3),
              ),
            ),
            child: PixelArt(PixelSprites.glyph(def.type), unit: 1.5),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'YOU ARE AT',
                  style: TextStyle(
                    fontFamily: HearthText.pixel,
                    fontSize: 11,
                    height: 1.1,
                    color: Color(0xFFA8977A),
                  ),
                ),
                Text(
                  def.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: HearthText.pixel,
                    fontSize: 17,
                    height: 1.2,
                    color: Color(0xFFF1E4C3),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onEnter,
            style: TextButton.styleFrom(
              backgroundColor: PixelSprites.gold,
              foregroundColor: const Color(0xFF1A1208),
              minimumSize: const Size(72, 40),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: const RoundedRectangleBorder(
                side: BorderSide(color: PixelSprites.outline, width: 2),
              ),
              textStyle: const TextStyle(
                fontFamily: HearthText.pixel,
                fontSize: 16,
              ),
            ),
            child: const Text('Enter'),
          ),
        ],
      ),
    );
  }
}

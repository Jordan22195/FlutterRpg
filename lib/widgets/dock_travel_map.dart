import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';

import '../catalogs/zones/zones.dart';
import '../controllers/action_timing_controller.dart';
import '../controllers/world_controller.dart';
import '../theme/hearth_text.dart';
import '../theme/hearth_theme.dart';
import 'map_edge_painter.dart';
import 'map_node_token.dart';
import 'pixel_sprites.dart';

/// Identifies the walking token's layer, for tests that read where it is.
const Key kDockTravelMapKey = Key('dock-travel-map');

/// Identifies the "you" chip that brings the camera back to the token.
const Key kDockTravelRecentreKey = Key('dock-travel-recentre');

/// Where a walk [progress] of the way along [path] has got to, in map space:
/// the point, which way it is heading, and which hop it is on.
///
/// The trip is one action filling once, so [progress] runs over the whole
/// route. It is shared out between the hops by their travel times rather
/// than by how long they are drawn: the map's spacing is a layout decision,
/// not a scale, and a road that takes ten times as long should take ten
/// times as long to cross. Null when a zone on [path] isn't laid out.
({Offset at, Offset heading, int hop})? routeSpot(
  List<ZoneId> path,
  double progress,
) {
  final centres = <Offset>[];
  for (final zone in path) {
    final centre = zoneNodeCenter(zone);
    if (centre == null) return null;
    centres.add(centre);
  }
  if (centres.isEmpty) return null;
  if (centres.length == 1) {
    return (at: centres.first, heading: const Offset(0, -1), hop: 0);
  }

  var weights = [
    for (var i = 0; i < path.length - 1; i++)
      ZoneTravelGraph.edgeTravelTime(
        path[i],
        path[i + 1],
      ).inMilliseconds.toDouble(),
  ];
  var total = weights.fold<double>(0, (a, b) => a + b);
  // the dev zones are entered instantly: share the bar out evenly instead
  if (total <= 0) {
    weights = List.filled(weights.length, 1);
    total = weights.length.toDouble();
  }

  var remaining = progress.clamp(0.0, 1.0) * total;
  for (var i = 0; i < weights.length; i++) {
    final last = i == weights.length - 1;
    if (remaining > weights[i] && !last) {
      remaining -= weights[i];
      continue;
    }
    final a = centres[i];
    final b = centres[i + 1];
    final f = weights[i] <= 0 ? 1.0 : (remaining / weights[i]).clamp(0.0, 1.0);
    final run = b - a;
    final length = run.distance;
    return (
      at: a + run * f,
      heading: length == 0 ? const Offset(0, -1) : run / length,
      hop: i,
    );
  }
  return null;
}

/// The world map as the action dock's background, held on the player.
///
/// While a trip runs, a token walks the route at the travel action's own
/// progress, so the boost speeds it up and a stop puts it back exactly as
/// the loop does; nothing here keeps a timeline of its own. While the dock
/// is only offering a trip, the token stands at home and the route there is
/// drawn in gold.
///
/// The camera follows the token. Dragging the map looks around it, and the
/// camera eases back once the finger has been off for [peekHold]; the "you"
/// chip brings it back at once. Everything else on the screen above stays
/// live: the map takes no taps, and the dock's own rows are drawn over it.
class DockTravelMap extends StatefulWidget {
  const DockTravelMap({super.key, required this.focusFromBottom});

  /// How far up from the bottom of the box the token is held: the middle of
  /// the clear band between the dock's rows.
  final double focusFromBottom;

  /// The map is drawn smaller than on the map screen, so a few zones fit in
  /// the band.
  static const double scale = 0.6;

  /// How long a look around lasts before the camera goes back to the token.
  static const Duration peekHold = Duration(milliseconds: 1500);

  @override
  State<DockTravelMap> createState() => _DockTravelMapState();
}

class _Mark {
  _Mark(this.at, this.born, [this.drift = Offset.zero]);
  final Offset at;
  final Duration born;
  final Offset drift;
}

class _DockTravelMapState extends State<DockTravelMap>
    with SingleTickerProviderStateMixin {
  static const double _followRate = 7;
  static const double _printStep = 22;
  static const Duration _printLife = Duration(milliseconds: 1600);
  static const Duration _dustLife = Duration(milliseconds: 500);
  static const Duration _dustEvery = Duration(milliseconds: 50);
  static const Duration _pulse = Duration(milliseconds: 1400);
  static const Offset _pad = Offset(kWorldMapPadding, kWorldMapPadding);
  static final Size _padded = Size(
    kWorldMapSize.width + 2 * kWorldMapPadding,
    kWorldMapSize.height + 2 * kWorldMapPadding,
  );

  late final Ticker _ticker;
  late final WorldController _world;
  late final ActionTimingController _timing;

  Duration? _lastTick;

  /// Time this map has spent animating. Only advances while the ticker runs,
  /// which is all the marks and the peek hold are measured against.
  Duration _clock = Duration.zero;

  /// The map-space point held at the focus.
  Offset? _cam;
  bool _dragging = false;
  Duration _freeUntil = Duration.zero;

  final List<_Mark> _prints = [];
  final List<_Mark> _dust = [];
  Offset? _lastPrint;
  int _printSide = 1;
  Duration _lastDust = Duration.zero;
  final math.Random _rand = math.Random();

  String? _layerKey;
  Widget? _layer;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _world = context.read<WorldController>();
    _timing = context.read<ActionTimingController>();
    _world.addListener(_wake);
    _timing.addListener(_wake);
    WidgetsBinding.instance.addPostFrameCallback((_) => _wake());
  }

  @override
  void dispose() {
    _world.removeListener(_wake);
    _timing.removeListener(_wake);
    _ticker.dispose();
    super.dispose();
  }

  /// Starts the frame clock. It stops itself once nothing is moving, so a
  /// dock at rest costs nothing and a test's pumpAndSettle still settles.
  void _wake() {
    if (!mounted || _ticker.isActive) return;
    _lastTick = null;
    _ticker.start();
  }

  ({
    List<ZoneId> path,
    ({Offset at, Offset heading, int hop}) spot,
    bool walking,
  })?
  _where() {
    final target = _world.travelTarget;
    final walking = target != null;
    final dest = target ?? _world.viewedZoneId;
    final home = _world.currentZoneId;
    var path = dest == home ? [home] : _world.travelPathTo(dest);
    if (path.isEmpty) path = [home];
    final spot = routeSpot(path, walking ? _world.travelProgress() : 0);
    if (spot == null) return null;
    return (path: path, spot: spot, walking: walking);
  }

  void _onTick(Duration elapsed) {
    if (!mounted) return;
    final dt = _lastTick == null ? Duration.zero : elapsed - _lastTick!;
    _lastTick = elapsed;
    _clock += dt;

    final where = _where();
    if (where == null) {
      _ticker.stop();
      return;
    }
    final at = where.spot.at;
    final still = MediaQuery.disableAnimationsOf(context);
    final following = !_dragging && _clock >= _freeUntil;

    if (_cam == null || (following && still)) {
      _cam = at;
    } else if (following) {
      final k = 1 - math.exp(-_followRate * dt.inMicroseconds / 1e6);
      _cam = _cam! + (at - _cam!) * k;
    }

    if (where.walking && !still) {
      _leaveMarks(at, where.spot.heading);
    } else {
      _lastPrint = null;
    }
    _prints.removeWhere((m) => _clock - m.born > _printLife);
    _dust.removeWhere((m) => _clock - m.born > _dustLife);

    setState(() {});

    final settled =
        !where.walking &&
        !_dragging &&
        _clock >= _freeUntil &&
        (_cam! - at).distance < 0.5 &&
        _prints.isEmpty &&
        _dust.isEmpty;
    if (settled) {
      _cam = at;
      _ticker.stop();
    }
  }

  /// Footprints either side of the road as it is walked, and a puff of dust
  /// behind the token while the walk is being boosted.
  void _leaveMarks(Offset at, Offset heading) {
    final last = _lastPrint;
    if (last == null || (at - last).distance >= _printStep) {
      _printSide = -_printSide;
      final side =
          Offset(-heading.dy, heading.dx) * 5.0 * _printSide.toDouble();
      _prints.add(_Mark(at + side, _clock));
      _lastPrint = at;
    }
    if (_timing.percentMaxSpeed > 0 && _clock - _lastDust >= _dustEvery) {
      _lastDust = _clock;
      Offset jitter(double r) => Offset(
        (_rand.nextDouble() - 0.5) * r,
        (_rand.nextDouble() - 0.5) * r,
      );
      _dust.add(
        _Mark(
          at - heading * 18 + jitter(10),
          _clock,
          -heading * 24 + jitter(24) + const Offset(0, -10),
        ),
      );
    }
  }

  void _recentre() {
    _freeUntil = _clock;
    _wake();
  }

  /// The terrain, the roads and the zones: everything that doesn't move
  /// while the token does, built once per route.
  Widget _staticLayer(List<ZoneId> path, ZoneId? dest) {
    final key =
        '${path.map((z) => z.name).join('>')}|${_world.knownRoads.length}|'
        '${dest?.name}';
    if (key == _layerKey && _layer != null) return _layer!;

    final legs = {
      for (var i = 0; i < path.length - 1; i++)
        ZoneTravelGraph.roadKey(path[i], path[i + 1]),
    };
    final edges = <MapEdge>[
      for (final (a, b) in _world.travelEdges())
        if (zoneNodeCenter(a) != null && zoneNodeCenter(b) != null)
          MapEdge(
            from: zoneNodeCenter(a)!,
            to: zoneNodeCenter(b)!,
            time: ZoneTravelGraph.edgeTravelTime(a, b),
            onRoute: legs.contains(ZoneTravelGraph.roadKey(a, b)),
          ),
    ];

    _layerKey = key;
    return _layer = RepaintBoundary(
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/map/world_map.png',
              fit: BoxFit.fill,
              filterQuality: FilterQuality.none,
            ),
          ),
          Positioned(
            left: kWorldMapPadding,
            top: kWorldMapPadding,
            width: kWorldMapSize.width,
            height: kWorldMapSize.height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: MapEdgePainter(
                      edges: edges,
                      lineColor: const Color(0xBFF1E4C3),
                      badgeFill: const Color(0xF0171210),
                    ),
                  ),
                ),
                for (final node in kWorldMapNodes)
                  if (node is ZoneNode && _world.isZoneKnown(node.id))
                    Positioned(
                      left: node.center.dx - MapNodeToken.slotWidth / 2,
                      top: node.center.dy - MapNodeToken.tokenCenterY,
                      child: MapNodeToken(
                        name: node.name,
                        type: node.type,
                        // the walking token is the "you" here; the flag
                        // would stand where the player set out from
                        isSelected: node.id == dest,
                        isLocked: !_world.meetsZoneRequirement(node.id),
                        lockSkill: node.id.definition.requiredSkill,
                        lockLevel: node.id.definition.requiredLevel,
                        showLabel: false,
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<WorldController>();
    final where = _where();
    if (where == null) return const SizedBox.shrink();

    final spot = where.spot;
    final cam = _cam ?? spot.at;
    final dest = where.path.length > 1 ? where.path.last : null;
    final travel = context.gameColors.travel;
    const scale = DockTravelMap.scale;

    final walked = where.walking
        ? [
            for (var i = 0; i <= spot.hop; i++) zoneNodeCenter(where.path[i])!,
            spot.at,
          ]
        : const <Offset>[];
    final boosting = where.walking && _timing.percentMaxSpeed > 0;
    final bob = where.walking
        ? math.sin(_clock.inMicroseconds / 1e6 * (boosting ? 24 : 10)) * 2.5
        : 0.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final focus = Offset(
          size.width / 2,
          size.height - widget.focusFromBottom,
        );
        final origin = focus - (cam + _pad) * scale;
        final onScreen = focus + (spot.at - cam) * scale;
        final band = Rect.fromCenter(
          center: focus,
          width: size.width - 24,
          height: 80,
        );
        final lost = !band.contains(onScreen);

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (_) {
            _dragging = true;
            _wake();
          },
          onPanUpdate: (d) => setState(() => _cam = cam - d.delta / scale),
          onPanEnd: (_) => _endDrag(),
          onPanCancel: _endDrag,
          child: ClipRect(
            child: Stack(
              children: [
                Positioned.fill(
                  child: ColoredBox(
                    color: Theme.of(context).colorScheme.surface,
                  ),
                ),
                Positioned.fill(
                  child: Transform(
                    transform: Matrix4.identity()
                      ..translateByDouble(origin.dx, origin.dy, 0, 1)
                      ..scaleByDouble(scale, scale, scale, 1),
                    child: OverflowBox(
                      alignment: Alignment.topLeft,
                      minWidth: _padded.width,
                      maxWidth: _padded.width,
                      minHeight: _padded.height,
                      maxHeight: _padded.height,
                      child: IgnorePointer(
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: _staticLayer(where.path, dest),
                            ),
                            Positioned.fill(
                              child: CustomPaint(
                                key: kDockTravelMapKey,
                                painter: TravelTrailPainter(
                                  offset: _pad,
                                  walked: walked,
                                  token: spot.at + Offset(0, bob),
                                  prints: [
                                    for (final m in _prints)
                                      (
                                        m.at,
                                        (_clock - m.born).inMicroseconds /
                                            _printLife.inMicroseconds,
                                      ),
                                  ],
                                  dust: [
                                    for (final m in _dust)
                                      (
                                        m.at +
                                            m.drift *
                                                ((_clock - m.born)
                                                        .inMicroseconds /
                                                    1e6),
                                        (_clock - m.born).inMicroseconds /
                                            _dustLife.inMicroseconds,
                                      ),
                                  ],
                                  dest: dest == null
                                      ? null
                                      : zoneNodeCenter(dest),
                                  pulse: where.walking
                                      ? (_clock.inMicroseconds %
                                                _pulse.inMicroseconds) /
                                            _pulse.inMicroseconds
                                      : 0,
                                  color: travel,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (lost)
                  Positioned(
                    left: onScreen.dx.clamp(band.left, band.right - 64),
                    top: onScreen.dy.clamp(band.top, band.bottom - 26),
                    child: GestureDetector(
                      key: kDockTravelRecentreKey,
                      onTap: _recentre,
                      child: Container(
                        height: 26,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xF2171210),
                          border: Border.all(
                            color: PixelSprites.outline,
                            width: 2,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Transform.rotate(
                              angle:
                                  math.atan2(
                                    onScreen.dy - focus.dy,
                                    onScreen.dx - focus.dx,
                                  ) +
                                  math.pi / 2,
                              child: Icon(
                                Icons.navigation,
                                size: 13,
                                color: travel,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Text(
                              'YOU',
                              style: TextStyle(
                                fontFamily: HearthText.pixel,
                                fontSize: 13,
                                color: Color(0xFFF1E4C3),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _endDrag() {
    _dragging = false;
    _freeUntil = _clock + DockTravelMap.peekHold;
    _wake();
  }
}

/// The walk itself, over the static map: the road already walked in the
/// travel colour, the footprints and boost dust, a pulse on where the trip
/// ends, and the token.
class TravelTrailPainter extends CustomPainter {
  const TravelTrailPainter({
    required this.offset,
    required this.walked,
    required this.token,
    required this.prints,
    required this.dust,
    required this.dest,
    required this.pulse,
    required this.color,
  });

  static const Color _outline = Color(0xFF0A0806);

  final Offset offset;
  final List<Offset> walked;
  final Offset token;

  /// (where, age 0..1).
  final List<(Offset, double)> prints;
  final List<(Offset, double)> dust;
  final Offset? dest;
  final double pulse;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(offset.dx, offset.dy);

    if (walked.length > 1) {
      final path = Path()..moveTo(walked.first.dx, walked.first.dy);
      for (final p in walked.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = _outline
          ..strokeWidth = 12
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = color
          ..strokeWidth = 7
          ..strokeJoin = StrokeJoin.round,
      );
    }

    final end = dest;
    if (end != null && pulse > 0) {
      canvas.drawCircle(
        end,
        30 + 30 * pulse,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = PixelSprites.gold.withValues(alpha: (1 - pulse) * 0.9),
      );
    }

    for (final (at, age) in prints) {
      canvas.drawRect(
        Rect.fromCenter(center: at, width: 5, height: 5),
        Paint()..color = color.withValues(alpha: (1 - age) * 0.8),
      );
    }
    for (final (at, age) in dust) {
      canvas.drawCircle(
        at,
        4 + age * 10,
        Paint()
          ..color = const Color(0xFFD8CBB0).withValues(alpha: (1 - age) * 0.7),
      );
    }

    canvas.drawCircle(token, 17, Paint()..color = _outline);
    canvas.drawCircle(token, 13, Paint()..color = color);
    canvas.drawCircle(token, 5, Paint()..color = _outline);
    canvas.restore();
  }

  @override
  bool shouldRepaint(TravelTrailPainter oldDelegate) => true;
}

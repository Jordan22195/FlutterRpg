import 'package:flutter/material.dart';

import '../catalogs/items/items.dart';
import '../data/ObjectStack.dart';
import '../theme/hearth_theme.dart';

/// Flashes [child] in the accent when an explore turns up what it shows.
///
/// [sequence] counts finds; the flash plays when it moves while [hit] is
/// true. A tile that is built because of the find (a discovery's first
/// appearance) has no earlier sequence to compare, so it flashes if the find
/// ([foundAt]) was just now. Coming back to the screen later does not.
class FindFlash extends StatefulWidget {
  const FindFlash({
    super.key,
    required this.sequence,
    required this.hit,
    required this.foundAt,
    this.radius = 16,
    required this.child,
  });

  final int sequence;
  final bool hit;
  final DateTime? foundAt;

  /// The corner radius of what is flashed.
  final double radius;
  final Widget child;

  /// How long a find stays fresh enough to flash a tile built after it.
  static const Duration freshFor = Duration(milliseconds: 800);
  static const Duration duration = Duration(milliseconds: 700);

  @override
  State<FindFlash> createState() => _FindFlashState();
}

class _FindFlashState extends State<FindFlash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: FindFlash.duration,
  );

  @override
  void initState() {
    super.initState();
    final at = widget.foundAt;
    if (widget.hit &&
        at != null &&
        DateTime.now().difference(at) < FindFlash.freshFor) {
      _controller.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(FindFlash old) {
    super.didUpdateWidget(old);
    if (widget.hit && widget.sequence != old.sequence) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = context.palette.accent;
    return Stack(
      // the child is laid out as if it stood alone: loosened, a grid tile
      // shrinks to its own size and the flash, filling the cell, misses it
      fit: StackFit.passthrough,
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (_, _) {
                final t = _controller.value;
                // up fast, then fade: a flash, not a pulse
                final alpha = t == 0 || t == 1
                    ? 0.0
                    : 0.45 * (1 - Curves.easeOut.transform(t));
                return DecoratedBox(
                  key: const ValueKey('find-flash'),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: alpha),
                    borderRadius: BorderRadius.circular(widget.radius),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Keeps a session's haul between builds of a loot window, so the tile of
/// whatever just came in flashes as an explore's find does.
///
/// Prime it with the haul the window opens on — nothing already there
/// flashes — then [update] it with each build's haul: every stack that is
/// new or grew since the last change becomes a hit and the [sequence]
/// moves. A build whose haul is unchanged leaves both alone, so the window
/// can rebuild every tick without flashing again.
class LootFlashTracker {
  Map<Object, int> _counts = const {};
  Set<Object> _hits = const {};
  int _sequence = 0;
  DateTime? _foundAt;

  /// A loot window's haul, keyed as `InventoryGrid.wrapTile` keys its
  /// tiles: a stack by its id, a piece of equipment by its instance.
  static Map<Object, int> haulOf(
    List<ObjectStack> items,
    List<EquipmentItem> equipment,
  ) => {
    for (final s in items) s.id as Object: s.count,
    for (final e in equipment) 'equipment:${e.instanceId}': e.count,
  };

  /// Moves each time a distinct item (an id, or a piece of equipment) comes
  /// into the haul that was not in it before; a stack that only grew leaves
  /// it alone. What the panels' tabs read to dot a new item that came in
  /// out of sight.
  int get newSequence => _newSequence;
  int _newSequence = 0;

  /// Takes [haul] as already seen: nothing in it flashes.
  void prime(Map<Object, int> haul) => _counts = Map.of(haul);

  /// Takes [haul] as the window's haul now, marking what came in since.
  void update(Map<Object, int> haul) {
    final hits = <Object>{
      for (final MapEntry(:key, :value) in haul.entries)
        if (value > (_counts[key] ?? 0)) key,
    };
    final changed =
        hits.isNotEmpty ||
        haul.length != _counts.length ||
        haul.keys.any((k) => _counts[k] != haul[k]);
    if (!changed) return;
    if (haul.keys.any((k) => !_counts.containsKey(k))) _newSequence++;
    _counts = Map.of(haul);
    // a haul that only shrank (a chest opened from it) flashes nothing
    if (hits.isEmpty) return;
    _hits = hits;
    _sequence++;
    _foundAt = DateTime.now();
  }

  /// [tile], flashing when the stack under [key] has just come in.
  Widget wrap(Object key, Widget tile) => FindFlash(
    key: ValueKey(('loot-flash', key)),
    sequence: _sequence,
    hit: _hits.contains(key),
    foundAt: _foundAt,
    // an ItemStackTile's corners
    radius: 10,
    child: tile,
  );
}

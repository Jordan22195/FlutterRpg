import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../catalogs/entities/entities.dart';
import '../catalogs/items/items.dart';
import '../catalogs/zones/zone_id.dart';
import '../data/offline_progress_data.dart';
import '../data/skill_category.dart';
import '../data/skill_data.dart';
import '../data/skill_unlocks.dart';
import '../game_session.dart';
import '../systems/offline_progress_system.dart';
import '../theme/game_colors.dart';
import '../theme/hearth_text.dart';
import '../theme/hearth_theme.dart';
import '../utilities/util.dart';
import 'icon_renderer.dart';
import 'item_stack_tile.dart';
import 'skil_tile.dart';

/// What the loop did while the player was away, shown once on the way back
/// in (design/OFFLINE_DIALOG_REDESIGN.md). Raised by [MainShell] rather
/// than any one screen, so it reaches the player wherever the app was
/// closed.
///
/// [revision] redraws it in place: a later absence is folded into [report]
/// while the dialog is still up, and bumping it shows the two together.
Future<void> showOfflineProgressDialog(
  BuildContext context,
  OfflineProgressReport report, {
  ValueListenable<int>? revision,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _OfflineDialog(report: report, revision: revision),
  );
}

/// Whether the rollout is still playing, and the button that ends it.
class OfflineRollout extends ChangeNotifier {
  bool _finished = false;
  VoidCallback? _skip;

  bool get finished => _finished;

  void skip() => _skip?.call();

  void _setFinished(bool value) {
    if (_finished == value) return;
    _finished = value;
    notifyListeners();
  }
}

class _OfflineDialog extends StatefulWidget {
  const _OfflineDialog({required this.report, this.revision});

  final OfflineProgressReport report;
  final ValueListenable<int>? revision;

  @override
  State<_OfflineDialog> createState() => _OfflineDialogState();
}

class _OfflineDialogState extends State<_OfflineDialog> {
  final _rollout = OfflineRollout();

  @override
  void dispose() {
    _rollout.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final revision = widget.revision;
    Widget body(int rev) => OfflineProgressBody(
      // keyed to the revision, so a merged report plays from the top
      key: ValueKey(rev),
      report: widget.report,
      rollout: _rollout,
    );

    return Dialog(
      backgroundColor: palette.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: palette.borderStrong),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                child: revision == null
                    ? body(0)
                    : ValueListenableBuilder<int>(
                        valueListenable: revision,
                        builder: (_, rev, _) => body(rev),
                      ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: palette.divider)),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: ListenableBuilder(
                    listenable: _rollout,
                    builder: (context, _) => _PrimaryButton(
                      label: _rollout.finished ? 'Continue' : 'Skip',
                      onPressed: _rollout.finished
                          ? () => Navigator.of(context).pop()
                          : _rollout.skip,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The dialog's one primary action, in the accent with its lip under it.
class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: palette.accentLip, offset: const Offset(0, 4)),
        ],
      ),
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: palette.accent,
          foregroundColor: palette.onAccent,
          minimumSize: const Size(96, 48),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: HearthText.body,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        child: Text(label),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// the rollout: one clock, every element starting at its own moment

/// How long each kind of step holds the rollout before the next starts.
abstract final class _Step {
  static const int label = 140;
  static const int row = 200;
  static const int fxRow = 400;
  static const int ripple = 40;
  static const int settle = 180;
  static const int pause = 60;
  static const int newTile = 300;
  static const int rareTile = 460;
  static const int gap = 100;
}

/// How a thing comes on.
enum _Fx { rise, pop, newPop, rarePop, shake }

/// Linear interpolation through (at, value) keys, at running 0 to 1.
double _keys(double p, List<(double, double)> keys) {
  if (p <= keys.first.$1) return keys.first.$2;
  for (var i = 1; i < keys.length; i++) {
    final (a, va) = keys[i - 1];
    final (b, vb) = keys[i];
    if (p <= b) {
      final f = Curves.easeOut.transform((p - a) / (b - a));
      return va + (vb - va) * f;
    }
  }
  return keys.last.$2;
}

/// Where an [_Fx] stands [ms] after it started.
({double opacity, double dx, double dy, double scale, double turn}) _fxAt(
  _Fx fx,
  double ms,
) {
  const none = (opacity: 1.0, dx: 0.0, dy: 0.0, scale: 1.0, turn: 0.0);
  const hidden = (opacity: 0.0, dx: 0.0, dy: 0.0, scale: 1.0, turn: 0.0);
  if (ms < 0) return hidden;
  switch (fx) {
    case _Fx.rise:
      if (ms >= 300) return none;
      final p = Curves.easeOutCubic.transform(ms / 300);
      return (opacity: p, dx: 0.0, dy: 8 * (1 - p), scale: 1.0, turn: 0.0);
    case _Fx.pop:
      if (ms >= 280) return none;
      final p = ms / 280;
      return (
        opacity: _keys(p, const [(0, 0), (0.7, 1)]),
        dx: 0.0,
        dy: 0.0,
        scale: _keys(p, const [(0, 0.4), (0.7, 1.1), (1, 1)]),
        turn: 0.0,
      );
    case _Fx.newPop:
      if (ms >= 420) return none;
      final p = ms / 420;
      return (
        opacity: _keys(p, const [(0, 0), (0.6, 1)]),
        dx: 0.0,
        dy: _keys(p, const [(0, -16), (0.6, 2), (1, 0)]),
        scale: _keys(p, const [(0, 0.5), (0.6, 1.18), (1, 1)]),
        turn: 0.0,
      );
    case _Fx.rarePop:
      if (ms >= 600) return none;
      final p = ms / 600;
      return (
        opacity: _keys(p, const [(0, 0), (0.55, 1)]),
        dx: 0.0,
        dy: 0.0,
        scale: _keys(p, const [(0, 0.2), (0.55, 1.38), (0.78, 0.93), (1, 1)]),
        turn: _keys(p, const [(0, -25), (0.55, 7), (0.78, -2), (1, 0)]) / 360,
      );
    case _Fx.shake:
      if (ms >= 550) return none;
      final p = ms / 550;
      return (
        opacity: _keys(p, const [(0, 0), (0.25, 1)]),
        dx: _keys(p, const [
          (0, 0),
          (0.25, -6),
          (0.45, 5),
          (0.65, -3),
          (0.85, 1),
          (1, 0),
        ]),
        dy: 0.0,
        scale: 1.0,
        turn: 0.0,
      );
  }
}

/// The app's level-up pop ([SkillTile]): up to 1.25× fast, then a springy
/// settle back.
double _popScale(double t) => t < 0.25
    ? 1 + 0.25 * Curves.easeOut.transform(t / 0.25)
    : 1.25 - 0.25 * Curves.elasticOut.transform((t - 0.25) / 0.75);

const int _popMs = 900;

double _progress(double t, int start, int length) => Curves.easeOutCubic
    .transform(((t - start) / max(1, length)).clamp(0.0, 1.0));

// ---------------------------------------------------------------------------
// what the report comes to, worked out once

class _Highlight {
  _Highlight({
    required this.key,
    required this.icon,
    required this.text,
    this.meta,
    this.fx = false,
    this.expired = false,
    this.action,
  });

  final String key;
  final Widget icon;
  final String text;
  final String? meta;

  /// News: drops in with a burst and a light frame.
  final bool fx;

  /// Something that ran out: quieter, in a dashed frame.
  final bool expired;
  final ({String label, VoidCallback onTap})? action;
}

class _Tile {
  _Tile({
    required this.id,
    required this.count,
    this.quality,
    this.isNew = false,
    this.isRare = false,
    this.tint,
  });

  final Enum id;
  final int count;
  final Rarity? quality;
  final bool isNew;
  final bool isRare;
  final SpriteTint? tint;

  /// The border colour of an item above (or below) common: what the piece
  /// rolled, or the item's own rarity. Null for a common item or an entity.
  Color? get rarityColor {
    final item = id;
    if (item is! ItemId) return null;
    final rarity = quality ?? item.definition.quality;
    return rarity == Rarity.COMMON ? null : rarityBorderColor(rarity);
  }
}

class _Skill {
  _Skill({
    required this.id,
    required this.xp,
    required this.startPos,
    required this.endPos,
    required this.unlocks,
  });

  final SkillId id;
  final double xp;

  /// Level plus progress into it, before and after.
  final double startPos;
  final double endPos;
  final List<SkillUnlock> unlocks;

  int get startLevel => startPos.floor();
  int get endLevel => endPos.floor();
  int get levels => endLevel - startLevel;
}

/// One level's fill of a ring that levels: from [from] to [to] of the level
/// after [level], starting at [start] for [fill] ms. [closes] when it runs
/// to the end, the level ticking over at [start] + [fill].
class _FillStep {
  _FillStep(this.level, this.from, this.to, this.start, this.fill);

  final int level;
  final double from;
  final double to;
  final int start;
  final int fill;

  bool get closes => to >= 1;
  int get closeAt => start + fill;
}

class _Floor {
  _Floor({
    required this.name,
    required this.clears,
    required this.kills,
    required this.died,
  });

  final String name;
  final int clears;
  final List<_Tile> kills;
  final bool died;
}

/// The body of the summary. A [rollout] lets the dialog's button skip to
/// the end and read when it is done; without one the body plays on its own.
class OfflineProgressBody extends StatefulWidget {
  const OfflineProgressBody({super.key, required this.report, this.rollout});

  final OfflineProgressReport report;
  final OfflineRollout? rollout;

  @override
  State<OfflineProgressBody> createState() => _OfflineProgressBodyState();
}

class _OfflineProgressBodyState extends State<OfflineProgressBody>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock;
  bool _done = false;
  bool _expanded = false;

  // ---- the model ----
  late final List<_Highlight> _highlights;
  late final List<_Skill> _majors;
  late final List<_Skill> _minors;
  late final List<_Tile> _gained;
  late final List<(String, List<_Tile>)> _spent;
  late final List<_Floor> _floors;
  late final List<_Tile> _defeated;
  late final List<_Tile> _found;

  // ---- the timeline, in ms ----
  int _cur = 160;
  late final int _headD;
  late final int _bannerD;
  late final int _hlD;
  final _hlRows = <int>[];
  late final int _boostD;
  late final int _boostRow1;
  late final int _boostRow2;
  late final int _stamStart;
  late final int _xpD;
  late final int _xpZero;
  final _ringSteps = <SkillId, List<_FillStep>>{};
  final _chipAt = <SkillId, Map<SkillUnlock, int>>{};
  final _badgeAt = <SkillId, int>{};
  late final int _gainD;
  final _gainAt = <int>[];
  late final int _spentD;
  final _spentAt = <List<int>>[];
  late final int _actD;
  final _floorAt = <int>[];
  final _floorTileAt = <List<int>>[];
  int _defeatedD = 0;
  final _defeatedAt = <int>[];
  int _foundD = 0;
  final _foundAt = <int>[];
  int _exploredD = 0;
  int _damageD = 0;
  late final int _total;

  // ---- following along ----
  final _anchors = <int, GlobalKey>{};
  int _followed = -1;

  OfflineProgressReport get r => widget.report;

  static const int _visibleTiles = 15;

  @override
  void initState() {
    super.initState();
    _clock = AnimationController(vsync: this)..addListener(_tick);
    widget.rollout?._skip = _skip;
  }

  bool _built = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_built) return;
    // the model reads the theme, so it is built once it can be
    _built = true;
    _buildModel(context.read<GameSession>());
    _buildTimeline();
    _clock.duration = Duration(milliseconds: _total);
    // a report merged in after the rollout finished shows finished, rather
    // than replaying under a Continue button
    if (widget.rollout?.finished ?? false) {
      _done = true;
      _clock.value = 1;
      return;
    }
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      // Reduce Motion: the end state, straight away
      _done = true;
      _clock.value = 1;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => widget.rollout?._setFinished(true),
      );
    } else {
      _clock.forward();
    }
  }

  @override
  void dispose() {
    if (widget.rollout?._skip == _skip) widget.rollout?._skip = null;
    _clock.dispose();
    super.dispose();
  }

  void _skip() {
    _done = true;
    _clock.value = 1;
    widget.rollout?._setFinished(true);
    if (mounted) setState(() {});
  }

  double get _t => _done ? 1e9 : _clock.value * _total;

  void _tick() {
    if (_clock.isCompleted && !_done) {
      _done = true;
      widget.rollout?._setFinished(true);
    }
    _follow();
  }

  /// Keeps the newest thing on show in view while the rollout plays.
  void _follow() {
    if (_done) return;
    final t = _t;
    var newest = -1;
    for (final d in _anchors.keys) {
      if (d <= t && d > newest) newest = d;
    }
    if (newest <= _followed) return;
    _followed = newest;
    final ctx = _anchors[newest]?.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  GlobalKey _anchor(int d) => _anchors.putIfAbsent(d, GlobalKey.new);

  // ---------------------------------------------------------------- model

  void _buildModel(GameSession session) {
    final player = session.playerDataController;
    final world = session.worldController;

    // ---- highlights
    final h = <_Highlight>[];
    final dungeon = r.dungeonId;
    final entries = dungeon.isReal ? dungeon.definition.entries : const [];
    for (final boss in r.firstBossKills) {
      String? floorName;
      for (final e in entries) {
        if (e.entities.isNotEmpty && e.entities.last.entityId == boss) {
          floorName = e.name;
        }
      }
      h.add(
        _Highlight(
          key: 'offline-first-boss-${boss.name}',
          icon: IconRenderer<EntityId>(id: boss, size: 24),
          text: 'First ${boss.definition.name} kill',
          meta: floorName,
          fx: true,
        ),
      );
    }
    if (r.chestsEarned > 0) {
      h.add(
        _Highlight(
          key: 'offline-chests',
          icon: const Icon(
            Icons.redeem_rounded,
            size: 22,
            color: GameColors.chestColor,
          ),
          text: r.chestsEarned == 1
              ? '1 chest ready'
              : '${r.chestsEarned} chests ready',
          meta: dungeon.isReal
              ? 'Open from the ${dungeon.definition.name} card'
              : null,
          fx: true,
        ),
      );
    }
    for (final id in r.items.itemMap.keys) {
      final zone = ZoneId.ofDungeonKey(id);
      if (zone == null) continue;
      h.add(
        _Highlight(
          key: 'offline-dungeon-key-${id.name}',
          icon: IconRenderer<ItemId>(id: id, size: 24),
          text: '${zone.definition.name} dungeon opened',
          meta: 'Its key dropped: ${id.definition.name}',
          fx: true,
        ),
      );
    }
    final from = r.exploredZone ?? session.saveGameData.playerData.currentZoneId;
    for (final to in r.roadsOpenable) {
      h.add(
        _Highlight(
          key: 'offline-road-${to.name}',
          icon: Icon(
            Icons.alt_route_rounded,
            size: 22,
            color: context.gameColors.exploration,
          ),
          text: 'Road to ${to.definition.name}',
          meta: 'Ready to open',
          fx: true,
          action: (
            label: 'Open',
            onTap: () {
              world.openPath(from, to);
              setState(() {});
            },
          ),
        ),
      );
    }
    for (final id in r.firstFinds) {
      if (id.definition is HiddenCacheEntityDefinition) continue;
      h.add(
        _Highlight(
          key: 'offline-first-find-${id.name}',
          icon: IconRenderer<EntityId>(id: id, size: 24),
          text: 'First find: ${id.definition.name}',
          fx: true,
        ),
      );
    }
    final caches = r.entities.entries
        .where((e) => e.key.definition is HiddenCacheEntityDefinition)
        .fold(0, (n, e) => n + e.value);
    if (caches > 0) {
      h.add(
        _Highlight(
          key: 'offline-caches',
          icon: const Icon(
            Icons.inventory_2_rounded,
            size: 22,
            color: GameColors.chestColor,
          ),
          text: caches == 1 ? '1 hidden cache' : '$caches hidden caches',
          meta: 'Waiting on the explore tab',
        ),
      );
    }
    for (final id in r.buffsExpired) {
      final def = id.definition;
      final fire = def is FireItemDefinition || def is ZoneBuffItemDefinition;
      h.add(
        _Highlight(
          key: 'offline-expired-${id.name}',
          icon: Opacity(
            opacity: 0.6,
            child: IconRenderer<ItemId>(id: id, size: 22),
          ),
          text: fire ? 'Bonfire burned out' : '${def.name} wore off',
          meta: fire ? def.name : null,
          expired: true,
        ),
      );
    }
    for (final e in r.firesBurning.entries) {
      h.add(
        _Highlight(
          key: 'offline-fire-${e.key.name}',
          icon: IconRenderer<ItemId>(id: e.key, size: 22),
          text: '${e.key.definition.name} burning',
          meta: '${_formatDuration(e.value)} left',
        ),
      );
    }
    _highlights = h;

    // ---- skills
    final unlockCatalog = session.catalogBundle;
    final skills = <_Skill>[];
    final xp = r.xp.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    for (final e in xp) {
      final endXp = player.getSkillXp(e.key);
      final startXp = max(0.0, endXp - e.value);
      final startLevel = player.getSkillLevelAtXp(e.key, startXp);
      final endLevel = player.getSkillLevelAtXp(e.key, endXp);
      final startPos =
          startLevel + player.getSkillProgressAtXp(e.key, startXp);
      final endPos = endLevel + player.getSkillProgressAtXp(e.key, endXp);
      final unlocks = endLevel > startLevel
          ? (unlocksForSkill(e.key, unlockCatalog)
                .where(
                  (u) =>
                      u.levelRequirement > startLevel &&
                      u.levelRequirement <= endLevel,
                )
                .toList()
              ..sort(
                (a, b) => a.levelRequirement.compareTo(b.levelRequirement),
              ))
          : const <SkillUnlock>[];
      skills.add(
        _Skill(
          id: e.key,
          xp: e.value,
          startPos: startPos,
          endPos: max(endPos, startPos),
          unlocks: unlocks,
        ),
      );
    }
    _majors = [for (final s in skills) if (s.levels > 0) s];
    _minors = [for (final s in skills) if (s.levels <= 0) s];

    // ---- gained: new and rare first, so a cut list never hides them
    final tiles = <_Tile>[
      for (final stack in session.inventoryService.getObjectStackList(
        r.items,
      ))
        _itemTile(stack.id as ItemId, stack.count),
      for (final piece in r.items.equipment)
        _Tile(
          id: piece.id,
          count: piece.count,
          quality: piece.quality,
          isNew: r.newItems.contains(piece.id),
          isRare: piece.quality.index >= Rarity.RARE.index,
        ),
    ];
    _gained = [
      ...tiles.where((t) => t.isNew || t.isRare),
      ...tiles.where((t) => !t.isNew && !t.isRare),
    ];

    // ---- spent
    final palette = context.palette;
    List<_Tile> countTiles(Map<ItemId, int> m, {SpriteTint? tint}) => [
      for (final e in m.entries)
        if (e.value > 0) _Tile(id: e.key, count: e.value, tint: tint),
    ];
    _spent = [
      if (r.foodEaten.isNotEmpty) ('Food', countTiles(r.foodEaten)),
      if (r.potionsUsed.isNotEmpty) ('Potions', countTiles(r.potionsUsed)),
      if (r.spent.isNotEmpty)
        ('Materials', countTiles(r.spent, tint: palette.craftingTint)),
    ];

    // ---- activity
    final combat = palette.combatTint;
    final floors = <_Floor>[];
    if (dungeon.isReal && r.floorDefeated.isNotEmpty) {
      final indices = {...r.floorDefeated.keys, ...r.floorClears.keys}.toList()
        ..sort();
      for (final i in indices) {
        floors.add(
          _Floor(
            name: i < entries.length ? entries[i].name : 'Floor ${i + 1}',
            clears: r.floorClears[i] ?? 0,
            kills: [
              for (final e in (r.floorDefeated[i] ?? const {}).entries)
                _Tile(
                  id: e.key,
                  count: e.value,
                  tint: combat,
                  isRare: _isBoss(e.key),
                ),
            ],
            died: r.died && r.diedOnFloor == i,
          ),
        );
      }
    }
    _floors = floors;
    _defeated = floors.isNotEmpty
        ? const []
        : [
            for (final e in r.entitiesDefeated.entries)
              _Tile(
                id: e.key,
                count: e.value,
                tint: combat,
                isRare: _isBoss(e.key),
              ),
          ];
    _found = [
      for (final e in r.entities.entries)
        if (e.key.definition is! HiddenCacheEntityDefinition)
          _Tile(id: e.key, count: e.value, tint: palette.combatTint),
    ];
  }

  _Tile _itemTile(ItemId id, int count) {
    final quality = id.definition.quality;
    return _Tile(
      id: id,
      count: count,
      isNew: r.newItems.contains(id),
      isRare: quality.index >= Rarity.RARE.index,
    );
  }

  static bool _isBoss(EntityId id) {
    final def = id.definition;
    return def is CombatEntityDefinition && def.isDungeonBoss;
  }

  // ------------------------------------------------------------- timeline

  /// A tile's start: ordinary ones ripple in a few frames apart; a new or
  /// rare one waits a beat and takes a turn of its own.
  int _place(_Tile tile) {
    if (tile.isRare || tile.isNew) {
      final d = _cur + _Step.pause;
      _cur = d + (tile.isRare ? _Step.rareTile : _Step.newTile);
      return d;
    }
    final d = _cur;
    _cur += _Step.ripple;
    return d;
  }

  void _buildTimeline() {
    _headD = _cur;
    _cur += 320;
    _bannerD = _cur;
    if (r.died || r.stoppedAfter != null) _cur += 440;

    _hlD = _cur;
    if (_highlights.isNotEmpty) {
      _cur += _Step.label;
      for (final h in _highlights) {
        _hlRows.add(_cur);
        _cur += h.fx ? _Step.fxRow : _Step.row;
      }
      _cur += _Step.gap;
    }

    _boostD = _cur;
    if (_showBoost) {
      _cur += _Step.label;
      _boostRow1 = _cur;
      _cur += _Step.row;
      _boostRow2 = _cur;
      _stamStart = _cur + 150;
      _cur += _Step.row + 700 + _Step.gap;
    } else {
      _boostRow1 = _boostRow2 = _stamStart = _cur;
    }

    // every ring runs at once: each skill keeps its own clock from the
    // same start. a ring that levels fills a level at a time; it closes,
    // the level ticks over with the pop, then that level's unlocks show
    _xpD = _cur;
    if (_majors.isNotEmpty || _minors.isNotEmpty) _cur += _Step.label;
    _xpZero = _cur;
    var xpEnd = _cur;
    for (final s in _majors) {
      var at = _xpZero + 160;
      final steps = <_FillStep>[];
      final chips = <SkillUnlock, int>{};
      var pos = s.startPos;
      while (pos < s.endPos - 1e-9) {
        final base = (pos + 1e-9).floor();
        final next = min(base + 1.0, s.endPos);
        final step = _FillStep(
          base,
          pos - base,
          next - base,
          at,
          max(200, (420 * (next - pos)).round()),
        );
        steps.add(step);
        at += step.fill;
        if (step.closes) {
          at += 300;
          for (final u in s.unlocks) {
            if (u.levelRequirement == base + 1) {
              chips[u] = at;
              at += 200;
            }
          }
        }
        pos = next;
      }
      _ringSteps[s.id] = steps;
      _chipAt[s.id] = chips;
      _badgeAt[s.id] = at;
      xpEnd = max(xpEnd, at + 180);
    }
    if (_minors.isNotEmpty) xpEnd = max(xpEnd, _xpZero + 760);
    _cur = xpEnd;
    if (_majors.isNotEmpty || _minors.isNotEmpty) _cur += _Step.gap;

    _gainD = _cur;
    if (_gained.isNotEmpty) {
      _cur += _Step.label;
      for (final tile in _gained) {
        _gainAt.add(_place(tile));
      }
      _cur += _Step.settle + _Step.gap;
    }

    _spentD = _cur;
    if (_spent.isNotEmpty) {
      _cur += _Step.label;
      for (final (_, tiles) in _spent) {
        _spentAt.add([for (final _ in tiles) _cur += _Step.ripple]);
        _cur += 60;
      }
      _cur += _Step.settle + _Step.gap;
    }

    _actD = _cur;
    if (_hasActivity) _cur += _Step.label;
    for (final f in _floors) {
      _floorAt.add(_cur);
      _cur += 140;
      _floorTileAt.add([for (final tile in f.kills) _place(tile)]);
      _cur += _Step.settle;
    }
    if (_defeated.isNotEmpty) {
      _defeatedD = _cur;
      _cur += 80;
      for (final tile in _defeated) {
        _defeatedAt.add(_place(tile));
      }
      _cur += _Step.settle;
    }
    if (_found.isNotEmpty) {
      _foundD = _cur;
      _cur += 80;
      for (final tile in _found) {
        _foundAt.add(_place(tile));
      }
      _cur += _Step.settle;
    }
    if (r.exploredZone != null) {
      _exploredD = _cur;
      _cur += 1000;
    }
    if (r.damageDealt > 0) {
      _damageD = _cur;
      _cur += _Step.row;
    }
    _total = max(1, _cur);
  }

  bool get _showBoost =>
      r.boostSkill != null ||
      (r.staminaStart != null &&
          r.staminaEnd != null &&
          (r.staminaEnd! - r.staminaStart!).abs() >= 1);

  bool get _hasActivity =>
      _floors.isNotEmpty ||
      _defeated.isNotEmpty ||
      _found.isNotEmpty ||
      r.exploredZone != null ||
      r.damageDealt > 0;

  // ---------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _clock,
      builder: (context, _) {
        final t = _t;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            _header(context, t),
            if (r.died || r.stoppedAfter != null) _banner(context, t),
            if (_highlights.isNotEmpty) ...[
              _label(context, 'Highlights', _hlD, t),
              for (final (i, hl) in _highlights.indexed)
                _highlight(context, hl, _hlRows[i], t),
            ],
            if (_showBoost) ..._boost(context, t),
            if (_majors.isNotEmpty || _minors.isNotEmpty) ...[
              _label(context, 'Experience', _xpD, t),
              for (final s in _majors) _majorRow(context, s, t),
              if (_minors.isNotEmpty) _minorRow(context, t),
            ],
            if (_gained.isNotEmpty) ...[
              _label(context, 'Gained', _gainD, t),
              _gainedGrid(context, t),
            ],
            if (_spent.isNotEmpty) ...[
              _label(context, 'Spent', _spentD, t),
              _spentRow(context, t),
            ],
            if (_hasActivity) ...[
              _label(context, 'Activity', _actD, t),
              ..._activity(context, t),
            ],
          ],
        );
      },
    );
  }

  Widget _fx(Widget child, _Fx fx, int d, double t, {bool anchor = true}) {
    final s = _fxAt(fx, t - d);
    Widget out = Opacity(
      opacity: s.opacity.clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(s.dx, s.dy),
        child: Transform.rotate(
          angle: s.turn * 2 * pi,
          child: Transform.scale(scale: s.scale, child: child),
        ),
      ),
    );
    if (anchor) out = KeyedSubtree(key: _anchor(d), child: out);
    return out;
  }

  Widget _label(BuildContext context, String text, int d, double t) {
    return _fx(
      Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 10),
        child: Text(
          text.toUpperCase(),
          style: HearthText.sectionLabel.copyWith(
            color: context.palette.textMuted,
          ),
        ),
      ),
      _Fx.rise,
      d,
      t,
      anchor: false,
    );
  }

  // ---- header and banner

  Widget _header(BuildContext context, double t) {
    final palette = context.palette;
    final actions = (r.actionCount * _progress(t, _headD, 800)).round();
    final meta =
        '${_formatDuration(r.timeAway)} away · ${_comma(actions)} actions';
    return _fx(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'While you were away',
            style: HearthText.title.copyWith(
              fontSize: 24,
              color: palette.text,
              shadows: [
                Shadow(color: palette.titleShadow, offset: const Offset(0, 2)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (r.activitySkill != SkillId.NULL) ...[
                _frame(
                  context,
                  IconRenderer<SkillId>(id: r.activitySkill, size: 22),
                  tint: r.dungeonId.isReal
                      ? palette.dungeonTint
                      : palette.craftingTint,
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (r.headline.isNotEmpty)
                      Text(
                        r.headline,
                        style: HearthText.rowTitle.copyWith(
                          color: palette.text,
                        ),
                      ),
                    Text(
                      meta,
                      key: const ValueKey('offline-meta'),
                      style: HearthText.rowMeta.copyWith(
                        color: palette.textMuted,
                      ),
                    ),
                    if (r.capped)
                      Text(
                        'Only the first '
                        '${_formatDuration(OfflineProgressSystem.maxOfflineDuration)} counted.',
                        style: HearthText.rowMeta.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      _Fx.rise,
      _headD,
      t,
    );
  }

  Widget _banner(BuildContext context, double t) {
    final palette = context.palette;
    final hp = context.gameColors.hp;
    final String text;
    if (r.died) {
      text = '${_death(r)} The loop stopped.';
    } else {
      final out = r.outOf?.definition.name;
      final after = _formatDuration(r.stoppedAfter!);
      text = out == null
          ? 'Stopped after $after.'
          : 'Stopped after $after: out of $out.';
    }
    return _fx(
      Container(
        key: const ValueKey('offline-banner'),
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: r.died
              ? Color.alphaBlend(hp.withValues(alpha: 0.14), palette.surface)
              : palette.raised,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: r.died
                ? Color.alphaBlend(hp.withValues(alpha: 0.4), palette.surface)
                : palette.borderStrong,
          ),
        ),
        child: Row(
          children: [
            Icon(
              r.died ? Icons.heart_broken_rounded : Icons.stop_rounded,
              size: 20,
              color: r.died ? hp : context.gameColors.stop,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontFamily: HearthText.body,
                  fontSize: 14,
                  height: 1.35,
                  fontWeight: FontWeight.w700,
                  color: palette.text,
                ),
              ),
            ),
          ],
        ),
      ),
      r.died ? _Fx.shake : _Fx.rise,
      _bannerD,
      t,
    );
  }

  // ---- highlights

  Widget _highlight(BuildContext context, _Highlight hl, int d, double t) {
    final palette = context.palette;
    final action = hl.action;
    final frame = Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: hl.expired ? palette.surfaceSunken : palette.track,
        borderRadius: BorderRadius.circular(12),
        border: hl.expired
            ? null
            : Border.all(
                color: hl.fx ? palette.textSubtitle : palette.borderStrong,
              ),
      ),
      child: hl.icon,
    );
    return _fx(
      Padding(
        key: ValueKey(hl.key),
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                if (hl.expired)
                  CustomPaint(
                    painter: _DashedFrame(color: palette.borderStrong),
                    child: frame,
                  )
                else
                  frame,
                if (hl.fx) _burst(palette.textSubtitle, t - d, radius: 12),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hl.text,
                    style: TextStyle(
                      fontFamily: HearthText.body,
                      fontSize: 15,
                      height: 1.25,
                      fontWeight: FontWeight.w700,
                      color: hl.expired ? palette.textSubtitle : palette.text,
                    ),
                  ),
                  if (hl.meta != null)
                    Text(
                      hl.meta!,
                      style: HearthText.rowMeta.copyWith(
                        color: palette.textMuted,
                      ),
                    ),
                ],
              ),
            ),
            if (action != null)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: OutlinedButton(
                  onPressed: action.onTap,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: palette.raised,
                    foregroundColor: palette.text,
                    minimumSize: const Size(64, 44),
                    side: BorderSide(color: palette.borderStrong),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(
                      fontFamily: HearthText.body,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: Text(action.label),
                ),
              ),
          ],
        ),
      ),
      hl.fx ? _Fx.newPop : _Fx.pop,
      d,
      t,
    );
  }

  // ---- boost and stamina

  List<Widget> _boost(BuildContext context, double t) {
    final palette = context.palette;
    final colors = context.gameColors;
    final skill = r.boostSkill;

    final String title;
    final String meta;
    final String value;
    final Color color;
    if (skill != null) {
      final name = skill == SkillId.SPEED ? 'Speed' : 'Strength';
      title = '$name boost ×${r.boostMultiplier.toStringAsFixed(1)}';
      value = _formatSeconds(r.boostedSeconds);
      meta = r.staminaEmptied && r.normalSeconds >= 60
          ? 'Then normal speed for ${_formatSeconds(r.normalSeconds)}'
          : r.staminaEmptied
          ? 'Ran until stamina ran out'
          : 'Held the whole time';
      color = skillRingColor(skill);
    } else {
      title = 'No boost';
      value = '';
      meta = r.restingSeconds >= 60
          ? 'Rested for the last ${_formatSeconds(r.restingSeconds)}'
          : 'Normal speed';
      color = palette.textMuted;
    }

    final start = r.staminaStart ?? 0;
    final end = r.staminaEnd ?? start;
    final maxStamina = r.staminaMax.round();
    final path = [start, if (r.staminaEmptied) 0.0, end];
    final f = ((t - _stamStart) / 700).clamp(0.0, 1.0);
    final legs = path.length - 1;
    final leg = min(legs - 1, (f * legs).floor());
    final shown = path[leg] + (path[leg + 1] - path[leg]) * (f * legs - leg);
    final String stamMeta;
    if (r.staminaEmptied) {
      stamMeta = end >= 1 ? 'Ran dry, then refilled' : 'Ran dry';
    } else if (end < start - 0.5) {
      stamMeta = 'Down from ${start.round()}';
    } else if (end > start + 0.5) {
      stamMeta = 'Refilled from ${start.round()}';
    } else {
      stamMeta = 'Unchanged';
    }

    Widget row(Widget icon, String title, String meta, String value) => Row(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: SizedBox(width: 20, child: icon),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontFamily: HearthText.body,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: palette.text,
                ),
              ),
              Text(
                meta,
                style: HearthText.rowMeta.copyWith(color: palette.textMuted),
              ),
            ],
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontFamily: HearthText.body,
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: palette.text,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );

    return [
      _label(context, 'Boost and stamina', _boostD, t),
      _fx(
        Padding(
          key: const ValueKey('offline-boost'),
          padding: const EdgeInsets.only(bottom: 10),
          child: row(
            Icon(Icons.bolt_rounded, size: 20, color: color),
            title,
            meta,
            value,
          ),
        ),
        _Fx.rise,
        _boostRow1,
        t,
      ),
      _fx(
        row(
          Icon(Icons.favorite_border_rounded, size: 18, color: colors.stamina),
          'Stamina',
          stamMeta,
          '${shown.round()} / $maxStamina',
        ),
        _Fx.rise,
        _boostRow2,
        t,
      ),
    ];
  }

  // ---- experience

  Widget _majorRow(BuildContext context, _Skill s, double t) {
    final palette = context.palette;
    final color = skillRingColor(s.id);
    final steps = _ringSteps[s.id]!;
    final start = _xpZero + 160;

    // where the ring stands: the level it shows, how full it is, and how
    // far into a pop it is
    var level = s.startLevel;
    var p = s.startPos - s.startLevel;
    double pop = -1;
    for (final step in steps) {
      if (t < step.start) break;
      if (t < step.closeAt) {
        level = step.level;
        final f = Curves.easeInOut.transform((t - step.start) / step.fill);
        p = step.from + (step.to - step.from) * f;
        break;
      }
      if (step.closes) {
        level = step.level + 1;
        p = t < step.closeAt + 240 ? 1 : 0;
        if (t - step.closeAt < _popMs) pop = (t - step.closeAt) / _popMs;
      } else {
        level = step.level;
        p = step.to;
      }
    }
    final badgeAt = _badgeAt[s.id]!;
    final xpShown = s.xp * _progress(t, start, badgeAt - start);
    final chipAt = _chipAt[s.id]!;
    final showBadge = t >= badgeAt;

    Widget ring = SizedBox(
      width: 40,
      height: 40,
      child: CustomPaint(
        painter: SkillRingPainter(
          progress: p.clamp(0.0, 1.0),
          color: color,
          track: palette.borderStrong,
          fill: palette.surface,
          strokeWidth: 3,
        ),
        child: Center(
          child: Text(
            '$level',
            style: HearthText.ringNumber.copyWith(
              color: palette.text,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
    if (pop >= 0) {
      ring = Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: LevelUpSparkPainter(progress: pop, color: color),
            ),
          ),
          Transform.scale(scale: _popScale(pop), child: ring),
          if (pop < 0.4)
            IgnorePointer(
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.85 * (1 - pop / 0.4)),
                ),
              ),
            ),
        ],
      );
    }

    return _fx(
      Semantics(
        label:
            '${skillLabel(s.id)}, plus ${Util.formatShortCount(s.xp.round())} xp, '
            'level ${s.startLevel} to ${s.endLevel}',
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ring,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                skillLabel(s.id),
                                style: HearthText.rowMeta.copyWith(
                                  color: palette.textMuted,
                                ),
                              ),
                              _xpText(context, xpShown),
                            ],
                          ),
                        ),
                        if (showBadge)
                          _fx(
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: context.gameColors.xp,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                s.levels == 1
                                    ? 'Level up!'
                                    : '+${s.levels} levels',
                                style: const TextStyle(
                                  fontFamily: HearthText.body,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF2A1F05),
                                ),
                              ),
                            ),
                            _Fx.rarePop,
                            badgeAt,
                            t,
                            anchor: false,
                          ),
                      ],
                    ),
                    if (s.unlocks.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final u in s.unlocks)
                              if (t >= (chipAt[u] ?? double.infinity))
                                _fx(
                                  _unlockChip(context, u, color),
                                  _Fx.newPop,
                                  chipAt[u]!,
                                  t,
                                  anchor: false,
                                ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      _Fx.rise,
      _xpZero,
      t,
      anchor: false,
    );
  }

  Widget _unlockChip(BuildContext context, SkillUnlock u, Color color) {
    final palette = context.palette;
    return Container(
      key: ValueKey('offline-unlock-${u.category}-${u.name}'),
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: palette.surfaceSunken,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.lock_open_rounded, size: 14, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              u.name,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: HearthText.body,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: palette.text,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            u.category,
            style: TextStyle(
              fontFamily: HearthText.body,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: palette.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _xpText(BuildContext context, double xp) {
    final color = context.gameColors.xp;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '+${Util.formatShortCount(xp.round())}',
            style: HearthText.xpValue.copyWith(color: color),
          ),
          TextSpan(
            text: ' xp',
            style: HearthText.xpSuffix.copyWith(color: color),
          ),
        ],
      ),
    );
  }

  Widget _minorRow(BuildContext context, double t) {
    final palette = context.palette;
    final f = _progress(t, _xpZero + 160, 600);
    return _fx(
      Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Wrap(
          spacing: 16,
          runSpacing: 10,
          children: [
            for (final s in _minors)
              SizedBox(
                width: 140,
                child: Row(
                  children: [
                    SizedBox(
                      width: 28,
                      height: 28,
                      child: CustomPaint(
                        painter: SkillRingPainter(
                          progress:
                              (s.startPos -
                                      s.startLevel +
                                      (s.endPos - s.startPos) * f)
                                  .clamp(0.0, 1.0),
                          color: skillRingColor(s.id),
                          track: palette.borderStrong,
                          fill: palette.surface,
                          strokeWidth: 2.5,
                        ),
                        child: Center(
                          child: Text(
                            '${s.startLevel}',
                            style: HearthText.ringNumber.copyWith(
                              color: palette.text,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            skillLabel(s.id),
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: HearthText.body,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: palette.textMuted,
                            ),
                          ),
                          Text(
                            '+${Util.formatShortCount((s.xp * f).round())} xp',
                            style: TextStyle(
                              fontFamily: HearthText.body,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: context.gameColors.xp,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      _Fx.rise,
      _xpZero,
      t,
    );
  }

  // ---- tiles

  Widget _frame(BuildContext context, Widget child, {SpriteTint? tint}) {
    final palette = context.palette;
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tint?.fill ?? palette.track,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tint?.border ?? palette.borderStrong),
      ),
      child: child,
    );
  }

  /// A ring flaring out from a tile and fading: the reveal of something
  /// worth noticing.
  Widget _burst(Color color, double ms, {double radius = 16}) {
    if (ms < 0 || ms >= 700) return const SizedBox.shrink();
    final p = ms / 700;
    return Positioned.fill(
      child: IgnorePointer(
        child: Transform.scale(
          scale: 0.6 + 1.1 * Curves.easeOut.transform(p),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(
                color: color.withValues(alpha: 0.95 * (1 - p)),
                width: 2,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tile(
    BuildContext context,
    _Tile tile,
    int d,
    double t, {
    bool spent = false,
    bool tick = false,
  }) {
    final palette = context.palette;
    final count = tick ? (tile.count * _progress(t, d, 450)).round() : tile.count;
    final Enum id = tile.id;
    final Widget inner;
    if (id is EntityId) {
      inner = ItemStackTile<EntityId>(
        size: 48,
        id: id,
        count: count,
        showInfoDialogOnTap: false,
        alwaysShowCount: true,
        borderColor: tile.isRare ? const Color(0xFF8D6CC0) : tile.tint?.border,
      );
    } else {
      inner = ItemStackTile<ItemId>(
        size: 48,
        id: id as ItemId,
        count: count,
        quality: tile.quality,
        showInfoDialogOnTap: !spent,
        alwaysShowCount: true,
        // its rarity frames it; a common one can say it is new instead
        borderColor:
            tile.rarityColor ??
            (tile.isNew ? palette.textSubtitle : tile.tint?.border),
      );
    }
    final rareFill = tile.isRare
        ? Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color:
                  tile.rarityColor?.withValues(alpha: 0.22) ??
                  GameColors.rareTagFill,
              borderRadius: BorderRadius.circular(12),
            ),
          )
        : null;
    final fxColor = tile.isRare
        ? tile.rarityColor ?? GameColors.rareTagText
        : palette.textSubtitle;
    final special = tile.isRare || tile.isNew;
    final body = Stack(
      clipBehavior: Clip.none,
      children: [
        if (rareFill != null) rareFill,
        inner,
        if (special) _burst(fxColor, t - d),
        if (tile.isRare) ..._sparks(fxColor, t - d),
        if (tile.isNew)
          Positioned(
            top: -8,
            left: -6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(
                color: palette.text,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'NEW',
                style: TextStyle(
                  fontFamily: HearthText.body,
                  fontSize: 11,
                  height: 15 / 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.3,
                  color: palette.bg,
                ),
              ),
            ),
          ),
      ],
    );
    return _fx(
      body,
      tile.isRare
          ? _Fx.rarePop
          : tile.isNew
          ? _Fx.newPop
          : _Fx.pop,
      d,
      t,
      anchor: special,
    );
  }

  List<Widget> _sparks(Color color, double ms) {
    if (ms < 0 || ms >= 650) return const [];
    final p = Curves.easeOut.transform(ms / 650);
    const dirs = [(-30.0, -26.0), (30.0, -26.0), (-28.0, 28.0), (28.0, 28.0)];
    return [
      for (final (dx, dy) in dirs)
        Positioned(
          left: 21 + dx * p,
          top: 21 + dy * p,
          child: Opacity(
            opacity: 1 - p,
            child: Container(
              width: 6 * (1 - 0.7 * p),
              height: 6 * (1 - 0.7 * p),
              color: color,
            ),
          ),
        ),
    ];
  }

  Widget _gainedGrid(BuildContext context, double t) {
    final cut = !_expanded && _gained.length > _visibleTiles;
    final shown = cut ? _visibleTiles - 1 : _gained.length;
    return KeyedSubtree(
      key: _anchor(_gainD + 1),
      child: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Wrap(
          spacing: 8,
          runSpacing: 10,
          children: [
            for (var i = 0; i < shown; i++)
              _tile(context, _gained[i], _gainAt[i], t, tick: true),
            if (cut)
              _fx(
                _MoreTile(
                  count: _gained.length - shown,
                  onTap: () => setState(() => _expanded = true),
                ),
                _Fx.pop,
                _gainAt[shown],
                t,
                anchor: false,
              ),
          ],
        ),
      ),
    );
  }

  Widget _spentRow(BuildContext context, double t) {
    final palette = context.palette;
    return Wrap(
      spacing: 18,
      runSpacing: 12,
      children: [
        for (final (i, (label, tiles)) in _spent.indexed)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: HearthText.body,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: palette.textMuted,
                  ),
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (j, tile) in tiles.indexed)
                    _fx(
                      _SpentTile(tile: tile),
                      _Fx.pop,
                      _spentAt[i][j],
                      t,
                      anchor: j == 0,
                    ),
                ],
              ),
            ],
          ),
      ],
    );
  }

  List<Widget> _activity(BuildContext context, double t) {
    final palette = context.palette;
    final out = <Widget>[];
    Widget tileWrap(List<_Tile> tiles, List<int> at) => Wrap(
      spacing: 8,
      runSpacing: 10,
      children: [
        for (final (i, tile) in tiles.indexed)
          _tile(context, tile, at[i], t),
      ],
    );
    Widget subLabel(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: HearthText.body,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: palette.textMuted,
        ),
      ),
    );

    for (final (i, f) in _floors.indexed) {
      out.add(
        _fx(
          Container(
            key: ValueKey('offline-floor-$i'),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            decoration: BoxDecoration(
              color: palette.surfaceSunken,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: palette.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        f.name,
                        style: TextStyle(
                          fontFamily: HearthText.body,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: palette.text,
                        ),
                      ),
                    ),
                    if (f.clears > 0)
                      Text(
                        'Cleared ×${f.clears}',
                        style: HearthText.rowMeta.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                  ],
                ),
                if (f.died)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      children: [
                        Icon(
                          Icons.heart_broken_rounded,
                          size: 14,
                          color: context.gameColors.hp,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Died on run ${f.clears + 1}',
                          style: TextStyle(
                            fontFamily: HearthText.body,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: palette.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 10),
                tileWrap(f.kills, _floorTileAt[i]),
              ],
            ),
          ),
          _Fx.rise,
          _floorAt[i],
          t,
        ),
      );
    }
    if (_defeated.isNotEmpty) {
      out.add(
        _fx(
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                subLabel('Defeated'),
                tileWrap(_defeated, _defeatedAt),
              ],
            ),
          ),
          _Fx.rise,
          _defeatedD,
          t,
        ),
      );
    }
    if (_found.isNotEmpty) {
      out.add(
        _fx(
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [subLabel('Found'), tileWrap(_found, _foundAt)],
            ),
          ),
          _Fx.rise,
          _foundD,
          t,
        ),
      );
    }
    final zone = r.exploredZone;
    if (zone != null) {
      final from = r.exploredFrom ?? 0;
      final to = r.exploredTo ?? from;
      final pct = from + (to - from) * _progress(t, _exploredD + 200, 800);
      out.add(
        _fx(
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              children: [
                _textRow(
                  context,
                  '${zone.definition.name} explored',
                  '$from% → ${pct.round()}%',
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: (pct / 100).clamp(0.0, 1.0),
                    minHeight: 6,
                    backgroundColor: palette.track,
                    color: context.gameColors.exploration,
                  ),
                ),
              ],
            ),
          ),
          _Fx.rise,
          _exploredD,
          t,
        ),
      );
    }
    if (r.damageDealt > 0) {
      out.add(
        _fx(
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: _textRow(
              context,
              'Damage dealt',
              Util.formatShortCount(r.damageDealt),
            ),
          ),
          _Fx.rise,
          _damageD,
          t,
        ),
      );
    }
    return out;
  }

  Widget _textRow(BuildContext context, String label, String value) {
    final palette = context.palette;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: HearthText.rowMeta.copyWith(color: palette.textMuted),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontFamily: HearthText.body,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: palette.text,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

/// A spent stack: its tile with the count in red, as a loss.
class _SpentTile extends StatelessWidget {
  const _SpentTile({required this.tile});

  final _Tile tile;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final tint = tile.tint;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ItemStackTile<ItemId>(
          size: 48,
          id: tile.id as ItemId,
          count: 0,
          showInfoDialogOnTap: false,
          borderColor: tile.rarityColor ?? tint?.border,
        ),
        Positioned(
          right: 4,
          bottom: 2,
          child: Text(
            '−${Util.formatShortCount(tile.count)}',
            style: TextStyle(
              fontFamily: HearthText.body,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: const Color(0xFFEF9A8E),
              shadows: [Shadow(color: palette.titleShadow, offset: const Offset(0, 1))],
            ),
          ),
        ),
      ],
    );
  }
}

/// The last tile of a cut list: how many more, tapping out to all of them.
class _MoreTile extends StatelessWidget {
  const _MoreTile({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      label: 'Show $count more',
      child: InkWell(
        key: const ValueKey('offline-more'),
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: palette.surfaceSunken,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: palette.borderStrong),
          ),
          child: Text(
            '+$count',
            style: TextStyle(
              fontFamily: HearthText.body,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: palette.text,
            ),
          ),
        ),
      ),
    );
  }
}

/// A dashed rounded frame, for a highlight about something that ran out.
class _DashedFrame extends CustomPainter {
  const _DashedFrame({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(12),
        ),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 4), paint);
        d += 7;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedFrame old) => old.color != color;
}

/// What killed the player and how far into the gap.
String _death(OfflineProgressReport report) {
  final killer = report.killedBy?.definition.name;
  final after = report.diedAfter;
  if (killer != null && after != null) {
    return 'Died to a $killer after ${_formatDuration(after)}.';
  }
  if (killer != null) return 'Died to a $killer.';
  if (after != null) return 'Died after ${_formatDuration(after)}.';
  return 'Died.';
}

/// "3h 20m" / "12m" / "45s" - the coarse unit is enough here.
String _formatDuration(Duration away) {
  if (away.inHours > 0) {
    final minutes = away.inMinutes % 60;
    return minutes == 0 ? '${away.inHours}h' : '${away.inHours}h ${minutes}m';
  }
  if (away.inMinutes > 0) return '${away.inMinutes}m';
  return '${away.inSeconds}s';
}

String _formatSeconds(double seconds) =>
    _formatDuration(Duration(microseconds: (seconds * 1e6).round()));

String _comma(int n) {
  final s = n.toString();
  final out = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) out.write(',');
    out.write(s[i]);
  }
  return out.toString();
}

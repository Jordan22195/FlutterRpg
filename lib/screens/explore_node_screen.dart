import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../catalogs/entities/entities.dart';
import '../catalogs/items/items.dart';
import '../catalogs/zones/zones.dart';
import '../controllers/player_data_controller.dart';
import '../controllers/world_controller.dart';
import '../data/explore_target.dart';
import '../data/node_view.dart';
import '../data/skill_data.dart';
import '../services/node_service.dart';
import '../systems/exploration_system.dart';
import '../theme/game_colors.dart';
import '../theme/hearth_text.dart';
import '../theme/hearth_theme.dart';
import '../utilities/shell_page_route.dart';
import '../widgets/item_stack_tile.dart';
import '../widgets/encounter_info_panel.dart';
import '../widgets/action_timer.dart';
import '../widgets/primary_button.dart';
import '../widgets/node_stage.dart';
import '../widgets/node_tile.dart';
import '../widgets/sprite_frame.dart';
import '../widgets/stage_buff_icons.dart';
import '../widgets/stage_panel.dart';
import 'encounter_screen.dart';

/// Exploring one target — a node or a road out — on the standard gathering
/// screen, as woodcutting and mining run (design/EXPLORATION_NODES.md §4).
/// Entering it is how a target is picked: the action button explores with
/// this one picked.
///
/// - An undiscovered node stands as the silhouettes of everything it grows,
///   with the HP between you and finding it. Its first exploration finds it
///   and reveals its first entity.
/// - A found node shows its rates, each in the rarity of its best upgrade,
///   and exploring it again reveals or raises its next entity: a repeatable
///   defeat that pays a drop, and may pay a scouting map, a hidden cache or
///   a rate upgrade.
/// - A road stands as a signpost.
///
/// Nodes don't fight back, so the player's side is the gathering row. The
/// fights and gathering themselves run from the entity's own card.
class ExploreNodeScreen extends StatefulWidget {
  const ExploreNodeScreen({super.key, this.node, this.path})
    : wholeZone = false,
      assert((node == null) != (path == null));

  /// The zone on screen explored as a whole: weakest first, with no target
  /// picked by hand — the zone's banner opens this.
  const ExploreNodeScreen.zone({super.key})
    : node = null,
      path = null,
      wholeZone = true;

  /// Whether this explores the zone itself rather than one target.
  final bool wholeZone;

  /// The node to find; null for a road.
  final NodeId? node;

  /// Where the road to find leads; null for a node.
  final ZoneId? path;

  static const String routeName = 'explore-node';

  /// The route that opens the explore encounter on [node] or the road to
  /// [path]. It carries the target's key as its arguments, so the map tab's
  /// stack can be saved and rebuilt on relaunch.
  static Route<void> route({NodeId? node, ZoneId? path}) => ShellPageRoute(
    settings: RouteSettings(
      name: routeName,
      arguments: node != null ? 'node:${node.name}' : 'path:${path!.name}',
    ),
    builder: (_) => node != null
        ? ExploreNodeScreen(node: node)
        : ExploreNodeScreen(path: path),
  );

  /// [route] for a saved target key; null when it names nothing that
  /// still exists.
  static Route<void>? routeForKey(String key) {
    final i = key.indexOf(':');
    if (i < 0) return null;
    final name = key.substring(i + 1);
    return switch (key.substring(0, i)) {
      'node' => switch (NodeId.values.asNameMap()[name]) {
        final n? => route(node: n),
        null => null,
      },
      'path' => switch (ZoneId.values.asNameMap()[name]) {
        final z? => route(path: z),
        null => null,
      },
      _ => null,
    };
  }

  @override
  State<ExploreNodeScreen> createState() => _ExploreNodeScreenState();
}

/// The explore target dressed as an encounter entity, so the shared layout
/// can draw it: Exploration is its skill, its hitpoints are how far the
/// explore has got — the bar fills toward found rather than draining — and
/// its defence is the target's.
class _ExploreTargetEntity extends EncounterEntity {
  _ExploreTargetEntity({
    required super.id,
    required this.title,
    required int hp,
    required int maxHp,
    required int defence,
    int count = 1,
  }) : _maxHp = maxHp,
       _defence = defence,
       super(count: count, hitpoints: hp);

  final String title;
  final int _maxHp;
  final int _defence;

  @override
  SkillId get entityType => SkillId.EXPLORATION;
  @override
  int get defence => _defence;
  @override
  int get maxHitPoints => _maxHp;
  @override
  String get name => title;
  @override
  Rarity get rarity => Rarity.COMMON;
}

class _ExploreNodeScreenState extends CombatScreenState<ExploreNodeScreen> {
  /// A big hit and a max hit float green here, not red.
  @override
  Color hitColor(HitTier tier) => switch (tier) {
    HitTier.high => GameColors.exploreHitHigh,
    HitTier.max => GameColors.exploreHitMax,
    _ => super.hitColor(tier),
  };

  NodeId? get _node => widget.node;
  ZoneId? get _path => widget.path;

  /// The zone the target is in.
  ZoneId _zone(WorldController world) =>
      _node?.definition.zone ?? world.viewedZoneId;

  bool get _zoneMode => widget.wholeZone;

  ExploreTarget? _target(WorldController world) {
    if (_zoneMode) return world.zoneExploreTarget(_zone(world));
    final node = _node;
    if (node != null) return world.targetOn(_zone(world), node);
    return world.pathTargetTo(_zone(world), _path!);
  }

  NodeView? _view(WorldController world) {
    final node = _node;
    if (node == null) return null;
    for (final v in world.nodeViews(_zone(world))) {
      if (v.node == node) return v;
    }
    return null;
  }

  String _key() =>
      _node != null ? 'node:${_node!.name}' : 'path:${_path!.name}';

  bool _exploringThis(WorldController world) => _zoneMode
      ? world.isExploringZoneViewed()
      : world.isExploringViewed() &&
            world.exploreTarget(_zone(world))?.key == _key();

  @override
  CombatViewState resolveView(BuildContext context) {
    final world = context.watch<WorldController>();
    context.watch<PlayerDataController>();
    if (_zoneMode) return _zoneView(world);
    final target = _target(world);
    final view = _view(world);
    final node = _node;
    final found = view?.kind == NodeTileKind.found;
    final locked = view?.kind == NodeTileKind.locked;
    final nodes = NodeService();
    final maxHp =
        target?.maxHp ??
        (node != null
            ? nodes.discoveryHp(node)
            : 1); // a road already found has nothing left
    final entity = _ExploreTargetEntity(
      id: node?.definition.entity ?? EntityId.NULL_ENCOUNTER,
      title: node == null
          ? 'A road out'
          : found
          ? node.definition.name
          : '? ? ?',
      // the bar fills as it is explored: a found node or road with nothing
      // left stands full, one out of reach empty
      hp: target != null
          ? target.maxHp - target.remaining
          : (locked ? 0 : maxHp),
      count: 1,
      maxHp: maxHp,
      defence: target?.defence ?? (node != null ? nodes.defenceOf(node) : 1),
    );
    final last = world.lastExploreResult;
    final lastHit = last != null && last.target?.key == _key() ? last : null;
    final exploring = _exploringThis(world);
    return CombatViewState(
      title: entity.title,
      entity: entity,
      respawning: false,
      playerHp: 0,
      playerStats: const {},
      playerDamage: lastHit?.damage ?? 0,
      playerMaxRoll: lastHit?.maxRoll ?? 0,
      playerMaxHit:
          lastHit != null &&
          lastHit.maxRoll > 0 &&
          lastHit.damage >= lastHit.maxRoll,
      actionSequence: world.exploreSequence,
      entityDamage: 0,
      entityAttackSequence: 0,
      showActionFeedback: lastHit != null,
      drops: const [],
      foodItemId: ItemId.NULL,
      foodItemCount: 0,
      requiredLevel: view?.unlockLevel ?? 0,
      locked: locked,
      playerActionProgress: () => exploring ? world.exploreProgress() : 0,
      playerActionInterval: world.exploreInterval,
    );
  }

  /// The zone as the encounter: its name, and the HP left on whatever
  /// exploring it takes on next.
  CombatViewState _zoneView(WorldController world) {
    final zone = _zone(world);
    final target = _target(world);
    final entity = _ExploreTargetEntity(
      id: EntityId.NULL_ENCOUNTER,
      title: zone.definition.name,
      hp: target != null ? target.maxHp - target.remaining : 1,
      maxHp: target?.maxHp ?? 1,
      defence: target?.defence ?? 1,
    );
    final exploring = _exploringThis(world);
    final last = exploring ? world.lastExploreResult : null;
    return CombatViewState(
      title: entity.title,
      entity: entity,
      respawning: false,
      playerHp: 0,
      playerStats: const {},
      playerDamage: last?.damage ?? 0,
      playerMaxRoll: last?.maxRoll ?? 0,
      playerMaxHit:
          last != null && last.maxRoll > 0 && last.damage >= last.maxRoll,
      actionSequence: world.exploreSequence,
      entityDamage: 0,
      entityAttackSequence: 0,
      showActionFeedback: last != null,
      drops: const [],
      foodItemId: ItemId.NULL,
      foodItemCount: 0,
      requiredLevel: 0,
      locked: false,
      playerActionProgress: () => exploring ? world.exploreProgress() : 0,
      playerActionInterval: world.exploreInterval,
    );
  }

  /// A road already found, or a dungeon entrance, has nothing left to
  /// explore: say exploring has moved on to the zone.
  @override
  Widget? buildAboveFight(BuildContext context) {
    final world = context.watch<WorldController>();
    if (_target(world) != null) return null;
    if (_zoneMode) {
      return const _Note(
        key: ValueKey('explore-zone-stocking'),
        text: 'Nothing left worth attacking here yet.',
      );
    }
    if (_view(world)?.kind == NodeTileKind.locked) return null;
    // a found node has its stock to explore: only a dungeon entrance or a
    // road comes to an end
    return _Note(
      key: const ValueKey('explore-node-found'),
      text: _node != null
          ? 'Found. Exploring goes on across the zone.'
          : 'Road found. Exploring goes on across the zone.',
    );
  }

  /// The target on its stage: a node as its entity's black silhouette until
  /// found, a road as a signpost, with the last hit floated beside it and
  /// nothing along the foot.
  @override
  Widget buildPortrait(
    BuildContext context,
    CombatViewState view, {
    Widget? hit,
  }) {
    final palette = context.palette;
    final node = _node;
    final world = context.watch<WorldController>();
    if (_zoneMode) return _zonePortrait(context, world, hit);
    final found = _view(world)?.kind == NodeTileKind.found;
    final Widget sprite;
    if (node == null) {
      sprite = Icon(
        Icons.signpost_outlined,
        key: const ValueKey('explore-node-signpost'),
        size: 110,
        color: context.gameColors.exploration,
      );
    } else {
      // the node is a place: everything it grows stands on one platform,
      // staggered by depth, the one it is named for in the lead. As on its
      // tile, each shows once this node's bar has unlocked it, and is a
      // "?" until then
      final seen = {
        for (final r in world.nodeRates(_zone(world), node))
          if (r.known) r.entity,
      };
      sprite = NodeStage(
        key: ValueKey(found ? 'explore-node-herd' : 'explore-node-silhouette'),
        entries: [
          for (final e in node.definition.entities.toSet())
            (entity: e, known: seen.contains(e)),
        ],
      );
    }
    return StagePanel(
      key: const ValueKey('explore-node-stage'),
      // the platform and its group want more room than a lone sprite
      height: node == null ? 164 : NodeStageLayout.stageHeight,
      tint: SpriteFrame.tintFor(context, SpriteKind.gathering),
      spotlight: palette.scene,
      sprite: sprite,
      hit: hit,
      buffs: StageBuffIcons.ifAny(context),
    );
  }

  /// The zone's art on the stage, with what exploring takes on next along
  /// the foot.
  Widget _zonePortrait(
    BuildContext context,
    WorldController world,
    Widget? hit,
  ) {
    final palette = context.palette;
    final zone = _zone(world);
    final t = _target(world);
    final line = zoneExploreLine(t);
    return StagePanel(
      key: const ValueKey('explore-zone-stage'),
      tint: SpriteFrame.tintFor(context, SpriteKind.gathering),
      spotlight: palette.scene,
      sprite: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.asset(
          zone.definition.iconAsset,
          key: const ValueKey('explore-zone-art'),
          width: 124,
          height: 124,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.none,
          errorBuilder: (_, _, _) => Icon(
            Icons.explore_outlined,
            size: 110,
            color: context.gameColors.exploration,
          ),
        ),
      ),
      hit: hit,
      buffs: StageBuffIcons.ifAny(context),
      footerHeight: 26,
      footer: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        child: Text(
          line,
          key: const ValueKey('explore-zone-next'),
          textAlign: TextAlign.center,
          style: HearthText.rowMeta.copyWith(
            fontSize: 13,
            fontStyle: FontStyle.italic,
            color: palette.textSubtitle,
          ),
        ),
      ),
    );
  }

  /// In the info panel's place: for an undiscovered node or a road, what finding it gives
  /// and how long it has left at your stats; for a found node, its stats
  /// and what exploring it adds.
  @override
  Widget buildInfoPanel(
    BuildContext context,
    CombatViewState view,
    List<SkillId> trainedSkills,
  ) {
    return _infoPanel(context);
  }

  Widget _infoPanel(BuildContext context) {
    final world = context.watch<WorldController>();
    final target = _target(world);
    final zone = _zone(world);
    final node = _zoneMode ? target?.node : _node;
    // the zone's next find stays a secret until it is found
    final hidden = _zoneMode && (target?.node?.definition.hidden ?? false);
    final found = node != null && (_view(world)?.kind == NodeTileKind.found);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (found && !hidden && !NodeService.isDungeon(node)) ...[
          _NodeProgress(
            level: world.nodeLevelOf(zone, node),
            progress: world.nodeProgress(zone, node),
            explorations: world.nodeExplorationsThisLevel(zone, node),
            total: NodeService.explorationsToFill(node),
            next: () {
              final e = world.nodeNextExplored(zone, node);
              return world
                  .nodeRates(zone, node)
                  .where((r) => r.entity == e)
                  .firstOrNull;
            }(),
          ),
          const SizedBox(height: 14),
        ],
        if ((node == null || hidden || NodeService.isDungeon(node)) &&
            target != null) ...[
          _Reveals(node: node, zone: zone, hidden: hidden),
          const SizedBox(height: 14),
        ],
        // what this visit has turned up, what exploring trains, and what an
        // exploration pays — the tabs every encounter screen has
        EncounterInfoPanel(
          drops: world.viewedZoneItems(),
          lootLabel: 'Loot',
          emptyLootLabel: 'Nothing found this visit',
          skills: const [SkillId.EXPLORATION],
          // the Info tab: the hit chance, then the node's entity rates
          // and drop table, or what finding the target gives
          infoBody: Column(
            key: const ValueKey('explore-node-info'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (target != null) ...[
                _Footnote(target: target),
                const SizedBox(height: 12),
              ],
              if (node != null && !hidden && !NodeService.isDungeon(node)) ...[
                _NodeRates(node: node, zone: zone, found: found),
                const SizedBox(height: 6),
                _NodeDropTable(node: node, zone: zone, found: found),
              ] else
                _Reveals(node: node, zone: zone, hidden: hidden),
            ],
          ),
        ),
      ],
    );
  }

  /// The player's side: the explore timer and the Exploration level, with
  /// no rings — they live in the Skills tab here.
  @override
  Widget buildGatheringStatusRow(
    BuildContext context,
    CombatViewState view,
    SkillId gatheringSkill,
    List<SkillId> trainedSkills,
  ) {
    return Padding(
      key: const ValueKey('explore-node-you'),
      padding: const EdgeInsets.only(top: 2, bottom: 10),
      child: Row(
        children: [
          buildRowLabel(context, 'You'),
          const SizedBox(width: 12),
          Expanded(
            child: ActionTimer(
              progress: view.playerActionProgress,
              interval: view.playerActionInterval,
            ),
          ),
          const SizedBox(width: 8),
          buildPlayerStatChip(context, gatheringSkill),
        ],
      ),
    );
  }

  @override
  Widget buildActionBar(BuildContext context, CombatViewState view) {
    final world = context.read<WorldController>();
    final target = _target(world);
    return ActionButtonRow(
      padding: EdgeInsets.zero,
      actionButton: ActionOrTravelButton(
        // exploring the zone with nothing left to find still explores its
        // found nodes
        enabled: _zoneMode || target != null,
        label: 'Explore',
        // the compass alone, as the mockup draws it: the button reads by
        // its icon
        showLabel: false,
        idleIcon: Icons.explore_outlined,
        isActive: () => _exploringThis(world),
        startActionFunction: () {
          if (_zoneMode) {
            world.exploreZone();
            return;
          }
          final node = _node;
          if (node != null) {
            world.exploreNode(node);
          } else {
            world.explorePath(_path!);
          }
        },
      ),
    );
  }
}

/// That targets don't hit back, and roughly how long this one has left.
class _Footnote extends StatelessWidget {
  const _Footnote({required this.target});

  final ExploreTarget target;

  @override
  Widget build(BuildContext context) {
    final world = context.watch<WorldController>();
    final palette = context.palette;
    final swing = world.swingAt(target);
    final left = swing.perExplore <= 0
        ? null
        : (target.remaining / swing.perExplore).ceil();
    final style = HearthText.rowMeta.copyWith(
      fontSize: 12,
      color: palette.textMuted,
    );
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        left == null
            ? 'Beyond you for now'
            : '${(swing.hitChance * 100).round()}% to hit',
        key: const ValueKey('explore-node-explores-left'),
        style: style,
      ),
    );
  }
}

/// What finding the target gives: the node — its cap, filled on the spot,
/// and its regen — the lump of Exploration xp, and the chance of a cache.
class _Reveals extends StatelessWidget {
  const _Reveals({required this.node, required this.zone, this.hidden = false});

  final NodeId? node;
  final ZoneId zone;

  /// Whether the node is a hidden one, whose kind isn't told.
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final world = context.watch<WorldController>();
    final nodes = NodeService();
    final n = node;
    final dungeon = n != null && NodeService.isDungeon(n);
    final xp =
        world.xpPerExplore(zone) *
        ExplorationSystem.defeatXpExplores *
        (n == null ? 2 : nodes.weight(n));
    final title = n == null
        ? 'A road to another zone'
        : hidden
        ? 'Something hidden'
        : dungeon
        ? 'A dungeon entrance'
        : 'A ${n.definition.entity.definition.name.toLowerCase()} node';
    final style = HearthText.rowMeta.copyWith(
      fontSize: 12,
      color: palette.textMuted,
    );
    return Container(
      key: const ValueKey('explore-node-reveals'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'REVEALS',
            style: HearthText.sectionLabel.copyWith(
              fontSize: 11,
              letterSpacing: 1.5,
              color: palette.textSubtitle,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: HearthText.rowTitle.copyWith(
              fontSize: 14,
              color: palette.text,
            ),
          ),
          if (n != null && !dungeon && !hidden) ...[
            const SizedBox(height: 3),
            Text(
              'Adds +1 every ${_seconds(nodes.periodOf(n))}',
              key: const ValueKey('explore-node-reveal-cap'),
              style: style,
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _Cell(
                  label: 'On defeat',
                  value: '+${xp.round()} Exploration xp',
                  valueColor: context.gameColors.xp,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Cell(
                  label: 'Hidden cache',
                  value:
                      '${(ExplorationSystem.cacheChancePerExploration * 100).round()}%',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _seconds(Duration d) {
    final s = d.inMilliseconds / 1000;
    if (s >= 90) return '${(s / 60).toStringAsFixed(1)}m';
    return '${s.round()}s';
  }
}

/// A found node's level and progress bar, over its rates: how many of
/// the explorations that level it up (one per entity) it has had this
/// level, and what the next one does: reveal an entity, or raise its rate.
class _NodeProgress extends StatelessWidget {
  const _NodeProgress({
    required this.level,
    required this.progress,
    required this.explorations,
    required this.total,
    this.next,
  });

  final int level;
  final double progress;
  final int explorations;
  final int total;

  /// The entity the next exploration lands on.
  final NodeRateView? next;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final n = next;
    var upNext = '';
    if (n != null) {
      final name = n.known ? n.entity.definition.name : '? ? ?';
      final step = (NodeService.levelRateStep * 100).round();
      upNext = n.unlocked ? ' · next: $name +$step%' : ' · next reveals $name';
    }
    return Column(
      key: const ValueKey('explore-node-progress'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'LEVEL $level',
                style: HearthText.sectionLabel.copyWith(
                  fontSize: 11,
                  letterSpacing: 1.5,
                  color: palette.textSubtitle,
                ),
              ),
            ),
            Text(
              '$explorations of $total explorations$upNext',
              style: HearthText.rowMeta.copyWith(
                fontSize: 12,
                color: palette.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        NodeProgressBar(progress: progress),
      ],
    );
  }
}

/// A node's rates. Found: what it adds a minute for each entity, in the
/// rarity of its best upgrade, with its base, its upgrades and the zone's
/// pool. Not yet found: what finding it would add, against the zone's rate
/// now.
class _NodeRates extends StatelessWidget {
  const _NodeRates({
    required this.node,
    required this.zone,
    required this.found,
  });

  final NodeId node;
  final ZoneId zone;
  final bool found;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final world = context.watch<WorldController>();
    final rates = world.nodeRates(zone, node);
    // not yet found, what its bar unlocks in full; found, what it adds now
    final total = rates.fold<double>(
      0,
      (s, r) => s + (found ? r.rate : r.baseRate),
    );
    return Column(
      key: ValueKey(found ? 'explore-node-stats' : 'explore-node-reveals'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: found
                  ? const SizedBox.shrink()
                  : Text(
                      'ITS BAR UNLOCKS',
                      style: HearthText.sectionLabel.copyWith(
                        fontSize: 11,
                        letterSpacing: 1.5,
                        color: palette.textSubtitle,
                      ),
                    ),
            ),
            Text(
              '${_rate(total)} /min',
              style: HearthText.rowMeta.copyWith(
                fontSize: 12,
                color: palette.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (final r in rates) ...[
          _RateRow(rate: r, found: found),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

String _rate(double perMinute) => perMinute.toStringAsFixed(2);

String _count(int n) {
  final s = n.toString();
  final out = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) out.write(',');
    out.write(s[i]);
  }
  return out.toString();
}

/// One rate: the entity, and what the node adds for it. The rarity sits on
/// the rate itself, never on the name or the art.
class _RateRow extends StatelessWidget {
  const _RateRow({required this.rate, required this.found});

  final NodeRateView rate;
  final bool found;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final r = rate;
    final shown = r.known;
    final art = SpriteFrame.sprite(r.entity, size: 40);
    final meta = HearthText.rowMeta.copyWith(
      fontSize: 12,
      color: palette.textMuted,
    );
    final String detail;
    final at = '${(r.unlockAt * 100).round()}%';
    if (!r.unlocked) {
      detail = found
          ? 'Unlocks at $at of the bar'
          : 'Unlocks at $at of its bar once found';
    } else if (found) {
      final String ups;
      if (NodeService.rateUpgradesEnabled) {
        ups = r.upgrades == 0
            ? ' · no upgrades yet'
            : ' · +${(r.bonus * 100).round()}% from ${r.upgrades} '
                  '${r.upgrades == 1 ? 'upgrade' : 'upgrades'}';
      } else {
        final gain = r.baseRate <= 0 ? 0 : r.rate / r.baseRate - 1;
        ups = gain > 0.005 ? ' · +${(gain * 100).round()}% from levels' : '';
      }
      detail =
          '${_rate(r.baseRate)} base$ups · '
          '${_count(r.standing)} of ${_count(r.cap)} standing';
    } else if (r.isNew) {
      detail = 'NEW · nothing here grows it yet';
    } else {
      detail = 'Zone ${_rate(r.zoneRate)} → ${_rate(r.zoneRateIfFound)} /min';
    }
    return Container(
      key: ValueKey('explore-node-rate-${r.entity.name}'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: !found && r.isNew
              ? context.gameColors.exploration
              : palette.border,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: palette.gatherTintFill,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: palette.gatherTintBorder),
            ),
            child: shown
                ? art
                : ColorFiltered(
                    colorFilter: const ColorFilter.mode(
                      Color(0xFF000000),
                      BlendMode.srcIn,
                    ),
                    child: art,
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        shown ? r.entity.definition.name : '? ? ?',
                        style: HearthText.rowTitle.copyWith(
                          fontSize: 15,
                          color: palette.text,
                        ),
                      ),
                    ),
                    _RatePill(
                      key: ValueKey('explore-node-rate-pill-${r.entity.name}'),
                      text: !r.unlocked
                          ? at
                          : found
                          ? _rate(r.rate)
                          : '+${_rate(r.baseRate)}',
                      rarity: found && r.unlocked ? r.rarity : null,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  detail,
                  style: !found && r.isNew
                      ? meta.copyWith(
                          color: context.gameColors.exploration,
                          fontWeight: FontWeight.w700,
                        )
                      : meta,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A rate's figure in a pill bordered and tinted in its rarity, the
/// rarity's name leading it; without a rarity (a rate not yet found), a
/// plain pill.
class _RatePill extends StatelessWidget {
  const _RatePill({super.key, required this.text, this.rarity});

  final String text;
  final Rarity? rarity;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final r = rarity;
    final border = r == null || r == Rarity.COMMON
        ? palette.borderOverArt
        : rarityBorderColor(r)!;
    final tint = r == null ? null : rarityTextColor(r);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: tint?.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          if (r != null) ...[
            Text(
              r.name,
              style: HearthText.rowMeta.copyWith(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                color: tint ?? palette.textSubtitle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            text,
            style: HearthText.rowTitle.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: tint ?? palette.text,
            ),
          ),
          Text(
            ' /min',
            style: HearthText.rowMeta.copyWith(
              fontSize: 12,
              color: palette.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

/// The Info tab: what an exploration of [node] pays — one drop off a
/// random entity it has revealed, by that entity's own table — and the
/// chances on top. While it is still to find, the entity finding it
/// reveals.
class _NodeDropTable extends StatelessWidget {
  const _NodeDropTable({
    required this.node,
    required this.zone,
    required this.found,
  });

  final NodeId node;
  final ZoneId zone;
  final bool found;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final world = context.watch<WorldController>();
    final nodes = NodeService();
    final state = world.nodeState(zone, node);
    // an exploration drops from what the bar has revealed; before the
    // find, from what the find reveals
    final fed = nodes.unlockedBy(
      node,
      state: found ? state : NodeService.nextState(state),
    );
    final share = fed.isEmpty ? 0.0 : 1 / fed.length;
    final known = {
      for (final r in world.nodeRates(zone, node))
        if (r.known) r.entity,
    };
    final rows = <Widget>[];
    for (final e in fed) {
      final def = e.definition;
      if (def is! EncounterEntityDefinition) continue;
      final table = def.weightedDropTable;
      final total = table.fold<double>(0, (s, d) => s + d.weight);
      for (final d in table) {
        final id = d.id.id;
        if (id == ItemId.NULL || total <= 0) continue;
        final high = d.highCount > d.count ? '–${d.highCount}' : '';
        rows.add(
          _DropRow(
            icon: SpriteFrame.sprite(id, size: 32),
            title:
                '${id.definition.name}'
                '${d.count > 1 || high.isNotEmpty ? ' ×${d.count}$high' : ''}',
            detail: known.contains(e) ? def.name : '? ? ?',
            chance: share * d.weight / total,
          ),
        );
      }
    }
    final xp =
        world.xpPerExplore(zone) *
        ExplorationSystem.defeatXpExplores *
        nodes.weight(node);
    final map = ScoutingMaps.mapOf(zone, Rarity.COMMON);
    final cache =
        ExplorationSystem.cacheForNode(nodes, node) ?? EntityId.HIDDEN_CACHE;
    final cacheName = cache.definition.name;
    final odds = NodeService.upgradeOdds;
    final oddsTotal = odds.values.fold<double>(0, (s, w) => s + w);
    final label = HearthText.sectionLabel.copyWith(
      fontSize: 11,
      letterSpacing: 1.4,
      color: palette.textSubtitle,
    );
    return Container(
      key: const ValueKey('explore-node-drop-table'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!found) ...[
            Text('FINDING IT', style: label),
            const SizedBox(height: 8),
            for (final r in world.nodeRates(zone, node))
              if (r.entity == NodeService.nextExplored(node, state: state))
                _DropRow(
                  icon: SpriteFrame.sprite(r.entity, size: 32),
                  title: known.contains(r.entity)
                      ? '${r.entity.definition.name} ×${nodes.foundGrant(node, r.entity)}'
                      : '? ? ? ×${nodes.foundGrant(node, r.entity)}',
                  detail: 'Revealed, an hour of its rate standing at once',
                  chance: 1,
                ),
            const SizedBox(height: 6),
            Divider(height: 1, color: palette.divider),
            const SizedBox(height: 10),
          ],
          Text(
            'EVERY EXPLORATION · ONE DROP, FROM ONE OF ITS ENTITIES',
            style: label,
          ),
          const SizedBox(height: 8),
          ...rows,
          const SizedBox(height: 6),
          Divider(height: 1, color: palette.divider),
          const SizedBox(height: 10),
          Text('CHANCES ON TOP', style: label),
          const SizedBox(height: 8),
          if (NodeService.rateUpgradesEnabled)
            _DropRow(
              icon: Icon(
                Icons.diamond_outlined,
                size: 30,
                color: rarityBorderColor(Rarity.RARE),
              ),
              title: 'Rate upgrade',
              detail: [
                for (final MapEntry(:key, :value) in odds.entries)
                  '${key.name[0]}${key.name.substring(1).toLowerCase()} '
                      '+${(NodeService.upgradeBonus[key]! * 100).round()}% '
                      '(${(value / oddsTotal * 100).round()}%)',
              ].join(' · '),
              chanceText: '1 in ${(1 / NodeService.upgradeChance).round()}',
            ),
          if (map != null)
            _DropRow(
              icon: SpriteFrame.sprite(map, size: 32),
              title: 'Scouting map',
              detail: 'Grows 5 min of every rate here at once',
              chance: ExplorationSystem.mapChancePerExploration,
            ),
          _DropRow(
            icon: SpriteFrame.sprite(cache, size: 32),
            title: cacheName,
            detail: 'Its tier follows the node\'s level',
            chance: ExplorationSystem.cacheChancePerExploration,
          ),
          const SizedBox(height: 6),
          Divider(height: 1, color: palette.divider),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'HP ${nodes.exploreHp(node, state: state)} · '
                  'Def ${nodes.defenceOf(node, state: state)}',
                  style: HearthText.rowMeta.copyWith(
                    fontSize: 12,
                    color: palette.textMuted,
                  ),
                ),
              ),
              Text(
                '+${xp.round()} xp an exploration',
                style: HearthText.rowMeta.copyWith(
                  fontSize: 12,
                  color: context.gameColors.xp,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DropRow extends StatelessWidget {
  const _DropRow({
    required this.icon,
    required this.title,
    required this.detail,
    this.chance,
    this.chanceText,
  });

  final Widget icon;
  final String title;
  final String detail;
  final double? chance;
  final String? chanceText;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final c = chance;
    final text =
        chanceText ??
        (c == null
            ? ''
            : c >= 1
            ? 'Always'
            : c >= 0.1
            ? '${(c * 100).round()}%'
            : '${(c * 100).toStringAsFixed(1)}%');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(width: 32, height: 32, child: Center(child: icon)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: HearthText.rowTitle.copyWith(
                    fontSize: 14,
                    color: palette.text,
                  ),
                ),
                Text(
                  detail,
                  style: HearthText.rowMeta.copyWith(
                    fontSize: 12,
                    color: palette.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: HearthText.rowTitle.copyWith(
              fontSize: 14,
              color: palette.text,
            ),
          ),
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: palette.surfaceSunken,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: HearthText.rowMeta.copyWith(
              fontSize: 11,
              color: palette.textMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: HearthText.rowTitle.copyWith(
              fontSize: 13,
              color: valueColor ?? palette.text,
            ),
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: HearthText.rowMeta.copyWith(
          fontSize: 13,
          color: palette.textMuted,
        ),
      ),
    );
  }
}

/// What exploring a zone as a whole takes on next: the zone banner's line
/// and the zone encounter's foot.
String zoneExploreLine(ExploreTarget? t) => switch (t?.kind) {
  null => 'Nothing left worth attacking',
  ExploreTargetKind.path =>
    'Next: a road out · ${t!.remaining} / ${t.maxHp} HP',
  ExploreTargetKind.discover =>
    t!.node!.definition.hidden
        ? 'Next: ? ? ? · ${t.remaining} / ${t.maxHp} HP'
        : 'Next: something undiscovered · ${t.remaining} / ${t.maxHp} HP',
  ExploreTargetKind.explore => 'Exploring ${t!.name}',
};

import 'dart:async';
import '../utilities/util.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rpg/controllers/buff_controller.dart';
import 'package:rpg/controllers/crafting_controller.dart';
import 'package:rpg/controllers/world_controller.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/widgets/action_timer.dart';
import 'package:rpg/widgets/inventory_grid.dart';

import '../data/skill_data.dart';
import '../data/bound_action.dart';
import '../controllers/encounter_controller.dart';
import '../controllers/action_timing_controller.dart';
import '../controllers/inventory_controller.dart';
import '../controllers/player_data_controller.dart';
import '../systems/exploration_system.dart';
import '../theme/hearth_text.dart';
import '../theme/game_colors.dart';
import '../theme/hearth_theme.dart';
import '../widgets/action_dock.dart';
import '../widgets/art_header.dart';
import '../widgets/empty_state.dart';
import '../widgets/countdown_timer.dart';
import '../widgets/item_stack_tile.dart';
import '../widgets/place_tile.dart';
import '../widgets/primary_button.dart';
import '../widgets/travel_row.dart';
import '../widgets/chest_info_dialog.dart';
import '../widgets/chest_loot_dialog.dart';
import '../widgets/road_dialog.dart';
import '../catalogs/hidden_cache_loot.dart';
import '../widgets/dungeon_banner.dart';
import '../widgets/find_flash.dart';
import '../widgets/explore_card.dart';
import '../widgets/exploration_goal_card.dart';
import '../widgets/exploration_style.dart';
import '../widgets/pixel_sprites.dart';
import '../widgets/skill_ring_row.dart';
import '../widgets/zone_backdrop.dart';
import '../widgets/zone_header.dart';
import '../widgets/station_tile.dart';
import '../widgets/zone_entity_tile.dart';
import '../widgets/fill_bar.dart';
import '../data/level_standing.dart';
import '../widgets/icon_renderer.dart';
import '../widgets/node_tile.dart';
import '../widgets/node_detail_sheet.dart';
import '../widgets/progress_bars.dart';
import '../data/node_view.dart';
import 'entity_opener.dart';
import '../utilities/shell_page_route.dart';

/// A zone: the things you can walk into or work for materials, opened on
/// entering it. With [exploration] it is the zone's exploration screen
/// instead — its places, roads, caches and goals — pushed from the zone's
/// Exploration button.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key, this.exploration = false});

  /// Whether this is the zone's exploration screen rather than the zone.
  final bool exploration;

  static const String explorationRouteName = 'zone-exploration';

  /// Whether the zone screen shows its action dock (the explore/travel row
  /// and button) along the bottom. Off for now; the exploration screen keeps
  /// its dock either way, and tests that cover the zone's dock turn it on.
  static bool actionDockEnabled = false;

  /// The route that opens the viewed zone's exploration screen.
  static Route<void> explorationRoute() => ShellPageRoute(
    settings: const RouteSettings(name: explorationRouteName),
    builder: (_) => const ExploreScreen(exploration: true),
  );

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  /// The list's scroll, which the backdrop reads to grow the art behind it.
  final _scroll = ScrollController();

  /// Fires when the next farm pool in the viewed zone grows back, so its
  /// count goes up on screen with nothing running to redraw it.
  Timer? _regenTimer;
  DateTime? _regenAt;
  static const _regenMinWait = Duration(seconds: 1);

  @override
  void dispose() {
    _regenTimer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  /// Waits for the next regrowth in [zone], unless already waiting for
  /// that same moment. Firing rebuilds, which settles the zone and waits
  /// for the one after.
  void _waitForRegen(WorldController world, ZoneId zone) {
    final at = world.nextRegenIn(zone);
    if (at == _regenAt && (_regenTimer?.isActive ?? false)) return;
    _regenTimer?.cancel();
    _regenAt = at;
    if (at == null) return;
    // a beat past the moment, so the settle on rebuild lands it, and never
    // more often than once a second however fast the zone regrows
    final wait =
        at.difference(DateTime.now()) + const Duration(milliseconds: 50);
    _regenTimer = Timer(wait < _regenMinWait ? _regenMinWait : wait, () {
      if (!mounted) return;
      _regenAt = null;
      setState(() {});
    });
  }

  /// Skills trained by the explore action itself. The action loop's own
  /// three come from [ActivitySkillRingRow].
  static const _exploreSkills = [SkillId.EXPLORATION];

  Widget _emptyBody(BuildContext context, String text, {IconData? icon}) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: EmptyState(message: text, icon: icon),
    );
  }

  /// What the loop is running, read once per build so the tiles light up
  /// as an action starts, stops or moves on — and only then.
  BoundAction? _running;

  /// Whether [e] is what the action loop is running on right now: the
  /// fight, node or station it is bound to in the zone on screen, or the
  /// dungeon one of whose floors is running. A paused loop runs nothing.
  bool _isActive(WorldController worldController, Entity e) {
    final running = _running;
    if (running == null) return false;
    switch (running.kind) {
      case BoundActionKind.ENCOUNTER || BoundActionKind.CRAFT:
        return running.zoneId == worldController.viewedZoneId &&
            running.entityId == e.id;
      case BoundActionKind.DUNGEON_SLOT:
        return e is DungeonEntity &&
            context.read<EncounterController>().runningDungeonId == e.dungeonId;
      default:
        return false;
    }
  }

  /// Whether [e] is one of the zone's stations or shops: always there,
  /// never found. Everything else — what is fought or gathered, the fishing
  /// spot, a hidden cache, a dungeon — sits under Discovered.
  static bool _isStation(Entity e) =>
      e is FirePitEntity || e is CraftingEntity || e is ShopEntity;

  /// The zone's fires, as station cards: one per fire burning (or being
  /// worked), then an empty "Light a fire" slot while fewer than the cap are
  /// going, or the level the next one opens at once they all are. A cold
  /// slot is not a place of its own, so none shows; a zone without fire
  /// slots shows nothing.
  List<Widget> _fireTiles(WorldController worldController, List<Entity> all) {
    final slots = [
      for (final e in all)
        if (e is FirePitEntity) e,
    ];
    if (slots.isEmpty) return const [];
    final buffs = context.watch<BuffController>();
    final crafting = context.watch<CraftingController>();
    final now = DateTime.now();
    bool lit(EntityId id) {
      final fire = buffs.getZoneBuffFor(id);
      return fire is FireItem && fire.expirationTime.isAfter(now);
    }

    final shown = [
      for (final e in slots)
        if (lit(e.id) || _isActive(worldController, e)) e,
    ];
    final litCount = slots.where((e) => lit(e.id)).length;
    final cap = crafting.fireCap();
    final free = litCount >= cap
        ? null
        : slots.where((e) => !lit(e.id) && !shown.contains(e)).firstOrNull;
    final next = crafting.nextFireCapLevel();

    return [
      for (final e in shown) _fireCard(worldController, e),
      if (free != null)
        _LightFireCard(
          key: const ValueKey('light-fire-tile'),
          onTap: () => _openEntity(worldController, free.id),
        )
      else if (litCount >= cap && next != null)
        _LightFireCard(key: const ValueKey('next-fire-tile'), nextLevel: next),
    ];
  }

  /// A fire slot, as a card: whatever is burning in it — the fire's art, its
  /// name and its remaining time, and what it is giving — on a warm edge.
  /// One being lit, with nothing burning yet, reads as a firepit.
  Widget _fireCard(WorldController worldController, FirePitEntity e) {
    final palette = context.palette;
    final fire = context.watch<BuffController>().getZoneBuffFor(e.id);
    final lit = fire is FireItem && fire.expirationTime.isAfter(DateTime.now());
    final skills = [
      skillDisplayName(e.craftingSkill),
      if (lit && fire.canCook) skillDisplayName(SkillId.COOKING),
    ].join(' · ');
    return StationTile(
      key: ValueKey(e.id),
      id: lit ? fire.id : e.id,
      fallbackIcon: Icons.local_fire_department,
      name: lit ? fire.name : e.name,
      subtitle: lit ? 'Lit · $skills' : skills,
      subtitleColor: context.gameColors.firemaking,
      subtitleRow: lit
          ? Row(
              children: [
                CountdownTimer(
                  expirationTime: fire.expirationTime,
                  size: 11,
                  showIcon: false,
                ),
                Flexible(
                  child: Text(
                    ' · $skills',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: HearthText.rowMeta.copyWith(
                      fontSize: 11,
                      height: 1.15,
                      color: context.gameColors.firemaking,
                    ),
                  ),
                ),
              ],
            )
          : null,
      // what the burning fire is giving, in the chips its item wears
      trailing: lit
          ? StatChips(
              key: const ValueKey('place-tile-fire-stats'),
              id: fire.id,
              tileSize: 40,
            )
          : null,
      borderColor: palette.fireTint.border,
      active: _isActive(worldController, e),
      onTap: () => _openEntity(worldController, e.id),
    );
  }

  /// A crafting station or a shop, as a card. A station says the skill it
  /// trains; a shop what it is for.
  Widget _stationCard(WorldController worldController, Entity e) {
    void open() => _openEntity(worldController, e.id);
    final active = _isActive(worldController, e);
    if (e is CraftingEntity) {
      return StationTile(
        key: ValueKey(e.id),
        id: e.id,
        name: e.name,
        subtitle: skillDisplayName(e.craftingSkill),
        active: active,
        onTap: open,
      );
    }
    return StationTile(
      key: ValueKey(e.id),
      id: e.id,
      name: e.name,
      subtitle: 'Buy & sell items',
      fallbackIcon: Icons.storefront,
      active: active,
      onTap: open,
    );
  }

  /// The level corner [e]'s tiles and cards carry: a fight's level by a
  /// sword in its difficulty colour, a node's as "Lv N", a lock when a level
  /// shuts it (a missing tool only shows in the entity window).
  Widget _entityCorner(WorldController worldController, EncounterEntity e) {
    final colors = context.gameColors;
    final palette = context.palette;
    final player = context.watch<PlayerDataController>();
    final level = worldController.entityLevel(e);
    // a missing tool isn't a lock: the entity's own window says "Needs ..."
    final locked = !worldController.meetsEntityRequirement(e.id);
    final lock = Icon(Icons.lock_outline, size: 11, color: palette.textMuted);
    if (e is CombatEntity) {
      final standing = LevelStanding.of(level, player.getCombatLevel());
      return TileCorner(
        icon: locked ? lock : IconRenderer(id: SkillId.ATTACK, size: 15),
        fontSize: 15,
        text: '$level',
        color: switch (standing) {
          LevelStanding.hard => colors.levelHard,
          LevelStanding.even => colors.levelEven,
          LevelStanding.easy => colors.levelEasy,
        },
      );
    }
    return TileCorner(
      icon: locked ? lock : IconRenderer(id: e.entityType, size: 12),
      text: 'Lv $level',
      color: palette.textMuted,
    );
  }

  /// The Encounters section (design/EXPLORATION_NODES.md §3): one tile per
  /// entity type found here, three to a row, with its level corner (a lock
  /// when a level or a tool shuts it) and what stands across all its nodes. Farming is by type, so the tile is what
  /// starts it; the zone's fishing spot sits with them, never running out.
  List<Widget> _encounterTiles(
    WorldController worldController,
    ZoneId zoneId,
    List<Entity> entities,
  ) {
    final groups = {
      for (final g in worldController.farmGroups(zoneId)) g.pool.id: g,
    };
    final muted = HearthText.rowTitle.copyWith(
      fontSize: 13,
      height: 1.15,
      color: context.palette.textMuted,
    );
    return [
      // every entity the zone's nodes feed, in catalog order: a found one
      // as its farm tile, one still unfound as a black silhouette
      for (final id in worldController.zoneEncounterRoster(zoneId))
        if (groups[id] case final g?)
          ZoneEntityTile(
            key: ValueKey('farm-${g.pool.id.name}'),
            id: g.pool.id,
            name: g.pool.name,
            fallbackSprite: g.pool.id,
            leadingCorner: _entityCorner(worldController, g.pool),
            count: g.pool.count,
            active: _isActive(worldController, g.pool),
            semanticsLabel:
                '${g.pool.name}, ${g.pool.count} standing across ${g.nodes} '
                '${g.nodes == 1 ? 'node' : 'nodes'}',
            onTap: () => _openEntity(worldController, g.pool.id),
          )
        else
          ZoneEntityTile(
            key: ValueKey('unfound-${id.name}'),
            id: id,
            name: '???',
            nameStyle: muted,
            fallbackSprite: id,
            silhouette: true,
            foot: Text(
              '???',
              textAlign: TextAlign.center,
              style: HearthText.rowMeta.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: context.palette.textMuted,
              ),
            ),
            semanticsLabel: 'Undiscovered',
            onTap: () {
              final messenger = ScaffoldMessenger.of(context);
              messenger.hideCurrentSnackBar();
              messenger.showSnackBar(
                const SnackBar(
                  content: Text('Not found yet — explore this zone to find it'),
                ),
              );
            },
          ),
      for (final e in entities)
        if (e is FishingEntity)
          ZoneEntityTile(
            key: ValueKey('farm-${e.id.name}'),
            id: e.id,
            name: e.name,
            fallbackSprite: e.id,
            leadingCorner: _entityCorner(worldController, e),
            active: _isActive(worldController, e),
            semanticsLabel: '${e.name}, Fishing, never runs out',
            onTap: () => _openEntity(worldController, e.id),
          ),
    ];
  }

  /// The zone's expedition log under its Places found count: the roads
  /// out still to find, three to a row, then every node as a tile two to a
  /// row in the order they open, the ones still above the player's
  /// Exploration last, and after them [extra] (the zone's caches).
  ///
  /// Tapping a node selects it, so the action button explores it; tapping
  /// the selected one opens its details. A locked one does nothing.
  List<Widget> _nodeGroups(
    WorldController worldController,
    ZoneId zoneId, {
    List<Widget> extra = const [],
  }) {
    final catalog = {for (final (i, n) in NodeId.inZone(zoneId).indexed) n: i};
    final views = worldController.nodeViews(zoneId).toList()
      ..sort((a, b) {
        if (a.locked != b.locked) return a.locked ? 1 : -1;
        final byLevel = a.unlockLevel.compareTo(b.unlockLevel);
        if (byLevel != 0) return byLevel;
        return catalog[a.node]!.compareTo(catalog[b.node]!);
      });
    final roads = worldController.roadsToOpen(zoneId);
    final goals = [
      for (final r in roads) _roadCard(worldController, r),
      // the zone's shut dungeon, a goal beside the roads: open by exploring
      // every node
      if (worldController.viewedZoneLockedDungeons().isNotEmpty)
        _dungeonGoalCard(worldController, zoneId),
    ];
    final exploring = worldController.isExploringViewed();
    final last = worldController.lastExploreResult;

    ExploreNodeTile tile(NodeView v) => ExploreNodeTile(
      view: v,
      active: v.selected && exploring,
      progress: worldController.exploreProgress,
      ticker: context.read<ActionTimingController>(),
      flashSequence: worldController.exploreSequence,
      flashEntities: last != null && last.node == v.node
          ? last.discoveries.toSet()
          : const {},
      onTap: () => v.selected
          ? showNodeDetailSheet(context, zone: zoneId, node: v.node)
          : worldController.selectNode(v.node),
    );

    final out = <Widget>[];
    if (goals.isNotEmpty) {
      out
        ..add(ExplorationGoalRow(cards: goals))
        ..add(const SizedBox(height: 12));
    }
    if (views.isNotEmpty) {
      out
        ..add(
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Exploring finds enemies and resources. Each find raises how '
              'fast they spawn in this zone (+/m, per minute).',
              key: const ValueKey('explore-supply-hint'),
              style: HearthText.rowMeta.copyWith(
                fontSize: 12,
                color: context.palette.textSubtitle,
              ),
            ),
          ),
        )
        ..add(
          NodeTileGrid(
            key: const ValueKey('discovered-places'),
            tiles: [for (final v in views) tile(v)],
          ),
        )
        ..add(const SizedBox(height: 16));
    }
    if (extra.isNotEmpty) out.add(StationGrid(tiles: extra));
    return out;
  }

  /// Opens [id]'s own screen. In the app that is the Action tab, where
  /// every entity screen lives; a zone screen pumped on its own opens it
  /// right here.
  void _openEntity(WorldController world, EntityId id) {
    final opener = EntityOpener.maybeOf(context);
    if (opener != null && opener.open(id, world.viewedZoneId)) return;
    world.navigateToEntity(id, context);
  }

  /// Opens an explore screen. In the app that is the Action tab, where
  /// exploring is done as everything else is; a zone screen pumped on its
  /// own opens it right here.
  void _openExplore(Route<void> route) {
    final opener = EntityOpener.maybeOf(context);
    final zone = context.read<WorldController>().viewedZoneId;
    if (opener != null && opener.openRoute(route, zone)) return;
    Navigator.of(context).push(route);
  }

  /// A road out of the zone not yet found, as a goal card: how many more
  /// places it wants found, and a bar of the way there. Tapping it shows
  /// the road's details, whose Open button unlocks the zone at its end and
  /// plays the reveal on the map.
  Widget _roadCard(
    WorldController worldController,
    ({ZoneId to, int level, int need, int found, bool open, bool locked}) r,
  ) {
    final from = worldController.viewedZoneId;
    final toGo = r.need - r.found;
    final subtitle = r.open
        ? 'Ready to open'
        : toGo > 0
        ? (toGo == 1 ? '1 place to go' : '$toGo places to go')
        : 'Needs Exploration ${r.level}';
    return ExplorationGoalCard(
      key: ValueKey('road-to-open-${r.to.name}'),
      icon: PixelArt(signpostGrid, unit: 2, semanticLabel: 'Road sign'),
      label: r.open
          ? 'Ready'
          : toGo > 0
          ? 'Road ???'
          : 'Needs Lv ${r.level}',
      found: r.found.clamp(0, r.need),
      need: r.need,
      ready: r.open,
      semanticsLabel: 'Unexplored road, $subtitle',
      onTap: () => showRoadDialog(
        context,
        need: r.need,
        found: r.found,
        level: r.level,
        levelMet: !r.locked,
        // the reveal plays on the map, which the shell brings into view
        onOpen: () => worldController.openPath(from, r.to),
      ),
    );
  }

  /// The zone's shut dungeon as a goal card: how many of its nodes are
  /// fully explored out of all of them. It opens by itself at the last one.
  Widget _dungeonGoalCard(WorldController worldController, ZoneId zoneId) {
    final (:found, :total) = worldController.nodesFoundIn(zoneId);
    final toGo = total - found;
    return ExplorationGoalCard(
      key: const ValueKey('dungeon-to-open'),
      icon: Icon(Icons.fort, size: 22, color: context.palette.textMuted),
      label: 'Dungeon ???',
      found: found.clamp(0, total),
      need: total,
      semanticsLabel:
          'Locked dungeon, $toGo ${toGo == 1 ? 'node' : 'nodes'} to fully explore',
      onTap: () {
        final messenger = ScaffoldMessenger.of(context);
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Fully explore every node here to open the dungeon'),
          ),
        );
      },
    );
  }

  /// The zone's hidden caches: one tile however many are stacked on it.
  /// Tapping it opens them in the chest dialog, as a dungeon's waiting
  /// chests open; holding it shows what one can hold here. It flashes when
  /// exploring turns up another, as a discovery does.
  Widget _hiddenCacheTile(
    WorldController worldController,
    HiddenCacheEntity e,
  ) {
    final zoneId = worldController.viewedZoneId;
    return FindFlash(
      key: ValueKey('find-flash-${e.id.name}'),
      sequence: worldController.exploreFindSequence,
      hit: worldController.lastFoundEntityIds.contains(e.id),
      foundAt: worldController.lastFoundAt,
      child: StationTile(
        key: ValueKey(e.id),
        id: e.id,
        name: e.name,
        subtitle: '${e.count} waiting',
        trailing: CountPill(
          count: e.count,
          borderColor: context.palette.border,
          height: 20,
          fontSize: 11.5,
        ),
        fallbackIcon: Icons.inventory_2_outlined,
        semanticsLabel: '${e.name}, ${e.count} waiting',
        onTap: () => showDialog<void>(
          context: context,
          builder: (_) => ChestLootDialog(
            title: e.name,
            startWithAll: true,
            remaining: () => worldController.hiddenCachesWaiting(e.id),
            open: ({int? max}) =>
                worldController.openHiddenCaches(e.id, max: max),
          ),
        ),
        onLongPress: () => showChestInfoDialog(
          context,
          title: '${e.name} · ${zoneId.definition.name}',
          rolls: hiddenCacheRolls(e.id, zoneId),
        ),
      ),
    );
  }

  /// A town's signpost: every road out of town, one arm each. A road
  /// already found names where it goes and walks you there; one your
  /// Exploration now reaches is a road out of town to follow, which opens
  /// it and plays the reveal on the map; one still above you shows the
  /// level it wants. Out in the wild the same paths are tiles among the
  /// zone's discoveries instead.
  List<Widget> _signpostSection(
    WorldController worldController,
    ZoneId zoneId,
  ) {
    final roads = worldController.zoneRoads(zoneId);
    if (roads.isEmpty) return const [];
    final known = roads.where((r) => r.known).length;
    final palette = context.palette;
    return [
      Row(
        children: [
          Expanded(child: _sectionLabel('Signpost')),
          Text(
            '$known / ${roads.length}',
            key: const ValueKey('paths-count'),
            style: HearthText.timer.copyWith(
              fontSize: 12,
              color: known >= roads.length
                  ? GameColors.discoveriesComplete
                  : palette.textMuted,
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      // an arm is used up once followed: the road is found and the arm is
      // gone, never to turn up again
      for (final r in roads.where((r) => !r.known)) ...[
        _signpostArm(
          worldController,
          zoneId,
          r.to,
          known: r.known,
          open: r.pending,
          level: r.level,
        ),
        const SizedBox(height: 8),
      ],
      const SizedBox(height: 10),
    ];
  }

  /// One arm of a town's signpost. See [_signpostSection].
  Widget _signpostArm(
    WorldController worldController,
    ZoneId from,
    ZoneId to, {
    required bool known,
    required bool open,
    required int level,
  }) {
    final palette = context.palette;
    final gold = context.gameColors.exploration;
    final skillMet = worldController.meetsZoneSkillRequirement(to);
    final title = known
        ? 'Road to ${to.definition.name}'
        : open
        ? 'Road out of town'
        : '? ? ?';
    final subtitle = known
        ? (skillMet
              ? 'Tap to walk there'
              : 'Needs ${skillDisplayName(to.definition.requiredSkill)} '
                    '${to.definition.requiredLevel}')
        : open
        ? 'Tap to follow it'
        : 'Found at Exploration $level';
    final VoidCallback? onTap = known
        ? (skillMet ? () => worldController.startTravelTo(to) : null)
        // the reveal plays on the map, which the shell brings into view
        : open
        ? () => worldController.openPath(from, to)
        : null;
    final lit = known || open;
    return Semantics(
      button: onTap != null,
      label: '$title, $subtitle',
      excludeSemantics: true,
      child: InkWell(
        key: ValueKey(known ? 'road-tile-${to.name}' : 'path-tile-${to.name}'),
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Opacity(
          opacity: lit ? 1 : 0.6,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: palette.raised,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: open ? gold : palette.border, width: 2),
            ),
            child: Row(
              children: [
                Icon(
                  lit ? Icons.signpost_outlined : Icons.lock_outline,
                  size: 26,
                  color: lit ? gold : palette.textMuted,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: HearthText.rowTitle.copyWith(
                          fontSize: 15,
                          color: lit ? palette.text : palette.textSubtitle,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: HearthText.rowMeta.copyWith(
                          fontSize: 12,
                          color: palette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onTap != null)
                  Icon(Icons.chevron_right, color: palette.chevron),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// A found dungeon, drawn as a banner over the grid rather than a tile in
  /// it. Its tap is the tile's: into the dungeon.
  ///
  /// A [locked] one is still shut, waiting on the zone's nodes: it shows
  /// what opens it and goes nowhere.
  Widget _dungeonBanner(
    WorldController worldController,
    DungeonEntity e, {
    bool locked = false,
  }) {
    final level = worldController.dungeonLevel(e);
    final inventory = context.watch<InventoryController>();
    return DungeonBanner(
      key: ValueKey(e.id),
      dungeonId: e.dungeonId,
      name: e.name,
      level: level,
      levelMet:
          level == null ||
          context.watch<PlayerDataController>().getCombatLevel() >= level,
      uniques: e.dungeonId.definition.uniques,
      obtainedRarities: inventory.obtainedRarities,
      active: _isActive(worldController, e),
      locked: locked,
      onTap: locked ? null : () => _openEntity(worldController, e.id),
    );
  }

  /// A heading over one of the Entities tab's sections.
  Widget _sectionLabel(String text, {Color? color}) => Text(
    text.toUpperCase(),
    style: HearthText.sectionLabel.copyWith(
      fontSize: 11,
      letterSpacing: 11 * 0.14,
      color: color ?? context.palette.textSubtitle,
    ),
  );

  /// The Places found heading: how many of the zone's places (its nodes,
  /// not its roads) have been fully explored, as a big pixel count and a
  /// framed bar of one progress segment each under it; grey before the
  /// first find, and
  /// "Complete" once it is all found.
  Widget _discoveredHeader(int found, int total, {required bool started}) {
    final c = ExplorationColors.of(context);
    final complete = total > 0 && found >= total;
    final color = started || complete ? c.progress : c.textFaint;
    return Column(
      key: const ValueKey('discovered-header'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text(
                'PLACES FOUND',
                style: c
                    .pixel(
                      15,
                      color: complete ? color : const Color(0xFFC3CCB5),
                    )
                    .copyWith(letterSpacing: 15 * 0.08),
              ),
            ),
            Text.rich(
              TextSpan(
                text: Util.formatShortCount(found),
                children: [
                  TextSpan(
                    text:
                        ' / ${Util.formatShortCount(total)}'
                        '${complete ? ' · Complete' : ''}',
                    style: c.pixel(18, color: complete ? color : c.textFaint),
                  ),
                ],
              ),
              key: const ValueKey('discovered-count'),
              style: c
                  .pixel(24, height: 1)
                  .copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Semantics(
          label: 'Places found, $found of $total',
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: c.track,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: c.edge, width: 2),
            ),
            child: SegmentedFillBar(
              key: const ValueKey('discovered-bar'),
              filled: found,
              total: total,
              height: 8,
              backgroundColor: c.track,
              foregroundColor: color,
              highlightColor: started || complete ? c.progressHighlight : null,
              shadeColor: c.progressShade,
            ),
          ),
        ),
      ],
    );
  }

  /// Before the first find: a dashed panel nudging the player to explore,
  /// in place of any placeholder tiles.
  Widget _nothingFound(ZoneDefinition zoneDef) {
    final palette = context.palette;
    return CustomPaint(
      key: const ValueKey('nothing-found'),
      painter: DashedBorderPainter(color: palette.borderStrong, radius: 14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        child: Column(
          children: [
            Icon(
              Icons.explore_outlined,
              size: 30,
              color: context.gameColors.exploration,
            ),
            const SizedBox(height: 8),
            Text(
              'Nothing found yet',
              style: HearthText.rowTitle.copyWith(
                fontSize: 16,
                color: palette.text,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Explore to uncover the creatures, resources and dungeons '
              'hiding in ${zoneDef.name}.',
              textAlign: TextAlign.center,
              style: HearthText.rowMeta.copyWith(
                fontSize: 13,
                height: 1.4,
                color: palette.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final worldController = context.watch<WorldController>();
    _running = context.select<ActionTimingController, BoundAction?>(
      (timing) => timing.runningAction,
    );
    final zoneDef = worldController.viewedZoneDefinition();
    final entities = worldController.viewedZoneEntities();
    _waitForRegen(worldController, worldController.viewedZoneId);
    final zoneItems = worldController.viewedZoneItems();

    // a town keeps nothing to find: it is its stations and shops alone,
    // with no tabs over them and no explore action under them
    final isTown = zoneDef.discoverableEntities.isEmpty;

    final stations = [
      for (final e in entities)
        if (_isStation(e)) e,
    ];
    final found = [
      for (final e in entities)
        if (!_isStation(e) && e is! DungeonEntity) e,
    ];

    final zoneId = worldController.viewedZoneId;
    final caches = [
      for (final e in found)
        if (e is HiddenCacheEntity) _hiddenCacheTile(worldController, e),
    ];

    final fireTiles = _fireTiles(worldController, stations);
    final craftingTiles = [
      for (final e in stations)
        if (e is CraftingEntity && e is! FirePitEntity)
          _stationCard(worldController, e),
    ];
    final shopTiles = [
      for (final e in stations)
        if (e is ShopEntity) _stationCard(worldController, e),
    ];

    final Widget townBody = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        if (fireTiles.isNotEmpty || craftingTiles.isNotEmpty) ...[
          _sectionLabel('Stations'),
          const SizedBox(height: 8),
          StationGrid(tiles: [...fireTiles, ...craftingTiles]),
          const SizedBox(height: 18),
        ],
        if (shopTiles.isNotEmpty) ...[
          _sectionLabel('Shops'),
          const SizedBox(height: 8),
          StationGrid(tiles: shopTiles),
          const SizedBox(height: 18),
        ],
        ..._signpostSection(worldController, worldController.viewedZoneId),
        Row(
          key: const ValueKey('town-footnote'),
          children: [
            Icon(
              Icons.home_outlined,
              size: 14,
              color: context.palette.textMuted,
            ),
            const SizedBox(width: 8),
            Text(
              'Town · nothing to explore here',
              style: HearthText.rowMeta.copyWith(
                fontSize: 12,
                color: context.palette.textMuted,
              ),
            ),
          ],
        ),
      ],
    );

    // the zone's nodes are its places: each found once fully explored;
    // roads don't count
    final nodeCount = isTown
        ? (found: 0, total: 0)
        : worldController.nodesFoundIn(zoneId);
    final nodeGroups = isTown
        ? const <Widget>[]
        : _nodeGroups(worldController, zoneId, extra: caches);
    final encounterTiles = isTown
        ? const <Widget>[]
        : _encounterTiles(worldController, zoneId, entities);
    final anyNodeFound = worldController
        .nodeViews(zoneId)
        .any((v) => v.entities.any((e) => e.discovered));

    final stationTiles = [...fireTiles, ...craftingTiles, ...shopTiles];
    final dungeons = entities.whereType<DungeonEntity>().toList();
    final lockedDungeons = isTown
        ? const <DungeonEntity>[]
        : worldController.viewedZoneLockedDungeons();
    final Widget entitiesBody = Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (stationTiles.isNotEmpty) ...[
            _sectionLabel('Stations & Shops'),
            const SizedBox(height: 8),
            StationGrid(tiles: stationTiles),
            const SizedBox(height: 18),
          ],
          if (encounterTiles.isNotEmpty) ...[
            _sectionLabel('Encounters'),
            const SizedBox(height: 8),
            PlaceGrid(tiles: encounterTiles),
            const SizedBox(height: 18),
          ],
          // dungeons stand over the grid, one banner each, so a dungeon
          // reads as a place to go into
          for (final e in dungeons) ...[
            _dungeonBanner(worldController, e),
            const SizedBox(height: 10),
          ],
          for (final e in lockedDungeons) ...[
            _dungeonBanner(worldController, e, locked: true),
            const SizedBox(height: 10),
          ],
          if (stationTiles.isEmpty &&
              encounterTiles.isEmpty &&
              dungeons.isEmpty &&
              lockedDungeons.isEmpty)
            _emptyBody(
              context,
              'Nothing found here yet',
              icon: Icons.travel_explore,
            ),
        ],
      ),
    );

    // the zone's nodes, roads and caches: what exploring it takes on, each
    // tile opening its explore encounter (design/EXPLORATION_NODES.md)
    final Widget explorationBody = Padding(
      key: const ValueKey('explore-tab-exploration'),
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _discoveredHeader(
            nodeCount.found,
            nodeCount.total,
            // the road you came in on is no find: grey until a node is
            started: anyNodeFound,
          ),
          const SizedBox(height: 12),
          ...nodeGroups,
          if (!anyNodeFound) ...[
            const SizedBox(height: 10),
            _nothingFound(zoneDef),
          ],
          // items turned up by exploring, kept per-zone (off by default)
          if (ExplorationSystem.itemFindsEnabled && zoneItems.isNotEmpty) ...[
            const SizedBox(height: 18),
            _sectionLabel('Loot'),
            const SizedBox(height: 8),
            Card(child: InventoryGrid(items: zoneItems, shrinkWrap: true)),
          ],
        ],
      ),
    );

    final Widget body = isTown
        ? townBody
        : widget.exploration
        ? explorationBody
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              _ExplorationButton(
                found: nodeCount.found,
                total: nodeCount.total,
                onTap: () => _openExplore(ExploreScreen.explorationRoute()),
              ),
              entitiesBody,
            ],
          );

    // IMPORTANT: no Scaffold here — MainShell owns the Scaffold + BottomNav.
    // the top is left open: the zone's art runs up behind the status bar,
    // and the header keeps its own rows clear of the inset.
    // the whole screen wears the zone's palette washed in its art's own
    // colour, so the list under the picture still looks like the place
    final washed = hearthTheme(context.palette.washed());
    return Theme(
      data: washed,
      child: ColoredBox(
        color: washed.scaffoldBackgroundColor,
        child: _screen(worldController, zoneDef, body, isTown),
      ),
    );
  }

  Widget _screen(
    WorldController worldController,
    ZoneDefinition zoneDef,
    Widget body,
    bool isTown,
  ) {
    // the zone art is square, drawn the screen's full width
    final artSize = MediaQuery.sizeOf(context).width;
    return SafeArea(
      top: false,
      child: Column(
        children: [
          // the zone's art stands still behind the whole list, and the
          // tiles scroll up over it on glass; the name collapses into a title
          // bar as the list scrolls
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                ZoneBackdrop(
                  asset: zoneDef.iconAsset,
                  scroll: _scroll,
                  // the header closes over the art's full square, so the
                  // art grows across the same stretch of scroll
                  growDistance:
                      artSize -
                      ArtHeader.collapsedHeight(
                        MediaQuery.paddingOf(context).top,
                      ),
                ),
                LayoutBuilder(
                  builder: (context, viewport) => Theme(
                    data: hearthTheme(context.palette.glass()),
                    child: CustomScrollView(
                      controller: _scroll,
                      slivers: [
                        ZoneHeader(
                          name: zoneDef.name,
                          iconAsset: zoneDef.iconAsset,
                          // no level badge: players read it as their own
                          zoneLevel: 0,
                          // the player's own Exploration: what every place
                          // and road on the exploration screen is measured by
                          explorationLevel: isTown
                              ? 0
                              : worldController.playerExplorationLevel,
                          transparent: true,
                          // open, the header is the art's whole square:
                          // the picture is seen uncropped on arrival
                          expandedHeight: artSize,
                        ),
                        SliverPadding(
                          // room at the bottom for the dock's fade to fall on
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                          sliver: SliverToBoxAdapter(
                            // at least tall enough for the header to close
                            // all the way, so a zone with few tiles still
                            // scrolls the art fully into its backdrop
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: math.max(
                                  0,
                                  viewport.maxHeight -
                                      ArtHeader.collapsedHeight(
                                        MediaQuery.paddingOf(context).top,
                                      ) -
                                      36,
                                ),
                              ),
                              child: Align(
                                alignment: Alignment.topCenter,
                                child: body,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // the explore action's progress and the skills it trains sit with
          // the button that starts it, so they stay in view however far the
          // list is scrolled
          if (widget.exploration || ExploreScreen.actionDockEnabled)
            ActionDock(
              travelMap: true,
              topRow: Row(
                children: [
                  Expanded(
                    // a zone the player is not standing in has nothing to
                    // explore yet: its row is the road there instead
                    // a town has nothing to explore either: its row is the
                    // road, whichever way the player is walking
                    child: worldController.isViewingCurrentZone && !isTown
                        ? ActionTimerRow(
                            key: const ValueKey('explore-row'),
                            label: worldController.isExploringViewed()
                                ? 'Exploring'
                                : 'Explore',
                            // the tab's progress is in the zone's colour: gold is the
                            // Exploration ring's alone
                            color: ExplorationColors.of(context).progress,
                            // empty unless exploring is the action running:
                            // working an entity must not fill this zone's timer
                            progress: worldController.exploreProgress,
                            interval: worldController.exploreInterval,
                          )
                        : const TravelRow(key: ValueKey('travel-row')),
                  ),
                  const SizedBox(width: 12),
                  // Exploration + energy-system skills trained by exploring
                  const ActivitySkillRingRow(
                    skills: _exploreSkills,
                    shrinkWrap: true,
                  ),
                ],
              ),
              buttons: ActionButtonRow(
                padding: EdgeInsets.zero,
                actionButton: isTown && worldController.isViewingCurrentZone
                    ? _TownTravelButton(world: worldController)
                    : ActionOrTravelButton(
                        label: "Explore",
                        // exploring is wandering the zone, so the button wears the
                        // compass the activity button shows for it
                        idleIcon: Icons.explore_outlined,
                        // explores the node selected on the grid
                        enabled:
                            worldController.selectedNode(
                              worldController.viewedZoneId,
                            ) !=
                            null,
                        isActive: worldController.isExploringViewed,
                        startActionFunction: worldController.exploreSelected,
                      ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The zone's way into its exploration screen: a card with the compass,
/// how many of the zone's places are found, and a chevron.
class _ExplorationButton extends StatelessWidget {
  const _ExplorationButton({
    required this.found,
    required this.total,
    required this.onTap,
  });

  final int found;
  final int total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final gold = context.gameColors.exploration;
    final subtitle = '$found / $total places found';
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Semantics(
        button: true,
        label: 'Exploration, $subtitle',
        excludeSemantics: true,
        child: Material(
          color: palette.raised,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            key: const ValueKey('exploration-button'),
            borderRadius: BorderRadius.circular(10),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: gold, width: 2),
              ),
              child: Row(
                children: [
                  Icon(Icons.explore_outlined, size: 26, color: gold),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Exploration',
                          style: HearthText.rowTitle.copyWith(
                            fontSize: 15,
                            color: palette.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: HearthText.rowMeta.copyWith(
                            fontSize: 12,
                            color: palette.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: palette.chevron),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// An empty fire slot: a dashed card with a circled "+" that opens the
/// firepit to light one. With every fire the player may light already
/// burning it names the Firemaking level the next one opens at, and does
/// nothing.
class _LightFireCard extends StatelessWidget {
  const _LightFireCard({super.key, this.nextLevel, this.onTap});

  final int? nextLevel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final muted = context.palette.textMuted;
    final full = onTap == null;
    return StationTile(
      leading: Icon(
        full ? Icons.lock_outline : Icons.add_circle_outline,
        size: StationTile.spriteSize,
        color: muted,
      ),
      name: full ? 'Fires full' : 'Light a fire',
      subtitle: full ? 'Next at Firemaking $nextLevel' : 'Firemaking',
      dashed: true,
      onTap: onTap,
    );
  }
}

/// A town's action button: the road, in the travel blue. There is nothing
/// to explore in a town, so it only walks — live while a trip out is under
/// way, so holding it keeps boosting the walk, and resting otherwise.
class _TownTravelButton extends StatelessWidget {
  const _TownTravelButton({required this.world});

  final WorldController world;

  @override
  Widget build(BuildContext context) {
    final target = world.travelTarget;
    return MomentumPrimaryButton(
      key: const ValueKey('town-travel-button'),
      enabled: target != null,
      label: 'Travel',
      color: context.gameColors.travel,
      idleIcon: Icons.directions_walk,
      isActive: () => world.isTravelling,
      startActionFunction: () {
        if (target != null) world.startTravelTo(target);
      },
    );
  }
}

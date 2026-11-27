import '../utilities/util.dart';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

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
import '../data/level_standing.dart';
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
import '../widgets/segmented_tabs.dart';
import '../widgets/travel_row.dart';
import '../widgets/entity_info_dialog.dart';
import '../widgets/chest_info_dialog.dart';
import '../widgets/chest_loot_dialog.dart';
import '../catalogs/hidden_cache_loot.dart';
import '../widgets/dungeon_banner.dart';
import '../widgets/find_flash.dart';
import '../widgets/explore_card.dart';
import '../widgets/skill_ring_row.dart';
import '../widgets/zone_backdrop.dart';
import '../widgets/zone_header.dart';
import '../widgets/zone_info_body.dart';
import '../widgets/station_card.dart';
import '../widgets/zone_entity_tile.dart';
import '../widgets/icon_renderer.dart';
import '../widgets/fill_bar.dart';

/// What the zone list is showing: the permanent things you can walk into
/// or work for materials, what exploring has turned up here, or the zone's
/// own difficulty and discovery tables.
enum _ExploreTab { entities, loot, info }

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  /// The zone list is one slot switched by tab, so the different kinds of
  /// thing a zone holds don't compete for the same scroll.
  _ExploreTab _tab = _ExploreTab.entities;

  /// The list's scroll, which the backdrop reads to grow the art behind it.
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Skills trained by the explore action itself. The action loop's own
  /// three come from [ActivitySkillRingRow].
  static const _exploreSkills = [SkillId.EXPLORATION];

  /// The top-level tabs. Entities carries no count of its own: the list
  /// under it is the count.
  Widget _tabBar(BuildContext context, {required int lootCount}) {
    return SegmentedTabs<_ExploreTab>(
      segments: [
        const TabSegment(value: _ExploreTab.entities, label: 'Entities'),
        if (ExplorationSystem.itemFindsEnabled)
          TabSegment(value: _ExploreTab.loot, label: 'Loot · $lootCount'),
        const TabSegment(value: _ExploreTab.info, label: 'Info'),
      ],
      selected: _tab,
      onChanged: (tab) => setState(() => _tab = tab),
    );
  }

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
  List<Widget> _fireCards(WorldController worldController, List<Entity> all) {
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
          onTap: () => worldController.navigateToEntity(free.id, context),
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
    return StationCard(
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
      onTap: () => worldController.navigateToEntity(e.id, context),
    );
  }

  /// A crafting station or a shop, as a card. A station says the skill it
  /// trains; a shop what it is for.
  Widget _stationCard(WorldController worldController, Entity e) {
    void open() => worldController.navigateToEntity(e.id, context);
    final active = _isActive(worldController, e);
    if (e is CraftingEntity) {
      return StationCard(
        key: ValueKey(e.id),
        id: e.id,
        name: e.name,
        subtitle: skillDisplayName(e.craftingSkill),
        active: active,
        onTap: open,
      );
    }
    return StationCard(
      key: ValueKey(e.id),
      id: e.id,
      name: e.name,
      subtitle: 'Buy & sell items',
      fallbackIcon: Icons.storefront,
      active: active,
      onTap: open,
    );
  }

  /// Something fought or gathered, as a discoveries tile: a fight's level by
  /// a sword in its difficulty colour, a node's as "Lv N", and how many are
  /// standing. One shut by a level or a missing tool wears a lock.
  Widget _encounterTile(WorldController worldController, EncounterEntity e) {
    final colors = context.gameColors;
    final palette = context.palette;
    final player = context.watch<PlayerDataController>();
    final level = worldController.entityLevel(e);
    final missingTool = worldController.missingToolFor(e.id);
    final underLevel = !worldController.meetsEntityRequirement(e.id);
    final locked = underLevel || missingTool != null;
    final xp = worldController.xpPerUnit(e);
    final requires = underLevel
        ? '${skillDisplayName(e.entityType)} '
              '${worldController.requiredLevelFor(e.id)}'
        : noToolEquipped(missingTool ?? e.entityType);
    final lock = Icon(Icons.lock_outline, size: 11, color: palette.textMuted);

    final Widget corner;
    if (e is CombatEntity) {
      final standing = LevelStanding.of(level, player.getCombatLevel());
      corner = TileCorner(
        icon: locked ? lock : IconRenderer(id: SkillId.ATTACK, size: 15),
        fontSize: 15,
        text: '$level',
        color: switch (standing) {
          LevelStanding.hard => colors.levelHard,
          LevelStanding.even => colors.levelEven,
          LevelStanding.easy => colors.levelEasy,
        },
      );
    } else {
      corner = TileCorner(
        icon: locked ? lock : null,
        text: 'Lv $level',
        color: palette.textMuted,
      );
    }

    return FindFlash(
      key: ValueKey('find-flash-${e.id.name}'),
      sequence: worldController.exploreFindSequence,
      hit: worldController.lastFoundEntityIds.contains(e.id),
      foundAt: worldController.lastFoundAt,
      child: ZoneEntityTile(
        key: ValueKey(e.id),
        id: e.id,
        name: e.name,
        fallbackSprite: e is CombatEntity ? SkillId.ATTACK : e.entityType,
        leadingCorner: corner,
        count: e.count,
        // only a level dims it; a missing tool shows the lock alone
        locked: underLevel,
        // a used-up node reads like a locked one, without the lock
        dimmed: e.count <= 0,
        active: _isActive(worldController, e),
        semanticsLabel: [
          e.name,
          if (underLevel)
            'requires $requires'
          else if (locked)
            requires.toLowerCase()
          else
            'level $level',
          '${Util.formatShortCount(e.count)} left',
          '${Util.formatShortCount((xp * e.count).round())} xp',
        ].join(', '),
        onTap: () => worldController.navigateToEntity(e.id, context),
        onLongPress: () => showEntityInfoDialog(context, e),
      ),
    );
  }

  /// The zone's fishing spot, as a discoveries tile. It never runs out, so
  /// it carries no count; it asks for a Fishing level and a rod, and wears a
  /// lock until it has both.
  Widget _fishingTile(WorldController worldController, FishingEntity e) {
    final palette = context.palette;
    final underLevel = !worldController.meetsEntityRequirement(e.id);
    final noRod = worldController.missingToolFor(e.id) != null;
    final required = worldController.requiredLevelFor(e.id);
    final locked = underLevel || noRod;
    return ZoneEntityTile(
      key: ValueKey(e.id),
      id: e.id,
      name: e.name,
      fallbackSprite: SkillId.FISHING,
      leadingCorner: locked
          ? TileCorner(
              icon: Icon(
                Icons.lock_outline,
                size: 11,
                color: palette.textMuted,
              ),
              color: palette.textMuted,
            )
          : required > 0
          ? TileCorner(text: 'Lv $required', color: palette.textMuted)
          : null,
      // only a level dims it; a missing rod shows the lock alone
      locked: underLevel,
      active: _isActive(worldController, e),
      semanticsLabel: [
        e.name,
        if (underLevel)
          'requires Fishing $required'
        else if (noRod)
          noToolEquipped(SkillId.FISHING).toLowerCase()
        else if (required > 0)
          'level $required',
      ].join(', '),
      onTap: () => worldController.navigateToEntity(e.id, context),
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
      child: ZoneEntityTile(
        key: ValueKey(e.id),
        id: e.id,
        name: e.name,
        fallbackSprite: SkillId.EXPLORATION,
        count: e.count,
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

  /// The zone's roads as discovery tiles: one for each path exploring has
  /// turned up and not yet opened — tapping it opens the road and plays the
  /// reveal on the map. A path is used up once opened; the road it found
  /// is walked from the map, and the tile does not come back.
  List<Widget> _pathTiles(WorldController worldController, ZoneId zoneId) {
    return [
      for (final to in worldController.openablePaths(zoneId))
        FindFlash(
          key: ValueKey('path-flash-${to.name}'),
          sequence: worldController.exploreFindSequence,
          hit: worldController.lastFoundPath == to,
          foundAt: worldController.lastFoundAt,
          child: ZoneEntityTile(
            key: ValueKey('path-tile-${to.name}'),
            id: SkillId.EXPLORATION,
            name: 'Unexplored path',
            fallbackSprite: SkillId.EXPLORATION,
            semanticsLabel: 'Unexplored path, tap to follow it',
            onTap: () => worldController.openPath(zoneId, to),
          ),
        ),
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
  Widget _dungeonBanner(WorldController worldController, DungeonEntity e) {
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
      onTap: () => worldController.navigateToEntity(e.id, context),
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

  /// The Discovered heading: how much of the zone's table has been found,
  /// as a count and a bar under it — gold on the way, green once it is all
  /// found, grey before the first find.
  Widget _discoveredHeader(int found, int total, {required bool started}) {
    final palette = context.palette;
    final complete = total > 0 && found >= total;
    final color = complete
        ? GameColors.discoveriesComplete
        : !started
        ? palette.textMuted
        : context.gameColors.exploration;
    return Column(
      key: const ValueKey('discovered-header'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _sectionLabel(
                'Discovered',
                color: complete ? GameColors.discoveriesComplete : null,
              ),
            ),
            Text(
              complete
                  ? '${Util.formatShortCount(found)} / ${Util.formatShortCount(total)} · Complete'
                  : '${Util.formatShortCount(found)} / ${Util.formatShortCount(total)}',
              key: const ValueKey('discovered-count'),
              style: HearthText.timer.copyWith(fontSize: 12, color: color),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Semantics(
          label: 'Zone discoveries, $found of $total',
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: palette.border),
            ),
            child: FillBar(
              key: const ValueKey('discovered-bar'),
              value: total == 0 ? 0 : found / total,
              height: 6,
              borderRadius: 4,
              backgroundColor: palette.surfaceSunken,
              foregroundColor: color,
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

    // the zone's table, and how much of it is standing here now
    final tableIds = {for (final d in zoneDef.discoverableEntities) d.id};
    final foundCount = entities.where((e) => tableIds.contains(e.id)).length;
    // the zone's own fishing spot and dungeons count toward the total too:
    // always there, so always found
    final fixedCount = zoneDef.permanentEntities
        .where((id) => !_isStation(id.build()))
        .length;

    // the grid clusters by kind: combat first, then the gathering skills in
    // skill order. fights run easiest first, by combat level; the gathering
    // kinds keep the zone's own table order, ties falling back to it too
    final tableOrder = {
      for (var i = 0; i < zoneDef.discoverableEntities.length; i++)
        zoneDef.discoverableEntities[i].id: i,
    };
    SkillId group(Entity e) => switch (e) {
      CombatEntity() => SkillId.ATTACK,
      EncounterEntity(:final entityType) => entityType,
      _ => SkillId.EXPLORATION,
    };
    int groupRank(SkillId key) => key == SkillId.ATTACK ? -1 : key.index;
    int level(Entity e) =>
        e is EncounterEntity ? worldController.entityLevel(e) : 0;
    int slot(Entity e) => tableOrder[e.id] ?? tableOrder.length;
    found.sort((a, b) {
      final byGroup = groupRank(group(a)).compareTo(groupRank(group(b)));
      if (byGroup != 0) return byGroup;
      if (group(a) == SkillId.ATTACK) {
        final byLevel = level(a).compareTo(level(b));
        if (byLevel != 0) return byLevel;
      }
      return slot(a).compareTo(slot(b));
    });

    Widget tileFor(Entity e) => switch (e) {
      final FishingEntity f => _fishingTile(worldController, f),
      final EncounterEntity enc => _encounterTile(worldController, enc),
      final HiddenCacheEntity c => _hiddenCacheTile(worldController, c),
      _ => const SizedBox.shrink(),
    };

    final fireCards = _fireCards(worldController, stations);
    final craftingCards = [
      for (final e in stations)
        if (e is CraftingEntity && e is! FirePitEntity)
          _stationCard(worldController, e),
    ];
    final shopCards = [
      for (final e in stations)
        if (e is ShopEntity) _stationCard(worldController, e),
    ];

    final Widget townBody = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        if (fireCards.isNotEmpty || craftingCards.isNotEmpty) ...[
          _sectionLabel('Stations'),
          const SizedBox(height: 8),
          StationGrid(cards: [...fireCards, ...craftingCards]),
          const SizedBox(height: 18),
        ],
        if (shopCards.isNotEmpty) ...[
          _sectionLabel('Shops'),
          const SizedBox(height: 8),
          StationGrid(cards: shopCards),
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

    // the zone's roads count among its discoveries: one found is one known,
    // or one exploring has turned up and is waiting to be opened
    final zoneId = worldController.viewedZoneId;
    final roads = worldController.zoneRoadCount(zoneId);
    final pendingPaths = isTown
        ? 0
        : worldController.openablePaths(zoneId).length;
    final roadsFound = roads.known + pendingPaths;
    final pathTiles = isTown
        ? const <Widget>[]
        : _pathTiles(worldController, zoneId);

    final stationCards = [...fireCards, ...craftingCards, ...shopCards];
    final dungeons = entities.whereType<DungeonEntity>().toList();
    final Widget entitiesBody = Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (stationCards.isNotEmpty) ...[
            _sectionLabel('Stations & Shops'),
            const SizedBox(height: 8),
            StationGrid(cards: stationCards),
            const SizedBox(height: 18),
          ],
          _discoveredHeader(
            foundCount + fixedCount + roadsFound,
            tableIds.length + fixedCount + roads.total,
            // the Pond and a dungeon being there is no find, nor is the road
            // you came in on: grey until the first real one
            started: foundCount > 0 || pendingPaths > 0,
          ),
          const SizedBox(height: 10),
          // dungeons stand over the grid, one banner each, so a dungeon
          // reads as a place to go into
          for (final e in dungeons) ...[
            _dungeonBanner(worldController, e),
            const SizedBox(height: 10),
          ],
          if (found.isNotEmpty || pathTiles.isNotEmpty)
            PlaceGrid(tiles: [for (final e in found) tileFor(e), ...pathTiles]),
          if (foundCount == 0 && pendingPaths == 0) ...[
            if (found.isNotEmpty || pathTiles.isNotEmpty)
              const SizedBox(height: 10),
            _nothingFound(zoneDef),
          ],
        ],
      ),
    );

    final Widget tabBody = isTown
        ? townBody
        : switch (_tab) {
            _ExploreTab.entities => entitiesBody,

            // items turned up by exploring, kept per-zone
            _ExploreTab.loot =>
              zoneItems.isEmpty
                  ? _emptyBody(
                      context,
                      'Nothing found here yet',
                      icon: Icons.inventory_2_outlined,
                    )
                  : Card(
                      child: InventoryGrid(items: zoneItems, shrinkWrap: true),
                    ),

            // the zone's own finds-per-explore and discovery table
            _ExploreTab.info => ZoneInfoBody(
              zoneId: worldController.viewedZoneId,
            ),
          };

    final tabBar = isTown
        ? null
        : _tabBar(context, lootCount: zoneItems.length);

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
        child: _screen(worldController, zoneDef, tabBar, tabBody, isTown),
      ),
    );
  }

  Widget _screen(
    WorldController worldController,
    ZoneDefinition zoneDef,
    Widget? tabBar,
    Widget tabBody,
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
          // bar as the list scrolls, and the tabs pin beneath it, so
          // switching tabs never means scrolling back up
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
                          transparent: true,
                          // open, the header is the art's whole square:
                          // the picture is seen uncropped on arrival
                          expandedHeight: artSize,
                        ),
                        if (tabBar != null)
                          SliverPersistentHeader(
                            pinned: true,
                            delegate: _PinnedTabBar(child: tabBar),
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
                                      (tabBar == null
                                          ? 0
                                          : _PinnedTabBar.height) -
                                      36,
                                ),
                              ),
                              child: Align(
                                alignment: Alignment.topCenter,
                                child: tabBody,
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
                          color: context.gameColors.exploration,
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
                      enabled: true,
                      label: "Explore",
                      // exploring is wandering the zone, so the button wears the
                      // compass the activity button shows for it
                      idleIcon: Icons.explore_outlined,
                      isActive: worldController.isExploringViewed,
                      startActionFunction: () {
                        worldController.startExplore();
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The explore tabs, held under the zone header while the list scrolls.
/// Frosted while cards pass beneath it, clear over the art at rest.
class _PinnedTabBar extends SliverPersistentHeaderDelegate {
  const _PinnedTabBar({required this.child});

  final Widget child;

  /// The 48pt tabs, 12pt below whatever sits above them.
  static const double height = 64;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final tabs = Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: child,
    );
    // at rest the tabs sit on the art like the tiles do; once tiles scroll
    // under them they frost over, so what passes beneath doesn't fight
    // the labels
    if (!overlapsContent) return tabs;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: ColoredBox(
          color: context.palette.bg.withValues(alpha: 0.6),
          child: tabs,
        ),
      ),
    );
  }

  // the tab counts change with every find, and the delegate is rebuilt
  // with the screen anyway
  @override
  bool shouldRebuild(_PinnedTabBar oldDelegate) => true;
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
    return StationCard(
      leading: Icon(
        full ? Icons.lock_outline : Icons.add_circle_outline,
        size: StationCard.spriteSize,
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

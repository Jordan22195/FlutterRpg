import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../catalogs/dungeons/dungeons.dart';
import '../catalogs/entities/entities.dart';
import '../catalogs/zones/zone_id.dart';
import '../controllers/action_timing_controller.dart';
import '../controllers/dungeon_controller.dart';
import '../controllers/encounter_controller.dart';
import '../controllers/equipment_controller.dart';
import '../controllers/inventory_controller.dart';
import '../controllers/world_controller.dart';
import '../data/entity_queue.dart';
import '../data/player_data.dart';
import '../data/skill_data.dart';
import '../services/entity_screen_router_service.dart';
import '../theme/game_colors.dart';
import '../theme/hearth_text.dart';
import '../theme/hearth_theme.dart';
import '../widgets/action_dock.dart';
import '../widgets/chest_info_dialog.dart';
import '../widgets/chest_loot_dialog.dart';
import '../widgets/discovery_tile.dart';
import '../widgets/dungeon_banner.dart';
import '../widgets/dungeon_floor_card.dart';
import '../widgets/eat_food_button.dart';
import '../widgets/entity_info_dialog.dart';
import '../widgets/equipment_picker.dart';
import '../widgets/fill_bar.dart';
import '../widgets/icon_renderer.dart';
import '../widgets/item_stack_tile.dart';
import '../widgets/primary_button.dart';
import '../widgets/segmented_tabs.dart';
import '../widgets/stance_button.dart';
import '../widgets/travel_row.dart';
import '../widgets/art_header.dart';
import '../widgets/zone_backdrop.dart';
import '../widgets/zone_header.dart';
import '../utilities/shell_page_route.dart';
import 'encounter_screen.dart';

/// A dungeon: its art, how far down it the player has got, and its floors
/// on a rail, first at the top. The floor in hand — the one running, or the
/// next to clear — is open, its creatures in a 3-column grid over its boss
/// and a button that enters it: the ordinary encounter screen against its
/// queue, not yet fighting. Its action button starts the floor, which then
/// loops until something else takes the action. Every other floor is a
/// single row: tapping an open one selects it, a sealed one just opens.
///
/// The dock at the foot is the combat screen's — style switch, Stop, play
/// and Eat — so a floor can be run without entering it. Play starts the
/// selected floor, or carries on with it when it is the one running.
///
/// There is no lobby and no leaving. Opening the list costs nothing and
/// backing out costs nothing — the floor you started keeps swinging while
/// you read the zone or the map. A floor cleared once is unlocked forever;
/// what an open floor holds, and what those entities drop, is read by
/// tapping their tiles. A sealed floor keeps its tiles blurred and shut
/// until it opens.
class DungeonScreen extends StatefulWidget {
  const DungeonScreen({super.key, required this.dungeonId});

  final DungeonId dungeonId;

  /// Whether [entity] is the boss its floor builds to.
  @visibleForTesting
  static bool isDungeonBoss(EncounterEntity entity) =>
      entity is CombatEntity && entity.definition.isDungeonBoss;

  /// The lowest and highest combat level fought on any of [def]'s floors,
  /// or null for a dungeon with nothing to fight.
  @visibleForTesting
  static ({int min, int max})? combatLevelRange(DungeonDefinition def) {
    int? lo;
    int? hi;
    for (final entry in def.entries) {
      for (final ref in entry.entities) {
        final entity = ref.entityId.definition;
        if (entity is! CombatEntityDefinition) continue;
        final level = entity.displayLevel;
        if (lo == null || level < lo) lo = level;
        if (hi == null || level > hi) hi = level;
      }
    }
    return lo == null ? null : (min: lo, max: hi!);
  }

  @override
  State<DungeonScreen> createState() => _DungeonScreenState();
}

class _DungeonScreenState extends State<DungeonScreen> {
  /// Floors other than the current one the player has opened.
  final Set<int> _opened = {};

  /// The floor the player tapped to run next, or null to follow the
  /// dungeon's own floor in hand — the running one, else the next to clear.
  int? _selected;

  /// The list's scroll, which the backdrop grows with.
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  static const double _floorGap = 16;
  static const double _railWidth = 28;

  /// From a floor's top to its rail node, which centres the node on a
  /// collapsed row.
  static const double _nodeTop =
      (DungeonFloorCard.collapsedHeight - FloorRailNode.size) / 2;

  /// The same for the chest card.
  static const double _chestNodeTop =
      (DungeonChestCard.height - FloorRailNode.size) / 2;

  DungeonId get dungeonId => widget.dungeonId;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DungeonController>();
    if (!dungeonId.isReal) {
      return const SafeArea(child: Center(child: Text('Unknown dungeon')));
    }
    final def = dungeonId.definition;
    final slots = controller.slotsFor(dungeonId);
    final current = controller.currentFloor(dungeonId);
    // the floor the loop is firing into, while it fires — a paused loop
    // works nothing. read off the timing's run state alone, so the list
    // rebuilds as a floor starts or stops rather than every frame
    final looping = context.select<ActionTimingController, bool>(
      (timing) => timing.isRunning,
    );
    final activeFloor =
        looping &&
            controller.hasActiveRun &&
            controller.activeDungeonId == dungeonId
        ? controller.runningSlot
        : -1;
    final zoneName = _zoneNameOf(dungeonId);
    // a pick that a reset has since sealed falls back to the floor in hand
    final selected =
        _selected != null &&
            _selected! < slots.length &&
            controller.startable(dungeonId, _selected!)
        ? _selected!
        : current;

    // IMPORTANT: no Scaffold here — MainShell owns the Scaffold + BottomNav.
    // the top is left open: the art runs up behind the status bar, and the
    // header keeps its own rows clear of the inset. like a zone, the whole
    // screen wears the palette washed in its art's colour, and the list
    // scrolls on glass over the art standing still behind it
    final washed = hearthTheme(context.palette.washed());
    // the art is square, drawn the screen's full width
    final artSize = MediaQuery.sizeOf(context).width;
    final collapsed = ArtHeader.collapsedHeight(
      MediaQuery.paddingOf(context).top,
    );
    return Theme(
      data: washed,
      child: ColoredBox(
        color: washed.scaffoldBackgroundColor,
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ZoneBackdrop(
                      asset: def.iconAsset,
                      scroll: _scroll,
                      // the header closes over the art's full square, so
                      // the art grows across the same stretch of scroll
                      growDistance: artSize - collapsed,
                    ),
                    LayoutBuilder(
                      builder: (context, viewport) => Theme(
                        data: hearthTheme(context.palette.glass()),
                        child: _list(
                          context,
                          controller,
                          slots,
                          def,
                          zoneName,
                          selected: selected,
                          activeFloor: activeFloor,
                          artSize: artSize,
                          // tall enough for the header to close all the
                          // way, so a short dungeon still scrolls the art
                          // fully into its backdrop
                          minBodyHeight: math.max(
                            0,
                            viewport.maxHeight - collapsed - 36,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (selected >= 0 && selected < slots.length)
                _dock(context, controller, slots[selected], selected),
            ],
          ),
        ),
      ),
    );
  }

  /// The header, progress, run controls, floors and chest, scrolling over
  /// the dock.
  Widget _list(
    BuildContext context,
    DungeonController controller,
    List<EntityQueue> slots,
    DungeonDefinition def,
    String? zoneName, {
    required int selected,
    required int activeFloor,
    required double artSize,
    required double minBodyHeight,
  }) {
    return CustomScrollView(
      controller: _scroll,
      slivers: [
        ZoneHeader(
          name: def.name,
          iconAsset: def.iconAsset,
          zoneLevel: 0,
          subtitle: [?zoneName, 'Dungeon'].join(' · '),
          transparent: true,
          // open, the header is the art's whole square: the picture is
          // seen uncropped on arrival
          expandedHeight: artSize,
          // nothing is left behind by walking out, so this is an ordinary
          // pop: the floor keeps running while the player looks around
          backLabel: zoneName == null ? 'Back' : 'Back to $zoneName',
          trailing: _levelRangeChip(def),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          sliver: SliverToBoxAdapter(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: minBodyHeight),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (def.uniques.isNotEmpty) ...[
                    _collectionLog(context, def),
                    const SizedBox(height: 12),
                  ],
                  if (slots.isNotEmpty) ...[
                    _progress(
                      context,
                      controller,
                      slots,
                      controller.currentFloor(dungeonId),
                    ),
                    const SizedBox(height: 12),
                    _runControls(context, controller),
                    const SizedBox(height: 16),
                  ],
                  for (int i = 0; i < slots.length; i++) ...[
                    if (i > 0) const SizedBox(height: _floorGap),
                    _floor(
                      context,
                      controller,
                      slots,
                      i,
                      current: selected,
                      activeFloor: activeFloor,
                    ),
                  ],
                  if (slots.isNotEmpty) ...[
                    const SizedBox(height: _floorGap),
                    _railed(
                      node: const ChestRailNode(),
                      nodeTop: _chestNodeTop,
                      child: DungeonChestCard(
                        title: '${def.name} Chest',
                        floorsCleared: controller.mainFloorsCleared(dungeonId),
                        floorCount: controller.mainFloorCount(dungeonId),
                        waiting: controller.chestsWaiting(dungeonId),
                        earned: controller.chestEarned(dungeonId),
                        onClaim: () => _claimChests(context, controller),
                        onInfo: () => showChestInfoDialog(
                          context,
                          title: '${def.name} Chest',
                          rolls: controller.chestRolls(dungeonId),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// The dungeon's level range on the art's title row: the attack sprite
  /// over "3–13".
  Widget? _levelRangeChip(DungeonDefinition def) {
    final range = DungeonScreen.combatLevelRange(def);
    if (range == null) return null;
    final single = range.min == range.max;
    return ArtHeaderChip(
      key: const ValueKey('dungeon-level-range'),
      icon: const IconRenderer(id: SkillId.ATTACK, size: 16),
      label: single ? '${range.min}' : '${range.min}–${range.max}',
      semanticsLabel: single
          ? 'Combat level ${range.min}'
          : 'Combat levels ${range.min} to ${range.max}',
    );
  }

  /// Every unique the dungeon drops, as the explore banner's loot row.
  Widget _collectionLog(BuildContext context, DungeonDefinition def) {
    final palette = context.palette;
    final inventory = context.watch<InventoryController>();
    return Container(
      key: const ValueKey('dungeon-collection-log'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'COLLECTION LOG',
            style: HearthText.sectionLabel.copyWith(
              fontSize: 11,
              letterSpacing: 11 * 0.12,
              color: palette.textMuted,
            ),
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DungeonLootRow(
              dungeonId: dungeonId,
              name: def.name,
              uniques: def.uniques,
              obtainedRarities: inventory.obtainedRarities,
              maxSlots: 9,
              keyPrefix: 'dungeon-log',
            ),
          ),
        ],
      ),
    );
  }

  /// The combat screen's dock, aimed at floor [index]: the style switch for
  /// what the floor holds, Stop, play, and Eat while it fights back.
  Widget _dock(
    BuildContext context,
    DungeonController controller,
    EntityQueue floor,
    int index,
  ) {
    final members = floor.members;
    final lead = floor.displayed ?? (members.isEmpty ? null : members.first);
    final stances = lead == null ? const <Stance>[] : stancesForEntity(lead);
    final fights = members.any((m) => m is CombatEntity);

    return ActionDock(
      travelMap: true,
      banner: context.watch<WorldController>().isViewingCurrentZone
          ? null
          : const TravelRow(),
      topRow: stances.length > 1 ? StanceButton(stances: stances) : null,
      buttons: ActionButtonRow(
        // the dock pads the row
        padding: EdgeInsets.zero,
        actionButton: ActionOrTravelButton(
          enabled: controller.startable(dungeonId, index),
          label: 'Floor ${index + 1}',
          isActive: () =>
              controller.isRunningFloor(dungeonId, index) &&
              context.read<ActionTimingController>().isRunning,
          startActionFunction: () => _playFloor(context, controller, index),
        ),
        trailing: [
          // nothing gathered fights back, so there is nothing to eat through
          if (fights)
            // the food count moves with every bite, and the encounter
            // notifies every action — only the button listens for it
            Builder(
              builder: (context) {
                final encounter = context.watch<EncounterController>();
                return EatFoodButton(
                  foodItemId: encounter.getEquipedFoodItemId(),
                  foodItemCount: encounter.getEquipedFoodItemCount(),
                  onEat: encounter.eatSingleEquipedFood,
                  onPickFood: () => FoodPicker.build(
                    context,
                    (id) =>
                        context.read<EquipmentController>().setEquipedFood(id),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  /// Runs floor [index] from the dock, asking before a key is spent.
  Future<void> _playFloor(
    BuildContext context,
    DungeonController controller,
    int index,
  ) async {
    if (controller.willSpendKey(dungeonId, index) &&
        !await _confirmKey(context, controller, dungeonId)) {
      return;
    }
    if (controller.playFloor(dungeonId, index) && mounted) {
      // once running, the list follows the run — a dungeon loop moving on
      // to the next floor takes the selection with it
      setState(() => _selected = null);
    }
  }

  /// "Floor 2 of 3" over one segment per floor: cleared floors full in the
  /// cleared green, the current one filling in the accent as its queue is
  /// fought down.
  Widget _progress(
    BuildContext context,
    DungeonController controller,
    List<EntityQueue> slots,
    int current,
  ) {
    final palette = context.palette;
    final style = HearthText.rowMeta.copyWith(fontWeight: FontWeight.w700);

    return Semantics(
      container: true,
      label: 'Dungeon progress',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Progress',
                  style: style.copyWith(color: palette.text),
                ),
              ),
              Text(
                'Floor ${current + 1} of ${slots.length}',
                style: style.copyWith(color: palette.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              for (int i = 0; i < slots.length; i++) ...[
                if (i > 0) const SizedBox(width: 4),
                Expanded(
                  child: i == current
                      ? FillBar(
                          value: _foughtFraction(slots[i], i),
                          height: 6,
                          borderRadius: 3,
                          backgroundColor: palette.track,
                          foregroundColor: palette.accent,
                        )
                      : Container(
                          height: 6,
                          decoration: BoxDecoration(
                            color: controller.isCleared(dungeonId, i)
                                ? GameColors.clearedColor
                                : palette.track,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  /// Loop floor / Loop dungeon, and Reset beside it.
  Widget _runControls(BuildContext context, DungeonController controller) {
    final palette = context.palette;
    Widget loopIcon(bool on) => Icon(
      on ? Icons.repeat_on_rounded : Icons.repeat_rounded,
      size: 14,
      color: palette.textMuted,
    );
    return Row(
      children: [
        Expanded(
          child: Semantics(
            label: 'Loop mode',
            container: true,
            child: SegmentedTabs<bool>(
              height: 44,
              selected: controller.loopsDungeon(dungeonId),
              onChanged: (on) => controller.setLoopDungeon(dungeonId, on),
              segments: [
                TabSegment(
                  value: false,
                  label: 'Loop floor',
                  icon: loopIcon(false),
                ),
                TabSegment(
                  value: true,
                  label: 'Loop dungeon',
                  icon: loopIcon(true),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        DungeonResetButton(onPressed: () => _reset(context, controller)),
      ],
    );
  }

  /// Sends the dungeon back to its first floor — asking first when that
  /// would throw anything away: floors cleared, or a floor mid-fight.
  Future<void> _reset(
    BuildContext context,
    DungeonController controller,
  ) async {
    final running =
        controller.hasActiveRun &&
        controller.activeDungeonId == dungeonId &&
        controller.runningSlot >= 0;
    var cleared = false;
    for (int i = 0; i < controller.slotsFor(dungeonId).length; i++) {
      if (controller.isCleared(dungeonId, i)) cleared = true;
    }
    if (running || cleared) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Reset to Floor 1?'),
          content: Text(
            [
              if (running) 'The floor you are fighting stops.',
              'Every floor below the first locks again until you clear '
                  'its way down, and the chest can be earned again.',
            ].join(' '),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Reset'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    controller.resetDungeon(dungeonId);
    if (mounted) setState(_opened.clear);
  }

  /// Shows the chest dialog, where waiting chests are opened one or all.
  Future<void> _claimChests(
    BuildContext context,
    DungeonController controller,
  ) async {
    if (controller.chestsWaiting(dungeonId) <= 0) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => ChestLootDialog(
        title: '${dungeonId.definition.name} Chest',
        remaining: () => controller.chestsWaiting(dungeonId),
        open: ({int? max}) => controller.claimChests(dungeonId, max: max),
      ),
    );
  }

  /// [child] beside its rail [node], [nodeTop] down from its top. With a
  /// [line], the rail runs on from the node down to the next one, which
  /// sits [nextNodeTop] into the item below.
  Widget _railed({
    required Widget node,
    required double nodeTop,
    required Widget child,
    Color? line,
    double nextNodeTop = _nodeTop,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (line != null)
          Positioned(
            left: _railWidth / 2 - 1,
            width: 2,
            top: nodeTop + FloorRailNode.size,
            bottom: -(_floorGap + nextNodeTop),
            child: ColoredBox(color: line),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: _railWidth,
              child: Padding(
                padding: EdgeInsets.only(top: nodeTop),
                child: Center(child: node),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(child: child),
          ],
        ),
      ],
    );
  }

  /// One floor beside its rail node, with the rail running on down to the
  /// next floor's node — or, off the last floor, to the chest's.
  Widget _floor(
    BuildContext context,
    DungeonController controller,
    List<EntityQueue> slots,
    int i, {
    required int current,
    required int activeFloor,
  }) {
    final palette = context.palette;
    final floor = slots[i];
    final cleared = controller.isCleared(dungeonId, i);
    final lockReason = controller.lockReason(dungeonId, i);
    final isCurrent = i == current;
    final active = i == activeFloor;
    final expanded = isCurrent || _opened.contains(i);
    final standing = isCurrent
        ? FloorStanding.current
        : cleared
        ? FloorStanding.cleared
        : lockReason != null
        ? FloorStanding.locked
        : FloorStanding.open;

    final members = floor.members;
    final boss = members.isNotEmpty && DungeonScreen.isDungeonBoss(members.last)
        ? members.last
        : null;
    final queue = boss == null
        ? members
        : members.sublist(0, members.length - 1);
    final fights = members.every((m) => m is CombatEntity);
    final left = _left(floor);
    // the member being fought carries the action's progress bar, so the
    // bar sits on the creature it is filling for rather than the whole floor
    final fighting = active && floor.index < members.length
        ? members[floor.index]
        : null;

    final card = DungeonFloorCard(
      label: 'Floor ${i + 1} · ${queue.length}${boss == null ? '' : ' + boss'}',
      title: floor.name,
      loot: _floorLoot(context, i),
      standing: standing,
      expanded: expanded,
      active: active,
      lockReason: lockReason,
      stats: _statsLine(controller, i),
      note: _keyNote(context, controller, i),
      pill: active
          ? FloorPill(
              label: 'Fighting · $left left',
              color: palette.accent,
              border: palette.accent,
            )
          : lockReason != null
          ? FloorPill(
              label: lockReason,
              icon: Icons.lock,
              color: palette.textMuted,
              border: palette.borderStrong,
            )
          : cleared
          ? FloorPill.cleared()
          : isCurrent
          ? FloorPill(
              label: 'Up next · $left ${fights ? 'kills' : 'left'}',
              color: palette.text,
              fill: palette.raised,
            )
          : null,
      // tapping a tile reads what it is and what it drops, sealed floor or
      // not
      tiles: [
        for (final entity in queue)
          DiscoveryTile(
            entity: entity,
            active: identical(entity, fighting),
            onTap: () => showEntityInfoDialog(context, entity),
          ),
      ],
      boss: boss == null
          ? null
          : BossRow(
              entity: boss,
              active: identical(boss, fighting),
              onTap: () => showEntityInfoDialog(context, boss),
            ),
      action: controller.startable(dungeonId, i)
          ? FloorActionButton(
              label: 'Enter Floor ${i + 1}',
              icon: fights
                  ? const IconRenderer(id: SkillId.ATTACK, size: 20)
                  : Icon(Icons.login, size: 20, color: palette.onAccent),
              onPressed: () => _openSlot(context, controller, i),
            )
          : null,
      // an open floor's tap picks it for the dock's play button; a sealed
      // one has nothing to run, so its tap only opens it to look
      onToggle: isCurrent
          ? null
          : lockReason == null
          ? () => setState(() => _selected = i)
          : () => setState(() {
              if (!_opened.remove(i)) _opened.add(i);
            }),
    );

    final isLast = i == slots.length - 1;
    return _railed(
      node: FloorRailNode(standing: standing),
      nodeTop: _nodeTop,
      // green behind a cleared floor, plain ahead of the player
      line: cleared ? GameColors.clearedColor : palette.borderStrong,
      nextNodeTop: isLast ? _chestNodeTop : _nodeTop,
      child: card,
    );
  }

  /// Floor [index]'s own uniques as a loot row, or null when it drops none.
  Widget? _floorLoot(BuildContext context, int index) {
    final def = dungeonId.definition;
    final uniques = def.uniquesOnFloor(index);
    if (uniques.isEmpty) return null;
    return DungeonLootRow(
      dungeonId: dungeonId,
      name: '${def.name} floor ${index + 1}',
      uniques: uniques,
      obtainedRarities: context.watch<InventoryController>().obtainedRarities,
      maxSlots: 3,
      keyPrefix: 'dungeon-floor-$index-loot',
    );
  }

  /// How many are still standing on [floor], from the member being fought
  /// to the boss.
  static int _left(EntityQueue floor) {
    var left = 0;
    for (int i = floor.index; i < floor.members.length; i++) {
      left += floor.members[i].count;
    }
    return left;
  }

  /// How much of floor [index] has been fought down this lap, 0 to 1.
  double _foughtFraction(EntityQueue floor, int index) {
    final entries = dungeonId.definition.entries;
    if (index >= entries.length) return 0;
    var total = 0;
    for (final ref in entries[index].entities) {
      total += ref.count;
    }
    if (total <= 0) return 0;
    return (1 - _left(floor) / total).clamp(0.0, 1.0);
  }

  /// The zone whose entrance leads into [id], or null for a map landmark.
  static String? _zoneNameOf(DungeonId id) {
    bool leadsHere(EntityId e) {
      final def = e.definition;
      return def is DungeonEntityDefinition && def.dungeonId == id;
    }

    for (final zone in ZoneId.values) {
      final def = zone.definition;
      if (def.permanentEntities.any(leadsHere) ||
          def.discoverableEntities.any((entry) => leadsHere(entry.id))) {
        return def.name;
      }
    }
    return null;
  }

  /// How much of this floor the player has done: everything ever, and the
  /// laps since this floor last started. Null until it has been cleared once
  /// — a floor with nothing to report says nothing.
  String? _statsLine(DungeonController controller, int index) {
    final lifetime = controller.lifetimeRuns(dungeonId, index);
    if (lifetime <= 0) return null;
    final session = controller.sessionRuns(dungeonId, index);
    final runs = '$lifetime ${lifetime == 1 ? 'run' : 'runs'}';
    if (session <= 0) return runs;
    return '$runs · $session this session';
  }

  /// The entry key a keyed dungeon's first floor is about to charge, so it
  /// never leaves the bag unannounced. Charged once, ever.
  Widget? _keyNote(
    BuildContext context,
    DungeonController controller,
    int index,
  ) {
    if (!controller.showsKeyNote(dungeonId, index)) return null;

    final palette = context.palette;
    final paid = controller.keyPaid(dungeonId);
    final held = controller.keyCount(dungeonId);
    final label = paid
        ? 'Unlocked'
        : held > 0
        ? 'Key ready'
        : 'No key';

    return Row(
      children: [
        ItemStackTile(
          size: 28,
          count: held,
          id: controller.keyItemId(dungeonId),
          showInfoDialogOnTap: false,
          depleted: paid || held <= 0,
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: HearthText.rowMeta.copyWith(
            fontSize: 12,
            color: paid || held > 0
                ? palette.textMuted
                : GameColors.missingColor,
          ),
        ),
      ],
    );
  }

  Future<void> _openSlot(
    BuildContext context,
    DungeonController controller,
    int i,
  ) async {
    final navigator = Navigator.of(context);

    if (controller.willSpendKey(dungeonId, i) &&
        !await _confirmKey(context, controller, dungeonId)) {
      return;
    }

    // entering opens the floor without starting it: the fight begins on
    // the encounter screen's action button, as any other encounter does
    final token = controller.enterSlot(dungeonId, i);
    if (token == null) return;
    await navigator.push(
      // a floor is a tab screen like any other: solid ground under it, or
      // the list shows through it while it slides (the whole of an edge swipe)
      ShellPageRoute(
        settings: RouteSettings(
          name: EntityScreenRouterService.encounterRouteName,
          arguments: i,
        ),
        builder: (_) => const EncounterScreen(),
      ),
    );
    controller.leaveSlot(token);
  }
}

/// Asks before [id]'s key is spent — irreversible, so it is never charged
/// on a stray tap, even though it only ever happens once.
Future<bool> _confirmKey(
  BuildContext context,
  DungeonController controller,
  DungeonId id,
) async {
  final keyName = controller.keyItemId(id).definition.name;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Spend 1 $keyName?'),
      content: const Text(
        'Entering costs the key, once. After that this dungeon stays '
        'open for good.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Spend key'),
        ),
      ],
    ),
  );
  return confirmed == true;
}

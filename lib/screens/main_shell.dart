import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'action_screen.dart';
import 'dungeon_screen.dart';
import 'encounter_screen.dart';
import 'entity_opener.dart';
import 'explore_screen.dart';
import 'gear_screen.dart';
import 'inventory_screen.dart';
import 'map_screen.dart';
import 'settings_screen.dart';
import 'skills_screen.dart';
import '../catalogs/dungeons/dungeons.dart';
import '../catalogs/entities/entities.dart';
import '../catalogs/zones/zones.dart';
import '../controllers/action_timing_controller.dart';
import '../controllers/dungeon_controller.dart';
import '../controllers/encounter_controller.dart';
import '../controllers/inventory_controller.dart';
import '../controllers/world_controller.dart';
import '../controllers/level_up_controller.dart';
import '../widgets/level_up_ribbon.dart';
import 'skill_detail_screen.dart';
import '../data/skill_data.dart';
import '../data/ui_state.dart';
import '../game_session.dart';
import '../services/entity_screen_router_service.dart';
import '../utilities/shell_page_route.dart';
import '../utilities/top_route_observer.dart';
import '../widgets/edge_back_swipe.dart';
import '../widgets/hearth_nav_bar.dart';
import '../widgets/icon_renderer.dart';
import '../widgets/offline_progress_dialog.dart';
import '../widgets/progress_bars.dart';

/// The app's frame: the status row, the bottom tabs, and a navigator per
/// tab.
///
/// Two tabs split what the map tab used to do alone:
/// - **Action** shows what is being done: every entity screen (a fight, a
///   station, a shop), a dungeon and its floors, and the explore encounters
///   and a zone's exploration screen. Under them sits [ActionScreen], what is left when
///   nothing is.
/// - **Map** is for browsing: the map and a zone. Opening an entity, a node
///   or the zone's exploration from a zone opens it on the Action tab, so looking around never loses
///   the screen of the thing being done, and backing out of a screen opened
///   that way lands back on the zone it came from.
class MainShell extends StatefulWidget {
  /// Fired whenever the saved ui state (active tab, what the Map and Action
  /// tabs show) is updated, so the owner can persist it promptly.
  final VoidCallback? onUiStateChanged;

  const MainShell({super.key, this.onUiStateChanged});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  ShellTab _tab = ShellTab.map;

  /// The last of the Action and Map tabs to be on stage: where the other
  /// tabs' back swipe returns to.
  ShellTab _backTab = ShellTab.map;

  final _navKeys = {
    for (final t in ShellTab.values) t: GlobalKey<NavigatorState>(),
  };

  NavigatorState? _nav(ShellTab t) => _navKeys[t]!.currentState;

  // watch the Map and Action stacks so the shell knows which screen is on
  // top of each
  late final TopRouteObserver _mapObserver = TopRouteObserver(_onRouteChanged);
  late final TopRouteObserver _actionObserver = TopRouteObserver(
    _onActionRouteChanged,
  );

  /// The zone each of the Map and Action tabs is looking at. The app has one
  /// viewed zone, read by every zone and entity screen; each tab puts its
  /// own back as it comes on stage.
  final Map<ShellTab, ZoneId> _zoneFor = {};

  /// Set while the shell itself unwinds the Action tab, so a screen popped
  /// on the way isn't taken for the player backing out.
  bool _rebuildingAction = false;

  /// The Action tab's last screen, as [UiState.actionTarget] keys it, and
  /// the zone it was looking at. The tab is never left empty: backing out of
  /// its last screen goes to the map, and coming back rebuilds this one.
  /// Empty until something has been opened there.
  String _lastActionTarget = '';
  ZoneId? _lastActionZone;

  // what the Map and Action tabs are to rebuild after the first frame,
  // copied from the save in initState before route changes start
  // overwriting the ui state
  ZoneId? _restoreMapZone;
  String _restoreActionTarget = '';
  ZoneId? _restoreActionZone;

  /// Set while the player is swiping the Action tab's last screen away
  /// (the iOS edge swipe). Letting go lands on the Map tab, as the back
  /// arrow does, so that is what the swipe uncovers: the map's tab is drawn
  /// under the Action tab and the tab's idle screen, which backing out never
  /// stops on, steps aside.
  final _swipingToMap = ValueNotifier<bool>(false);
  late final _BackSwipeObserver _actionSwipe = _BackSwipeObserver(
    _onActionSwipe,
  );

  /// The Action tab's recent entities, for its idle screen.
  late final ValueNotifier<List<({ZoneId zone, EntityId entity})>> _recents;

  // the screens that draw the status row over their own art: while one is
  // on top, the shell's app bar steps aside
  static const _artHeaderRoutes = {
    EntityScreenRouterService.exploreRouteName,
    EntityScreenRouterService.dungeonRouteName,
    EntityScreenRouterService.encounterRouteName,
    EntityScreenRouterService.craftingRouteName,
    EntityScreenRouterService.firepitRouteName,
    EntityScreenRouterService.enchantingRouteName,
    ExploreScreen.explorationRouteName,
  };

  // the map itself draws the row over its terrain too, so on the Map tab
  // the bar is stepped aside whenever nothing named is pushed over it. the
  // Action tab's own idle screen wears the bar
  bool get _artScreenInView => switch (_tab) {
    ShellTab.map =>
      _mapObserver.namedRouteSettings.isEmpty ||
          _artHeaderRoutes.contains(_mapObserver.topRouteName),
    ShellTab.action => _artHeaderRoutes.contains(_actionObserver.topRouteName),
    _ => false,
  };

  // the encounter controller's death counter as of the last one handled
  late final EncounterController _encounter;
  int _handledDeathSequence = 0;

  // the timing controller's offline-report counter as of the last one shown,
  // and whether its dialog is currently up
  late final ActionTimingController _timing;
  int _handledOfflineSequence = 0;
  bool _offlineDialogOpen = false;

  /// Bumped when a later absence is folded into the report the open dialog
  /// is showing, so it redraws with both - see [OfflineProgressService
  /// .finish].
  final _offlineRevision = ValueNotifier<int>(0);

  late final WorldController _world;
  int _handledPathRevealSequence = 0;

  EntityOpener? _entityOpener;

  UiState get _ui => context.read<GameSession>().saveGameData.uiState;

  void _onRouteChanged() {
    _captureUiState();

    // route changes can fire while the navigator is building; defer
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {});
      _syncMapInView();
    });
  }

  void _onActionRouteChanged() {
    _onRouteChanged();
    // the player backed out of the tab's last screen: they go back to the
    // map, where they were browsing; the tab rebuilds that screen when it
    // is next opened
    if (_rebuildingAction) return;
    if (_actionObserver.namedRouteSettings.isNotEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // still empty by then: the tab root's own push at launch lands here
      // too, ahead of the restore that fills the tab
      if (!mounted || _tab != ShellTab.action || _actionHasScreen) return;
      _selectTab(ShellTab.map);
    });
  }

  void _onActionSwipe(bool emptiesTab) {
    if (!mounted || _swipingToMap.value == emptiesTab) return;
    _swipingToMap.value = emptiesTab;
    setState(() {});
  }

  // the map is in view when its tab is showing and nothing named is pushed
  // over its root (a dialog is unnamed and leaves the map on screen). while
  // it is, the app wears the colours of the zone picked on it
  void _syncMapInView() {
    _world.setMapInView(
      _tab == ShellTab.map && _mapObserver.namedRouteSettings.isEmpty,
    );
    _world.setDungeonInView(
      _tab == ShellTab.action ? _dungeonOnTop() : DungeonId.NULL,
    );
  }

  // the dungeon whose screen is on top of the Action tab: its own list, or
  // a floor of it pushed over that list. anything else on top is not in it
  DungeonId _dungeonOnTop() {
    for (final settings in _actionObserver.namedRouteSettings.reversed) {
      if (settings.name == EntityScreenRouterService.encounterRouteName &&
          settings.arguments is int) {
        continue; // a dungeon's floor: look at the dungeon under it
      }
      if (settings.name == EntityScreenRouterService.dungeonRouteName &&
          settings.arguments is DungeonId) {
        return settings.arguments as DungeonId;
      }
      return DungeonId.NULL;
    }
    return DungeonId.NULL;
  }

  @override
  void initState() {
    super.initState();

    final ui = _ui;
    _tab = ui.tab;
    _recents = ValueNotifier(ui.recents);
    _restoreMapZone = ui.mapZone;
    _restoreActionTarget = ui.actionTarget;
    _restoreActionZone = ui.actionZone;
    _lastActionTarget = ui.actionTarget;
    _lastActionZone = ui.actionZone;

    _encounter = context.read<EncounterController>();
    _handledDeathSequence = _encounter.deathSequence;
    _encounter.addListener(_onEncounterChanged);

    // opening a path anywhere plays its reveal on the map itself
    _world = context.read<WorldController>();
    _handledPathRevealSequence = _world.pathRevealSequence;
    _world.addListener(_onWorldChanged);

    // offline progress settles on the first tick after the action resumes
    // below, so the listener is in place before anything can report
    _timing = context.read<ActionTimingController>();
    _handledOfflineSequence = _timing.offlineReportSequence;
    _timing.addListener(_onTimingChanged);

    // a dialog's "Dropped by" row, a zone's entity tiles and the map's
    // dungeons open their screens through this
    _entityOpener = EntityOpener.maybeOf(context);
    _entityOpener?.attach(
      _openEntityScreen,
      dungeon: _openDungeonScreen,
      route: _openActionRoute,
    );

    // the tab navigators don't exist until after the first build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _restoreStacks();
      _syncMapInView();
      // after the stacks: the dungeon restore below pushes its floor's
      // screen but deliberately leaves it stopped, and this is what starts
      // it - with the offline gap it was closed on still owed
      context.read<GameSession>().resumeBoundAction();
      // a launch onto an Action tab with nothing to rebuild shows what
      // runs, or else goes to the map
      if (_tab == ShellTab.action && !_actionHasScreen) {
        if (_timing.activityIconId != null) {
          _showRunning();
        } else {
          _switchTo(ShellTab.map);
        }
        _captureUiState();
        _syncMapInView();
      }
    });
  }

  @override
  void dispose() {
    _entityOpener?.detach(_openEntityScreen);
    _encounter.removeListener(_onEncounterChanged);
    _world.removeListener(_onWorldChanged);
    _timing.removeListener(_onTimingChanged);
    _offlineRevision.dispose();
    _recents.dispose();
    _swipingToMap.dispose();
    super.dispose();
  }

  // ---- tabs ----

  /// The bottom bar's tap, and the shell's own tab switches.
  void _selectTab(ShellTab tab) {
    if (tab == ShellTab.action && !_actionEnabled) return;
    if (tab == _tab) {
      // re-tapping a tab returns it to its root; the Action tab's "root" is
      // whatever is running
      if (tab == ShellTab.action) {
        if (_timing.activityIconId != null) _showRunning();
      } else {
        _nav(tab)?.popUntil((route) => route.isFirst);
      }
    } else {
      _switchTo(tab);
      // coming to an empty Action tab shows what runs, or else the screen
      // it was last on
      if (tab == ShellTab.action &&
          _actionObserver.namedRouteSettings.isEmpty) {
        if (_timing.activityIconId != null) {
          _showRunning();
        } else {
          _reopenLastAction();
        }
      }
    }
    _captureUiState();
    _syncMapInView();
  }

  /// The Action tab has something to show: a screen on it, something
  /// running, or a screen it was last on to rebuild.
  bool get _actionEnabled =>
      _actionObserver.namedRouteSettings.isNotEmpty ||
      _timing.activityIconId != null ||
      _lastActionTarget.isNotEmpty;

  /// A screen is pushed over the Action tab's root. Asked of the navigator
  /// rather than the route observer, which may not have heard of a push
  /// made a moment ago.
  bool get _actionHasScreen => _nav(ShellTab.action)?.canPop() ?? false;

  /// Rebuilds the Action tab on the screen it was last on. When that screen
  /// can't be rebuilt any more (its entity gone from the zone) the tab
  /// forgets it and the player goes back to the map.
  void _reopenLastAction() {
    final zone = _lastActionZone;
    if (zone != null) _setActionZone(zone);
    _restoreAction(_lastActionTarget);
    if (_actionHasScreen) return;
    _lastActionTarget = '';
    _lastActionZone = null;
    _switchTo(ShellTab.map);
  }

  /// Puts [tab] on stage, handing the viewed zone over from the tab going.
  void _switchTo(ShellTab tab) {
    if (tab == _tab) return;
    if (_tab == ShellTab.map || _tab == ShellTab.action) {
      _zoneFor[_tab] = _world.viewedZoneId;
      _backTab = _tab;
    }
    setState(() => _tab = tab);
    final zone = _zoneFor[tab];
    if (zone != null) _world.setViewedZone(zone);
  }

  /// The back swipe on the root of a tab other than Action and Map: to
  /// whichever of those was last on stage — the Action tab rebuilding what
  /// runs or its last screen as tapping it does, and the Map when the
  /// Action tab has nothing.
  void _backFromTab(ShellTab from) {
    if (_tab != from) return;
    _selectTab(_backTab);
    if (_tab == from) _selectTab(ShellTab.map);
  }

  /// Empties the Action tab down to its own screen.
  void _resetAction() {
    _rebuildingAction = true;
    try {
      _nav(ShellTab.action)?.popUntil((route) => route.isFirst);
    } finally {
      _rebuildingAction = false;
    }
  }

  void _setActionZone(ZoneId zone) {
    _zoneFor[ShellTab.action] = zone;
    if (_tab == ShellTab.action) _world.setViewedZone(zone);
  }

  // ---- opening screens on the Action tab ----

  /// Rebuilds the Action tab on the running activity's screen: a dungeon's
  /// floor over its list, the node or road being explored, or the entity
  /// being worked. With nothing running it is left as it is.
  void _showRunning() {
    if (_timing.activityIconId == null) return;
    _switchTo(ShellTab.action);
    _resetAction();
    final nav = _nav(ShellTab.action);
    final navContext = _navKeys[ShellTab.action]!.currentContext;
    final activity = _timing.activityIconId;
    if (nav == null || navContext == null || activity == null) return;

    // a dungeon floor fight: the entity it is running lives in the floor,
    // not in any zone, so the entity route below could never reach it
    final dungeons = context.read<DungeonController>();
    if (dungeons.hasActiveRun && dungeons.runningSlot >= 0) {
      final dungeonId = dungeons.activeDungeonId;
      // the floor's own screen is the one in view again, wherever the player
      // had wandered off to look
      _encounter.viewRunningFloor();
      nav.push(_dungeonRoute(dungeonId));
      nav.push(_floorRoute(dungeons.runningSlot));
      return;
    }

    if (activity == SkillId.EXPLORATION) {
      final zone = _world.exploringZone();
      if (zone == null) return;
      _setActionZone(zone);
      nav.push(ExploreScreen.explorationRoute());
      return;
    }

    // an entity is worked where the player stands
    if (activity is EntityId) {
      _setActionZone(_world.currentZoneId);
      _world.navigateToEntity(activity, navContext);
    }
  }

  /// Opens [entity]'s screen in [zone] from wherever the player is: closes
  /// the dialogs on top and opens it alone on the Action tab.
  void _openEntityScreen(EntityId entity, ZoneId zone) {
    Navigator.of(
      context,
      rootNavigator: true,
    ).popUntil((route) => route is! PopupRoute);
    _switchTo(ShellTab.action);
    _resetAction();
    _setActionZone(zone);

    final navContext = _navKeys[ShellTab.action]!.currentContext;
    if (navContext == null) return;
    _world.navigateToEntity(entity, navContext);

    _ui.noteRecent(entity, zone);
    _recents.value = _ui.recents;
    _captureUiState();
    _syncMapInView();
  }

  /// Opens [dungeon]'s floor list alone on the Action tab.
  void _openDungeonScreen(DungeonId dungeon) {
    _switchTo(ShellTab.action);
    _resetAction();
    _nav(ShellTab.action)?.push(_dungeonRoute(dungeon));
    _captureUiState();
    _syncMapInView();
  }

  /// Opens [route] - an explore encounter, a zone's exploration screen -
  /// on the Action tab, looking at [zone]. From elsewhere it opens alone;
  /// from the Action tab itself (a node off the exploration screen) it goes
  /// on top, so backing out retraces the way in.
  void _openActionRoute(Route<void> route, ZoneId zone) {
    if (_tab == ShellTab.action) {
      _setActionZone(zone);
      _nav(ShellTab.action)?.push(route);
      return;
    }
    _switchTo(ShellTab.action);
    _resetAction();
    _setActionZone(zone);
    _nav(ShellTab.action)?.push(route);
    _captureUiState();
    _syncMapInView();
  }

  static Route<void> _dungeonRoute(DungeonId dungeonId) => ShellPageRoute(
    // the dungeon id rides in the route arguments so the saved ui state
    // knows which dungeon screen to restore
    settings: RouteSettings(
      name: EntityScreenRouterService.dungeonRouteName,
      arguments: dungeonId,
    ),
    builder: (_) => DungeonScreen(dungeonId: dungeonId),
  );

  static Route<void> _floorRoute(int slot) => ShellPageRoute(
    settings: RouteSettings(
      name: EntityScreenRouterService.encounterRouteName,
      arguments: slot,
    ),
    builder: (_) => const EncounterScreen(),
  );

  // ---- events ----

  // a path was opened: unwind the map tab back to the map, where the screen
  // draws the new road in and picks the zone at its end. after the frame,
  // as navigating mid-notify would be
  void _onWorldChanged() {
    if (_world.pathRevealSequence == _handledPathRevealSequence) return;
    _handledPathRevealSequence = _world.pathRevealSequence;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _switchTo(ShellTab.map);
      _nav(ShellTab.map)?.popUntil((route) => route.isFirst);
      _captureUiState();
      _syncMapInView();
    });
  }

  // the timing controller notifies every frame, so this stays an int
  // compare until a settle actually produces a report worth showing
  void _onTimingChanged() {
    if (_timing.offlineReportSequence == _handledOfflineSequence) return;
    _handledOfflineSequence = _timing.offlineReportSequence;

    final report = _timing.pendingOfflineReport;
    if (report == null) return;
    // still up from the last time the app came back: the new gap was
    // folded into the report it is showing, so it only has to redraw
    if (_offlineDialogOpen) {
      _offlineRevision.value++;
      return;
    }

    // the settle lands mid-frame inside the action tick, same as a death:
    // showing a dialog has to wait for the frame to finish
    _offlineDialogOpen = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) {
        _offlineDialogOpen = false;
        return;
      }
      await showOfflineProgressDialog(
        context,
        report,
        revision: _offlineRevision,
      );
      _offlineDialogOpen = false;
      _timing.consumeOfflineReport();
    });
  }

  // the encounter loop's out-of-band event lands here, and it lands
  // mid-frame inside the action tick — navigating or showing a dialog has to
  // wait for the frame to finish.
  void _onEncounterChanged() {
    if (_encounter.deathSequence != _handledDeathSequence) {
      _handledDeathSequence = _encounter.deathSequence;
      _onDeath();
    }
  }

  // dying rebuilds the Action tab on the screen it was on and says so; the
  // encounter itself is already stopped by the controller, and the Map tab
  // is left where it was. dying on a dungeon floor sends that floor back to
  // the top — the same cost as walking away from it to do something else.
  // what has been unlocked, and a key already paid, stand.
  void _onDeath() {
    final dungeons = context.read<DungeonController>();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      dungeons.resetRunningFloor();
      _switchTo(ShellTab.action);
      _resetAction();
      _reopenLastAction();
      _captureUiState();
      _syncMapInView();
      // a death while away is already the headline of the offline report,
      // which is about to be raised. one modal saying it is enough - the
      // unwinding above still has to happen either way.
      if (_timing.pendingOfflineReport?.died == true) return;
      _showDeathDialog();
    });
  }

  void _showDeathDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('You died'),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
  }

  // ---- saved ui state ----

  // snapshots the active tab, the Map tab's zone and the Action tab's
  // screen into the save's ui state; called on every tab switch and route
  // change on either tab
  void _captureUiState() {
    if (!mounted) return;

    final ui = _ui;
    ui.tab = _tab;

    ZoneId zoneOf(ShellTab t) =>
        _tab == t ? _world.viewedZoneId : (_zoneFor[t] ?? _world.viewedZoneId);

    final onZone = _mapObserver.namedRouteSettings.any(
      (s) => s.name == EntityScreenRouterService.exploreRouteName,
    );
    ui.mapZone = onZone ? zoneOf(ShellTab.map) : null;

    // an emptied Action tab keeps the screen it was last on, to rebuild
    final target = _actionTarget();
    if (target.isNotEmpty) {
      _lastActionTarget = target;
      _lastActionZone = zoneOf(ShellTab.action);
    }
    ui.actionTarget = _lastActionTarget;
    ui.actionZone = _lastActionZone;

    widget.onUiStateChanged?.call();
  }

  /// The key [UiState.actionTarget] saves for the Action tab's stack.
  String _actionTarget() {
    final routes = _actionObserver.namedRouteSettings;
    // a dungeon is rebuilt from its list; the run knows the floor
    for (final s in routes) {
      if (s.name == EntityScreenRouterService.dungeonRouteName &&
          s.arguments is DungeonId) {
        return 'dungeon:${(s.arguments as DungeonId).name}';
      }
    }
    if (routes.isEmpty) return '';
    final top = routes.last;
    return switch (top.name) {
      ExploreScreen.explorationRouteName => UiState.actionExploration,
      EntityScreenRouterService.encounterRouteName ||
      EntityScreenRouterService.craftingRouteName ||
      EntityScreenRouterService.enchantingRouteName ||
      EntityScreenRouterService.firepitRouteName ||
      EntityScreenRouterService.shopRouteName => UiState.actionEntity,
      _ => '',
    };
  }

  // rebuilds the Map and Action tabs from the saved ui state. a screen that
  // can't be restored (entity gone from the zone, unknown dungeon) leaves
  // its tab on its root
  void _restoreStacks() {
    final mapZone = _restoreMapZone;
    final actionTarget = _restoreActionTarget;
    final actionZone = _restoreActionZone;
    final mapViewed = mapZone ?? _world.viewedZoneId;

    // the Action tab first: its screens read the viewed zone as they build
    if (actionZone != null) _world.setViewedZone(actionZone);
    _restoreAction(actionTarget);
    _zoneFor[ShellTab.action] = actionZone ?? _world.viewedZoneId;

    _world.setViewedZone(mapViewed);
    _zoneFor[ShellTab.map] = mapViewed;
    if (mapZone != null) {
      _nav(ShellTab.map)?.push(
        ShellPageRoute(
          settings: const RouteSettings(
            name: EntityScreenRouterService.exploreRouteName,
          ),
          builder: (_) => const ExploreScreen(),
        ),
      );
    }

    final onStage = _zoneFor[_tab];
    if (onStage != null) _world.setViewedZone(onStage);
  }

  void _restoreAction(String target) {
    final nav = _nav(ShellTab.action);
    final navContext = _navKeys[ShellTab.action]!.currentContext;
    if (nav == null || navContext == null || target.isEmpty) return;

    if (target.startsWith('dungeon:')) {
      final dungeonId = DungeonId.values.asNameMap()[target.substring(8)];
      if (dungeonId == null || !dungeonId.isReal) return;
      nav.push(_dungeonRoute(dungeonId));

      // the floor the run is on goes back over the list. deliberately not
      // started here: starting stamps lastActionTime, which would eat the
      // gap this launch is owed; resumeBoundAction restarts the floor with
      // the gap intact, and the screen renders the floor off the saved run
      // either way
      final dungeons = context.read<DungeonController>();
      final slot = dungeons.runningSlot;
      if (!dungeons.hasActiveRun ||
          dungeons.activeDungeonId != dungeonId ||
          slot < 0 ||
          dungeons.slotAt(slot)?.displayed == null) {
        return;
      }
      _encounter.viewRunningFloor();
      nav.push(_floorRoute(slot));
      return;
    }

    switch (target) {
      case UiState.actionEntity:
        _world.restoreEntityView(navContext);
      case UiState.actionExploration:
        nav.push(ExploreScreen.explorationRoute());
      default:
        // a save from when a node had its own screen: its node now lives on
        // the exploration screen's grid
        if (target.startsWith('node:') || target.startsWith('path:')) {
          nav.push(ExploreScreen.explorationRoute());
        }
    }
  }

  // ---- building ----

  Future<bool> _onWillPop() async {
    final nav = _nav(_tab);
    if (nav != null && nav.canPop()) {
      // maybePop, not pop: a screen may still want to refuse the back
      nav.maybePop();
      return false; // handled here; don't pop the app
    }
    return true; // allow system back to close app / pop shell
  }

  Widget _tabNavigator({
    required ShellTab tab,
    required Widget root,
    List<NavigatorObserver> observers = const [],
  }) {
    // the tabs that aren't Action or Map swipe back to them from their
    // root; the strip sits in the root's route, so a screen pushed over it
    // covers it and keeps its own edge swipe
    final swipesBack = tab != ShellTab.action && tab != ShellTab.map;
    final page = swipesBack
        ? EdgeBackSwipe(
            stripKey: ValueKey('back-swipe-${tab.name}'),
            onBack: () => _backFromTab(tab),
            child: root,
          )
        : root;
    return Navigator(
      key: _navKeys[tab],
      observers: observers,
      onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    // the Gear button wears a dot while any gear tile does
    final gearBadge = context.watch<InventoryController>().hasNewGear();
    // and the Skills button while any skill has an unlock not yet looked at
    final skillsBadge = watchLevelUps(context)?.hasAnyNew ?? false;
    // the Action tab is enabled by what runs too; the timing controller
    // notifies every frame, so only whether anything runs is watched
    context.select<ActionTimingController, bool>(
      (t) => t.activityIconId != null,
    );
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        appBar: _artScreenInView
            ? null
            : AppBar(
                // the bars are the whole banner, so the toolbar is sized to
                // them rather than to the default title height: it keeps the
                // status strip tight against the top of the screen and hands
                // the space back to the screen below
                toolbarHeight: ProgressBars.height,
                titleSpacing: 16,
                title: const ProgressBars(),
              ),
        // one tab on stage, as an IndexedStack would show it - except while
        // the Action tab's last screen is swiped away, when the Map tab it
        // lands on shows under it. the Map tab is first so it paints below
        body: Stack(
          children: [
            for (final tab in [
              ShellTab.map,
              for (final t in ShellTab.values)
                if (t != ShellTab.map) t,
            ])
              Visibility(
                key: ValueKey(tab),
                visible:
                    tab == _tab ||
                    (tab == ShellTab.map &&
                        _tab == ShellTab.action &&
                        _swipingToMap.value),
                // hidden tabs keep their state and run on, as in an
                // IndexedStack
                maintainState: true,
                maintainAnimation: true,
                child: switch (tab) {
                  ShellTab.action => _tabNavigator(
                    tab: tab,
                    root: ValueListenableBuilder(
                      valueListenable: _swipingToMap,
                      builder: (_, swiping, _) => Visibility(
                        visible: !swiping,
                        maintainState: true,
                        maintainAnimation: true,
                        child: ValueListenableBuilder(
                          valueListenable: _recents,
                          builder: (_, recents, _) => ActionScreen(
                            recents: recents,
                            onOpenRunning: _showRunning,
                            onOpenMap: () => _selectTab(ShellTab.map),
                            onOpenRecent: _openEntityScreen,
                          ),
                        ),
                      ),
                    ),
                    observers: [_actionObserver, _actionSwipe],
                  ),
                  ShellTab.map => _tabNavigator(
                    tab: tab,
                    root: const MapScreen(),
                    observers: [_mapObserver],
                  ),
                  ShellTab.skills => _tabNavigator(
                    tab: tab,
                    root: const SkillsScreen(),
                  ),
                  ShellTab.inventory => _tabNavigator(
                    tab: tab,
                    root: const InventoryScreen(),
                  ),
                  ShellTab.gear => _tabNavigator(
                    tab: tab,
                    root: const GearScreen(),
                  ),
                  ShellTab.settings => _tabNavigator(
                    tab: tab,
                    root: const SettingsScreen(),
                  ),
                },
              ),
            // a level that unlocks something drops its ribbon over whatever
            // tab is on stage; a tap opens the skill there
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LevelUpRibbon(
                onOpen: (skill) => _nav(_tab)?.push(
                  ShellPageRoute(
                    builder: (_) => SkillDetailScreen(skillId: skill),
                  ),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: HearthNavBar(
          currentIndex: _tab.index,
          onTap: (i) => _selectTab(ShellTab.values[i]),
          items: [
            for (final tab in ShellTab.values)
              switch (tab) {
                ShellTab.action => HearthNavItem(
                  icon: Icons.play_circle_outline,
                  label: 'Action',
                  enabled: _actionEnabled,
                  iconBuilder: (color) => _ActionTabIcon(color: color),
                  overlay: const _ActionTabPulse(),
                ),
                ShellTab.map => const HearthNavItem(
                  icon: Icons.map_outlined,
                  label: 'Map',
                ),
                ShellTab.skills => HearthNavItem(
                  icon: Icons.trending_up,
                  label: 'Skills',
                  badge: skillsBadge,
                ),
                ShellTab.inventory => const HearthNavItem(
                  icon: Icons.backpack_outlined,
                  label: 'Inventory',
                ),
                ShellTab.gear => HearthNavItem(
                  icon: Icons.shield_outlined,
                  label: 'Gear',
                  badge: gearBadge,
                ),
                ShellTab.settings => const HearthNavItem(
                  icon: Icons.settings_outlined,
                  label: 'Settings',
                ),
              },
          ],
        ),
      ),
    );
  }
}

/// The Action tab's icon: what is being done — the entity's own sprite, or
/// the compass while exploring — and a play mark while nothing is.
class _ActionTabIcon extends StatelessWidget {
  const _ActionTabIcon({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    // the timing controller notifies every frame: only what runs matters
    final activity = context.select<ActionTimingController, Enum?>(
      (t) => t.activityIconId,
    );
    return SizedBox.square(
      key: ValueKey('action-tab-icon-${activity?.name ?? 'idle'}'),
      dimension: 22,
      child: switch (activity) {
        null => Icon(Icons.play_circle_outline, size: 22, color: color),
        SkillId.EXPLORATION => Icon(
          Icons.explore_outlined,
          size: 22,
          color: color,
        ),
        final id => IconRenderer(size: 22, id: id),
      },
    );
  }
}

/// The Action tab's heartbeat, pulsing once per action while something
/// runs — what the inventory, skills and gear screens are glanced at for.
class _ActionTabPulse extends StatelessWidget {
  const _ActionTabPulse();

  @override
  Widget build(BuildContext context) {
    final running = context.select<ActionTimingController, bool>(
      (t) => t.activityIconId != null,
    );
    return running
        ? const ActivityPulseDot(key: ValueKey('action-tab-pulse'))
        : const SizedBox.shrink();
  }
}

/// Tells whether an edge swipe under way on a tab's navigator would empty
/// it: the route being swiped away is the last one over the tab's root.
class _BackSwipeObserver extends NavigatorObserver {
  _BackSwipeObserver(this.onChanged);

  final void Function(bool emptiesTab) onChanged;

  @override
  void didStartUserGesture(
    Route<dynamic> route,
    Route<dynamic>? previousRoute,
  ) => onChanged(previousRoute?.isFirst ?? false);

  @override
  void didStopUserGesture() => onChanged(false);
}

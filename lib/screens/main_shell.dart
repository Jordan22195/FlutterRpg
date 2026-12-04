import 'entity_opener.dart';
import 'package:flutter/material.dart';
import 'explore_node_screen.dart';
import 'package:provider/provider.dart';

import 'dungeon_screen.dart';
import 'encounter_screen.dart';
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
import '../data/skill_data.dart';
import '../game_session.dart';
import '../services/entity_screen_router_service.dart';
import '../utilities/top_route_observer.dart';
import '../widgets/hearth_nav_bar.dart';
import '../widgets/offline_progress_dialog.dart';
import '../widgets/progress_bars.dart';
import '../widgets/status_row.dart';

class MainShell extends StatefulWidget {
  /// Fired whenever the saved ui state (active tab / map tab stack) is
  /// updated, so the owner can persist it promptly.
  final VoidCallback? onUiStateChanged;

  const MainShell({super.key, this.onUiStateChanged});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int index = 0;

  final _navKeys = List.generate(5, (_) => GlobalKey<NavigatorState>());

  // watches the map tab's stack so the shell knows which screen is on top
  late final TopRouteObserver _mapTabObserver = TopRouteObserver(
    _onMapTabRouteChanged,
  );

  NavigatorState get _currentNavigator => _navKeys[index].currentState!;

  // true when an encounter screen is actually visible to the user
  bool get _encounterScreenInView =>
      index == 0 &&
      _mapTabObserver.topRouteName ==
          EntityScreenRouterService.encounterRouteName;

  // the screens that draw the status row over their zone's art: while one
  // is on top, the shell's app bar steps aside
  static const _artHeaderRoutes = {
    EntityScreenRouterService.exploreRouteName,
    EntityScreenRouterService.dungeonRouteName,
    EntityScreenRouterService.encounterRouteName,
    EntityScreenRouterService.craftingRouteName,
    EntityScreenRouterService.firepitRouteName,
    EntityScreenRouterService.enchantingRouteName,
    ExploreScreen.explorationRouteName,
    ExploreNodeScreen.routeName,
  };

  // the map itself draws the row over its terrain too, so the bar is
  // stepped aside whenever nothing named is pushed over it
  bool get _artScreenInView =>
      index == 0 &&
      (_mapTabObserver.namedRouteSettings.isEmpty ||
          _artHeaderRoutes.contains(_mapTabObserver.topRouteName));

  // the map tab stack to rebuild after the first frame, copied from the
  // save in initState before route changes start overwriting the ui state
  List<String> _restoreRoutes = const [];
  DungeonId _restoreDungeonId = DungeonId.NULL;
  int _restoreDungeonSlot = -1;
  String _restoreExploreTarget = '';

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

  void _onMapTabRouteChanged() {
    _captureUiState();

    // route changes can fire while the navigator is building; defer
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {});
      _syncMapInView();
    });
  }

  // the map is in view when its tab is showing and nothing named is pushed
  // over its root (a dialog is unnamed and leaves the map on screen). while
  // it is, the app wears the colours of the zone picked on it
  void _syncMapInView() {
    final world = context.read<WorldController>();
    world.setMapInView(
      index == 0 && _mapTabObserver.namedRouteSettings.isEmpty,
    );
    world.setDungeonInView(index == 0 ? _dungeonOnTop() : DungeonId.NULL);
  }

  // the dungeon whose screen is on top of the map tab: its own list, or a
  // floor of it pushed over that list. anything else on top is not in it
  DungeonId _dungeonOnTop() {
    for (final settings in _mapTabObserver.namedRouteSettings.reversed) {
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

    final ui = context.read<GameSession>().saveGameData.uiState;
    // saves from when a Queue tab sat at 4 put Settings at 5
    final savedTab = ui.tabIndex == 5 ? 4 : ui.tabIndex;
    if (savedTab >= 0 && savedTab < _navKeys.length) {
      index = savedTab;
    }
    _restoreRoutes = List.of(ui.mapRouteStack);
    _restoreDungeonId = ui.dungeonId;
    _restoreDungeonSlot = ui.dungeonSlot;
    _restoreExploreTarget = ui.exploreTarget;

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

    // a dialog's "Dropped by" row opens its entity's screen through this
    _entityOpener = _maybeEntityOpener();
    _entityOpener?.attach(_openEntityScreen);

    // the tab navigators don't exist until after the first build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _restoreMapTabStack();
      _syncMapInView();
      // after the stack: the dungeon restore above pushes its card's
      // screen but deliberately leaves it stopped, and this is what starts
      // it - with the offline gap it was closed on still owed
      context.read<GameSession>().resumeBoundAction();
    });
  }

  @override
  void dispose() {
    _entityOpener?.detach(_openEntityScreen);
    _encounter.removeListener(_onEncounterChanged);
    _world.removeListener(_onWorldChanged);
    _timing.removeListener(_onTimingChanged);
    _offlineRevision.dispose();
    super.dispose();
  }

  late final WorldController _world;
  int _handledPathRevealSequence = 0;

  // a path was opened: unwind the map tab back to the map, where the screen
  // draws the new road in and picks the zone at its end. after the frame,
  // as navigating mid-notify would be
  void _onWorldChanged() {
    if (_world.pathRevealSequence == _handledPathRevealSequence) return;
    _handledPathRevealSequence = _world.pathRevealSequence;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => index = 0);
      _navKeys[0].currentState?.popUntil((route) => route.isFirst);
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

  // dying unwinds the map tab back to the map screen and says so; the
  // encounter itself is already stopped by the controller. dying on a
  // dungeon floor sends that floor back to the top — the same cost as
  // walking away from it to do something else. what has been unlocked, and
  // a key already paid, stand.
  void _onDeath() {
    final dungeons = context.read<DungeonController>();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      dungeons.resetRunningFloor();
      setState(() => index = 0);
      _navKeys[0].currentState?.popUntil((route) => route.isFirst);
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

  // snapshots the active tab and the map tab's named route stack into the
  // save's ui state; called on every tab switch and map tab route change
  void _captureUiState() {
    if (!mounted) return;

    final ui = context.read<GameSession>().saveGameData.uiState;
    ui.tabIndex = index;
    ui.mapRouteStack = [];
    ui.dungeonId = DungeonId.NULL;
    ui.dungeonSlot = -1;
    ui.exploreTarget = '';
    for (final settings in _mapTabObserver.namedRouteSettings) {
      ui.mapRouteStack.add(settings.name!);
      if (settings.name == EntityScreenRouterService.dungeonRouteName &&
          settings.arguments is DungeonId) {
        ui.dungeonId = settings.arguments as DungeonId;
      }
      if (settings.name == ExploreNodeScreen.routeName &&
          settings.arguments is String) {
        ui.exploreTarget = settings.arguments as String;
      }
      // an encounter pushed from a dungeon carries its card index; that is
      // the only way back to it, since the entity isn't in any zone
      if (settings.name == EntityScreenRouterService.encounterRouteName &&
          settings.arguments is int) {
        ui.dungeonSlot = settings.arguments as int;
      }
    }

    // the route's index is the floor it was pushed for; the run itself is
    // the live answer for which floor the loop is actually in.
    final running = context.read<DungeonController>().runningSlot;
    if (ui.dungeonSlot >= 0 && running >= 0) ui.dungeonSlot = running;

    widget.onUiStateChanged?.call();
  }

  // rebuilds the map tab's stack from the saved route names. an entry
  // that can't be restored (entity gone from the zone, unknown dungeon)
  // stops the walk, landing on the nearest valid ancestor screen
  void _restoreMapTabStack() {
    final nav = _navKeys[0].currentState;
    final navContext = _navKeys[0].currentContext;
    if (nav == null || navContext == null) return;

    final world = context.read<WorldController>();
    final dungeons = context.read<DungeonController>();
    bool inDungeon = false;

    for (final name in _restoreRoutes) {
      switch (name) {
        case EntityScreenRouterService.exploreRouteName:
          nav.push(
            MaterialPageRoute(
              settings: const RouteSettings(
                name: EntityScreenRouterService.exploreRouteName,
              ),
              builder: (_) => const ExploreScreen(),
            ),
          );
        case EntityScreenRouterService.dungeonRouteName:
          // an active run knows its dungeon; otherwise use the saved id
          final dungeonId = _restoreDungeonId != DungeonId.NULL
              ? _restoreDungeonId
              : dungeons.activeDungeonId;
          if (!dungeonId.isReal) return;
          inDungeon = true;
          nav.push(
            MaterialPageRoute(
              settings: RouteSettings(
                name: EntityScreenRouterService.dungeonRouteName,
                arguments: dungeonId,
              ),
              builder: (_) => DungeonScreen(dungeonId: dungeonId),
            ),
          );
        case EntityScreenRouterService.encounterRouteName:
          // an encounter above a dungeon is one of its floors; a zone
          // entity lookup would never find that entity
          if (inDungeon) {
            // the run's own slot first: the floor the loop is in now is the
            // one they are standing in, whatever the saved route said
            final slot = dungeons.runningSlot >= 0
                ? dungeons.runningSlot
                : _restoreDungeonSlot;
            // deliberately not started here. starting stamps
            // lastActionTime, which would eat the gap this launch is owed;
            // resumeBoundAction restarts the floor below with the gap
            // intact, and the screen renders the card off the saved run
            // either way
            if (!dungeons.hasActiveRun) return;
            if (dungeons.slotAt(slot)?.displayed == null) return;
            // the floor's own screen is the one in view again
            context.read<EncounterController>().viewRunningFloor();
            nav.push(
              MaterialPageRoute(
                settings: RouteSettings(
                  name: EntityScreenRouterService.encounterRouteName,
                  arguments: slot,
                ),
                builder: (_) => const EncounterScreen(),
              ),
            );
            break;
          }
          if (!world.restoreEntityView(navContext)) return;
        case EntityScreenRouterService.craftingRouteName:
        case EntityScreenRouterService.enchantingRouteName:
        case EntityScreenRouterService.firepitRouteName:
        case EntityScreenRouterService.shopRouteName:
          if (!world.restoreEntityView(navContext)) return;
        case ExploreScreen.explorationRouteName:
          nav.push(ExploreScreen.explorationRoute());
        case ExploreNodeScreen.routeName:
          // the node or road it was on, rebuilt from its saved key
          final route = ExploreNodeScreen.routeForKey(_restoreExploreTarget);
          if (route == null) return;
          nav.push(route);
        default:
          return; // unknown route: stop at the last restored screen
      }
    }
  }

  // jumps to the screen of the running activity: switches to the map tab
  // and rebuilds its stack as Map -> Explore (-> entity screen when the
  // activity is an encounter or crafting entity)
  void _openActivityScreen(Enum activityIconId) {
    setState(() => index = 0);

    final nav = _navKeys[0].currentState!;
    nav.popUntil((route) => route.isFirst);

    // a dungeon floor fight rebuilds Map -> Dungeon -> Encounter: the entity
    // it is running lives in the floor, not in any zone, so the explore
    // route below could never reach it
    final dungeons = context.read<DungeonController>();
    if (dungeons.hasActiveRun && dungeons.runningSlot >= 0) {
      final dungeonId = dungeons.activeDungeonId;
      // the floor's own screen is the one in view again, wherever the player
      // had wandered off to look
      context.read<EncounterController>().viewRunningFloor();
      nav.push(
        MaterialPageRoute(
          settings: RouteSettings(
            name: EntityScreenRouterService.dungeonRouteName,
            arguments: dungeonId,
          ),
          builder: (_) => DungeonScreen(dungeonId: dungeonId),
        ),
      );
      nav.push(
        MaterialPageRoute(
          settings: RouteSettings(
            name: EntityScreenRouterService.encounterRouteName,
            arguments: dungeons.runningSlot,
          ),
          builder: (_) => const EncounterScreen(),
        ),
      );
      return;
    }

    // exploring opens on the zone being explored, and on the node or road
    // picked there when there is one
    final pick = activityIconId == SkillId.EXPLORATION
        ? context.read<WorldController>().exploringPick()
        : null;
    if (pick != null) context.read<WorldController>().setViewedZone(pick.zone);

    nav.push(
      MaterialPageRoute(
        settings: const RouteSettings(
          name: EntityScreenRouterService.exploreRouteName,
        ),
        builder: (_) => const ExploreScreen(),
      ),
    );

    if (pick != null && (pick.node != null || pick.path != null)) {
      nav.push(ExploreNodeScreen.route(node: pick.node, path: pick.path));
      return;
    }

    if (activityIconId is EntityId) {
      context.read<WorldController>().navigateToEntity(
        activityIconId,
        _navKeys[0].currentContext!,
      );
    }
  }

  EntityOpener? _entityOpener;

  EntityOpener? _maybeEntityOpener() {
    try {
      return context.read<EntityOpener>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  /// Opens [entity]'s screen in [zone] from wherever the player is: closes
  /// the dialogs on top, switches to the map tab, and rebuilds its stack
  /// as Map -> Explore (the zone) -> the entity, the way the status row's
  /// activity button does.
  void _openEntityScreen(EntityId entity, ZoneId zone) {
    Navigator.of(
      context,
      rootNavigator: true,
    ).popUntil((route) => route is! PopupRoute);
    setState(() => index = 0);
    final world = context.read<WorldController>();
    world.setViewedZone(zone);

    final nav = _navKeys[0].currentState!;
    nav.popUntil((route) => route.isFirst);
    nav.push(
      MaterialPageRoute(
        settings: const RouteSettings(
          name: EntityScreenRouterService.exploreRouteName,
        ),
        builder: (_) => const ExploreScreen(),
      ),
    );
    world.navigateToEntity(entity, _navKeys[0].currentContext!);
    _captureUiState();
    _syncMapInView();
  }

  Future<bool> _onWillPop() async {
    if (_currentNavigator.canPop()) {
      // maybePop, not pop: a screen may still want to refuse the back
      _currentNavigator.maybePop();
      return false; // handled here; don't pop the app
    }
    return true; // allow system back to close app / pop shell
  }

  Widget _tabNavigator({
    required GlobalKey<NavigatorState> key,
    required Widget root,
    List<NavigatorObserver> observers = const [],
  }) {
    return Navigator(
      key: key,
      observers: observers,
      onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => root),
    );
  }

  @override
  Widget build(BuildContext context) {
    // the Gear button wears a dot while any gear tile does
    final gearBadge = context.watch<InventoryController>().hasNewGear();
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
                title: ProgressBars(
                  onActivityTap: _openActivityScreen,
                  encounterScreenInView: _encounterScreenInView,
                ),
              ),
        body: StatusRowScope(
          onActivityTap: _openActivityScreen,
          encounterScreenInView: _encounterScreenInView,
          child: IndexedStack(
            index: index,
            children: [
              _tabNavigator(
                key: _navKeys[0],
                root: const MapScreen(),
                observers: [_mapTabObserver],
              ),
              _tabNavigator(key: _navKeys[1], root: const SkillsScreen()),
              _tabNavigator(key: _navKeys[2], root: const InventoryScreen()),
              _tabNavigator(key: _navKeys[3], root: const GearScreen()),
              _tabNavigator(key: _navKeys[4], root: const SettingsScreen()),
            ],
          ),
        ),
        bottomNavigationBar: HearthNavBar(
          currentIndex: index,
          onTap: (i) {
            // re-tapping the tab you're on returns it to its root screen
            if (i == index) {
              _navKeys[i].currentState?.popUntil((route) => route.isFirst);
            }
            setState(() => index = i);
            _captureUiState();
            _syncMapInView();
          },
          items: [
            HearthNavItem(icon: Icons.map_outlined, label: 'Map'),
            HearthNavItem(icon: Icons.trending_up, label: 'Skills'),
            HearthNavItem(icon: Icons.backpack_outlined, label: 'Inventory'),
            HearthNavItem(
              icon: Icons.shield_outlined,
              label: 'Gear',
              badge: gearBadge,
            ),
            HearthNavItem(icon: Icons.settings_outlined, label: 'Settings'),
          ],
        ),
      ),
    );
  }
}

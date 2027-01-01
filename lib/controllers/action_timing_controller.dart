import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:rpg/data/player_data.dart';
import 'package:rpg/services/equipment_service.dart';
import 'package:rpg/services/player_data_service.dart';
import '../data/bound_action.dart';
import '../data/offline_progress_data.dart';
import '../data/skill_data.dart';
import '../data/xp_tuning.dart';
import '../services/offline_progress_service.dart';
import '../systems/offline_progress_system.dart';

// primary button sets the on fire function and max interval in the controller.
// the primary button triggers startIfNeeded which starts the ticker.
// all the speed controls are done in _onTick which triggers every frame.
//
// start with max interval
// min interval is calculated based on maxInterval / maxSpeedMuitipier
// current SpeedMultiplier = currentSpeedPercent * (maxSpeedMuitipier - 1) + 1
// current interval = maxInterval / current speed miltiplier

//
//  Action Timing Data
//
class ActionTimingData {
  ActionTimingData();

  /// The action the loop fires. [count] is how many actions the fire is
  /// worth; [offline] tells the action to settle them as one batch rather
  /// than one at a time; [at] is the instant being replayed, which is what
  /// an action asks when it needs to know whether some state was still live
  /// then; [span] is how much wall clock those actions cover, which is what
  /// an action asks when something else in the world moves on its own clock
  /// - an enemy swinging back. Live play fires one action, now, with none
  /// of them set.
  FutureOr<void> Function(
    int count, {
    bool offline,
    DateTime? at,
    Duration? span,
  })
  onFire = (_, {bool offline = false, DateTime? at, Duration? span}) {};

  /// The unboosted action interval. Not a constant: it is refreshed every
  /// frame from the item equipped for [actionSkill] and the speed stat, so
  /// swapping gear mid-action is felt immediately.
  Duration maxInterval = ActionTimingService.defaultMaxInterval;

  /// What the bound action trains, which is how the equipped item driving
  /// the interval is found. Null for actions performed with no item at all.
  SkillId? actionSkill;

  /// A base interval the action supplies itself, standing in for the one an
  /// equipped item would set. Travelling is the case it exists for: a road
  /// takes as long as the road takes, and no item paces it.
  ///
  /// It replaces only the equipment's contribution — the speed stat still
  /// cuts it and the boost still divides it — so an action with a fixed
  /// base still runs through the same pipeline as every other one.
  ///
  /// Not serialized: the only action that sets it is dropped at load rather
  /// than resumed, so a save never comes back holding one.
  Duration? intervalOverride;

  bool boostingSpeed = true;

  double accelPerSecond =
      0.5; // how quickly speed bar fills when button is held
  double decelPerSecond =
      .6; // how quickly speed bar empties when button is released

  /// How fast the bar is moving, in bar per second. Held, it is
  /// [accelPerSecond]; let go, it bleeds off at [boostCoastDrag] through
  /// zero down to -[decelPerSecond], so a released boost keeps climbing a
  /// moment, crests, then falls. Not serialized - a resumed save starts it
  /// at rest.
  double boostVelocity = 0.0;

  /// How quickly a released bar's velocity bleeds off, in bar per second
  /// per second. At 2.0 a bar let go mid-climb coasts up for a quarter
  /// second (about a sixteenth of a bar), then takes 0.2s more to reach full
  /// fall.
  double boostCoastDrag = 2.0;

  // the boost ceiling; refreshed from the speed stat every frame.
  double maxBoostMultiplier = 2.0;

  bool boostLocked =
      false; // speed will not change (unless out of stamina) when this is true.

  bool running = false;
  bool buttonHeld = false;
  bool actionInFlight = false;

  // what the running action is, shown as an icon tile in the top status bar.
  // activityCount is a getter so the badge stays live as the entity count
  // or craftable count changes while the action runs.
  Enum? activityIconId;
  int Function()? activityCount;

  double percentOfMaxBoost = 0.0; // 0 to 1 percentage of maximum speed.
  double actionProgressPercentComplete =
      0.0; // 0 to 1 percentage of action progress

  Duration lastElapsed = Duration.zero;

  /// What [onFire] is, in a form a save can hold. Set alongside the closure
  /// in [ActionTimingController.bindOnFireFunction] and cleared with it in
  /// [ActionTimingService.stop], so it always describes the bound action.
  BoundAction? boundAction;

  /// While set and still ahead, the loop stands still: bound and running,
  /// boost kept, but no progress and nothing fired. The pause between
  /// dungeon floors. Not serialized: a save never comes back mid-pause.
  DateTime? holdUntil;

  Map<String, dynamic> toJson() {
    return {
      'maxInterval': maxInterval.inMicroseconds,
      'actionSkill': actionSkill?.name,
      'boostingSpeed': boostingSpeed,
      'maxBoostMultiplier': maxBoostMultiplier,
      'boostLocked': boostLocked,
      'running': running,
      'percentOfMaxBoost': percentOfMaxBoost,
      'actionProgressPercentComplete': actionProgressPercentComplete,
      'boundAction': boundAction?.toJson(),
    };
  }

  /// Tolerant by design: a malformed key falls back to its default rather
  /// than failing the save load. Nothing here is worth losing a game over -
  /// the worst case is the player reopens idle and presses the button again.
  ///
  /// [onFire], [activityIconId] and [activityCount] are absent because they
  /// are references; the resume path rebinds them. [buttonHeld],
  /// [actionInFlight] and [lastElapsed] are absent because they are
  /// frame-transient: no finger is down at launch, and a fresh Ticker
  /// restarts its elapsed clock from zero, which [ActionTimingSystem
  /// .frameUpdate] reads as its first-frame sentinel.
  factory ActionTimingData.fromJson(Map<String, dynamic> json) {
    final state = ActionTimingData();

    final rawInterval = json['maxInterval'];
    if (rawInterval is int) {
      state.maxInterval = Duration(microseconds: rawInterval);
    }

    final rawSkill = json['actionSkill'];
    if (rawSkill is String) {
      state.actionSkill = SkillId.values.asNameMap()[rawSkill];
    }

    final rawMaxBoost = json['maxBoostMultiplier'];
    if (rawMaxBoost is num) {
      state.maxBoostMultiplier = rawMaxBoost.toDouble();
    }

    final rawPercent = json['percentOfMaxBoost'];
    if (rawPercent is num) {
      state.percentOfMaxBoost = rawPercent.toDouble().clamp(0.0, 1.0);
    }

    final rawProgress = json['actionProgressPercentComplete'];
    if (rawProgress is num) {
      state.actionProgressPercentComplete = rawProgress.toDouble().clamp(
        0.0,
        1.0,
      );
    }

    if (json['boostingSpeed'] is bool) {
      state.boostingSpeed = json['boostingSpeed'] as bool;
    }
    state.boostLocked = json['boostLocked'] == true;
    state.running = json['running'] == true;

    final rawBound = json['boundAction'];
    if (rawBound is Map<String, dynamic>) {
      state.boundAction = BoundAction.fromJson(rawBound);
    }

    return state;
  }
}

//
//  Action Timing Controller
//

class ActionTimingController extends ChangeNotifier {
  // internal state
  final TickerProvider _vsync;
  late Ticker ticker;
  final ActionTimingData _actionTimingState;

  // data
  final PlayerData _playerState;

  final OfflineProgressData _offlineProgressData;

  // services
  final ActionTimingService _actionTimingService;
  final OfflineProgressService _offlineProgressService;

  //systems
  final ActionTimingSystem _actionSpeedSystem;
  final OfflineProgressSystem _offlineProgressSystem;

  ActionTimingController({
    required TickerProvider vsync,

    required ActionTimingService actionTimingService,
    required PlayerData playerState,
    required ActionTimingSystem actionSpeedSystem,
    required OfflineProgressSystem offlineProgressSystem,
    required ActionTimingData actionTimingState,
    required OfflineProgressData offlineProgressData,
    required OfflineProgressService offlineProgressService,
  }) : _actionTimingService = actionTimingService,
       _playerState = playerState,
       _vsync = vsync,
       _actionSpeedSystem = actionSpeedSystem,
       _offlineProgressSystem = offlineProgressSystem,
       _actionTimingState = actionTimingState,
       _offlineProgressData = offlineProgressData,
       _offlineProgressService = offlineProgressService {
    ticker = _vsync.createTicker(_onTick);
  }

  /// Bumped when an offline settle produces a report worth showing. The
  /// shell watches this counter rather than the report, so two identical
  /// settles still raise the popup twice.
  int get offlineReportSequence => _offlineProgressData.reportSequence;

  /// The report waiting to be shown, if any. Valid until [consumeOfflineReport].
  OfflineProgressReport? get pendingOfflineReport =>
      _offlineProgressData.pending;

  /// Called once the report has been shown to the player.
  void consumeOfflineReport() =>
      _offlineProgressService.consume(_offlineProgressData);

  @override
  void dispose() {
    ticker.dispose();
    super.dispose();
  }

  bool getActionSpeedLockState() {
    return _actionTimingState.boostLocked;
  }

  double get percentMaxSpeed => _actionTimingState.percentOfMaxBoost;

  double get actionProgress => _actionTimingState.actionProgressPercentComplete;

  /// The interval an action training [skill] would run at from a standing
  /// start. A screen showing a timer for an action that is *not* the one
  /// running asks for this rather than [getCurrentActionDuration], so an
  /// idle timer never reports another screen's live interval.
  ///
  /// [intervalOverride] is for an action that sets its own pace rather than
  /// taking it from what is equipped — a road, whose length the graph knows
  /// and no item changes. The speed stat still cuts it, so the number quoted
  /// before setting off is the one the trip will actually run at.
  Duration idleActionDurationFor(
    SkillId? skill, {
    Duration? intervalOverride,
  }) => _actionSpeedSystem.intervalFor(
    skill,
    _playerState,
    intervalOverride: intervalOverride,
  );

  /// The interval an action training [skill] is running at *right now*: the
  /// idle interval, cut by whatever momentum the boost bar is holding.
  ///
  /// [idleActionDurationFor] is what a standing start costs; this is what
  /// the swing actually costs with the button down, which is the rate a
  /// damage-per-second readout has to quote or it reports a slower fight
  /// than the player is having.
  ///
  /// Momentum only touches the interval in the fast stance — a strength
  /// boost lifts the stat being rolled instead, and reaches the same readouts
  /// through [PlayerDataService.getStatTotals].
  Duration boostedActionDurationFor(SkillId? skill) {
    final interval = _actionSpeedSystem.intervalFor(skill, _playerState);
    if (!_actionTimingState.boostingSpeed) return interval;

    final multiplier = _actionTimingService.getCurrentSpeedMultiplier(
      _actionTimingState,
    );
    if (multiplier <= 0) return interval;
    return Duration(
      microseconds: (interval.inMicroseconds / multiplier).round(),
    );
  }

  Duration getCurrentActionDuration() {
    // the frame loop keeps the stored interval fresh while an action runs.
    // idle, nothing is ticking to refresh it - and stopping resets it to the
    // default - so it is computed live instead, or switching stance would
    // leave the status bar reading whatever the last action left behind.
    // the boost sits at 1x with nothing held, so the unboosted interval is
    // the whole answer here.
    if (!_actionTimingState.running) {
      return _actionSpeedSystem.currentMaxInterval(
        _actionTimingState,
        _playerState,
      );
    }
    return _actionTimingService.getCurrentActionDuration(_actionTimingState);
  }

  double getCurrentSpeedMultiplier() {
    return _actionTimingService.getCurrentSpeedMultiplier(_actionTimingState);
  }

  /// How long stamina lasts at the boost as it stands right now, or null
  /// while the bar is worth nothing - it sits at 1x - or the time runs past
  /// [staminaTimeCap].
  ///
  /// Read off the bar's level whether or not anything is holding it up: let
  /// go, it is what stamina would last if the bar were held where it is
  /// now, so the chip keeps a time as the bar falls - see
  /// [staminaSpending] for whether it is actually being spent.
  ///
  /// A speed boost burns by the second; a strength one by the action, so
  /// it is spread over the action's current length - and only spent while
  /// actions are firing.
  Duration? get staminaTimeLeft {
    final state = _actionTimingState;
    final speed = state.boostingSpeed;
    if (!speed && !state.running) return null;
    final drain = _actionTimingService.boostDrain(
      getCurrentSpeedMultiplier(),
      speedStance: speed,
      ceiling: state.maxBoostMultiplier,
    );
    if (drain <= 0) return null;
    final seconds = getCurrentActionDuration().inMicroseconds / 1e6;
    final perSecond = speed ? drain : (seconds <= 0 ? 0.0 : drain / seconds);
    if (perSecond <= 0) return null;
    final lasts = _playerState.stamina / perSecond;
    if (lasts > staminaTimeCap.inSeconds) return null;
    return Duration(milliseconds: (lasts * 1000).round());
  }

  /// Past this the chip reads ∞: a bar at a sliver lasts longer than
  /// anyone will hold it, and a far-off time is noise.
  static const Duration staminaTimeCap = Duration(days: 99);

  /// Whether stamina is being spent on the boost right now - a finger on
  /// the button or the lock. Let go, [staminaTimeLeft] still reads a time,
  /// but it is the bar's projection rather than a countdown.
  bool get staminaSpending =>
      _actionTimingState.buttonHeld || _actionTimingState.boostLocked;

  /// Total rate multiplier: the cut the speed stat already makes to the
  /// interval, times the momentum boost on top. Standing still this is the
  /// stat's own cut rather than a flat 1.00x - see
  /// [ActionTimingSystem.totalSpeedMultiplier].
  double getTotalSpeedMultiplier() {
    return _actionSpeedSystem.totalSpeedMultiplier(
      _actionTimingState,
      _playerState,
    );
  }

  void lockActionSpeed() {
    _actionTimingService.setLockActionSpeed(true, _actionTimingState);
  }

  void unlockActionSpeed() {
    _actionTimingService.setLockActionSpeed(false, _actionTimingState);
  }

  /// Binds the action the loop fires. [actionSkill] is what the action
  /// trains; the item equipped for it sets how long each action takes.
  /// Leave it null for actions performed with no equipment.
  /// [boundAction] describes [function] in a form the save can hold, so the
  /// same action can be rebound after an app restart.
  /// [intervalOverride] is for an action that sets its own pace rather than
  /// taking it from what is equipped - see
  /// [ActionTimingData.intervalOverride].
  /// Called with the incoming [BoundAction] every time the loop is pointed
  /// at something, before the bind takes effect.
  ///
  /// Binding — not [stop] — is what says "the player started something
  /// else": stopping is a pause, and a pause must not cost anything. Wired
  /// in GameSessionFactory, where it is what resets a dungeon floor the
  /// player has walked away from to explore, craft, enchant or travel.
  void Function(BoundAction? boundAction)? onBoundActionChanged;

  void bindOnFireFunction(
    FutureOr<void> Function(int, {bool offline, DateTime? at, Duration? span})
    function, {
    Enum? activityIconId,
    int Function()? activityCount,
    SkillId? actionSkill,
    BoundAction? boundAction,
    Duration? intervalOverride,
  }) {
    onBoundActionChanged?.call(boundAction);
    _actionTimingState.onFire = function;
    _actionTimingState.actionSkill = actionSkill;
    _actionTimingState.activityIconId = activityIconId;
    _actionTimingState.activityCount = activityCount;
    _actionTimingState.boundAction = boundAction;
    _actionTimingState.intervalOverride = intervalOverride;
  }

  /// Points the saved description of the running action at a new target
  /// without rebinding it: for an action that moves on to a different
  /// instance as it runs (the enchanting bench re-rolling the piece it just
  /// made), so a resume after a restart picks up where it left off. Does
  /// nothing to the loop, its progress or [onBoundActionChanged].
  void retargetBoundAction(BoundAction boundAction) {
    _actionTimingState.boundAction = boundAction;
  }

  // icon id of the currently running activity; null when idle
  Enum? get activityIconId =>
      _actionTimingState.running ? _actionTimingState.activityIconId : null;

  // live count for the activity icon badge
  int get activityCount => _actionTimingState.activityCount?.call() ?? 0;

  // true when the loop is running with [function] bound as its action
  bool isRunningAction(
    FutureOr<void> Function(int, {bool offline, DateTime? at, Duration? span})
    function,
  ) {
    return _actionTimingState.running && _actionTimingState.onFire == function;
  }

  /// True while the action loop is running (any action).
  bool get isRunning => _actionTimingState.running;

  /// What the loop is running, while it runs: the zone and entity of a
  /// fight or a craft, a dungeon floor, and so on. Null while idle, so a
  /// paused action reads as nothing being worked.
  BoundAction? get runningAction =>
      _actionTimingState.running ? _actionTimingState.boundAction : null;

  /// True only once frames are actually arriving. A save restores [isRunning]
  /// before anything has been bound to fire, so that flag alone cannot tell a
  /// live loop from one still waiting to be resumed; the ticker can.
  bool get isTicking => ticker.isActive;

  /// True while the primary button is held down and boosting the speed.
  bool get isButtonHeld => _actionTimingState.buttonHeld;

  /// Holds the loop for [duration]: it stays bound and running, but makes
  /// no progress until the hold runs out or [releaseHold] ends it.
  /// [onHoldExpired] is called when it runs out on its own.
  void hold(Duration duration) {
    _actionTimingState.holdUntil = DateTime.now().add(duration);
    notifyListeners();
  }

  /// Ends a hold early, without calling [onHoldExpired].
  void releaseHold() {
    if (_actionTimingState.holdUntil == null) return;
    _actionTimingState.holdUntil = null;
    notifyListeners();
  }

  /// Whether the loop is running but held still.
  bool get isHeld =>
      _actionTimingState.running && _actionTimingState.holdUntil != null;

  /// Called on the first frame after a hold runs out, before that frame
  /// moves the loop on. Wired to the encounter controller, whose dungeon
  /// floors are what pause.
  VoidCallback? onHoldExpired;

  /// Called after the loop settles a gap it came back from offline, once
  /// the settle's xp has landed.
  VoidCallback? onOfflineSettled;

  /// Whether the running action has nothing to act on just now, and its
  /// interval should stand still: a zone farm pool waiting on its nodes to
  /// regrow. Asked every live frame; wired to the encounter controller.
  bool Function()? isStalled;

  /// Whether this frame is swallowed by a stall: like a hold it moves
  /// nothing and is stamped as a live frame. A frame arriving after a gap
  /// is never swallowed — the gap is settled as time away, which waits on
  /// regen by itself.
  bool _stallFrame(Duration elapsed) {
    final stalled = isStalled;
    if (stalled == null || !_actionTimingState.running) return false;
    final gap =
        _actionTimingState.lastElapsed != Duration.zero &&
        DateTime.now().difference(_playerState.lastActionTime) >=
            ActionTimingService.offlineThreshold;
    if (gap || !stalled()) return false;
    _actionTimingState.lastElapsed = elapsed;
    _playerState.lastActionTime = DateTime.now();
    return true;
  }

  void start() {
    // time spent with the loop stopped is not time spent away: the player
    // was on another screen, not backgrounded mid-action. without this, the
    // first frame after a deliberate pause would pay out offline progress
    // for the whole gap.
    _playerState.lastActionTime = DateTime.now();
    _actionTimingService.start(_actionTimingState);
    ticker.start();
    notifyListeners();
  }

  void stop() {
    _actionTimingService.stop(_actionTimingState);
    ticker.stop();
    // the ticker is what feeds the multiplier back to the player, so stopping
    // mid-boost would otherwise leave the boosted stats inflated until the
    // next run
    _actionSpeedSystem.clearBoost(_playerState);
    notifyListeners();
  }

  void onPrimaryButtonPressed() {
    // set held flag
    _actionTimingService.setPrimaryButtonHeld(true, _actionTimingState);
  }

  void onPrimaryButtonReleased() {
    // reset held flag
    _actionTimingService.setPrimaryButtonHeld(false, _actionTimingState);
  }

  /// Whether this frame is swallowed by a hold. A held frame moves nothing,
  /// and is stamped as a live frame so the pause is never mistaken for time
  /// away. The frame a hold runs out on ends it and goes on as normal.
  bool _holdFrame(Duration elapsed) {
    final until = _actionTimingState.holdUntil;
    if (until == null) return false;
    if (DateTime.now().isBefore(until)) {
      _actionTimingState.lastElapsed = elapsed;
      _playerState.lastActionTime = DateTime.now();
      return true;
    }
    _actionTimingState.holdUntil = null;
    onHoldExpired?.call();
    return false;
  }

  // increase speed percent based on acceleration values
  // icriment action progress based on time elapsed and current action interval
  // if action progress is 100% fire the action
  // drain stamina and apply xp based on speed mulitplier
  void _onTick(Duration elapsed) {
    if (_holdFrame(elapsed) || _stallFrame(elapsed)) {
      notifyListeners();
      return;
    }
    // a frame that arrives long after the last one is not a frame at all -
    // it is the app coming back, and the gap behind it is settled rather
    // than run
    if (_actionSpeedSystem.frameUpdate(
      elapsed,
      _actionTimingState,
      _playerState,
    )) {
      _offlineProgressSystem.settle(_playerState, _actionTimingState);
      onOfflineSettled?.call();
    }
    notifyListeners();
  }
}

class ActionTimingSystem {
  final ActionTimingService _actionTimingService;
  final PlayerDataService _playerDataService;
  final EquipmentService _equipmentService;

  ActionTimingSystem({
    required ActionTimingService actionTimingService,
    required PlayerDataService playerDataService,
    required EquipmentService equipmentService,
  }) : _actionTimingService = actionTimingService,
       _playerDataService = playerDataService,
       _equipmentService = equipmentService;

  /// Empties the boost bar, so nothing stays boosted while idle. The
  /// strength curve still pays its idle share off an empty bar - that is
  /// the floor, not zero.
  void clearBoost(PlayerData playerState) {
    _playerDataService.setBoostFill(0.0, playerState);
  }

  /// The unboosted interval the bound action would run at right now: the
  /// speed of the item equipped to perform it, cut by the speed stat while in
  /// the fast stance.
  ///
  /// [frameUpdate] writes this into [ActionTimingData.maxInterval] every frame
  /// while the loop runs. Idle, nothing writes it, so the status bar readout
  /// asks for it directly - the stance moves it, and a stance can be switched
  /// with the loop stopped.
  Duration currentMaxInterval(ActionTimingData state, PlayerData playerState) {
    return intervalFor(
      state.actionSkill,
      playerState,
      intervalOverride: state.intervalOverride,
    );
  }

  /// Total rate multiplier against an unboosted, no-speed baseline: the cut
  /// the speed stat already makes to the interval, times the momentum boost
  /// on top. The interval is divided by each in turn, so the two multiply.
  ///
  /// Computed live rather than read off stored state, the way
  /// [currentMaxInterval] is - idle, nothing is ticking to refresh the
  /// stored values, so a stance switch would otherwise leave the banner
  /// reading whatever the last action left behind. Standing still this
  /// reads the stat's own cut instead of the flat 1.00x the momentum
  /// multiplier alone collapses to.
  double totalSpeedMultiplier(ActionTimingData state, PlayerData playerState) {
    final stats = _playerDataService.getStatTotals(playerState);
    final speedStance =
        _playerDataService.getBoostSkill(playerState) == SkillId.SPEED;
    final idle = _actionTimingService.idleSpeedMultiplier(
      stats[SkillId.SPEED] ?? 0,
      speedStance: speedStance,
      speedAffinity: speedAffinity(state.actionSkill, playerState),
    );
    return idle * _actionTimingService.getCurrentSpeedMultiplier(state);
  }

  /// How much of the fast stance's boost [actionSkill]'s action takes, off
  /// the shape of what is equipped to perform it. 1 when nothing paces it.
  double speedAffinity(SkillId? actionSkill, PlayerData playerState) =>
      _equipmentService
          .affinityFor(actionSkill, playerState.equipmentData)
          .speed;

  /// The unboosted interval an action training [actionSkill] would run at
  /// from a standing start, with whatever is equipped to perform it.
  ///
  /// Asked for by name rather than off the running action's state, so a
  /// screen that is not the one acting can show what starting *there* would
  /// cost instead of echoing the interval some other screen's action is
  /// currently running at.
  ///
  /// [intervalOverride] is an action's own base interval, for the actions no
  /// item paces. Only the running action's own callers pass it: an idle
  /// timer on another screen asks without one, so it never quotes the pace
  /// of whatever is running elsewhere.
  Duration intervalFor(
    SkillId? actionSkill,
    PlayerData playerState, {
    DateTime? at,
    Duration? intervalOverride,
  }) {
    final stats = _playerDataService.getStatTotals(playerState, at: at);
    return _actionTimingService.maxIntervalFor(
      equippedInterval:
          intervalOverride ??
          (actionSkill == null
              ? null
              : _equipmentService.actionIntervalFor(
                  actionSkill,
                  playerState.equipmentData,
                )),
      speedStance:
          _playerDataService.getBoostSkill(playerState) == SkillId.SPEED,
      speedStat: stats[SkillId.SPEED] ?? 1,
      speedAffinity: speedAffinity(actionSkill, playerState),
    );
  }

  /// [stats] and [speedStance] are passed in because the frame loop has
  /// already worked both out by the time it needs the interval.
  Duration _maxIntervalFor(
    ActionTimingData state,
    PlayerData playerState,
    Map<SkillId, int> stats,
    bool speedStance,
  ) {
    final actionSkill = state.actionSkill;
    return _actionTimingService.maxIntervalFor(
      equippedInterval:
          state.intervalOverride ??
          (actionSkill == null
              ? null
              : _equipmentService.actionIntervalFor(
                  actionSkill,
                  playerState.equipmentData,
                )),
      speedStance: speedStance,
      speedStat: stats[SkillId.SPEED] ?? 1,
      speedAffinity: speedAffinity(actionSkill, playerState),
    );
  }

  // the momentum loop, once per frame:
  // - the speed stat sets the boost ceiling
  // - holding the button accelerates toward the ceiling
  // - boosting drains stamina faster the harder the boost, and a locked
  //   boost drains exactly as a held one does
  // - the recovery stat restores stamina, but only once nothing is holding
  //   the boost up: neither a finger on the button nor the speed lock
  // - draining to empty breaks the lock, so the boost falls off rather than
  //   snapping back as soon as stamina trickles in
  ///
  /// Returns true when the frame revealed a gap rather than a frame's worth
  /// of time - the caller settles it through [OfflineProgressSystem], which
  /// is what keeps the two systems from depending on each other. Nothing
  /// else in this method has run when it returns true.
  bool frameUpdate(
    Duration elapsed,
    ActionTimingData actionTimingState,
    PlayerData playerState,
  ) {
    final dt = (actionTimingState.lastElapsed == Duration.zero)
        ? 0.0
        : (elapsed - actionTimingState.lastElapsed).inMicroseconds / 1e6;
    actionTimingState.lastElapsed = elapsed;

    // check if we have been offline
    final sinceLastAction = DateTime.now().difference(
      playerState.lastActionTime,
    );
    if (actionTimingState.running &&
        sinceLastAction >= ActionTimingService.offlineThreshold &&
        dt > 0) {
      return true;
    }
    // return if no time has passed. this sits above the stamp because the
    // first frame of a run always has a dt of zero: stamping there would
    // move lastActionTime forward before the offline check above ever gets
    // a frame it can act on, swallowing the whole gap on resume.
    if (dt <= 0) return false;
    playerState.lastActionTime = DateTime.now();

    // refresh the boost ceiling from whichever stat the stance runs on
    final stats = _playerDataService.getStatTotals(playerState);
    final boostSkill = _playerDataService.getBoostSkill(playerState);
    actionTimingState.boostingSpeed = boostSkill == SkillId.SPEED;
    actionTimingState.maxBoostMultiplier = actionTimingState.boostingSpeed
        ? _actionTimingService.maxSpeedBoostForStat(
            stats[SkillId.SPEED] ?? 1,
            speedAffinity: speedAffinity(
              actionTimingState.actionSkill,
              playerState,
            ),
          )
        : _actionTimingService.maxStrengthBoostForStat(
            stats[SkillId.STRENGTH] ?? 1,
          );

    // and the interval itself from what is equipped to swing. refreshed
    // per frame rather than at bind time, so swapping to a faster axe is
    // felt without restarting the action
    actionTimingState.maxInterval = _maxIntervalFor(
      actionTimingState,
      playerState,
      stats,
      actionTimingState.boostingSpeed,
    );

    _actionTimingService.accelerateActionBoostValue(
      dt,
      actionTimingState,
      playerState,
    );
    // icriment action progress based on time elapsed and current action interval
    _actionTimingService.udpateActionProgress(dt, actionTimingState);

    // if action progress is > 100% try and fire the action and roll over the
    // progress percentage.
    if (actionTimingState.actionProgressPercentComplete >= 1.0) {
      actionTimingState.actionProgressPercentComplete =
          actionTimingState.actionProgressPercentComplete % 1.0;
      _actionTimingService.tryFire(actionTimingState, playerState, 1);

      // a strength boost is paid for by the swing, not by the second
      if (!actionTimingState.boostingSpeed) {
        _playerDataService.changeStamina(
          -_actionTimingService.boostDrain(
            _actionTimingService.getCurrentSpeedMultiplier(actionTimingState),
            speedStance: false,
          ),
          playerState,
        );
      }
    }

    // calculate stamina drain and xp gains
    final boostMulitplier = _actionTimingService.getCurrentSpeedMultiplier(
      actionTimingState,
    );
    // the strength curve is run off the raw bar fill, not the multiplier -
    // drain below still reads the multiplier
    _playerDataService.setBoostFill(
      actionTimingState.percentOfMaxBoost,
      playerState,
    );

    // stamina flow: drain scales with how boosted you are; recovery is a
    // steady rate from the recovery stat. the net is applied clamped to
    // [0, max stamina]. only a speed boost is charged by the second - a
    // strength one paid for itself when the action fired, below.
    final drainPerSecond = actionTimingState.boostingSpeed
        ? _actionTimingService.boostDrain(
            boostMulitplier,
            speedStance: true,
            ceiling: actionTimingState.maxBoostMultiplier,
          )
        : 0.0;
    final recoveryPerSecond = _playerDataService.staminaRecoveryPerSecond(
      playerState,
    );
    final wasBelowMax =
        playerState.stamina < _playerDataService.getMaxStamina(playerState);

    // only recover if the button is not held
    if (actionTimingState.buttonHeld == false &&
        actionTimingState.boostLocked == false) {
      _playerDataService.changeStamina((recoveryPerSecond) * dt, playerState);
      if (wasBelowMax && recoveryPerSecond > 0) {
        _playerDataService.applyXp(playerState, {
          SkillId.RECOVERY: recoveryPerSecond * dt * xpRateOf(SkillId.RECOVERY),
        }, isAction: false);
      }
    } else {
      _playerDataService.changeStamina(-1 * drainPerSecond * dt, playerState);
    }
    // xp: the stance's boost skill trains while boosting, stamina trains
    // while draining, recovery trains while it has something to restore
    if (boostMulitplier > 1) {
      _playerDataService.applyXp(playerState, {
        boostSkill: boostMulitplier * dt * xpRateOf(boostSkill),
        SkillId.STAMINA: dt * xpRateOf(SkillId.STAMINA),
      }, isAction: false);
    }
    return false;
  }
}

class ActionTimingService {
  /// Stamina a speed boost burns per second, per unit of boost squared.
  ///
  /// Squared because the boost bonus grows as the root of the stat while
  /// the stamina pool grows linearly with it - so the two cancel, and how
  /// long a full bar lasts stops depending on level and starts depending on
  /// how the player built. Equal stamina and speed is about thirty seconds
  /// of full tilt at any level; twice the stamina doubles it, twice the
  /// speed halves it for a stronger boost.
  static const double speedDrainPerSecond = 33.3;

  /// Stamina a strength boost burns per action, per unit of boost squared.
  ///
  /// Per action rather than per second because that is what strength buys:
  /// a slow weapon should not cost more to boost than a fast one. Equal
  /// stamina and strength is about ten boosted actions.
  static const double strengthDrainPerAction = 25.0;

  /// EXPERIMENT, switchable: speed's ceiling went linear, which made the
  /// squared drain grow with speed squared - a full bar lasted 1333/level
  /// seconds rather than thirty. On, the fast stance's drain is squared in
  /// the bar's fill but linear in the ceiling, which puts the thirty
  /// seconds back. Off restores the plain square above.
  static const bool linearSpeedDrain = true;

  /// [speedDrainPerSecond]'s stand-in while [linearSpeedDrain] is on:
  /// a full bar drains this times the ceiling's bonus, tuned so it comes
  /// to two points per speed level - five seconds of a pool ten points a
  /// stamina level deep.
  static const double linearSpeedDrainPerSecond = 133.3;

  /// How steeply the fast stance's drain falls off as the bar eases, while
  /// [linearSpeedDrain] is on: drain goes as the bar's fill to this power.
  /// log2(120), so half a bar lasts 120 times a full one - about ten
  /// minutes against five seconds.
  static final double speedDrainFillExponent = log(120) / ln2;

  /// What a boost of [multiplier] costs, per second in the fast stance and
  /// per action in a strength one. [ceiling] is the boost's max multiplier,
  /// which the fast stance's drain reads while [linearSpeedDrain] is on.
  double boostDrain(
    double multiplier, {
    required bool speedStance,
    double? ceiling,
  }) {
    final bonus = multiplier - 1;
    if (bonus <= 0) return 0;
    if (speedStance && linearSpeedDrain && ceiling != null && ceiling > 1) {
      final span = ceiling - 1;
      final fill = (bonus / span).clamp(0.0, 1.0);
      return linearSpeedDrainPerSecond *
          span *
          pow(fill, speedDrainFillExponent).toDouble();
    }
    final rate = speedStance ? speedDrainPerSecond : strengthDrainPerAction;
    return rate * bonus * bonus;
  }

  /// How long a gap between frames has to be before it is treated as time
  /// spent away rather than a slow frame. Frames stop arriving when the app
  /// is backgrounded, so a gap this size means the loop was not running.
  static const Duration offlineThreshold = Duration(seconds: 1);

  /// How long an action takes with nothing equipped to perform it —
  /// bare-handed gathering, and everything done at a bench.
  static const Duration defaultMaxInterval = Duration(seconds: 3);

  /// The unboosted interval for an action: the speed of the item equipped
  /// to perform it, cut by the speed stat while in the fast stance.
  ///
  /// This is the ceiling the momentum boost then works down from — holding
  /// the button divides this further, so speed pays twice in the fast
  /// stance: once here and again through the boost ceiling.
  ///
  /// Divided rather than subtracted, so the interval approaches zero
  /// without arriving. That is what replaced the old hard floor, where
  /// every point of speed past 85 was worth exactly nothing.
  ///
  /// [speedAffinity] is how much of the cut the equipped weapon or tool
  /// takes: a dagger all of it, a greatsword half — see
  /// [WeaponEquipmentParameters.speedAffinity]. 1 for an action nothing
  /// equipped paces.
  Duration maxIntervalFor({
    required Duration? equippedInterval,
    required bool speedStance,
    required int speedStat,
    double speedAffinity = 1.0,
  }) {
    final base = equippedInterval ?? defaultMaxInterval;
    if (!speedStance) return base;

    final rate = 1 + speedAffinity * speedIdleBonus(speedStat);
    return Duration(microseconds: (base.inMicroseconds / rate).round());
  }

  /// The rate multiplier the speed stat is worth standing still - the same
  /// `1 + speedIdleBonus` [maxIntervalFor] divides the interval by, and
  /// only in the fast stance, matching it. Surfaced so the banner can show
  /// it: it is real speed the player has, and it lives in the interval
  /// rather than in the momentum multiplier, so nothing else reports it.
  double idleSpeedMultiplier(
    int speedStat, {
    required bool speedStance,
    double speedAffinity = 1.0,
  }) {
    if (!speedStance) return 1.0;
    return 1 + speedAffinity * speedIdleBonus(speedStat);
  }

  /// The boost ceiling granted by the speed stat, of which the equipped
  /// shape takes [speedAffinity] — see [maxIntervalFor].
  double maxSpeedBoostForStat(int speedStat, {double speedAffinity = 1.0}) {
    return 1.0 + speedAffinity * speedStatBonus(speedStat);
  }

  /// The boost ceiling granted by the strength stat.
  double maxStrengthBoostForStat(int strengthStat) {
    return 1.0 + boostStatBonus(strengthStat);
  }

  // increase or decrease boost based on if button is held or not
  // uses acceleration and deceleration values for the rate of change
  void accelerateActionBoostValue(
    double dt,
    ActionTimingData actionTimingState,
    PlayerData playerState,
  ) {
    final hasStamina = playerState.stamina > 0;

    // running out of stamina breaks the lock outright. there is nothing left
    // to hold the boost up with, so the lock is dropped rather than left
    // engaged to snap the speed back the moment stamina trickles in again.
    if (!hasStamina && actionTimingState.boostLocked) {
      setLockActionSpeed(false, actionTimingState);
    }

    // a locked speed holds steady, and comes off the lock at rest
    if (actionTimingState.boostLocked) {
      actionTimingState.boostVelocity = 0.0;
      return;
    }

    // momentum update: held, the bar climbs at the full rate. let go, the
    // climb carries on and slows, stops, then turns into the fall - so a
    // boost feels like it has weight rather than dropping the instant the
    // finger lifts.
    final state = actionTimingState;
    if (state.buttonHeld && hasStamina) {
      state.boostVelocity = state.accelPerSecond;
    } else {
      state.boostVelocity = (state.boostVelocity - state.boostCoastDrag * dt)
          .clamp(-state.decelPerSecond, state.accelPerSecond);
    }
    state.percentOfMaxBoost =
        (state.percentOfMaxBoost + state.boostVelocity * dt).clamp(0.0, 1.0);
  }

  void setLockActionSpeed(bool locked, ActionTimingData actionTimingState) {
    actionTimingState.boostLocked = locked;
  }

  void setPrimaryButtonHeld(bool held, ActionTimingData state) {
    state.buttonHeld = held;
  }

  void udpateActionProgress(double dt, ActionTimingData actionTimingState) {
    final intervalSec =
        getCurrentActionDuration(actionTimingState).inMicroseconds / 1e6;
    actionTimingState.actionProgressPercentComplete += dt / intervalSec;
  }

  double actionsPerSecond(ActionTimingData actionTimingState) {
    final intervalSec =
        getCurrentActionDuration(actionTimingState).inMicroseconds / 1e6;
    if (intervalSec == 0) return 0;
    return 1 / intervalSec;
  }

  /// Returns the current speed multiplier relative to the max interval.
  double getCurrentSpeedMultiplier(ActionTimingData actionTimingState) {
    return actionTimingState.percentOfMaxBoost *
            (actionTimingState.maxBoostMultiplier - 1) +
        1;
  }

  void stop(ActionTimingData actionTimingState) {
    actionTimingState.running = false;
    actionTimingState.actionProgressPercentComplete = 0.0;
    actionTimingState.percentOfMaxBoost = 0.0;
    actionTimingState.boostVelocity = 0.0;
    actionTimingState.buttonHeld = false;
    actionTimingState.lastElapsed = Duration.zero;
    actionTimingState.boostLocked = false;
    actionTimingState.activityIconId = null;
    actionTimingState.activityCount = null;
    actionTimingState.actionSkill = null;
    actionTimingState.boundAction = null;
    actionTimingState.holdUntil = null;
    actionTimingState.intervalOverride = null;
    actionTimingState.maxInterval = defaultMaxInterval;
  }

  void start(ActionTimingData actionTimingState) {
    if (actionTimingState.running) return;
    actionTimingState.running = true;
    actionTimingState.lastElapsed = Duration.zero;
  }

  Duration getCurrentActionDuration(ActionTimingData actionTimingState) {
    final ms = actionTimingState.boostingSpeed
        ? actionTimingState.maxInterval.inMilliseconds /
              getCurrentSpeedMultiplier(actionTimingState)
        : actionTimingState.maxInterval.inMilliseconds;

    return Duration(milliseconds: ms.round());
  }

  void tryFire(
    ActionTimingData actionTimingState,
    PlayerData playerState,
    int count,
  ) {
    if (actionTimingState.actionInFlight) return;
    actionTimingState.actionInFlight = true;
    Future.sync(() => actionTimingState.onFire(count)).whenComplete(() {
      actionTimingState.actionInFlight = false;
      playerState.lastActionTime = DateTime.now();
    });
  }

  /// Fires the bound action for one settled stretch of offline progress.
  ///
  /// Unlike [tryFire] this does not gate on [ActionTimingData.actionInFlight]:
  /// the offline path fires its boosted and unboosted stretches back to back
  /// within a single frame, and the flag is only cleared in a microtask — so
  /// the guard would swallow the second stretch outright. The flag is still
  /// raised, so the per-frame [tryFire] stays gated behind an offline batch
  /// that is still running.
  ///
  /// [PlayerData.lastActionTime] is deliberately left alone: the offline
  /// window ends when the catch-up was calculated, not whenever an async
  /// action happens to settle, so [OfflineProgressSystem.settle] owns it.
  void fireOffline(
    ActionTimingData actionTimingState,
    int count, {
    required DateTime at,
    required Duration span,
  }) {
    if (count <= 0) return;
    actionTimingState.actionInFlight = true;
    Future.sync(
      () => actionTimingState.onFire(count, offline: true, at: at, span: span),
    ).whenComplete(() => actionTimingState.actionInFlight = false);
  }
}

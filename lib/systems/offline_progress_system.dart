import 'dart:math';

import '../controllers/action_timing_controller.dart';
import '../data/offline_progress_data.dart';
import '../data/player_data.dart';
import '../data/skill_category.dart';
import '../data/skill_data.dart';
import '../data/xp_tuning.dart';
import '../services/buff_service.dart';
import '../services/offline_progress_service.dart';
import '../services/player_data_service.dart';
import '../services/skill_service.dart';
import '../services/time_stats_service.dart';
import '../data/time_stats_data.dart';
import '../data/inventory_data.dart';
import 'activity_history_system.dart';
import 'offline_report_probe.dart';
import 'potion_system.dart';

/// Settles the time the app spent backgrounded while an action was running.
///
/// The window is not paid out in one lump. It is replayed as a series of
/// segments, each one running to the next moment the game state changes:
/// a buff burning out, a locked boost running out of stamina, a level-up.
/// Inside a segment nothing that matters moves, so one batched fire of the
/// bound action is worth exactly what the loop would have done live.
///
///     while (time left && the loop is still running)
///       read the state
///       cut the segment at the next threshold
///       fire one batch of actions
///       spend the time, sweep what expired, measure the rate
///
/// Materials running out and entities running dry are not predicted: the
/// action controllers already stop the loop when their requirements fail,
/// so the loop reads that as its own stop condition. Whatever time is left
/// when it stops is idle, and recovers stamina.
class OfflineProgressSystem {
  final ActionTimingService _actionTimingService;
  final ActionTimingSystem _actionTimingSystem;
  final PlayerDataService _playerDataService;
  final SkillService _skillService;
  final BuffService _buffService;
  final OfflineProgressService _offlineProgressService;
  final PotionSystem _potionSystem;

  // the bag the settle drinks auto-drink potions out of
  final InventoryData _inventoryData;

  // the buffer offline actions report into. shared with the action
  // controllers, which record their results while it is open - which is
  // also how this loop learns what each segment actually did
  final OfflineProgressData _offlineProgressData;

  // the save's stats clock, credited with each segment the loop ran.
  // optional so a settle can be driven on its own in a test
  final TimeStatsService? _timeStatsService;
  final TimeStatsData? _timeStatsData;

  // the save's activity log, charged with each segment's time the same
  // way. optional for the same reason
  final ActivityHistorySystem? _activityHistory;

  OfflineProgressSystem({
    required ActionTimingService actionTimingService,
    required ActionTimingSystem actionTimingSystem,
    required PlayerDataService playerDataService,
    required SkillService skillService,
    required BuffService buffService,
    required OfflineProgressService offlineProgressService,
    required OfflineProgressData offlineProgressData,
    required PotionSystem potionSystem,
    required InventoryData inventoryData,
    TimeStatsService? timeStatsService,
    TimeStatsData? timeStatsData,
    ActivityHistorySystem? activityHistory,
  }) : _activityHistory = activityHistory,
       _timeStatsService = timeStatsService,
       _timeStatsData = timeStatsData,
       _actionTimingService = actionTimingService,
       _actionTimingSystem = actionTimingSystem,
       _playerDataService = playerDataService,
       _skillService = skillService,
       _buffService = buffService,
       _offlineProgressService = offlineProgressService,
       _offlineProgressData = offlineProgressData,
       _potionSystem = potionSystem,
       _inventoryData = inventoryData;

  /// Reads the game around the settle - dungeon clears, chests, roads,
  /// buffs, what was spent - by comparing a snapshot taken before it with
  /// the state after. Optional, so a settle can be driven on its own in a
  /// test; set once the session's controllers exist.
  OfflineReportProbe? probe;

  /// A settle is owed once the loop is running and frames have not arrived
  /// for longer than the offline threshold; it is in progress while the
  /// replay runs.
  ///
  /// The buff sweep stands down for both ([BuffController]), so a fire that
  /// burnt out while the app was away is still in the map when the replay
  /// reaches the segment it was burning in. The replay sweeps it itself, at
  /// the instant it actually went out.
  bool settlePending(PlayerData playerState, ActionTimingData timingState) {
    if (_offlineProgressData.processing) return true;
    if (!timingState.running) return false;
    return DateTime.now().difference(playerState.lastActionTime) >=
        ActionTimingService.offlineThreshold;
  }

  /// Hard ceiling on the segments one settle will walk. A dungeon card
  /// looping in place cuts a segment per member per lap, so a long gap at a
  /// fast pace is the first thing here that can produce five figures of
  /// them — and this runs inside a frame.
  static const int maxSegments = 50000;

  /// Consecutive segments that cost no time before the replay gives up. One
  /// is legitimate (an empty card member skipped over); a run of them means
  /// the state is not moving.
  static const int stallLimit = 8;

  /// The most of one absence a settle pays out. The replay runs the first
  /// [maxOfflineDuration] of the gap; anything past it is spent idle, so it
  /// still recovers stamina but earns nothing.
  static const Duration maxOfflineDuration = Duration(hours: 8);

  /// Replays [PlayerData.lastActionTime] → [now] segment by segment.
  ///
  /// [now] defaults to the wall clock and exists so tests can hand over a
  /// fixed instant instead of sleeping.
  void settle(
    PlayerData playerState,
    ActionTimingData timingState, {
    DateTime? now,
  }) {
    final at = now ?? DateTime.now();
    final timeAway = at.difference(playerState.lastActionTime);
    if (timeAway <= Duration.zero) return;
    final capped = timeAway > maxOfflineDuration;
    var remaining =
        (capped ? maxOfflineDuration : timeAway).inMicroseconds / 1e6;
    // past the cap the loop is treated as having stopped: idle, recovering
    final overCap = capped
        ? (timeAway - maxOfflineDuration).inMicroseconds / 1e6
        : 0.0;

    // open the buffer: everything the actions below produce is collected
    // into one report rather than passing silently into the player's data
    _offlineProgressService.begin(_offlineProgressData, timeAway);
    final report = _offlineProgressData.report;
    report.capped = capped;
    final snapshot = probe?.capture();
    report.staminaStart = playerState.stamina;

    // xp per action for each skill the action trains, measured from the
    // segment before this one. empty until the first segment has run, which
    // is why that one is a single action: a probe cheap enough to pay for
    // itself in an accurate level-up threshold for everything after it.
    var xpPerAction = <SkillId, double>{};
    var probing = true;

    // an unlocked bar is only kept up by a finger on the button, and the
    // frames stopped with nothing holding it: live it emptied within the
    // first few seconds of the gap. read as-is it would boost the
    // whole gap and never drain, since only a locked boost is charged here
    if (!timingState.boostLocked) {
      timingState.percentOfMaxBoost = 0.0;
      timingState.boostVelocity = 0.0;
    }

    // how far through its current action the loop is, as a share of one -
    // the same running fraction the frame loop keeps. it comes in from the
    // last live frame, every segment adds its time to it at that segment's
    // interval, whole actions are fired off the top, and whatever is left
    // goes back to the loop at the end. without it the part of an action
    // done before the gap is thrown away, and so is every gap's remainder
    // under one action - all of a gap too short to hold one.
    var progress = timingState.actionProgressPercentComplete.clamp(
      0.0,
      1.0 - 1e-9,
    );

    // both are backstops rather than part of the algorithm - see the
    // constants for what they are guarding against
    var segments = 0;
    var stalled = 0;

    while (remaining > 0 && timingState.running) {
      // ---- put back any auto-drink potion whose buff is not up at this
      // instant - missing when the gap began, or swept at the cut the last
      // segment ended on - so this segment's stats are read with it up. the
      // fresh buff expires a whole duration on, so it is the next cut, never
      // a zero-length one.
      _offlineProgressService.recordPotionsUsed(
        _offlineProgressData,
        _potionSystem.autoDrink(
          playerState,
          _inventoryData,
          at: playerState.lastActionTime,
        ),
      );

      // ---- read the state this segment runs at
      _refreshTiming(playerState, timingState);
      final intervalSeconds =
          _actionTimingService
              .getCurrentActionDuration(timingState)
              .inMicroseconds /
          1e6;
      if (intervalSeconds <= 0) break;

      // ---- cut the segment at the nearest threshold
      var segment = remaining;
      // the cuts that count in actions land on the action that crosses
      // them, so the share of the next one already done comes off the front
      final lead = progress * intervalSeconds;
      segment = _min(
        segment,
        _boostEndsIn(playerState, timingState, intervalSeconds, lead),
      );
      segment = _min(segment, _nextBuffExpiryIn(playerState));
      segment = _min(
        segment,
        _levelUpIn(playerState, xpPerAction, intervalSeconds, lead),
      );
      if (probing) segment = _min(segment, intervalSeconds - lead);
      if (segment <= 0) break;

      // ---- fire one batch, and remember what the report said before it so
      // the rate can be read back off it
      // A segment cut to hold exactly n actions can divide back out to a
      // hair under n in floating point — `n * interval / interval` is not
      // always n — which would silently drop the very action the cut was
      // made for. A level-up threshold is exactly that shape, so without
      // the tolerance a long gap loses one action per level it earns.
      final reached = progress + segment / intervalSeconds;
      final actions = (reached + 1e-9).floor();
      final xpBefore = Map<SkillId, double>.from(
        _offlineProgressData.report.xp,
      );
      final actionsBefore = _offlineProgressData.report.actionCount;
      // what this segment is spent on, read before the batch can hand the
      // loop to another member or stop it
      final slice = _timeStatsService?.sliceFor(playerState, timingState);
      final activity = _activityHistory?.currentKey();
      _actionTimingService.fireOffline(
        timingState,
        actions,
        at: playerState.lastActionTime,
        span: Duration(microseconds: (segment * 1e6).round()),
      );

      // ---- spend the time the segment cost. an action that stopped the
      // loop did not use the whole segment - its materials ran out, its
      // node was stripped, it was killed - and the rest of that stretch was
      // spent idle, so only the share it reported is charged. the actions a
      // batch reports are proportional to the time it consumed, which is
      // what makes this share meaningful.
      final performedThisSegment =
          _offlineProgressData.report.actionCount - actionsBefore;
      // the batch handed its loop to something else part way through - a
      // dungeon card's next member, or the card refilled for another lap.
      // it stopped there because the thing it handed to runs a different
      // entity at a different interval, so the rest of the stretch has to
      // be cut again around that, not charged to this segment.
      final handedOff = _offlineProgressService.takeEarlyStop(
        _offlineProgressData,
      );
      // the actions it did perform took the lead the segment started on
      // plus a whole interval for each after the first
      final double spanUsed;
      if ((!timingState.running || handedOff) && actions > 0) {
        final used = performedThisSegment * intervalSeconds - lead;
        spanUsed = used <= 0 ? 0 : (used < segment ? used : segment);
        // whatever was part done went with the loop, or with the member
        // it handed to
        progress = 0;
      } else {
        spanUsed = segment;
        progress = reached - actions;
        if (progress < 0) progress = 0;
      }

      _applyStamina(playerState, timingState, spanUsed, performedThisSegment);
      final stats = _timeStatsData;
      if (slice != null && stats != null) {
        _timeStatsService!.recordOfflineActive(
          stats,
          (spanUsed * 1e6).round(),
          slice,
        );
      }
      playerState.lastActionTime = playerState.lastActionTime.add(
        Duration(microseconds: (spanUsed * 1e6).round()),
      );
      if (activity != null) {
        _activityHistory!.recordActiveTime(
          (spanUsed * 1e6).round(),
          key: activity,
          at: playerState.lastActionTime,
        );
      }
      remaining -= spanUsed;

      // ---- expire what this segment outlived, at the moment it did
      _buffService.checkBuffExpriations(
        playerState.buffData,
        at: playerState.lastActionTime,
      );
      _buffService.removeExpiredZoneBuffs(
        playerState.buffData,
        at: playerState.lastActionTime,
      );

      // ---- what the batch paid per action, for the next threshold
      final performed = performedThisSegment;
      if (performed > 0) {
        // the core skills train by the second off the stamina bar, not per
        // action, so they have no per-action rate to cut a segment on
        xpPerAction = {
          for (final entry in _offlineProgressData.report.xp.entries)
            if (!kSkillsByCategory[SkillCategory.core]!.contains(entry.key))
              entry.key: (entry.value - (xpBefore[entry.key] ?? 0)) / performed,
        };
      }
      probing = false;

      // ---- backstops, after the segment has been charged so a batch that
      // fired is never left unpaid. a hand-off that cost no time moves
      // nothing, so a run of them is a stall rather than progress: the
      // replay gives up and pays the rest of the gap out idle below,
      // instead of spinning inside a frame.
      if (spanUsed <= 0) {
        if (++stalled > stallLimit) break;
      } else {
        stalled = 0;
      }
      if (++segments > maxSegments) break;
    }

    // the loop stopped short of the gap - materials ran out, a node was
    // stripped - and the player did not die: the report says when
    if (!timingState.running && remaining > 0 && !report.died) {
      report.stoppedAfter =
          timeAway -
          Duration(microseconds: ((remaining + overCap) * 1e6).round());
    }

    // the loop stopped short: the action's requirements failed and the
    // player spent the rest of the window idle, recovering
    if (remaining + overCap > 0) {
      report.restingSeconds += remaining + overCap;
      // the loop stopped, so the rest of the gap is idle at whatever the
      // player's stats are by its end
      _recover(playerState, remaining + overCap);
    }

    playerState.lastActionTime = at;

    // the action the gap ended part way through carries on where it got to,
    // the way it would have had the frames kept coming. a loop that stopped
    // has already been reset to nothing
    if (timingState.running) {
      timingState.actionProgressPercentComplete = progress;
    }

    // where in the gap the fight ended, for the report to tell the player
    if (_offlineProgressData.report.died) {
      _offlineProgressService.recordDeathTime(
        _offlineProgressData,
        timeAway -
            Duration(microseconds: ((remaining + overCap) * 1e6).round()),
      );
    }

    report.staminaEnd = playerState.stamina;
    report.staminaMax = _playerDataService.getMaxStamina(playerState);
    if (snapshot != null) probe!.fill(snapshot, report);

    // closes the buffer and promotes the report for the ui. safe here
    // because every bound action runs synchronously: fireOffline wraps the
    // call in a Future.sync, so an action that ever went async would settle
    // after this and report nothing.
    _offlineProgressService.finish(_offlineProgressData);
  }

  /// The two things a segment's pace is read from, refreshed the same way
  /// [ActionTimingSystem.frameUpdate] refreshes them every frame. This is
  /// what a level-up buys: a faster interval for every segment after it.
  void _refreshTiming(PlayerData playerState, ActionTimingData timingState) {
    // running out of stamina breaks the lock outright, the same rule
    // [ActionTimingService.accelerateActionBoostValue] applies live. without
    // it a settle that starts on an empty locked boost would cut a segment
    // of zero and end there, leaving the rest of the gap unsettled.
    if (timingState.boostLocked && playerState.stamina <= 0) {
      if (_offlineProgressData.report.boostSkill != null) {
        _offlineProgressData.report.staminaEmptied = true;
      }
      _actionTimingService.setLockActionSpeed(false, timingState);
      timingState.percentOfMaxBoost = 0.0;
      timingState.boostVelocity = 0.0;
    }

    // every read is taken at the segment's own instant: a fire or potion
    // that was up for this stretch of the gap lends its stats to it, even
    // though it burnt out hours before the settle ran
    final at = playerState.lastActionTime;
    final stats = _playerDataService.getStatTotals(playerState, at: at);
    final boostSkill = _playerDataService.getBoostSkill(playerState);
    timingState.boostingSpeed = boostSkill == SkillId.SPEED;
    timingState.maxBoostMultiplier = timingState.boostingSpeed
        ? _actionTimingService.maxSpeedBoostForStat(
            stats[SkillId.SPEED] ?? 1,
            // the same share of it the live frame gives what is equipped
            speedAffinity: _actionTimingSystem.speedAffinity(
              timingState.actionSkill,
              playerState,
            ),
          )
        : _actionTimingService.maxStrengthBoostForStat(
            stats[SkillId.STRENGTH] ?? 1,
          );
    timingState.maxInterval = _actionTimingSystem.intervalFor(
      timingState.actionSkill,
      playerState,
      at: at,
    );

    // the stats a strength stance scales are read off this, and nothing
    // else in a settle sets it - left alone it would carry whatever the
    // last live frame happened to leave behind, possibly from another
    // stance entirely
    _playerDataService.setBoostFill(timingState.percentOfMaxBoost, playerState);
  }

  /// How long a locked boost can hold out, or null when nothing is burning
  /// stamina. A boost that costs nothing never runs out.
  ///
  /// A speed boost burns by the second, so the answer is a division; a
  /// strength one burns by the action, so its stamina buys a number of
  /// actions which [intervalSeconds] turns back into time - less the [lead]
  /// the next of them already has.
  double? _boostEndsIn(
    PlayerData playerState,
    ActionTimingData timingState,
    double intervalSeconds,
    double lead,
  ) {
    if (!timingState.boostLocked) return null;
    final drain = _actionTimingService.boostDrain(
      _actionTimingService.getCurrentSpeedMultiplier(timingState),
      speedStance: timingState.boostingSpeed,
      ceiling: timingState.maxBoostMultiplier,
    );
    if (drain <= 0) return null;
    if (timingState.boostingSpeed) return playerState.stamina / drain;
    if (intervalSeconds <= 0) return null;
    // a strength boost is charged by the action, so the window has to hold a
    // whole number of them. rounded up rather than down: live, the last
    // action fires on whatever stamina is left, clamps the pool to zero and
    // breaks the lock on the next frame. rounding down instead would leave a
    // residue too small to fund an action, cutting every later segment short
    // of one - and a segment that fires nothing spends nothing, so the
    // residue would never clear and the rest of the gap would settle at zero
    // actions.
    return (playerState.stamina / drain).ceil() * intervalSeconds - lead;
  }

  /// How long until the next buff runs out — a fire going cold is what stops
  /// a cooking loop, and every other buff moves the stats the action rolls
  /// against.
  double? _nextBuffExpiryIn(PlayerData playerState) {
    final next = _buffService.nextExpiration(
      playerState.buffData,
      playerState.currentZoneId,
      after: playerState.lastActionTime,
    );
    if (next == null) return null;
    return next.difference(playerState.lastActionTime).inMicroseconds / 1e6;
  }

  /// How long until the measured xp rate levels a skill up, the next action
  /// being [lead] of the way there already. Null until a segment has been
  /// measured, and for a rate that never gets there.
  double? _levelUpIn(
    PlayerData playerState,
    Map<SkillId, double> xpPerAction,
    double intervalSeconds,
    double lead,
  ) {
    double? soonest;
    for (final entry in xpPerAction.entries) {
      if (entry.value <= 0) continue;
      final skill = playerState.skillData[entry.key];
      if (skill == null) continue;
      final xpToGo = _skillService.xpToLevelUp(skill);
      if (xpToGo <= 0) continue;
      final seconds = (xpToGo / entry.value).ceil() * intervalSeconds - lead;
      if (soonest == null || seconds < soonest) soonest = seconds;
    }
    return soonest;
  }

  /// [seconds] idle, recovering stamina. Recovery trains on what was
  /// actually restored, so a bar that fills part way stops paying, the way
  /// the live frame stops once it is full. Paid a recovery level at a time:
  /// each one it earns refills the rest of the stretch faster, as it would
  /// have live.
  void _recover(PlayerData playerState, double seconds, {DateTime? at}) {
    final recovery = playerState.skillData[SkillId.RECOVERY];
    var left = seconds;
    while (left > 0) {
      final rate = _playerDataService.staminaRecoveryPerSecond(
        playerState,
        at: at,
      );
      final room =
          _playerDataService.getMaxStamina(playerState, at: at) -
          playerState.stamina;
      if (rate <= 0 || room <= 0) {
        // still settles a bar left over a max that has since dropped - a
        // stamina potion that ran out under it
        _playerDataService.changeStamina(0, playerState, at: at);
        return;
      }
      // xp is the stamina restored at the skill's rate, so a level is that
      // much refilling away
      final toLevel = recovery == null
          ? 0.0
          : _skillService.xpToLevelUp(recovery) / xpRateOf(SkillId.RECOVERY);
      var restore = min(rate * left, room);
      if (toLevel > 0 && toLevel < restore) restore = toLevel;
      _playerDataService.changeStamina(restore, playerState, at: at);
      _awardXp(playerState, {SkillId.RECOVERY: restore});
      left -= restore / rate;
    }
  }

  /// Xp the replay pays itself rather than through a bound action, each at
  /// its skill's rate: onto the player, and into the report so the summary
  /// shows it.
  void _awardXp(PlayerData playerState, Map<SkillId, double> xp) {
    final paid = _playerDataService.applyXp(playerState, {
      for (final e in xp.entries) e.key: e.value * xpRateOf(e.key),
    }, isAction: false);
    _offlineProgressService.recordXp(_offlineProgressData, paid);
  }

  /// The stamina one segment moves, on the same rules the frame loop runs
  /// on: a held boost drains, anything else recovers. A speed boost is
  /// charged for [seconds], a strength one for the [actions] fired in them.
  /// Draining to empty breaks the lock, so later segments run unboosted.
  void _applyStamina(
    PlayerData playerState,
    ActionTimingData timingState,
    double seconds,
    int actions,
  ) {
    final at = playerState.lastActionTime;
    final report = _offlineProgressData.report;
    if (!timingState.boostLocked) {
      report.normalSeconds += seconds;
      _recover(playerState, seconds, at: at);
      return;
    }

    // the stance's skill and stamina train for every second boosted, as
    // they do live
    final multiplier = _actionTimingService.getCurrentSpeedMultiplier(
      timingState,
    );
    if (multiplier > 1) {
      report.boostedSeconds += seconds;
      report.boostSkill = _playerDataService.getBoostSkill(playerState);
      if (multiplier > report.boostMultiplier) {
        report.boostMultiplier = multiplier;
      }
    } else {
      report.normalSeconds += seconds;
    }
    if (multiplier > 1 && seconds > 0) {
      _awardXp(playerState, {
        _playerDataService.getBoostSkill(playerState): multiplier * seconds,
        SkillId.STAMINA: seconds,
      });
    }

    // a speed boost is charged for the stretch, a strength one for the
    // actions fired in it
    final drain = _actionTimingService.boostDrain(
      multiplier,
      speedStance: timingState.boostingSpeed,
      ceiling: timingState.maxBoostMultiplier,
    );
    final spent = timingState.boostingSpeed ? drain * seconds : drain * actions;
    _playerDataService.changeStamina(-spent, playerState, at: at);

    // spent once it cannot fund another microsecond. the exact-zero case is
    // not reachable by arithmetic - draining a boost window computed from
    // the stamina it costs leaves a float's worth behind either way - and a
    // residue that small would otherwise cut segments too short to hold a
    // single action, over and over.
    if (playerState.stamina < drain * 1e-6) {
      _playerDataService.changeStamina(
        -playerState.stamina,
        playerState,
        at: at,
      );
      report.staminaEmptied = true;
      _actionTimingService.setLockActionSpeed(false, timingState);
      timingState.percentOfMaxBoost = 0.0;
      timingState.boostVelocity = 0.0;
    }
  }

  double _min(double value, double? threshold) {
    if (threshold == null) return value;
    return threshold < value ? threshold : value;
  }
}

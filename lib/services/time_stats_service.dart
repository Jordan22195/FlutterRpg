import '../catalogs/zones/zones.dart';
import '../controllers/action_timing_controller.dart';
import '../data/bound_action.dart';
import '../data/player_data.dart';
import '../data/skill_data.dart';
import '../data/time_stats_data.dart';

/// What an active stretch of time was spent on.
class ActiveTimeSlice {
  final BoundActionKind? activity;
  final Stance stance;
  final SkillId? skill;
  final bool boosting;

  const ActiveTimeSlice({
    required this.activity,
    required this.stance,
    required this.skill,
    required this.boosting,
  });
}

/// The bookkeeping on [TimeStatsData]: adding time to the right clocks.
/// Nothing here reads the wall clock; callers hand over the spans.
class TimeStatsService {
  /// What the loop is spending its time on right now, or null with nothing
  /// running.
  ActiveTimeSlice? sliceFor(PlayerData player, ActionTimingData timing) {
    if (!timing.running) return null;
    return ActiveTimeSlice(
      activity: timing.boundAction?.kind,
      stance: player.stance,
      skill: timing.actionSkill,
      boosting: timing.buttonHeld || timing.boostLocked,
    );
  }

  /// [micros] of the app open in [zone], active under [slice] or idle
  /// without one.
  void recordOnline(
    TimeStatsData data,
    int micros,
    ActiveTimeSlice? slice, {
    required ZoneId zone,
  }) {
    if (micros <= 0) return;
    _addZone(data, zone, micros);
    if (slice == null) {
      data.onlineIdleMicros += micros;
    } else {
      data.onlineActiveMicros += micros;
      _recordActive(data, micros, slice);
    }
    data.currentSessionMicros += micros;
    if (data.currentSessionMicros > data.longestSessionMicros) {
      data.longestSessionMicros = data.currentSessionMicros;
    }
  }

  /// A whole stretch away, spent where the player was standing when they
  /// left. How much of it was active is the offline settle's to say, through
  /// [recordOfflineActive].
  void recordAway(TimeStatsData data, int micros, {required ZoneId zone}) {
    if (micros <= 0) return;
    _addZone(data, zone, micros);
    data.offlineTotalMicros += micros;
    if (micros > data.longestAwayMicros) data.longestAwayMicros = micros;
  }

  /// [micros] of time away that the offline settle paid out under [slice].
  void recordOfflineActive(
    TimeStatsData data,
    int micros,
    ActiveTimeSlice slice,
  ) {
    if (micros <= 0) return;
    data.offlineActiveMicros += micros;
    _recordActive(data, micros, slice);
  }

  /// The app has come to the foreground: a new session starts.
  void beginSession(TimeStatsData data) {
    data.sessionCount++;
    data.currentSessionMicros = 0;
  }

  void _recordActive(TimeStatsData data, int micros, ActiveTimeSlice slice) {
    final activity = slice.activity;
    if (activity != null) _add(data.byActivity, activity, micros);
    _add(data.byStance, slice.stance, micros);
    final skill = slice.skill;
    if (skill != null) _add(data.bySkill, skill, micros);
    if (slice.boosting) data.boostingMicros += micros;
  }

  // zone time is every moment spent there, active or not, open or shut -
  // so it is charged with the clocks rather than with the active breakdowns
  void _addZone(TimeStatsData data, ZoneId zone, int micros) {
    if (zone != ZoneId.NULL) _add(data.byZone, zone, micros);
  }

  static void _add<E>(Map<E, int> map, E key, int micros) {
    map[key] = (map[key] ?? 0) + micros;
  }
}

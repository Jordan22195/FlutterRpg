import '../catalogs/zones/zones.dart';
import 'bound_action.dart';
import 'player_data.dart';
import 'skill_data.dart';

/// Where a save's time went. Every figure is wall-clock time, in
/// microseconds.
///
/// Four clocks cover the whole life of the save between them:
///
///  - online active: the app open with an action running
///  - online idle: the app open with nothing running
///  - offline active: the app shut or backgrounded with an action still
///    paid out by the offline settle
///  - offline idle: the rest of the time away
///
/// Offline time is kept as a total plus the active share the settle
/// credits, and idle is the difference. The away gap and the settle that
/// pays for it are noticed by different things (the stats clock and the
/// first frame back) in no fixed order, so neither has to wait on the other.
///
/// The breakdowns by activity, stance and skill count active time only,
/// online and offline together. Zone time counts every moment spent there,
/// active or idle, open or shut, so the zones add up to the save's age.
class TimeStatsData {
  /// When this save began keeping time. A save from before time stats
  /// starts its clock the first time it loads, as a new save would.
  DateTime startedAt;

  /// The last instant the stats clock accounted up to. Saved, so a relaunch
  /// knows how long the app was shut.
  DateTime lastAccountedAt;

  int onlineActiveMicros = 0;
  int onlineIdleMicros = 0;
  int offlineTotalMicros = 0;
  int offlineActiveMicros = 0;

  /// Active time with the boost bar held up, by a finger or the lock.
  int boostingMicros = 0;

  /// Times the app has been opened or come back to the foreground.
  int sessionCount = 0;

  /// The current stretch in the foreground, and the longest one so far.
  int currentSessionMicros = 0;
  int longestSessionMicros = 0;

  /// The longest single stretch away.
  int longestAwayMicros = 0;

  Map<BoundActionKind, int> byActivity = {};
  Map<Stance, int> byStance = {};
  Map<SkillId, int> bySkill = {};
  Map<ZoneId, int> byZone = {};

  TimeStatsData({required this.startedAt, DateTime? lastAccountedAt})
    : lastAccountedAt = lastAccountedAt ?? startedAt;

  /// A clock starting now, for a new save or one from before time stats.
  factory TimeStatsData.fresh([DateTime? now]) =>
      TimeStatsData(startedAt: now ?? DateTime.now());

  Duration get onlineActive => Duration(microseconds: onlineActiveMicros);
  Duration get onlineIdle => Duration(microseconds: onlineIdleMicros);
  Duration get online => onlineActive + onlineIdle;
  Duration get offlineTotal => Duration(microseconds: offlineTotalMicros);

  /// Clamped to the time away: a settle can only credit what the gap held,
  /// but the two are measured off different clocks.
  Duration get offlineActive =>
      Duration(microseconds: offlineActiveMicros.clamp(0, offlineTotalMicros));
  Duration get offlineIdle => offlineTotal - offlineActive;
  Duration get totalActive => onlineActive + offlineActive;

  /// Every moment with nothing running, open or shut.
  Duration get totalIdle => onlineIdle + offlineIdle;
  Duration get boosting => Duration(microseconds: boostingMicros);
  Duration get longestSession => Duration(microseconds: longestSessionMicros);
  Duration get longestAway => Duration(microseconds: longestAwayMicros);
  Duration get currentSession => Duration(microseconds: currentSessionMicros);

  /// Time in the app per session. Zero before the first one opens.
  Duration get averageSession => sessionCount <= 0
      ? Duration.zero
      : Duration(microseconds: online.inMicroseconds ~/ sessionCount);

  /// The share of active time spent boosting, 0..1.
  double get boostingShare => totalActive.inMicroseconds <= 0
      ? 0
      : boostingMicros / totalActive.inMicroseconds;

  Map<String, dynamic> toJson() => {
    'startedAt': startedAt.toIso8601String(),
    'lastAccountedAt': lastAccountedAt.toIso8601String(),
    'onlineActive': onlineActiveMicros,
    'onlineIdle': onlineIdleMicros,
    'offlineTotal': offlineTotalMicros,
    'offlineActive': offlineActiveMicros,
    'boosting': boostingMicros,
    'sessionCount': sessionCount,
    'currentSession': currentSessionMicros,
    'longestSession': longestSessionMicros,
    'longestAway': longestAwayMicros,
    'byActivity': _mapToJson(byActivity),
    'byStance': _mapToJson(byStance),
    'bySkill': _mapToJson(bySkill),
    'byZone': _mapToJson(byZone),
  };

  /// Null when [json] is not a usable time stats block, so the caller
  /// starts a fresh clock rather than failing the load.
  static TimeStatsData? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final started = _date(json['startedAt']);
    if (started == null) return null;
    return TimeStatsData(
        startedAt: started,
        lastAccountedAt: _date(json['lastAccountedAt']) ?? started,
      )
      ..onlineActiveMicros = _int(json['onlineActive'])
      ..onlineIdleMicros = _int(json['onlineIdle'])
      ..offlineTotalMicros = _int(json['offlineTotal'])
      ..offlineActiveMicros = _int(json['offlineActive'])
      ..boostingMicros = _int(json['boosting'])
      ..sessionCount = _int(json['sessionCount'])
      ..currentSessionMicros = _int(json['currentSession'])
      ..longestSessionMicros = _int(json['longestSession'])
      ..longestAwayMicros = _int(json['longestAway'])
      ..byActivity = _mapFromJson(json['byActivity'], BoundActionKind.values)
      ..byStance = _mapFromJson(json['byStance'], Stance.values)
      ..bySkill = _mapFromJson(json['bySkill'], SkillId.values)
      ..byZone = _mapFromJson(json['byZone'], ZoneId.values);
  }

  static Map<String, int> _mapToJson<E extends Enum>(Map<E, int> map) => {
    for (final e in map.entries) e.key.name: e.value,
  };

  // an id the catalog has since retired is dropped, as everywhere else
  static Map<E, int> _mapFromJson<E extends Enum>(Object? raw, List<E> ids) {
    if (raw is! Map) return {};
    final byName = ids.asNameMap();
    final out = <E, int>{};
    for (final entry in raw.entries) {
      final id = byName[entry.key];
      final value = entry.value;
      if (id != null && value is num) out[id] = value.toInt();
    }
    return out;
  }

  static int _int(Object? raw, {int fallback = 0}) =>
      raw is num ? raw.toInt() : fallback;

  static DateTime? _date(Object? raw) =>
      raw is String ? DateTime.tryParse(raw) : null;
}

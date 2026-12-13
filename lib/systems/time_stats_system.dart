import '../controllers/action_timing_controller.dart';
import '../data/player_data.dart';
import '../data/time_stats_data.dart';
import '../services/time_stats_service.dart';
import 'activity_history_system.dart';

/// The save's stats clock. Called about once a second while the app is in
/// the foreground; each call charges the time since the last one to
/// whatever the loop was doing.
///
/// A gap much longer than the clock's own period means the app was not
/// running - suspended, or shut and relaunched - and is charged as time
/// away rather than as online time. The lifecycle hooks say the same thing
/// directly where the platform reports it.
class TimeStatsSystem {
  final TimeStatsService _service;
  final TimeStatsData _data;
  final PlayerData _player;
  final ActionTimingData _timing;

  // charged with the same active time, so each log entry knows how long
  // its action ran. optional so the clock can be driven on its own in a test
  final ActivityHistorySystem? _activityHistory;

  bool _away = false;

  TimeStatsSystem({
    required TimeStatsService service,
    required TimeStatsData data,
    required PlayerData player,
    required ActionTimingData timing,
    ActivityHistorySystem? activityHistory,
  }) : _activityHistory = activityHistory,
       _service = service,
       _data = data,
       _player = player,
       _timing = timing;

  /// A gap between two ticks longer than this was spent away.
  static const Duration awayThreshold = Duration(seconds: 10);

  TimeStatsData get data => _data;

  /// The session opening: whatever passed since the save last accounted -
  /// the time the app was shut - is time away.
  void open({DateTime? now}) {
    final at = now ?? DateTime.now();
    _service.recordAway(_data, _micros(at), zone: _player.currentZoneId);
    _data.lastAccountedAt = at;
    _service.beginSession(_data);
    _away = false;
  }

  /// Charges the time since the last call. Does nothing while away.
  void account({DateTime? now}) {
    if (_away) return;
    final at = now ?? DateTime.now();
    final micros = _micros(at);
    if (micros <= 0) {
      _data.lastAccountedAt = at;
      return;
    }
    if (micros > awayThreshold.inMicroseconds) {
      // the ticks stopped without a pause being reported: the app was
      // suspended, and comes back as a new session
      open(now: at);
      return;
    }
    final slice = _service.sliceFor(_player, _timing);
    _service.recordOnline(_data, micros, slice, zone: _player.currentZoneId);
    if (slice != null) _activityHistory?.recordActiveTime(micros, at: at);
    _data.lastAccountedAt = at;
  }

  /// The app left the foreground. Online time is charged up to now; the
  /// clock then stands still until [resume].
  void pause({DateTime? now}) {
    if (_away) return;
    account(now: now);
    _away = true;
  }

  /// The app is back: the stretch since [pause] is time away.
  void resume({DateTime? now}) {
    if (!_away) return;
    open(now: now);
  }

  int _micros(DateTime at) =>
      at.difference(_data.lastAccountedAt).inMicroseconds;
}

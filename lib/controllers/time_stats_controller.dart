import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/time_stats_data.dart';
import '../systems/time_stats_system.dart';

/// Runs the save's stats clock and hands its figures to the settings
/// screen.
class TimeStatsController extends ChangeNotifier {
  final TimeStatsSystem _system;
  Timer? _timer;

  /// The clock's period. The figures are accurate to the tick, and the
  /// settings screen redraws on each one.
  static const Duration tickPeriod = Duration(seconds: 1);

  TimeStatsController({required TimeStatsSystem system}) : _system = system;

  TimeStatsData get stats => _system.data;

  /// Opens the session and starts the clock. The time since the save last
  /// accounted is charged as time away.
  void start() {
    _system.open();
    _timer?.cancel();
    _timer = Timer.periodic(tickPeriod, (_) => tick());
  }

  /// Charges the time since the last tick. Also called right before a save
  /// is written, so the save carries up-to-the-moment figures.
  void tick() {
    _system.account();
    notifyListeners();
  }

  void onPaused() => _system.pause();

  void onResumed() {
    _system.resume();
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

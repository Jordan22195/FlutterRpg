import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../catalogs/zones/zones.dart';
import '../controllers/time_stats_controller.dart';
import '../data/bound_action.dart';
import '../data/player_data.dart';

/// "3d 4h", "2h 05m", "4m 10s", "12s".
String formatPlayTime(Duration d) {
  if (d.isNegative) d = Duration.zero;
  final days = d.inDays;
  final hours = d.inHours % 24;
  final minutes = d.inMinutes % 60;
  final seconds = d.inSeconds % 60;
  if (days > 0) return '${days}d ${hours}h';
  if (d.inHours > 0) return '${hours}h ${minutes.toString().padLeft(2, '0')}m';
  if (d.inMinutes > 0) return '${minutes}m ${seconds}s';
  return '${seconds}s';
}

String activityLabel(BoundActionKind kind) {
  switch (kind) {
    case BoundActionKind.EXPLORE:
      return 'Exploring';
    case BoundActionKind.ENCOUNTER:
      return 'Encounters';
    case BoundActionKind.CRAFT:
      return 'Crafting';
    case BoundActionKind.ENCHANT:
      return 'Enchanting';
    case BoundActionKind.DUNGEON_SLOT:
      return 'Dungeons';
    case BoundActionKind.TRAVEL:
      return 'Travelling';
  }
}

String _skillLabel(Enum skill) {
  final raw = skill.name;
  return raw[0].toUpperCase() + raw.substring(1).toLowerCase();
}

String _dateLabel(DateTime at) {
  final local = at.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)}';
}

/// The settings screen's Time played section. Watches the stats clock on
/// its own, so its once-a-second redraw stays inside it.
class TimeStatsSection extends StatelessWidget {
  const TimeStatsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final stats = context.watch<TimeStatsController>().stats;
    final sinceStart = DateTime.now().difference(stats.startedAt);

    return Column(
      key: const ValueKey('settings-time-stats'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _row(
          'time-started',
          'Save started',
          '${_dateLabel(stats.startedAt)} · ${formatPlayTime(sinceStart)} ago',
        ),
        _row('time-active', 'Total active', formatPlayTime(stats.totalActive)),
        _row(
          'time-online-active',
          'Active online',
          formatPlayTime(stats.onlineActive),
        ),
        _row(
          'time-offline-active',
          'Active offline',
          formatPlayTime(stats.offlineActive),
        ),
        _row('time-idle', 'Total idle', formatPlayTime(stats.totalIdle)),
        _row(
          'time-online-idle',
          'Idle with the app open',
          formatPlayTime(stats.onlineIdle),
        ),
        _row(
          'time-offline-idle',
          'Idle while away',
          formatPlayTime(stats.offlineIdle),
        ),
        _row('time-online', 'Time in the app', formatPlayTime(stats.online)),
        _row(
          'time-boosting',
          'Boosting',
          '${formatPlayTime(stats.boosting)} · '
              '${(stats.boostingShare * 100).round()}% of active',
        ),
        _row(
          'time-current-session',
          'This session',
          formatPlayTime(stats.currentSession),
        ),
        _row('time-sessions', 'Sessions', '${stats.sessionCount}'),
        _row(
          'time-average-session',
          'Average session',
          formatPlayTime(stats.averageSession),
        ),
        _row(
          'time-longest-session',
          'Longest session',
          formatPlayTime(stats.longestSession),
        ),
        _row(
          'time-longest-away',
          'Longest time away',
          formatPlayTime(stats.longestAway),
        ),
        _breakdown(
          'activity',
          'By activity',
          stats.byActivity,
          (k) => activityLabel(k),
        ),
        _breakdown('stance', 'By stance', stats.byStance, stanceLabel),
        _breakdown('skill', 'By skill', stats.bySkill, _skillLabel),
        _breakdown(
          'zone',
          'By zone',
          stats.byZone,
          (ZoneId z) => z.definition.name,
        ),
      ],
    );
  }

  Widget _row(String key, String label, String value) {
    return ListTile(
      key: ValueKey('settings-$key'),
      dense: true,
      title: Text(label),
      trailing: Text(value),
    );
  }

  Widget _breakdown<E extends Enum>(
    String key,
    String title,
    Map<E, int> micros,
    String Function(E) label,
  ) {
    final entries = micros.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return ExpansionTile(
      key: ValueKey('settings-time-by-$key'),
      title: Text(title),
      subtitle: entries.isEmpty ? const Text('Nothing yet') : null,
      dense: true,
      children: [
        for (final e in entries)
          ListTile(
            key: ValueKey('settings-time-$key-${e.key.name}'),
            dense: true,
            contentPadding: const EdgeInsets.only(left: 32, right: 16),
            title: Text(label(e.key)),
            trailing: Text(formatPlayTime(Duration(microseconds: e.value))),
          ),
      ],
    );
  }
}

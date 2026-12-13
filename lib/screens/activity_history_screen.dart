import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/activity_history_controller.dart';
import '../data/activity_history_data.dart';
import '../widgets/item_stack_tile.dart';

/// The save's activity log, newest first: one card per run of an action,
/// saying what it was, where, for how long and what it came to. Tapping a
/// card opens what it gained, defeated, found and used.
class ActivityHistoryScreen extends StatelessWidget {
  const ActivityHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final history = context.watch<ActivityHistoryController>();
    final entries = history.entries;

    return Scaffold(
      appBar: AppBar(title: const Text('Activity history')),
      body: entries.isEmpty
          ? const Center(
              key: ValueKey('activity-history-empty'),
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Nothing yet. Start an action and it is logged here.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView.builder(
              key: const ValueKey('activity-history-list'),
              padding: const EdgeInsets.all(12),
              itemCount: entries.length,
              itemBuilder: (_, i) => _EntryCard(
                key: ValueKey('activity-entry-$i'),
                entry: entries[i],
                headline: history.headline(entries[i]),
                summary: history.summary(entries[i]),
              ),
            ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({
    super.key,
    required this.entry,
    required this.headline,
    required this.summary,
  });

  final ActivityLogEntry entry;
  final String headline;
  final String summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
    );
    final time = [
      formatActivityDuration(entry.activeTime),
      if (entry.offlineMicros > 0)
        '${formatActivityDuration(entry.offlineTime)} away',
      if (entry.actionCount > 0) '${entry.actionCount} actions',
      _when(entry.startedAt),
    ].join(' · ');

    final xp = entry.xp.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final hasDetail =
        entry.items.isNotEmpty ||
        entry.entitiesDefeated.isNotEmpty ||
        entry.entitiesFound.isNotEmpty ||
        entry.potionsUsed.isNotEmpty ||
        entry.foodEaten.isNotEmpty ||
        entry.deaths > 0 ||
        xp.isNotEmpty;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ExpansionTile(
        enabled: hasDetail,
        showTrailingIcon: hasDetail,
        title: Text(headline),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(time, style: muted),
            if (summary.isNotEmpty) Text(summary),
          ],
        ),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        children: [
          if (entry.items.isNotEmpty) _counts(context, 'Gained', entry.items),
          if (entry.entitiesDefeated.isNotEmpty)
            _counts(context, 'Defeated', entry.entitiesDefeated),
          if (entry.entitiesFound.isNotEmpty)
            _counts(context, 'Discovered', entry.entitiesFound),
          if (entry.potionsUsed.isNotEmpty)
            _counts(context, 'Used', entry.potionsUsed),
          if (entry.foodEaten.isNotEmpty)
            _counts(context, 'Ate', entry.foodEaten),
          if (entry.deaths > 0)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                entry.killedBy == null
                    ? 'Died ${entry.deaths}×'
                    : 'Died ${entry.deaths}×, last to a '
                          '${entry.killedBy!.definition.name}',
              ),
            ),
          if (xp.isNotEmpty) ...[
            _label(context, 'Experience'),
            for (final e in xp)
              Text('${_skillName(e.key.name)}  +${e.value.floor()} xp'),
          ],
        ],
      ),
    );
  }

  Widget _label(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 4),
    child: Text(
      text.toUpperCase(),
      style: Theme.of(context).textTheme.labelSmall,
    ),
  );

  Widget _counts<T extends Enum>(
    BuildContext context,
    String title,
    Map<T, int> counts,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(context, title),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final e in counts.entries)
              ItemStackTile<T>(
                size: 40,
                id: e.key,
                count: e.value,
                showInfoDialogOnTap: false,
                alwaysShowCount: true,
              ),
          ],
        ),
      ],
    );
  }

  static String _skillName(String raw) =>
      raw.isEmpty ? raw : raw[0] + raw.substring(1).toLowerCase();

  static String _when(DateTime at) {
    final ago = DateTime.now().difference(at);
    if (ago.inMinutes < 1) return 'just now';
    if (ago.inHours < 1) return '${ago.inMinutes}m ago';
    if (ago.inDays < 1) return '${ago.inHours}h ago';
    return '${ago.inDays}d ago';
  }
}

/// "2h 5m" / "12m" / "45s".
String formatActivityDuration(Duration d) {
  if (d.inHours > 0) {
    final minutes = d.inMinutes % 60;
    return minutes == 0 ? '${d.inHours}h' : '${d.inHours}h ${minutes}m';
  }
  if (d.inMinutes > 0) return '${d.inMinutes}m';
  return '${d.inSeconds}s';
}

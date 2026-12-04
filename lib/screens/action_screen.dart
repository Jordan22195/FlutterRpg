import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../catalogs/entities/entities.dart';
import '../catalogs/zones/zones.dart';
import '../controllers/action_timing_controller.dart';
import '../controllers/dungeon_controller.dart';
import '../data/skill_data.dart';
import '../theme/hearth_text.dart';
import '../theme/hearth_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/icon_renderer.dart';
import '../widgets/list_row.dart';
import '../widgets/progress_bars.dart';

/// The Action tab's own screen, under whatever is being done.
///
/// The tab shows the running activity's screen; this is what is left when
/// it is backed out of, or when nothing runs: what is running now, if
/// anything, and the entity screens opened lately, to go back to.
class ActionScreen extends StatelessWidget {
  const ActionScreen({
    super.key,
    required this.recents,
    required this.onOpenRunning,
    required this.onOpenMap,
    required this.onOpenRecent,
  });

  /// The entity screens opened lately, newest first.
  final List<({ZoneId zone, EntityId entity})> recents;

  /// Puts the running activity's screen back on top.
  final VoidCallback onOpenRunning;

  /// Switches to the Map tab to pick something to do.
  final VoidCallback onOpenMap;

  /// Opens a recent entity's screen.
  final void Function(EntityId entity, ZoneId zone) onOpenRecent;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    // the timing controller notifies every frame: only what is running
    // matters here
    final running = context.select<ActionTimingController, Enum?>(
      (t) => t.activityIconId,
    );
    final count = context.select<ActionTimingController, int>(
      (t) => t.activityCount,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        const SectionLabel('Now'),
        const SizedBox(height: 8),
        if (running != null)
          ListRow(
            key: const ValueKey('action-running'),
            leading: ActivityButton(activityId: running, count: count),
            title: _runningTitle(context, running),
            meta: const RowMeta(text: 'Running · tap to open'),
            trailing: const RowChevron(),
            onTap: onOpenRunning,
          )
        else ...[
          const EmptyState(
            key: ValueKey('action-idle'),
            icon: Icons.pause_circle_outline,
            message: 'Nothing running',
          ),
          const SizedBox(height: 12),
          Center(
            child: OutlinedButton.icon(
              key: const ValueKey('action-open-map'),
              onPressed: onOpenMap,
              icon: const Icon(Icons.map_outlined, size: 18),
              label: const Text('Pick something on the Map'),
            ),
          ),
        ],
        if (recents.isNotEmpty) ...[
          const SizedBox(height: 24),
          const SectionLabel('Recent'),
          const SizedBox(height: 8),
          for (final r in recents) ...[
            ListRow(
              key: ValueKey('action-recent-${r.entity.name}'),
              leading: SizedBox.square(
                dimension: 44,
                child: Center(child: IconRenderer(size: 40, id: r.entity)),
              ),
              title: r.entity.definition.name,
              meta: RowMeta(text: r.zone.definition.name),
              trailing: const RowChevron(),
              onTap: () => onOpenRecent(r.entity, r.zone),
            ),
            const SizedBox(height: 8),
          ],
        ],
        if (recents.isEmpty && running == null) ...[
          const SizedBox(height: 24),
          Text(
            'Whatever you start shows up here.',
            textAlign: TextAlign.center,
            style: HearthText.rowMeta.copyWith(color: palette.textMuted),
          ),
        ],
      ],
    );
  }

  String _runningTitle(BuildContext context, Enum running) {
    if (running == SkillId.EXPLORATION) return 'Exploring';
    final dungeons = context.read<DungeonController>();
    if (dungeons.hasActiveRun && dungeons.runningSlot >= 0) {
      return dungeons.activeDungeonId.definition.name;
    }
    if (running is EntityId) return running.definition.name;
    return 'Working';
  }
}

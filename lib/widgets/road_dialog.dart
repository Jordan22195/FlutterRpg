import 'package:flutter/material.dart';

import '../theme/hearth_theme.dart';

/// The details of a road out of a wild zone not yet found: what opening it
/// wants (the zone explored far enough, and the Exploration level), each
/// ticked when
/// met, and an Open button that is live only once both are. Opening it
/// closes the dialog and hands over to [onOpen], which unlocks the zone at
/// its end and plays the reveal on the map.
///
/// [need] and [found] are percents of the zone explored.
void showRoadDialog(
  BuildContext context, {
  required int need,
  required int found,
  required int level,
  required bool levelMet,
  required VoidCallback onOpen,
}) {
  final ready = found >= need && levelMet;
  showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final theme = Theme.of(dialogContext);
      final gold = dialogContext.gameColors.exploration;
      final muted = theme.colorScheme.onSurface.withValues(alpha: 0.6);
      Widget requirement(String text, bool met, Key key) => Padding(
        key: key,
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(
              met ? Icons.check_circle : Icons.radio_button_unchecked,
              size: 20,
              color: met ? gold : muted,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(text)),
          ],
        ),
      );
      return AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.signpost_outlined),
            SizedBox(width: 8),
            Text('Unexplored road'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              ready
                  ? 'The way is clear. Open it to find where it leads.'
                  : 'A track leads out of here. Explore more to follow it.',
            ),
            const SizedBox(height: 12),
            requirement(
              '${found.clamp(0, need)}% / $need% of this zone explored',
              found >= need,
              const ValueKey('road-need-explored'),
            ),
            requirement(
              'Exploration $level',
              levelMet,
              const ValueKey('road-need-level'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
          FilledButton.icon(
            key: const ValueKey('road-open'),
            onPressed: ready
                ? () {
                    Navigator.of(dialogContext).pop();
                    onOpen();
                  }
                : null,
            icon: const Icon(Icons.lock_open),
            label: const Text('Open'),
          ),
        ],
      );
    },
  );
}

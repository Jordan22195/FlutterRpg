import 'dart:async';

import 'package:flutter/material.dart';

import '../data/regen_details.dart';
import '../theme/hearth_text.dart';
import '../theme/hearth_theme.dart';

/// The count pill's details: how fast the farm pool in view regrows, how
/// long each one takes, and how many stand out of its cap. [read] is
/// sampled a few times a second, so the numbers keep up while it is open.
void showRegenDetailsDialog(
  BuildContext context, {
  required String name,
  required RegenDetails? Function() read,
}) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final palette = dialogContext.palette;
      return AlertDialog(
        key: const ValueKey('regen-details-dialog'),
        backgroundColor: palette.bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: palette.border),
        ),
        title: Text(name, style: HearthText.rowTitle),
        contentPadding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
        content: SizedBox(width: 300, child: _RegenDetailsBody(read: read)),
      );
    },
  );
}

class _RegenDetailsBody extends StatefulWidget {
  const _RegenDetailsBody({required this.read});

  final RegenDetails? Function() read;

  @override
  State<_RegenDetailsBody> createState() => _RegenDetailsBodyState();
}

class _RegenDetailsBodyState extends State<_RegenDetailsBody> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Per-minute rates run small; keep two places under ten.
  static String formatRate(double perMinute) => perMinute >= 10
      ? perMinute.toStringAsFixed(1)
      : perMinute.toStringAsFixed(2);

  /// Seconds to one decimal; whole seconds once it runs long.
  static String formatSeconds(Duration d) {
    final s = d.inMicroseconds / 1e6;
    return s >= 100 ? '${s.round()}s' : '${s.toStringAsFixed(1)}s';
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.read();
    if (d == null) {
      return const Text('Nothing regrows here.');
    }
    final period = d.period;
    final progress = d.progress;
    final rows = <(String, String)>[
      ('Spawn rate', '${formatRate(d.perMinute)} / min'),
      ('Spawn time', period == null ? '—' : formatSeconds(period)),
      ('Entities', '${d.count} / ${d.cap}'),
      if (period != null)
        (
          'Next in',
          progress == null ? 'Full' : formatSeconds(period * (1 - progress)),
        ),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (label, value) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: HearthText.rowMeta.copyWith(
                      color: context.palette.textMuted,
                    ),
                  ),
                ),
                Text(
                  value,
                  key: ValueKey('regen-details-$label'),
                  style: HearthText.timer.copyWith(fontSize: 15),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        // each discovery raises the zone's rate for the entity, and the cap
        // with it (NodeService): the one lever the player holds here
        Row(
          key: const ValueKey('regen-details-tip'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.lightbulb_outline_rounded,
              size: 16,
              color: context.gameColors.exploration,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Explore this zone to find more of these: every find raises '
                'the spawn rate, and how many can stand at once.',
                style: HearthText.rowMeta.copyWith(
                  color: context.palette.textMuted,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

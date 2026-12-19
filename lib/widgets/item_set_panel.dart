import 'package:flutter/material.dart';

import '../catalogs/item_sets/item_sets.dart';
import '../catalogs/items/items.dart';
import '../theme/game_colors.dart';
import '../theme/hearth_theme.dart';
import 'icon_renderer.dart';
import 'item_detail_parts.dart';
import 'stat_chip.dart';

/// One equipment set: its name and how much of it is worn, every piece
/// (checked when worn), and the bonus it pays once all of them are.
///
/// [worn] is the set's pieces the player has on, or null where there is no
/// player to ask (a bare widget test); then no piece is checked and no
/// count is shown.
class ItemSetPanel extends StatelessWidget {
  const ItemSetPanel({super.key, required this.set, this.worn});

  final ItemSetId set;
  final Set<ItemId>? worn;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final def = set.definition;
    final have = worn;
    final count = have == null ? null : def.pieces.where(have.contains).length;
    final complete = count != null && count >= def.pieces.length;

    return Container(
      key: ValueKey('item-set-${set.name}'),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: complete ? GameColors.clearedColor : palette.border,
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HearthSectionLabel(
            def.name,
            hint: count == null ? null : '$count/${def.pieces.length} worn',
          ),
          const SizedBox(height: 8),
          for (final piece in def.pieces)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Row(
                children: [
                  IconRenderer(size: 18, id: piece),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      piece.definition.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: have?.contains(piece) ?? false
                            ? null
                            : palette.textMuted,
                      ),
                    ),
                  ),
                  if (have?.contains(piece) ?? false)
                    const Icon(
                      Icons.check,
                      key: ValueKey('item-set-piece-worn'),
                      size: 16,
                      color: GameColors.clearedColor,
                    ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                complete ? 'Set bonus active' : 'Full set bonus',
                key: const ValueKey('item-set-bonus-label'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: complete ? GameColors.clearedColor : palette.textMuted,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final MapEntry(key: skill, value: points)
                        in def.bonus.entries)
                      StatChip(
                        key: ValueKey('item-set-bonus-${skill.name}'),
                        icon: IconRenderer(size: 14, id: skill),
                        value: '+$points',
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

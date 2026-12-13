import 'package:flutter/material.dart';

import '../catalogs/zones/zones.dart';
import '../data/scouting_result.dart';
import 'chest_loot_dialog.dart';

/// What a scouting map uncovered, revealed the way a chest's haul is: the
/// chest dialog's opening plays, then every entity the map turned up pops
/// in as a tile with its count racing up, most plentiful first.
void showScoutingResultDialog(BuildContext context, ScoutingResult result) {
  final found = [...result.entities]..sort((a, b) => b.count - a.count);
  final total = found.fold<int>(0, (sum, e) => sum + e.count);
  final zone = result.zone.definition.name;

  showDialog<void>(
    context: context,
    builder: (_) => ChestLootDialog.reveal(
      title: zone,
      headline: 'SCOUTED',
      opening: 'Scouting $zone',
      subtitle:
          '$zone · you discovered $total '
          '${total == 1 ? 'entity' : 'entities'}',
      subtitleKey: const ValueKey('scouting-total'),
      loot: [
        for (final entity in found)
          RevealedLoot(
            key: ValueKey('scouted-${entity.id.name}'),
            id: entity.id,
            name: entity.id.definition.name,
            rarity: entity.id.definition.rarity,
            count: entity.count,
          ),
      ],
    ),
  );
}

/// The map had nothing to uncover, and was not used up.
void showNothingToScoutDialog(BuildContext context, ZoneId zone) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(zone.definition.name),
      content: const Text(
        'There is nothing here for you to discover yet. The map is kept.',
        key: ValueKey('scouting-nothing'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

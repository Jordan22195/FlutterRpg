// Temporary: dumps every active monster's resolved loot, zone by zone.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/dungeons/dungeon_id.dart';
import 'package:rpg/catalogs/entities/definition/combat_entity_definition.dart';
import 'package:rpg/catalogs/entities/definition/dungeon_entity_definition.dart';
import 'package:rpg/catalogs/entities/entity_id.dart';
import 'package:rpg/catalogs/rarity.dart';
import 'package:rpg/catalogs/zones/zone_id.dart';
import 'package:rpg/data/item_drop_type.dart';

String _item(ItemDropType d) {
  final n = d.id.definition.name;
  final r = d.rarity == Rarity.COMMON ? '' : ' [${d.rarity.name}]';
  final c = d.highCount > d.count ? '${d.count}-${d.highCount}' : '${d.count}';
  return '$c× $n$r';
}

String _pct(double p) {
  final v = p * 100;
  if (v >= 10) return '${v.toStringAsFixed(0)}%';
  if (v >= 1) return '${v.toStringAsFixed(1)}%';
  return '${v.toStringAsFixed(2)}%';
}

void _monster(StringBuffer o, EntityId id, {int? count}) {
  final d = id.definition as CombatEntityDefinition;
  o.writeln(
    '#### ${d.name}${d.isDungeonBoss ? ' (BOSS)' : ''} — L${d.level} '
    '(rung ${d.fibLevel}) · ${d.archetype.combatType.name} · ${d.archetype.lootClass.name}'
    '${count != null ? ' · ×$count' : ''} · `${id.name}`',
  );
  final main = d.itemDrops.flattened;
  final total = main.fold<double>(0, (s, e) => s + e.weight);
  o.writeln('- Main (one roll per kill):');
  final sorted = [...main]..sort((a, b) => b.weight.compareTo(a.weight));
  for (final e in sorted) {
    o.writeln('  - ${_pct(e.weight / total)} ${_item(e)}');
  }
  for (final roll in d.rolledBonusDrops) {
    final es = roll.entries.flattened;
    final t = es.fold<double>(0, (s, e) => s + e.weight);
    if (es.length == 1) {
      o.writeln('- Bonus ${_pct(roll.chance)}: ${_item(es.single)}');
    } else {
      o.writeln(
        '- Bonus ${_pct(roll.chance)}: ' +
            ([...es]..sort((a, b) => b.weight.compareTo(a.weight)))
                .map((e) => '${_item(e)} (${_pct(e.weight / t)})')
                .join(', '),
      );
    }
  }
  o.writeln();
}

void main() {
  test('dump loot', () {
    final o = StringBuffer();
    final seen = <EntityId>{};
    final zones = ZoneId.values
        .where((z) => z != ZoneId.NULL && !z.name.startsWith('DEV_'))
        .toList();
    int minLevel(ZoneId z) {
      final ls = [
        for (final id in z.definition.definedEntityIds)
          if (id.definition is CombatEntityDefinition)
            (id.definition as CombatEntityDefinition).level,
      ];
      return ls.isEmpty ? 1 << 30 : ls.reduce((a, b) => a < b ? a : b);
    }

    zones.sort((a, b) => minLevel(a).compareTo(minLevel(b)));
    void dungeon(DungeonId dId) {
      final dd = dId.definition;
      o.writeln('### Dungeon: ${dd.name} (`${dId.name}`)');
      for (final entry in dd.entries) {
        o.writeln('**Floor: ${entry.name}**\n');
        for (final ref in entry.entities) {
          if (ref.entityId.definition is! CombatEntityDefinition) continue;
          if (!seen.add(ref.entityId)) {
            final d = ref.entityId.definition as CombatEntityDefinition;
            o.writeln('- (${d.name} ×${ref.count} — see above)\n');
            continue;
          }
          _monster(o, ref.entityId, count: ref.count);
        }
      }
    }

    final dungeonsDone = <DungeonId>{};
    for (final z in zones) {
      final ids = z.definition.definedEntityIds;
      final combat = [
        for (final id in ids)
          if (id.definition is CombatEntityDefinition) id,
      ]..sort((a, b) => (a.definition as CombatEntityDefinition).fibLevel
          .compareTo((b.definition as CombatEntityDefinition).fibLevel));
      final dungeons = [
        for (final id in ids)
          if (id.definition is DungeonEntityDefinition)
            (id.definition as DungeonEntityDefinition).dungeonId,
      ];
      if (combat.isEmpty && dungeons.isEmpty) continue;
      o.writeln('## ${z.definition.name} (`${z.name}`)\n');
      for (final id in combat) {
        if (!seen.add(id)) {
          o.writeln('- (${id.definition.name} — see above)\n');
          continue;
        }
        _monster(o, id);
      }
      for (final dId in dungeons) {
        if (dungeonsDone.add(dId)) dungeon(dId);
      }
    }
    o.writeln('## Landmarks / unplaced dungeons\n');
    for (final dId in DungeonId.values) {
      if (dId == DungeonId.NULL || dungeonsDone.contains(dId)) continue;
      dungeon(dId);
    }
    File('/private/tmp/claude-501/s/048736313612/scratchpad/loot_dump.md')
        .writeAsStringSync(o.toString());
  });
}

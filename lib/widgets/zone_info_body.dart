import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../catalogs/entities/entities.dart';
import '../catalogs/zones/zones.dart';
import '../controllers/world_controller.dart';
import 'explore_card.dart';
import '../data/zone_details.dart';
import '../services/path_discovery_service.dart';
import '../systems/exploration_system.dart';
import '../theme/game_colors.dart';
import '../theme/hearth_text.dart';
import '../theme/hearth_theme.dart';

/// What a zone holds and what it takes to find it: what one explore is
/// worth here, and every discovery in its tables — found, still to find,
/// and still locked — so the player can see what exploring here still has
/// to offer without it crowding the Entities tab.
///
/// Shown in the explore screen's Info tab.
class ZoneInfoBody extends StatelessWidget {
  const ZoneInfoBody({super.key, required this.zoneId});

  final ZoneId zoneId;

  @override
  Widget build(BuildContext context) {
    final worldController = context.watch<WorldController>();
    final details = worldController.zoneDetails(zoneId);
    final exploresPerHour = worldController.exploresPerHour();
    final standing = worldController.zoneEntities(zoneId);
    final foundIds = {for (final e in standing) e.id};
    // what the zone always holds besides its stations — its fishing spot,
    // a dungeon found or standing — counts as found, never rolled for
    final tableIds = {for (final e in details.zone.discoverableEntities) e.id};
    final fixed =
        [
          for (final e in standing)
            if ((e is DungeonEntity || e is FishingEntity) &&
                !tableIds.contains(e.id))
              e,
        ]..sort(
          (a, b) => (a is DungeonEntity ? 0 : 1).compareTo(
            b is DungeonEntity ? 0 : 1,
          ),
        );

    // a find well under the table's usual weight is a rare one
    final table = details.zone.discoverableEntities;
    final heaviest = table.fold<double>(
      0,
      (m, e) => e.weight > m ? e.weight.toDouble() : m,
    );
    final rareIds = {
      for (final e in table)
        if (e.weight <= heaviest * 0.1 ||
            e.id.definition.rarity != Rarity.COMMON)
          e.id,
    };

    // found first, then what is still out there, then what is still locked
    int rank(ZoneDiscovery d) => foundIds.contains(d.id)
        ? 0
        : d.locked
        ? 2
        : 1;
    final entities = [...details.entities]
      ..sort((a, b) => rank(a).compareTo(rank(b)));
    final foundCount = entities.where((d) => rank(d) == 0).length;

    // the zone's roads out are discoveries too: found once known, or once
    // exploring has turned one up to open
    final roads = worldController.zoneRoads(zoneId);
    final roadsFound = roads.where((r) => r.known || r.pending).length;
    final nodes = worldController.nodesFoundIn(zoneId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _StatTile(
              key: const ValueKey('info-finds'),
              value: '${nodes.found} / ${nodes.total}',
              label: 'nodes found',
            ),
            const SizedBox(width: 8),
            _StatTile(
              key: const ValueKey('info-xp'),
              value: '${_trim(details.zone.xpPerExplore.toDouble())} xp',
              label: 'per explore',
            ),
            const SizedBox(width: 8),
            _StatTile(
              key: const ValueKey('info-rate'),
              value: _grouped(exploresPerHour.round()),
              label: 'explores / hr',
            ),
          ],
        ),
        if (entities.isNotEmpty || fixed.isNotEmpty || roads.isNotEmpty) ...[
          const SizedBox(height: 14),
          _ListCard(
            label:
                'Discoveries · ${foundCount + fixed.length + roadsFound} / '
                '${entities.length + fixed.length + roads.length}',
            hint: 'nodes · xp',
            rows: [
              for (final e in fixed) _FixedRow(entity: e),
              for (final r in roads)
                _PathRow(
                  from: zoneId,
                  to: r.to,
                  level: r.level,
                  known: r.known,
                  pending: r.pending,
                  locked: r.locked,
                ),
              for (final d in entities)
                _DiscoveryRow(
                  discovery: d,
                  revealed: foundIds.contains(d.id),
                  rare: rareIds.contains(d.id),
                  hint: _typeHint(d.id),
                ),
            ],
          ),
        ],
        if (ExplorationSystem.itemFindsEnabled && details.items.isNotEmpty) ...[
          const SizedBox(height: 12),
          _ListCard(
            label: 'Finds',
            hint: 'chance',
            rows: [
              for (final d in details.items)
                _DiscoveryRow(
                  discovery: d,
                  revealed: true,
                  rare: false,
                  hint: '',
                  showXp: false,
                ),
            ],
          ),
        ],
      ],
    );
  }

  /// What kind of thing an unfound discovery is, under its "? ? ?".
  static String _typeHint(Enum id) {
    if (id is! EntityId) return '';
    return switch (id.build()) {
      CombatEntity() => 'Creature',
      HiddenCacheEntity() => 'Treasure',
      DungeonEntity() => 'Dungeon',
      EncounterEntity(:final entityType) => skillDisplayName(entityType),
      _ => '',
    };
  }
}

/// One of the Info tab's three headline numbers.
class _StatTile extends StatelessWidget {
  const _StatTile({super.key, required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: palette.surface.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: palette.border),
        ),
        child: Column(
          children: [
            Text(
              value,
              maxLines: 1,
              style: HearthText.timer.copyWith(
                fontSize: 20,
                color: palette.text,
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: HearthText.rowMeta.copyWith(
                fontSize: 11,
                color: palette.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A headed list of discovery rows on one card.
class _ListCard extends StatelessWidget {
  const _ListCard({
    required this.label,
    required this.hint,
    required this.rows,
  });

  final String label;
  final String hint;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: palette.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  style: HearthText.sectionLabel.copyWith(
                    fontSize: 11,
                    letterSpacing: 11 * 0.14,
                    color: palette.textSubtitle,
                  ),
                ),
              ),
              Text(
                hint,
                style: HearthText.rowMeta.copyWith(
                  fontSize: 11,
                  color: palette.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ...rows,
        ],
      ),
    );
  }
}

/// Something the zone always holds — a dungeon, its fishing spot: its art
/// and name, tagged with what it is in place of odds, since it is never
/// rolled for.
class _FixedRow extends StatelessWidget {
  const _FixedRow({required this.entity});

  final Entity entity;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return _RowFrame(
      key: ValueKey('info-row-${entity.id.name}'),
      sprite: _Sprite(asset: entity.definition.iconAsset),
      title: Text(
        entity.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: HearthText.rowTitle.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: palette.text,
        ),
      ),
      trailing: [
        Text(
          entity is DungeonEntity ? 'DUNGEON' : 'FISHING',
          style: HearthText.sectionLabel.copyWith(
            fontSize: 10,
            letterSpacing: 1,
            color: entity is DungeonEntity
                ? context.gameColors.levelHard
                : palette.textMuted,
          ),
        ),
      ],
    );
  }
}

/// One road out of the zone. Found, it names where it goes; turned up but
/// not yet followed, or still to find, it is "? ? ?" — a path only says
/// where it leads once it is opened. Still above the player's level, it
/// shows the Exploration level that lets it be found.
class _PathRow extends StatelessWidget {
  const _PathRow({
    required this.from,
    required this.to,
    required this.level,
    required this.known,
    required this.pending,
    required this.locked,
  });

  final ZoneId from;
  final ZoneId to;
  final int level;
  final bool known;
  final bool pending;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final gold = context.gameColors.exploration;
    final named = known;
    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          named ? 'Road to ${to.definition.name}' : '? ? ?',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: HearthText.rowTitle.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            letterSpacing: named ? null : 1.5,
            color: named ? palette.text : palette.textSubtitle,
          ),
        ),
        if (!named)
          Text(
            pending ? 'Path · found, open it to follow' : 'Path',
            style: HearthText.rowMeta.copyWith(
              fontSize: 11,
              height: 1.2,
              color: palette.textMuted,
            ),
          ),
      ],
    );
    // a road is never fought: it opens once enough of the zone's nodes
    // are found
    final need = PathDiscoveryService.usesSignpost(from)
        ? 0
        : PathDiscoveryService.nodesToOpen(from, to);
    final List<Widget> trailing = locked && !known && !pending
        ? [_LockPill(level: level)]
        : [
            Text(
              known
                  ? 'PATH'
                  : pending
                  ? 'FOUND'
                  : need > 0
                  ? '$need NODES'
                  : 'SIGNPOST',
              style: known || pending
                  ? HearthText.sectionLabel.copyWith(
                      fontSize: 10,
                      letterSpacing: 1,
                      color: gold,
                    )
                  : HearthText.timer.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: palette.text,
                    ),
            ),
          ];
    return Semantics(
      label: [
        named ? 'Road to ${to.definition.name}' : 'Undiscovered path',
        if (pending) 'found',
        if (locked && !known && !pending) 'found at Exploration $level',
      ].join(', '),
      excludeSemantics: true,
      child: _RowFrame(
        key: ValueKey('info-path-${to.name}'),
        sprite: SizedBox.square(
          dimension: 30,
          child: Icon(
            Icons.map_outlined,
            size: 22,
            color: named ? gold : palette.textMuted,
          ),
        ),
        title: title,
        trailing: trailing,
      ),
    );
  }
}

/// One discovery: found, it shows its sprite, name, odds and xp. Not yet
/// found it is a black silhouette, "? ? ?" and what kind of thing it is,
/// with its odds — or, still locked, the Exploration level that opens it.
class _DiscoveryRow extends StatelessWidget {
  const _DiscoveryRow({
    required this.discovery,
    required this.revealed,
    required this.rare,
    required this.hint,
    this.showXp = true,
  });

  final ZoneDiscovery discovery;

  /// Found here: named and drawn as itself.
  final bool revealed;
  final bool rare;

  /// What kind of thing it is, under a hidden name.
  final String hint;

  /// Item finds pay no exploration xp, so their rows leave the column out.
  final bool showXp;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final d = discovery;
    final locked = d.locked;

    final rareTag = Container(
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: GameColors.rareTagFill,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        'RARE',
        style: HearthText.sectionLabel.copyWith(
          fontSize: 10,
          height: 1.1,
          letterSpacing: 0.8,
          color: GameColors.rareTagText,
        ),
      ),
    );

    final name = Row(
      children: [
        Flexible(
          child: Text(
            revealed
                ? (d.hasCountRange
                      ? '${d.name}  ${d.minCount}-${d.maxCount}'
                      : d.name)
                : '? ? ?',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: HearthText.rowTitle.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              letterSpacing: revealed ? null : 1.5,
              color: revealed ? palette.text : palette.textSubtitle,
            ),
          ),
        ),
        if (rare && !locked) rareTag,
      ],
    );

    final title = revealed || hint.isEmpty
        ? name
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              name,
              Text(
                hint,
                style: HearthText.rowMeta.copyWith(
                  fontSize: 11,
                  height: 1.2,
                  color: palette.textMuted,
                ),
              ),
            ],
          );

    final List<Widget> trailing = locked
        ? [_LockPill(level: d.unlockLevel)]
        : [
            SizedBox(
              width: 58,
              child: Text(
                // an entity's column is how many nodes it stands in; an
                // item's, its share of the forage table
                d.id is EntityId && d.minCount > 0
                    ? '${d.minCount} ${d.minCount == 1 ? 'node' : 'nodes'}'
                    : '${(d.chance * 100).toStringAsFixed(d.chance < 0.01 ? 2 : 1)}%',
                textAlign: TextAlign.right,
                style: HearthText.timer.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: palette.text,
                ),
              ),
            ),
            if (showXp)
              SizedBox(
                width: 60,
                child: Text(
                  d.xp > 0 ? '${_trim(d.xp)} xp' : '',
                  textAlign: TextAlign.right,
                  style: HearthText.rowMeta.copyWith(
                    fontSize: 13,
                    color: palette.textMuted,
                  ),
                ),
              ),
          ];

    return Semantics(
      label: [
        revealed ? d.name : 'Undiscovered${hint.isEmpty ? '' : ' $hint'}',
        if (locked) 'unlocks at Exploration ${d.unlockLevel}',
        if (rare) 'rare',
      ].join(', '),
      excludeSemantics: true,
      child: Opacity(
        opacity: locked ? 0.85 : 1,
        child: _RowFrame(
          key: ValueKey('info-row-${d.id.name}'),
          sprite: _Sprite(
            asset: d.iconAsset,
            silhouette: !revealed,
            faint: locked,
          ),
          title: title,
          trailing: trailing,
        ),
      ),
    );
  }
}

/// "🔒 Exploration N", in gold, where a locked row's odds would be.
class _LockPill extends StatelessWidget {
  const _LockPill({required this.level});

  final int level;

  @override
  Widget build(BuildContext context) {
    final gold = context.gameColors.exploration;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: gold.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.lock_outline, size: 11, color: gold),
          const SizedBox(width: 5),
          Text(
            'Exploration $level',
            style: HearthText.rowMeta.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: gold,
            ),
          ),
        ],
      ),
    );
  }
}

/// A row's sprite, or its black silhouette while it is still unfound.
class _Sprite extends StatelessWidget {
  const _Sprite({
    required this.asset,
    this.silhouette = false,
    this.faint = false,
  });

  final String asset;
  final bool silhouette;

  /// Locked as well as unfound: the silhouette fades further.
  final bool faint;

  @override
  Widget build(BuildContext context) {
    Widget image = asset.isEmpty
        ? const Icon(Icons.help_outline, size: 20)
        : Image.asset(
            asset,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.none,
            errorBuilder: (_, _, _) =>
                const Icon(Icons.broken_image_outlined, size: 20),
          );
    if (silhouette) {
      image = Opacity(
        opacity: faint ? 0.35 : 0.6,
        child: ColorFiltered(
          key: const ValueKey('info-silhouette'),
          colorFilter: const ColorFilter.mode(Colors.black, BlendMode.srcIn),
          child: image,
        ),
      );
    }
    return SizedBox.square(dimension: 30, child: image);
  }
}

/// The shape every row of the list shares: sprite, title, trailing cells.
class _RowFrame extends StatelessWidget {
  const _RowFrame({
    super.key,
    required this.sprite,
    required this.title,
    required this.trailing,
  });

  final Widget sprite;
  final Widget title;
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 38),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            sprite,
            const SizedBox(width: 12),
            Expanded(child: title),
            ...trailing,
          ],
        ),
      ),
    );
  }
}

/// Drops a trailing ".0" so whole numbers read as "8 xp", not "8.0 xp".
String _trim(double value) {
  final rounded = value.toStringAsFixed(1);
  return rounded.endsWith('.0')
      ? rounded.substring(0, rounded.length - 2)
      : rounded;
}

/// "1209" as "1,209".
String _grouped(int value) {
  final digits = value.abs().toString();
  final out = StringBuffer(value < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return out.toString();
}

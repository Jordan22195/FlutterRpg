import '../utilities/util.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rpg/widgets/stat_chip.dart';
import '../catalogs/entities/entities.dart';
import '../catalogs/items/items.dart';
import '../controllers/action_timing_controller.dart';
import '../controllers/buff_controller.dart';
import '../controllers/crafting_controller.dart';
import '../controllers/equipment_controller.dart';
import '../controllers/inventory_controller.dart';
import '../controllers/potion_controller.dart';
import '../controllers/world_controller.dart';
import '../data/entity_details.dart';
import '../data/skill_data.dart';
import '../theme/hearth_text.dart';
import '../theme/hearth_theme.dart';
import 'equipment_info_dialog.dart';
import 'explore_card.dart';
import 'icon_renderer.dart';
import 'equipment_picker.dart';
import 'info_section.dart';
import 'item_detail_parts.dart';
import 'item_stack_tile.dart';

/// Details popup for a world entity, used where there is no room to show
/// them inline — the explore screen's entity icons, and combat encounters.
/// Gathering encounters render [EntityInfoBody] in their info tab instead.
void showEntityInfoDialog(BuildContext context, EncounterEntity entity) {
  if (entity.id == EntityId.NULL) return;

  showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final palette = dialogContext.palette;
      final level = entity is CombatEntity ? entity.level : entity.defence;
      return AlertDialog(
        backgroundColor: palette.bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: palette.border),
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        contentPadding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
        content: SizedBox(
          width: 358,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DetailHeader(
                  tile: ItemStackTile(
                    size: 64,
                    count: entity.count,
                    id: entity.id,
                    showInfoDialogOnTap: false,
                    depleted: entity.count <= 0,
                  ),
                  name: entity.name,
                  subtitle: entity is CombatEntity
                      ? 'Monster · Lv $level'
                      : '${skillDisplayName(entity.entityType)} · Lv $level',
                ),
                // the picture is in the header above
                EntityInfoBody(
                  entity: entity,
                  showImage: false,
                  onDevSetCount: () => Navigator.of(dialogContext).pop(),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Everything there is to say about a world entity that the encounter
/// screen around it doesn't already: the rolls both ways against the
/// player's current stats (hit / miss / block chances and damage), and the
/// drop table with per-action odds. The entity's own stat block is left out
/// deliberately — hitpoints, level and remaining count are all read off the
/// encounter screen itself. Also carries the dev control for forcing the
/// entity's remaining count.
///
/// Sizes to its content, so it can be dropped into a scrolling page as
/// readily as into the details dialog.
class EntityInfoBody extends StatefulWidget {
  const EntityInfoBody({
    super.key,
    required this.entity,
    this.onDevSetCount,
    this.showImage = true,
  });

  final EncounterEntity entity;

  /// Draw the entity's picture at the top. The popup does; the encounter
  /// screen's info tab doesn't, since the entity stands on the stage right
  /// above it.
  final bool showImage;

  /// Called after the dev count is applied — the dialog closes on it, an
  /// inline panel has nothing to do.
  final VoidCallback? onDevSetCount;

  @override
  State<EntityInfoBody> createState() => _EntityInfoBodyState();
}

class _EntityInfoBodyState extends State<EntityInfoBody> {
  late final TextEditingController _devCountController = TextEditingController(
    text: '${widget.entity.count}',
  );

  @override
  void dispose() {
    _devCountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // every number below is resolved against the player's stats as they
    // stand this frame, and boosting moves them: a speed boost cuts the
    // interval the damage rate is divided by, and a strength one adds
    // points to the stat being rolled. The timing controller notifies on
    // each tick, so watching it is what keeps the readouts honest while the
    // button is held rather than freezing them at the rate you started at.
    context.watch<ActionTimingController>();
    // a potion moves them too, and the timer doesn't tick while idle: the
    // bag notifies on a drink from the item dialog, the potion card on one
    // drunk by arming it, and the buff tick on auto-drink and on expiry
    context.watch<InventoryController>();
    context.watch<PotionController>();
    context.watch<BuffController>();
    final worldController = context.read<WorldController>();
    final details = worldController.entityDetails(widget.entity);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Header(details: details, showImage: widget.showImage),
        // a fight gets its own block: the monster's numbers, then the two
        // sides of the roll side by side. anything else rolls one way
        if (widget.entity case final CombatEntity monster)
          _CombatStats(details: details, monster: monster)
        else
          _RollTable(details: details),
        // dev readout: the numbers a cast's catches are worked out from
        if (details.skill == SkillId.FISHING) _FishingDebug(details: details),
        _DropSections(details: details),

        // dev tool: force how many of this entity are left in the zone
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _devCountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  isDense: true,
                  labelText: 'Dev: entity count',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                final count = int.tryParse(_devCountController.text);
                if (count != null) {
                  worldController.devSetEntityCount(widget.entity.id, count);
                }
                widget.onDevSetCount?.call();
              },
              child: const Text('Set'),
            ),
          ],
        ),
      ],
    );
  }
}

/// Portrait, plus the entity's own level beside the skill it trains, and
/// its level gate when it has one.
class _Header extends StatelessWidget {
  const _Header({required this.details, required this.showImage});

  final EntityDetails details;
  final bool showImage;

  @override
  Widget build(BuildContext context) {
    final entity = details.entity;
    // how hard it is, the number its zone tile reads as "Lv N": a fight's
    // combat level, a node's defence. not the gate, which most things lack
    final level = entity is CombatEntity ? entity.level : entity.defence;
    final gate = details.requiredLevel > 0
        ? ' · Requires Lv ${details.requiredLevel}'
        : '';

    return Column(
      children: [
        if (showImage) ...[
          Center(
            child: ItemStackTile(
              size: 96,
              count: entity.count,
              id: entity.id,
              showInfoDialogOnTap: false,
              depleted: entity.count <= 0,
            ),
          ),
          const SizedBox(height: 8),
        ],
        // a fight reads its level beside its stats instead
        if (entity is! CombatEntity)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(width: 4),
              StatChip(
                icon: IconRenderer(size: 18, id: details.skill),
                value: '$level',
              ),
              Text(
                '${skillDisplayName(details.skill)}$gate',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withOpacity(0.6),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// The roll as one column of stats, for anything that isn't a fight (a
/// fight reads as [_CombatStats]): it rolls one way and lists only its own
/// side.
///
/// Everything here is resolved against the player's *current* stats, boost
/// included, so the rates move as the fight does.
class _RollTable extends StatelessWidget {
  const _RollTable({required this.details});

  final EntityDetails details;

  String get _title {
    switch (details.skill) {
      case SkillId.HERBALISM:
        return 'Your picks';
      case SkillId.FISHING:
        return 'Your casts';
      default:
        return 'Your actions';
    }
  }

  /// The rows, one value each.
  List<InfoTableRow> _rows() {
    InfoTableRow row(String label, String value) =>
        InfoTableRow(label, [value]);

    // herbs are never missed: the roll only decides how much the pick
    // yields, so hit/miss and damage don't apply
    if (details.skill == SkillId.HERBALISM) {
      return [
        row('Bonus yield chance', formatPercent(details.playerHitChance)),
        row('Expected yield', formatDecimal(details.expectedYield)),
        // at the pick rate as it stands, boost and stance included
        row('Picks / hour', details.picksPerHour.toStringAsFixed(0)),
        row('Herbs / hour', details.herbsPerHour.toStringAsFixed(0)),
      ];
    }

    // a cast either lands or it doesn't, and what it lands is counted in
    // fish rather than damage: overkill rolls the whole table again
    if (details.skill == SkillId.FISHING) {
      return [
        row('Catch chance', formatPercent(details.playerHitChance)),
        row('Max catch', '${details.playerMaxCatch}'),
      ];
    }

    final actionsToKill = details.actionsToKill;

    return [
      row('Success chance', formatPercent(details.playerHitChance)),
      row('Fail chance', formatPercent(details.playerMissChance)),
      row('Max hit', '${details.playerMaxHit}'),
      if (details.playerSwingDamage > 0)
        row('Tool damage', formatDamage(details.playerSwingDamage)),
      row('Avg damage', formatDecimal(details.playerAverageDamage)),
      if (details.usesDamage) ...[
        row('Damage per second', formatDecimal(details.playerDamagePerSecond)),
        row(
          'Actions to clear',
          actionsToKill.isFinite ? '~${actionsToKill.ceil()}' : 'never',
        ),
        row('Cleared / hour', details.killsPerHour.toStringAsFixed(0)),
        row('Xp / hour', details.clearXpPerHour.toStringAsFixed(0)),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    // the same card a fight's two sides are drawn on
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: _RollCard(
        title: _title,
        skill: details.skill,
        rows: [for (final r in _rows()) (r.label, r.values.single)],
      ),
    );
  }
}

/// What a fishing cast's catches come from: the pool's hitpoints, and the
/// most damage a cast can deal to it. Max catch is the one over the other,
/// rounded up; the average is what a cast lands over many, misses and all.
class _FishingDebug extends StatelessWidget {
  const _FishingDebug({required this.details});

  final EntityDetails details;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: _RollCard(
        title: 'Debug',
        rows: [
          ('Pool hp', Util.formatShortCount(details.entity.maxHitPoints)),
          ('Max hit', '${details.playerMaxHit}'),
          // to two places: at a low max hit the overkill share is a few
          // hundredths, and it is the fraction that moves as levels do
          (
            'Avg catches / cast',
            details.playerAverageCatches.toStringAsFixed(2),
          ),
          // at the cast rate as it stands, boost and stance included
          ('Catches / hour', details.playerCatchesPerHour.toStringAsFixed(0)),
          // those catches at what the fish this level reaches are worth
          ('Xp / hour', details.playerXpPerHour.toStringAsFixed(0)),
        ],
      ),
    );
  }
}

/// One side of the roll: a titled card of label / value lines.
class _RollCard extends StatelessWidget {
  const _RollCard({required this.title, this.skill, required this.rows});

  final String title;

  /// The stat the side is rolled from; its icon marks the card. None for a
  /// card that is not one side of a roll (the debug readout).
  final SkillId? skill;
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (skill != null) ...[
                IconRenderer(size: 14, id: skill),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  title.toUpperCase(),
                  overflow: TextOverflow.ellipsis,
                  style: HearthText.sectionLabel.copyWith(
                    color: palette.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          for (final (label, value) in rows)
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 28),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: palette.textMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // a value too wide shrinks rather than overflows; capped
                  // rather than flexed, so the label keeps the rest
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 80),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        value,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: palette.text,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// A fight as the monster screen reads it: the monster's own numbers under
/// its combat type, what an hour of it is worth, then the two sides of the
/// roll side by side — how often you land and how hard, how often you turn
/// its swing aside and the most it can take off you.
///
/// Everything here is resolved against the player's *current* stats, boost
/// included, so the rates move as the fight does.
class _CombatStats extends StatelessWidget {
  const _CombatStats({required this.details, required this.monster});

  final EntityDetails details;
  final CombatEntity monster;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final actionsToKill = details.actionsToKill;
    // to two places: a kill that takes 3.40 actions and one that takes 3.95
    // land on the same whole number, and it is the fraction that moves as
    // gear and the boost do
    // a hit chance of nothing gives a count in the billions: as good as
    // never, and too wide to print
    final toKill = actionsToKill.isFinite && actionsToKill < 100000
        ? actionsToKill.toStringAsFixed(2)
        : 'never';

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HearthSectionLabel(
            'Monster stats',
            // what its stats are built from: the type splits its level's
            // budget between attack, defence and hitpoints
            trailing: Wrap(
              spacing: 6,
              children: [
                // its level: the one number the zone tile reads it by
                Container(
                  key: const ValueKey('combat-level-chip'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: palette.raised,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: palette.borderStrong),
                  ),
                  child: Text(
                    'Lv ${monster.level}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: palette.text,
                    ),
                  ),
                ),
                Container(
                  key: const ValueKey('combat-type-chip'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: palette.raised,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: palette.borderStrong),
                  ),
                  child: Text(
                    monster.definition.combatType.label,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: palette.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          hearthTileRow([
            HearthStatTile(
              label: 'HP',
              value: Util.formatShortCount(monster.maxHitPoints),
            ),
            HearthStatTile(
              label: 'Attack',
              value: '${Util.formatShortCount(monster.attack)}',
            ),
            HearthStatTile(label: 'Defence', value: '${monster.defence}'),
            HearthStatTile(
              label: 'Speed',
              value: '${monster.attackInterval.toStringAsFixed(1)}s',
            ),
          ]),
          const SizedBox(height: 14),
          const HearthSectionLabel('You vs. this monster'),
          const SizedBox(height: 6),
          // at the action rate as it stands, boost and stance included
          hearthTileRow([
            HearthStatTile(
              label: 'Kills / hour',
              value: details.killsPerHour.toStringAsFixed(0),
              large: true,
            ),
            HearthStatTile(
              label: 'Xp / hour',
              value: details.clearXpPerHour.toStringAsFixed(0),
              valueColor: context.gameColors.xp,
              large: true,
            ),
          ]),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final cards = <Widget>[
                _RollCard(
                  title: 'Your attack',
                  skill: SkillId.ATTACK,
                  rows: [
                    ('Hit chance', formatPercent(details.playerHitChance)),
                    ('Max hit', '${details.playerMaxHit}'),
                    // what one swing deals before Attack multiplies it
                    if (details.playerSwingDamage > 0)
                      ('Weapon dmg', formatDamage(details.playerSwingDamage)),
                    ('DPS', formatDecimal(details.playerDamagePerSecond)),
                    ('Actions to kill', toKill),
                  ],
                ),
                _RollCard(
                  title: 'Your defence',
                  skill: SkillId.DEFENCE,
                  rows: [
                    // the enemy's misses: a blocked swing deals nothing
                    ('Block chance', formatPercent(details.blockChance)),
                    // the hardest the enemy can hit back
                    ('Max take', '${details.entityMaxHit}'),
                  ],
                ),
              ];
              // side by side when there's room for both; stacked in a
              // popup too narrow to fit their lines
              if (constraints.maxWidth >= 340) return hearthTileRow(cards);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [cards[0], const SizedBox(height: 8), cards[1]],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// The headings a drop table is split under, in the order they list.
enum _DropGroup {
  materials('Materials'),
  gear('Gear', hint: 'vs. equipped'),
  potions('Potions'),
  food('Food'),
  junk('Junk', hint: 'sell to shop'),
  other('Other');

  const _DropGroup(this.title, {this.hint});

  final String title;
  final String? hint;
}

/// A duration as a buff badge reads it: "30 min", "90s".
String _shortDuration(Duration d) {
  if (d.inMinutes >= 1 && d.inSeconds % 60 == 0) return '${d.inMinutes} min';
  return '${d.inSeconds}s';
}

/// One small line under a drop's name: what the item is for.
class _DropTag {
  const _DropTag(this.label, {this.leading, this.color});

  final String label;
  final Widget? leading;
  final Color? color;
}

/// The drop table, split by what the drops are for: materials tagged with
/// the skills that craft with them, gear as cards measured against what is
/// worn, potions and food with what they do, junk with what it sells for.
/// Every line still carries its per-action odds, and opens the same item
/// dialog the bag does.
class _DropSections extends StatelessWidget {
  const _DropSections({required this.details});

  final EntityDetails details;

  _DropGroup _groupOf(EntityDropChance drop, List<SkillId> usedBy) {
    final def = drop.itemId.definition;
    if (drop.rarity == Rarity.JUNK || def.quality == Rarity.JUNK) {
      return _DropGroup.junk;
    }
    if (def is EquipmentItemDefinition) return _DropGroup.gear;
    if (def is BuffItemDefinition) return _DropGroup.potions;
    if (def is FoodItemDefinition) return _DropGroup.food;
    if (usedBy.isNotEmpty) return _DropGroup.materials;
    return _DropGroup.other;
  }

  @override
  Widget build(BuildContext context) {
    if (details.drops.isEmpty) return const SizedBox.shrink();

    final crafting = maybeReadProvider<CraftingController>(context);
    final equipment = maybeReadProvider<EquipmentController>(context);
    final inventory = context.read<InventoryController>();

    // the same item can be listed twice at one quality (a main drop and a
    // bonus roll, say), so a repeat takes a count on the end of its key
    final seen = <String>{};
    String keyFor(EntityDropChance drop) {
      final base =
          'drop-${drop.itemId.name}-${drop.rarity.name}'
          '${drop.locked ? '-locked' : ''}';
      var key = base;
      for (var n = 2; !seen.add(key); n++) {
        key = '$base-$n';
      }
      return key;
    }

    // commonest first within a section, the locked ones (no odds yet) last
    final drops = [...details.drops]
      ..sort((a, b) {
        if (a.locked != b.locked) return a.locked ? 1 : -1;
        return b.chance.compareTo(a.chance);
      });

    // each section's lines with the odds they sort by; one piece of gear
    // at several qualities is one card, at the odds of all of them
    final lines = <_DropGroup, List<(double, Widget)>>{};
    final gearByItem = <ItemId, List<(EntityDropChance, Key)>>{};
    for (final drop in drops) {
      final usedBy = crafting?.skillsUsing(drop.itemId) ?? const <SkillId>[];
      final group = _groupOf(drop, usedBy);
      final key = ValueKey(keyFor(drop));
      if (group == _DropGroup.gear && drop.itemId.build() is EquipmentItem) {
        (gearByItem[drop.itemId] ??= []).add((drop, key));
        continue;
      }
      (lines[group] ??= []).add((
        drop.chance,
        _DropRow(
          key: key,
          drop: drop,
          tags: _tagsFor(context, drop, group, usedBy),
          owned: inventory.getItemCount(drop.itemId),
        ),
      ));
    }
    for (final qualities in gearByItem.values) {
      final total = qualities.fold<double>(0, (sum, q) => sum + q.$1.chance);
      (lines[_DropGroup.gear] ??= []).add((
        total,
        _GearDropCard(
          key: qualities.length == 1 ? qualities.single.$2 : null,
          qualities: [
            for (final (drop, key) in qualities)
              _gearQuality(drop, key, equipment),
          ],
        ),
      ));
    }
    for (final rows in lines.values) {
      rows.sort((a, b) => b.$1.compareTo(a.$1));
    }

    // sections commonest first too: the drop a kill nearly always pays
    // leads the table, whatever kind of thing it is
    double best(_DropGroup g) => lines[g]!.first.$1;
    final order = lines.keys.toList()
      ..sort((a, b) {
        final byOdds = best(b).compareTo(best(a));
        return byOdds != 0 ? byOdds : a.index.compareTo(b.index);
      });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final group in order)
          Padding(
            key: ValueKey('drop-group-${group.name}'),
            padding: const EdgeInsets.only(top: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                HearthSectionLabel(group.title, hint: group.hint),
                const SizedBox(height: 6),
                for (final (_, row) in lines[group]!) row,
              ],
            ),
          ),
      ],
    );
  }

  /// One quality a wearable drop rolls: the piece at it, with its stats set
  /// against what wearing it would take off.
  _GearQuality _gearQuality(
    EntityDropChance drop,
    Key key,
    EquipmentController? equipment,
  ) {
    final piece = drop.itemId.build() as EquipmentItem;
    piece.quality = drop.rarity;
    final worn = equipment?.isEquipped(piece) ?? false;
    final baseline = equipment == null || worn
        ? null
        : equipment.counterpartFor(piece);
    return _GearQuality(
      key: key,
      drop: drop,
      piece: piece,
      chips: equipmentComparisonChips(
        piece,
        baseline,
        showDeltas: equipment != null && !worn,
      ),
    );
  }

  List<_DropTag> _tagsFor(
    BuildContext context,
    EntityDropChance drop,
    _DropGroup group,
    List<SkillId> usedBy,
  ) {
    final palette = context.palette;
    final def = drop.itemId.definition;
    final tags = <_DropTag>[];
    switch (group) {
      case _DropGroup.materials:
        for (final skill in usedBy) {
          tags.add(
            _DropTag(
              skillDisplayName(skill),
              leading: IconRenderer(size: 14, id: skill),
            ),
          );
        }
      case _DropGroup.potions:
        if (def is BuffItemDefinition) {
          for (final bonus in def.skillBonus.entries) {
            tags.add(
              _DropTag(
                '+${Util.formatShortCount(bonus.value)} ${skillDisplayName(bonus.key)}'
                ' · ${_shortDuration(def.duration)}',
                leading: IconRenderer(size: 14, id: bonus.key),
                color: context.gameColors.heal,
              ),
            );
          }
        }
      case _DropGroup.food:
        if (def is FoodItemDefinition) {
          tags.add(
            _DropTag(
              'Heals ${def.restoreAmount}'
              '${def.restoreSkill == SkillId.HITPOINTS ? ' HP' : ' ${skillDisplayName(def.restoreSkill)}'}',
              leading: IconRenderer(size: 14, id: def.restoreSkill),
              color: context.gameColors.heal,
            ),
          );
        }
      // junk is only ever sold, and anything else with no use of its own
      // is worth saying what it fetches rather than leaving bare
      case _DropGroup.junk:
      case _DropGroup.other:
        if (def.value > 0) {
          tags.add(
            _DropTag(
              'Sells for ${Util.formatShortCount(def.value)}g',
              leading: IconRenderer(size: 14, id: ItemId.COINS),
              color: palette.textMuted,
            ),
          );
        }
      case _DropGroup.gear:
        break;
    }
    // a drop is a range: the odds column can't say how many
    if (drop.hasCountRange || drop.minCount > 1) {
      tags.add(
        _DropTag(
          drop.hasCountRange
              ? '×${Util.formatShortCount(drop.minCount)}–${Util.formatShortCount(drop.maxCount)}'
              : '×${Util.formatShortCount(drop.minCount)}',
        ),
      );
    }
    // a layered roll lands on top of the main drop, so its odds are
    // independent of the rows above
    if (drop.bonus) tags.add(const _DropTag('bonus roll'));
    return tags;
  }
}

/// The odds a drop line ends on: its chance, or the level it opens at with
/// a lock when the player hasn't reached it.
class _DropOdds extends StatelessWidget {
  const _DropOdds({required this.drop, this.fontSize = 16});

  final EntityDropChance drop;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: fontSize,
      color: context.palette.text,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    if (!drop.locked) return Text(formatPercent(drop.chance), style: style);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.lock,
          size: fontSize * 0.8,
          color: context.palette.textMuted,
        ),
        const SizedBox(width: 3),
        Text(
          'Lv ${drop.lockedUntil}',
          style: style.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

/// One non-wearable drop: its tile framed by the quality it rolls, the name
/// with what the item is for under it, and the odds over how many you own.
class _DropRow extends StatelessWidget {
  const _DropRow({
    super.key,
    required this.drop,
    required this.tags,
    required this.owned,
  });

  final EntityDropChance drop;
  final List<_DropTag> tags;
  final int owned;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Opacity(
      // a fish past the player's level: in the table, but dimmed, with the
      // level it opens at where its odds would be
      opacity: drop.locked ? 0.5 : 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => showItemInfoDialog(context, drop.itemId),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                // no count on the badge: a drop is a range, and the tags
                // below are the ones that can say so
                ItemStackTile<ItemId>(
                  size: 48,
                  id: drop.itemId,
                  count: 0,
                  quality: drop.rarity,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        drop.name,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: palette.text,
                        ),
                      ),
                      if (tags.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Wrap(
                          spacing: 10,
                          runSpacing: 4,
                          children: [
                            for (final tag in tags)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (tag.leading != null) ...[
                                    tag.leading!,
                                    const SizedBox(width: 4),
                                  ],
                                  Flexible(
                                    child: Text(
                                      tag.label,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: tag.color ?? palette.textMuted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _DropOdds(drop: drop),
                    const SizedBox(height: 3),
                    Text(
                      'own ${Util.formatShortCount(owned)}',
                      style: TextStyle(fontSize: 12, color: palette.textMuted),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One quality of a wearable drop, as [_GearDropCard] shows it.
class _GearQuality {
  const _GearQuality({
    required this.key,
    required this.drop,
    required this.piece,
    required this.chips,
  });

  final Key key;
  final EntityDropChance drop;
  final EquipmentItem piece;
  final List<Widget> chips;
}

/// A wearable drop: the piece at its commonest quality, named in that
/// quality's colour, with its slot and its stat chips against what is worn.
/// A piece that drops at several qualities lists each under it as a pill
/// with its own odds, which opens that quality's details.
class _GearDropCard extends StatelessWidget {
  const _GearDropCard({super.key, required this.qualities});

  /// Commonest first.
  final List<_GearQuality> qualities;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final radius = BorderRadius.circular(16);
    final lead = qualities.first;
    final several = qualities.length > 1;
    final total = qualities.fold<double>(0, (sum, q) => sum + q.drop.chance);
    return Opacity(
      opacity: lead.drop.locked ? 0.5 : 1,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: palette.surface,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: palette.border, width: 1.5),
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: () => showEquipmentInfoDialog(context, lead.piece),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ItemStackTile<ItemId>(
                    size: 60,
                    id: lead.drop.itemId,
                    count: 0,
                    quality: lead.drop.rarity,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Expanded(
                              child: Text(
                                lead.drop.name,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                  color:
                                      rarityTextColor(lead.drop.rarity) ??
                                      palette.text,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (several)
                              Text(
                                formatPercent(total),
                                style: TextStyle(
                                  fontSize: 13,
                                  color: palette.text,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              )
                            else
                              _DropOdds(drop: lead.drop, fontSize: 13),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          equipmentSlotLabel(lead.piece),
                          style: TextStyle(
                            fontSize: 13,
                            color: palette.textMuted,
                          ),
                        ),
                        if (lead.chips.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Wrap(spacing: 6, runSpacing: 6, children: lead.chips),
                        ],
                        if (several) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final q in qualities)
                                _QualityPill(quality: q),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One quality a piece drops at: its name in its colour and its odds.
/// Tapping it opens the piece at that quality.
class _QualityPill extends StatelessWidget {
  const _QualityPill({required this.quality});

  final _GearQuality quality;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final rarity = quality.drop.rarity;
    final color = rarityBorderColor(rarity) ?? palette.textMuted;
    return Material(
      key: quality.key,
      color: palette.surfaceSunken,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(color: color.withValues(alpha: 0.7)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => showEquipmentInfoDialog(context, quality.piece),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: rarity.label.isEmpty ? 'Common' : rarity.label,
                  style: TextStyle(
                    color: rarityTextColor(rarity) ?? palette.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextSpan(
                  text: '  ${formatPercent(quality.drop.chance)}',
                  style: TextStyle(color: palette.text),
                ),
              ],
            ),
            style: const TextStyle(
              fontSize: 12.5,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}

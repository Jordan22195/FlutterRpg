import '../utilities/util.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../catalogs/items/items.dart';
import '../controllers/crafting_controller.dart';
import '../controllers/equipment_controller.dart';
import '../controllers/inventory_controller.dart';
import '../controllers/world_controller.dart';
import '../data/recipe_details.dart';
import '../theme/hearth_theme.dart';
import 'equipment_info_dialog.dart';
import 'equipment_picker.dart';
import 'explore_card.dart';
import 'info_section.dart';
import 'item_detail_parts.dart';
import 'item_stack_tile.dart';
import 'stat_chip.dart';

/// The details page for one recipe: what it makes and what that does, its
/// ingredients against what you hold and where each comes from, the odds
/// behind a craft — gear by the quality it can come out at, a bonus-output
/// recipe by how many it yields — and the rates an hour of it is worth.
void showRecipeDetailDialog(BuildContext context, String recipeId) {
  final crafting = context.read<CraftingController>();
  final inventory = context.read<InventoryController>();
  showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final palette = context.palette;
      return AlertDialog(
        key: ValueKey('recipe-detail-$recipeId'),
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
            // the bag moves under it while it is open (a craft running on
            // another screen), and the held counts have to follow
            child: ListenableBuilder(
              listenable: Listenable.merge([crafting, inventory]),
              builder: (_, _) => RecipeDetailBody(recipeId: recipeId),
            ),
          ),
        ),
      );
    },
  );
}

/// The body of [showRecipeDetailDialog], sized to its content.
class RecipeDetailBody extends StatelessWidget {
  const RecipeDetailBody({
    super.key,
    required this.recipeId,
    this.showClose = true,
  });

  final String recipeId;

  /// Off in the bench's info tab, which is not a route of its own.
  final bool showClose;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final crafting = context.read<CraftingController>();
    final details = crafting.recipeDetails(recipeId);
    if (!details.isReal) return const SizedBox.shrink();

    final recipe = details.recipe;
    final output = recipe.output.first.id;
    final open = crafting.meetsRecipeLevelRequirement(recipeId);
    final craftsPerHour = crafting.craftsPerHour(recipeId);
    final skill = skillDisplayName(recipe.skill);
    final bonusYield = recipe.rollsBonusOutput && details.hasOdds;
    final averageYield = bonusYield
        ? details.outcomes.fold<double>(
            0,
            (sum, o) => sum + o.chance * o.minCount,
          )
        : recipe.output.first.count.toDouble();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DetailHeader(
          tile: ItemStackTile<ItemId>(
            size: 64,
            id: output,
            count: 0,
            showInfoDialogOnTap: false,
          ),
          name: recipe.name,
          showClose: showClose,
          subtitle: 'Recipe · $skill Lv ${recipe.levelRequirement}',
          extraLines: [
            if (!open)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Row(
                  key: const ValueKey('recipe-detail-locked'),
                  children: [
                    Icon(Icons.lock, size: 12, color: statLossColor),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'Needs $skill ${recipe.levelRequirement}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: statLossColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),

        // a potion or a food: what the thing it makes does
        for (final card in consumableEffectCards(output.definition))
          Padding(padding: const EdgeInsets.only(top: 16), child: card),

        if (details.materials.isNotEmpty) ...[
          const SizedBox(height: 18),
          const HearthSectionLabel('Ingredients'),
          const SizedBox(height: 4),
          for (final m in details.materials) _IngredientRow(material: m),
        ],

        if (details.hasOdds) ...[
          const SizedBox(height: 18),
          if (details.rollsQuality)
            _QualityOdds(details: details, output: output)
          else if (bonusYield)
            _YieldOdds(details: details, average: averageYield)
          else
            _OutcomeOdds(details: details),
        ],

        const SizedBox(height: 16),
        hearthTileRow([
          if (bonusYield)
            HearthStatTile(
              label: 'Made / hour',
              value: (craftsPerHour * averageYield).toStringAsFixed(0),
            ),
          HearthStatTile(
            label: 'Crafts / hour',
            value: craftsPerHour.toStringAsFixed(0),
          ),
          HearthStatTile(
            label: 'Xp / hour',
            value: (craftsPerHour * recipe.xp).toStringAsFixed(0),
            valueColor: context.gameColors.xp,
          ),
        ]),
        const SizedBox(height: 8),
        hearthTileRow([
          HearthStatTile(
            label: 'Xp',
            value: '+${formatXp(recipe.xp)}',
            valueColor: context.gameColors.xp,
          ),
          HearthStatTile(
            label: 'Time',
            value: craftsPerHour <= 0
                ? '–'
                : '${(3600 / craftsPerHour).toStringAsFixed(1)}s',
          ),
          HearthStatTile(
            key: const ValueKey('recipe-can-craft'),
            label: 'Can craft',
            value: '${details.craftableCount}',
            valueColor: details.craftableCount > 0
                ? palette.text
                : statLossColor,
          ),
        ]),
      ],
    );
  }
}

/// One ingredient: its tile (outlined red when you're short), where it
/// comes from, and how many you hold of what one craft takes. Tapping it
/// opens the item.
class _IngredientRow extends StatelessWidget {
  const _IngredientRow({required this.material});

  final RecipeMaterial material;

  /// Where [item] comes from, in a few words: the recipe that makes it, or
  /// the first monster you know drops it.
  static String? _sourceLine(BuildContext context, ItemId item) {
    final crafting = maybeReadProvider<CraftingController>(context);
    final made = crafting?.recipesMaking(item) ?? const [];
    if (made.isNotEmpty) {
      final r = made.first;
      return 'Crafted · ${skillDisplayName(r.skill)} ${r.levelRequirement}';
    }
    final world = maybeReadProvider<WorldController>(context);
    for (final s in world?.dropSources(item) ?? const []) {
      if (!s.known) continue;
      return [
        s.entity.definition.name,
        if (s.zone != null) s.zone!.definition.name,
      ].join(' · ');
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final source = _sourceLine(context, material.itemId);
    return InkWell(
      key: ValueKey('recipe-ingredient-${material.itemId.name}'),
      borderRadius: BorderRadius.circular(10),
      onTap: () => showItemInfoDialog(context, material.itemId),
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: palette.divider)),
        ),
        child: Row(
          children: [
            ItemStackTile<ItemId>(
              size: 40,
              id: material.itemId,
              count: 0,
              showInfoDialogOnTap: false,
              borderColor: material.isShort ? statLossColor : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    material.name,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: palette.text,
                    ),
                  ),
                  if (source != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      source,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: palette.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: Util.formatShortCount(material.held),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: material.isShort ? statLossColor : palette.text,
                    ),
                  ),
                  TextSpan(
                    text: ' / ${Util.formatShortCount(material.required)}',
                    style: TextStyle(color: palette.textMuted),
                  ),
                ],
              ),
              key: const ValueKey('recipe-ingredient-count'),
              style: const TextStyle(
                fontSize: 15,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            Icon(Icons.chevron_right, size: 18, color: palette.chevron),
          ],
        ),
      ),
    );
  }
}

/// Gear: one card per quality the craft can land on, the piece at that
/// quality with its stats against what you wear, and its chance.
class _QualityOdds extends StatelessWidget {
  const _QualityOdds({required this.details, required this.output});

  final RecipeDetails details;
  final ItemId output;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final equipment = maybeReadProvider<EquipmentController>(context);
    final rows = [
      for (final o in details.outcomes)
        if (o.quality != null && o.chance > 0) o,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HearthSectionLabel(
          'Quality odds',
          hint:
              'at ${skillDisplayName(details.skill)} '
              '${details.effectiveSkillLevel}',
        ),
        const SizedBox(height: 8),
        for (final o in rows)
          Builder(
            builder: (context) {
              final piece = output.build();
              if (piece is! EquipmentItem) return const SizedBox.shrink();
              piece.quality = o.quality!;
              final worn = equipment?.isEquipped(piece) ?? false;
              final baseline = equipment == null || worn
                  ? null
                  : equipment.counterpartFor(piece);
              final radius = BorderRadius.circular(14);
              return Padding(
                key: ValueKey('recipe-quality-${o.quality!.name}'),
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: palette.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: radius,
                    side: BorderSide(color: palette.border, width: 1.5),
                  ),
                  child: InkWell(
                    borderRadius: radius,
                    onTap: () => showEquipmentInfoDialog(context, piece),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ItemStackTile<ItemId>(
                            size: 52,
                            id: output,
                            count: 0,
                            quality: o.quality,
                            showInfoDialogOnTap: false,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        piece.displayName,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w600,
                                          color:
                                              rarityTextColor(o.quality!) ??
                                              palette.text,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      formatPercent(o.chance),
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: palette.text,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${o.label} · ${equipmentSlotLabel(piece)}',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: palette.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: equipmentComparisonChips(
                                    piece,
                                    baseline,
                                    showDeltas: equipment != null && !worn,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

/// A bonus-output recipe (potions, bars): how many one craft yields at
/// each quality it can roll, and the average.
class _YieldOdds extends StatelessWidget {
  const _YieldOdds({required this.details, required this.average});

  final RecipeDetails details;
  final double average;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final output = details.recipe.output.first.id;
    final made = output.definition is BuffItemDefinition ? 'Potions' : 'Made';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HearthSectionLabel(
          '$made per craft',
          hint:
              'avg ${average.toStringAsFixed(1)} at '
              '${skillDisplayName(details.skill)} '
              '${details.effectiveSkillLevel}',
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.border, width: 1.5),
          ),
          child: Column(
            children: [
              for (final o in details.outcomes)
                Padding(
                  key: ValueKey('recipe-yield-${o.quality?.name ?? o.label}'),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 44,
                        child: Text(
                          '×${Util.formatShortCount(o.minCount)}',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: palette.text,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          o.quality == null || o.quality!.label.isEmpty
                              ? 'Common'
                              : o.quality!.label,
                          style: TextStyle(
                            fontSize: 14,
                            color: o.quality == null
                                ? palette.textMuted
                                : rarityTextColor(o.quality!) ??
                                      palette.textMuted,
                          ),
                        ),
                      ),
                      Text(
                        formatPercent(o.chance),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: palette.text,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Anything else with odds (cooking's burn chance): each output it can
/// land on, and its chance.
class _OutcomeOdds extends StatelessWidget {
  const _OutcomeOdds({required this.details});

  final RecipeDetails details;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const HearthSectionLabel('Outcome'),
        const SizedBox(height: 4),
        for (final o in details.outcomes)
          ConstrainedBox(
            key: ValueKey('recipe-outcome-${o.itemId?.name ?? o.label}'),
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              children: [
                if (o.itemId != null) ...[
                  ItemStackTile<ItemId>(size: 36, id: o.itemId!, count: 0),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(
                    o.label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 14.5, color: palette.text),
                  ),
                ),
                if (o.hasCountRange)
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Text(
                      '${Util.formatShortCount(o.minCount)}–${Util.formatShortCount(o.maxCount)}',
                      style: TextStyle(fontSize: 13, color: palette.textMuted),
                    ),
                  ),
                Text(
                  formatPercent(o.chance),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: palette.text,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

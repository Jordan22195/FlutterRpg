import 'package:flutter/material.dart';
import 'package:rpg/widgets/action_timer.dart';
import 'package:rpg/widgets/travel_row.dart';
import 'package:rpg/controllers/world_controller.dart';
import 'package:provider/provider.dart';

import '../controllers/enchanting_controller.dart';
import '../catalogs/items/items.dart';
import '../data/ObjectStack.dart';
import '../data/skill_data.dart';
import '../widgets/equipment_card.dart';
import '../widgets/inventory_grid.dart';
import '../widgets/recipe_picker_sheet.dart';
import '../widgets/recipe_card.dart';
import '../widgets/segmented_tabs.dart';
import '../widgets/list_row.dart' show SectionLabel;
import '../widgets/equipment_info_dialog.dart';
import '../catalogs/enchantments/enchantments.dart';
import '../widgets/item_stack_tile.dart';
import '../widgets/primary_button.dart';
import '../data/skill_category.dart' show skillRingColor;
import '../widgets/skill_ring_row.dart';
import '../theme/game_colors.dart';
import '../theme/hearth_theme.dart';
import '../theme/hearth_text.dart';
import '../catalogs/entities/entities.dart';
import '../widgets/explore_card.dart' show skillDisplayName;
import '../widgets/action_dock.dart';
import '../widgets/art_header.dart';
import '../widgets/icon_renderer.dart';
import '../widgets/scene_backdrop.dart';
import '../widgets/sprite_frame.dart';
import '../widgets/stage_buff_icons.dart';
import '../widgets/stage_panel.dart';

/// The enchanting bench. Follows the crafting screen format: pick a
/// recipe (an enchant tier or disenchant), pick a target item from the
/// inventory, then run the action with the Action/Stop buttons.
class EnchantingScreen extends StatelessWidget {
  const EnchantingScreen({super.key});

  // the standard recipe picker sheet. selecting a recipe only selects it
  void _showRecipePicker(
    BuildContext context,
    EnchantingController controller,
  ) {
    showEnchantPickerSheet(
      context,
      recipes: controller.recipes(),
      disenchantSelected: controller.disenchantSelected,
      selectedRecipeId: controller.selectedRecipeId,
      have: controller.materialCount,
      onSelected: controller.selectRecipe,
    );
  }

  // target picker dialog, same format as the equipment selection dialog.
  // selecting an item only selects it
  void _showTargetPicker(
    BuildContext context,
    EnchantingController controller,
  ) {
    final equipment = controller.equipmentList();
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Select Item'),
          content: SizedBox(
            width: double.maxFinite,
            child: equipment.isEmpty
                ? const Text('No equipment in inventory.')
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: equipment.length,
                    itemBuilder: (context, i) {
                      final item = equipment[i];
                      return EquipmentCard(
                        item: item,
                        // worn gear leads the list; the pill says which
                        // rows those are
                        equipped: controller.isEquipped(item),
                        onTap: () {
                          controller.selectTarget(item);
                          Navigator.of(ctx).pop();
                        },
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<EnchantingController>();
    final selectedRecipe = controller.selectedRecipe;
    final disenchantSelected = controller.disenchantSelected;
    final target = controller.selectedTarget;

    // an enchant tier (not disenchant) is picked
    final enchanting = !disenchantSelected && selectedRecipe != null;
    final recipeTile = _RecipeTile(
      key: const ValueKey('enchant-recipe-tile'),
      disenchant: disenchantSelected,
      recipe: selectedRecipe,
      have: controller.materialCount,
      onTap: () => _showRecipePicker(context, controller),
    );
    final targetTile = _TargetTile(
      key: const ValueKey('enchant-target-tile'),
      item: target,
      equipped: target != null && controller.isEquipped(target),
      onTap: () => _showTargetPicker(context, controller),
    );

    final zone = context.watch<WorldController>().viewedZoneDefinition();
    final topPadding = MediaQuery.paddingOf(context).top;

    // the zone stands behind the whole screen, blurred and dark, with every
    // panel on glass over it: the same frame the crafting screen uses
    return Stack(
      fit: StackFit.expand,
      children: [
        SceneBackdrop(asset: zone.iconAsset),
        Theme(
          data: hearthTheme(context.palette.glass()),
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                SizedBox(
                  height: ArtHeader.collapsedHeight(topPadding),
                  child: ArtHeader(
                    title: 'Enchanting Bench',
                    subtitle: zone.name,
                    collapse: 1,
                    transparent: true,
                    artAsset: zone.iconAsset.isEmpty ? null : zone.iconAsset,
                    backLabel: 'Back to ${zone.name}',
                    trailing: ArtHeaderChip(
                      icon: IconRenderer(size: 16, id: SkillId.ENCHANTING),
                      label: skillDisplayName(SkillId.ENCHANTING),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    children: [
                      // the bench on a crafting-tinted stage, the active
                      // buffs in its corner
                      StagePanel(
                        tint: context.palette.craftingTint,
                        height: 148,
                        sprite: SpriteFrame.sprite(
                          EntityId.ENCHANTING_BENCH,
                          size: 116,
                        ),
                        buffs: StageBuffIcons.ifAny(context),
                      ),
                      const SizedBox(height: 4),
                      // the recipe and the item it is run on stand side by
                      // side, as the firepit's two tiles do; each opens its
                      // picker. the two always match in height: a tier whose
                      // cost pills wrap onto a second row grows both
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const _SectionLabel('Recipe'),
                                  Expanded(child: recipeTile),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const _SectionLabel('Item'),
                                  Expanded(child: targetTile),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      // what a press does: one action, re-roll the piece over
                      // and over, or work through its stack
                      SegmentedTabs<EnchantRepeat>(
                        key: const ValueKey('enchant-repeat-toggle'),
                        compact: true,
                        height: 36,
                        segments: const [
                          TabSegment(
                            value: EnchantRepeat.single,
                            label: 'Single',
                            icon: Icon(Icons.looks_one_outlined, size: 16),
                          ),
                          TabSegment(
                            value: EnchantRepeat.auto,
                            label: 'Auto',
                            icon: Icon(Icons.repeat, size: 16),
                          ),
                          TabSegment(
                            value: EnchantRepeat.stack,
                            label: 'Stack',
                            icon: Icon(Icons.layers_outlined, size: 16),
                          ),
                        ],
                        selected: controller.repeat,
                        onChanged: controller.setRepeat,
                      ),
                      const SizedBox(height: 16),

                      // a bench a zone away is walked to first: its row is the road
                      // there until the player arrives
                      if (context.watch<WorldController>().isViewingCurrentZone)
                        ActionTimerRow(
                          label: 'Enchanting',
                          color: skillRingColor(SkillId.ENCHANTING),
                          progress: controller.enchantProgress,
                          interval: controller.enchantInterval,
                        )
                      else
                        const TravelRow(),
                      const SizedBox(height: 12),
                      const ActivitySkillRingRow(
                        skills: [SkillId.ENCHANTING],
                        spacing: 14,
                      ),
                      const SizedBox(height: 12),

                      // yield preview while disenchanting is selected
                      if (disenchantSelected && target != null)
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: Row(
                            children: [
                              const Text('Yields per action:  '),
                              ItemStackTile(
                                size: 40,
                                count:
                                    controller
                                        .previewDisenchant(target)
                                        ?.count ??
                                    0,
                                id: controller.previewDisenchant(target)?.id,
                                showInfoDialogOnTap: false,
                              ),
                            ],
                          ),
                        ),

                      // an enchant tier shows the piece it last rolled, as the
                      // item picker draws it; disenchanting shows this bench
                      // session's materials in one grid
                      if (enchanting)
                        _EnchantedItemCard(
                          key: const ValueKey('enchant-result-card'),
                          item: controller.lastEnchanted,
                        )
                      else
                        _SessionResultsCard(
                          items: controller.sessionResults(),
                          equipment: controller.sessionEquipment(),
                        ),
                    ],
                  ),
                ),
                ActionDock(
                  buttons: ActionButtonRow(
                    padding: EdgeInsets.zero,
                    actionButton: ActionOrTravelButton(
                      enabled: controller.selectionReady(),
                      label: disenchantSelected ? 'Disenchant' : 'Enchant',
                      showLabel: true,
                      isActive: controller.isEnchanting,
                      startActionFunction: () {
                        controller.startEnchantingAction();
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// What this bench session has produced, or a note that it hasn't yet.
/// Sized like the crafting panel's output tab so the two benches read the
/// same way.
class _SessionResultsCard extends StatelessWidget {
  const _SessionResultsCard({required this.items, required this.equipment});

  final List<ObjectStack> items;
  final List<EquipmentItem> equipment;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty && equipment.isEmpty) {
      return Card(
        child: SizedBox(
          height: 80,
          child: Center(
            child: Text(
              'Nothing enchanted this session',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.4),
              ),
            ),
          ),
        ),
      );
    }
    return Card(
      child: InventoryGrid(
        items: items,
        equipment: equipment,
        shrinkWrap: true,
      ),
    );
  }
}

/// The piece the latest enchant produced, drawn as the item picker's rows
/// are; a note until the bench has enchanted something.
class _EnchantedItemCard extends StatelessWidget {
  const _EnchantedItemCard({super.key, required this.item});

  final EquipmentItem? item;

  @override
  Widget build(BuildContext context) {
    final it = item;
    if (it == null) {
      return Card(
        child: SizedBox(
          height: 68,
          child: Center(
            child: Text(
              'Nothing enchanted this session',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.4),
              ),
            ),
          ),
        ),
      );
    }
    return EquipmentCard(
      item: it,
      onTap: () => showEquipmentInfoDialog(context, it),
    );
  }
}

const double _tileHeight = 80;

/// The enchant mark on the recipe tile: smaller than an item's frame, so
/// the cost pills fit on a row of their own beneath it.
const double _recipeIconSize = 36;

/// Names one of the bench's two tiles.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 8, 2, 8),
      child: SectionLabel(text),
    );
  }
}

/// The card every bench tile sits on, tapped to open its picker.
class _TileCard extends StatelessWidget {
  const _TileCard({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _tileHeight),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 10, 8),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// The picked enchant tier (its name and what one costs) or disenchant.
/// An empty slot is a prompt to pick one.
class _RecipeTile extends StatelessWidget {
  const _RecipeTile({
    super.key,
    required this.disenchant,
    required this.recipe,
    required this.have,
    required this.onTap,
  });

  final bool disenchant;
  final EnchantRecipe? recipe;
  final int Function(ItemId) have;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = recipe;
    if (!disenchant && r == null) {
      return _EmptyTile(text: 'Select a recipe', onTap: onTap);
    }
    final palette = context.palette;
    final tint = SpriteFrame.tintFor(context, SpriteKind.crafting);
    final subtitle = disenchant
        ? 'Destroy for materials'
        : '+${r!.statTotal} random stats';
    return _TileCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // the tier's mark, its name and what it does
          Row(
            children: [
              Container(
                width: _recipeIconSize,
                height: _recipeIconSize,
                decoration: BoxDecoration(
                  color: tint.fill,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: tint.border),
                ),
                child: Icon(
                  disenchant ? Icons.auto_fix_off : Icons.auto_awesome,
                  size: 20,
                  color: palette.text,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      disenchant ? 'Disenchant' : r!.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: HearthText.rowTitle.copyWith(fontSize: 13),
                    ),
                    Text(
                      subtitle,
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
            ],
          ),
          // what one costs against what the bag holds, flagged red when it is
          // short: the picker's own pills, given the tile's full width
          if (!disenchant) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final input in r!.inputs.entries)
                  IngredientChip(
                    id: input.key,
                    have: have(input.key),
                    needed: input.value,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// The piece the bench works on: its quality-framed icon, its name in its
/// quality's colour and its stats. An empty slot is a prompt to pick one.
class _TargetTile extends StatelessWidget {
  const _TargetTile({
    super.key,
    required this.item,
    required this.equipped,
    required this.onTap,
  });

  final EquipmentItem? item;
  final bool equipped;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final it = item;
    if (it == null) return _EmptyTile(text: 'Select an item', onTap: onTap);
    final palette = context.palette;
    return _TileCard(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // worn gear is enchanted in place; a badge on its corner says so
          Stack(
            clipBehavior: Clip.none,
            children: [
              ItemStackTile(
                size: RecipeTile.size,
                id: it.id,
                count: it.count,
                borderColor: rarityBorderColor(it.quality),
                onTap: () => showEquipmentInfoDialog(context, it),
              ),
              if (equipped)
                Positioned(
                  left: -4,
                  top: -4,
                  child: Tooltip(
                    message: 'Equipped',
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: palette.bg,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.check_circle,
                        size: 14,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  it.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: HearthText.rowTitle.copyWith(
                    fontSize: 13,
                    color: rarityTextColor(it.quality),
                  ),
                ),
                const SizedBox(height: 3),
                // one line however many stats it has, scrolled when they
                // run past the tile's edge
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final stat in it.effectiveSkillBonus.entries)
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconRenderer(size: 14, id: stat.key),
                              const SizedBox(width: 1),
                              Text(
                                '${stat.value}',
                                style: HearthText.rowMeta.copyWith(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: palette.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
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

/// A picker tile with nothing in it: a prompt to pick.
class _EmptyTile extends StatelessWidget {
  const _EmptyTile({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _tileHeight),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_circle_outline, color: palette.textMuted),
              const SizedBox(height: 6),
              Text(
                text,
                style: HearthText.rowMeta.copyWith(color: palette.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

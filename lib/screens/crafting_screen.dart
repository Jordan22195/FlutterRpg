import 'package:flutter/material.dart';
import 'package:rpg/widgets/action_timer.dart';
import 'package:provider/provider.dart';
import 'package:rpg/controllers/crafting_controller.dart';
import 'package:rpg/catalogs/recipes/recipes.dart';
import 'package:rpg/widgets/crafting_info_panel.dart';
import 'package:rpg/widgets/recipe_picker_sheet.dart';
import 'package:rpg/widgets/recipe_card.dart';
import 'package:rpg/widgets/primary_button.dart';
import 'package:rpg/widgets/skill_ring_row.dart';

import '../controllers/world_controller.dart';
import '../data/skill_category.dart';
import '../theme/game_colors.dart';
import '../theme/hearth_theme.dart';
import '../widgets/action_dock.dart';
import '../widgets/art_header.dart';
import '../widgets/scene_backdrop.dart';
import '../widgets/explore_card.dart';
import '../widgets/icon_renderer.dart';
import '../widgets/sprite_frame.dart';
import '../widgets/stage_panel.dart';
import '../widgets/travel_row.dart';
import '../widgets/stage_buff_icons.dart';

class CraftingScreen extends StatefulWidget {
  const CraftingScreen({super.key});

  @override
  State<CraftingScreen> createState() => _CraftingScreenState();
}

/*
crafting screen contents:
-the zone's art strip, naming the station and the skill it trains
-the station on a stage
-recipe card that shows currently selected recipe, and opens recipe picker dialog on tap
-the crafting timer and the skill rings
-tabbed panel of items crafted this session, active buffs, and recipe stats
*/

class _CraftingScreenState extends State<CraftingScreen>
    with TickerProviderStateMixin {
  void _showRecipePicker(
    BuildContext context,
    CraftingController controller,
    List<CraftingRecipe> recipes,
  ) {
    showRecipePickerSheet(
      context,
      title: controller.stationEntityId.definition.name,
      skill: controller.getCraftingEntitySkillId(),
      recipes: recipes,
      onSelected: (r) => controller.selectRecipe(r.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CraftingController>();
    final skillId = controller.getCraftingEntitySkillId();
    final station = controller.stationEntityId;
    final selectedRecipeId = controller.selectedRecipeId;
    final recipeList = controller.availableRecipes();
    final canCraft =
        selectedRecipeId.isNotEmpty &&
        controller.getMaxNumberCraftsForRecipe(selectedRecipeId) > 0;

    final zone = context.watch<WorldController>().viewedZoneDefinition();
    final topPadding = MediaQuery.paddingOf(context).top;

    // the zone stands behind the whole screen, blurred and dark, and every
    // panel lies over it on glass, as on the encounter screens; the top is
    // left open, so the art runs up behind the status bar as on the zone
    // screen this one opens from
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
                    title: station.definition.name,
                    subtitle: zone.name,
                    collapse: 1,
                    transparent: true,
                    artAsset: zone.iconAsset.isEmpty ? null : zone.iconAsset,
                    backLabel: 'Back to ${zone.name}',
                    // the skill this station trains
                    trailing: ArtHeaderChip(
                      icon: IconRenderer(size: 16, id: skillId),
                      label: skillDisplayName(skillId),
                    ),
                  ),
                ),

                Expanded(
                  child: ListView(
                    // no room under the tabs: a screen whose content fits springs
                    // back to rest when dragged, instead of settling scrolled
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    children: [
                      // the station itself, on a crafting-tinted stage
                      StagePanel(
                        tint: context.palette.craftingTint,
                        height: 148,
                        sprite: SpriteFrame.sprite(station, size: 116),
                        buffs: StageBuffIcons.ifAny(context),
                      ),
                      const SizedBox(height: 12),

                      // the selected recipe, drawn as the picker draws it; an empty
                      // slot keeps the plain prompt card. a selection is never
                      // locked, so the card always opens the picker
                      if (selectedRecipeId.isEmpty)
                        RecipeCard(
                          recipeId: selectedRecipeId,
                          onTap: () => _showRecipePicker(
                            context,
                            controller,
                            recipeList,
                          ),
                        )
                      else
                        RecipePickerCard(
                          recipe: controller.getRecipe(selectedRecipeId),
                          skill: skillId,
                          locked: false,
                          onTap: () => _showRecipePicker(
                            context,
                            controller,
                            recipeList,
                          ),
                        ),
                      const SizedBox(height: 16),

                      // the station has no target and no health, so the action
                      // timer is a row of its own above the rings — the same slot
                      // the explore screen gives it
                      // a station a zone away is walked to first: its row is the
                      // road there until the player arrives
                      if (context.watch<WorldController>().isViewingCurrentZone)
                        ActionTimerRow(
                          label: 'Crafting',
                          color: skillRingColor(skillId),
                          progress: controller.craftProgress,
                          interval: controller.craftInterval,
                        )
                      else
                        const TravelRow(),
                      const SizedBox(height: 12),

                      // the skills this station trains stay in view whichever tab
                      // is open
                      ActivitySkillRingRow(skills: [skillId], spacing: 14),
                      const SizedBox(height: 16),

                      // this session's output, the active buffs and the recipe
                      // stats share one slot, switched by tab
                      CraftingInfoPanel(
                        items: controller.craftedItems(),
                        equipment: controller.craftedEquipment(),
                        recipeId: selectedRecipeId,
                      ),
                    ],
                  ),
                ),

                ActionDock(
                  travelMap: true,
                  buttons: ActionButtonRow(
                    padding: EdgeInsets.zero,
                    actionButton: ActionOrTravelButton(
                      enabled: canCraft,
                      label: "Craft",
                      showLabel: true,
                      // running only when the selected recipe is the one being
                      // made: picking another mid-craft puts the button at rest
                      isActive: () =>
                          controller.isCraftingHere() &&
                          controller.activeRecipeId ==
                              controller.selectedRecipeId,
                      startActionFunction: () {
                        controller.startCraftingAction();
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

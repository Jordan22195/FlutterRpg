import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/crafting_controller.dart';
import '../theme/hearth_theme.dart';
import 'recipe_detail_dialog.dart';

/// The recipe on the bench, in the crafting panel's info tab: the same page
/// a recipe opens to from an item ([RecipeDetailBody]), without the close
/// button, since the tab is not a route of its own.
///
/// Sizes to its content, so it drops into the bench panel's info tab as
/// readily as into a scrolling page.
class RecipeInfoBody extends StatelessWidget {
  const RecipeInfoBody({super.key, required this.recipeId});

  final String recipeId;

  @override
  Widget build(BuildContext context) {
    // the bench's rates and the held counts move as it crafts
    final crafting = context.watch<CraftingController>();
    if (!crafting.recipeDetails(recipeId).isReal) {
      return SizedBox(
        height: 80,
        child: Center(
          child: Text(
            'No recipe selected',
            style: TextStyle(fontSize: 12, color: context.palette.textMuted),
          ),
        ),
      );
    }
    return RecipeDetailBody(recipeId: recipeId, showClose: false);
  }
}

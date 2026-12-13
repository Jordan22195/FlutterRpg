import 'package:flutter/foundation.dart';

import '../catalogs/enchantments/enchantment_catalog.dart';
import '../catalogs/recipes/recipe_catalog.dart';
import '../data/activity_history_data.dart';
import '../data/bound_action.dart';
import '../services/activity_history_service.dart';
import '../systems/activity_history_system.dart';

/// Hands the save's activity log to the history screen.
class ActivityHistoryController extends ChangeNotifier {
  final ActivityHistorySystem _system;
  final ActivityHistoryService _service;
  final RecipeCatalog _recipes;
  final EnchantmentCatalog _enchantments;

  ActivityHistoryController({
    required ActivityHistorySystem system,
    required ActivityHistoryService service,
    required RecipeCatalog recipeCatalog,
    required EnchantmentCatalog enchantmentCatalog,
  }) : _system = system,
       _service = service,
       _recipes = recipeCatalog,
       _enchantments = enchantmentCatalog {
    _system.onChanged = notifyListeners;
  }

  /// Every entry, newest first.
  List<ActivityLogEntry> get entries =>
      List.unmodifiable(_system.data.entries.reversed);

  /// What the entry was, in a line: "Chopped Oak Tree in Southglen".
  String headline(ActivityLogEntry entry) => _service.headline(
    entry,
    recipeName: (id) => entry.key.kind == BoundActionKind.ENCHANT
        ? _enchantmentName(id)
        : _recipes.hasRecipe(id)
        ? _recipes.recipeById(id).name
        : id,
  );

  /// The entry's totals in a line; empty when it has none.
  String summary(ActivityLogEntry entry) => _service.summary(entry);

  String _enchantmentName(String id) =>
      _enchantments.recipeById(id)?.name ?? id;

  @override
  void dispose() {
    _system.onChanged = null;
    super.dispose();
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../catalogs/enchantments/enchantments.dart';
import '../catalogs/entities/entities.dart';
import '../catalogs/items/items.dart';
import '../catalogs/recipes/recipes.dart';
import '../controllers/crafting_controller.dart';
import '../controllers/inventory_controller.dart';
import '../controllers/player_data_controller.dart';
import '../data/skill_data.dart';
import '../controllers/world_controller.dart';
import '../data/drop_source.dart';
import '../screens/entity_opener.dart';
import '../theme/hearth_text.dart';
import '../theme/hearth_theme.dart';
import 'entity_info_dialog.dart';
import 'explore_card.dart';
import 'icon_renderer.dart';
import 'info_sheet.dart';
import 'item_stack_tile.dart';
import 'recipe_detail_dialog.dart';
import 'stat_chip.dart';
import '../utilities/util.dart';

/// The pieces the item, gear and monster detail pages are built from, so
/// all of them read as one kind of page: a section label, small stat tiles,
/// a header with a close button, an effect card, recipe cards and the
/// "Dropped by" list.

/// A controller the screen may not provide (a bare widget test, say); the
/// part of a page built off it is left out rather than failing.
T? maybeReadProvider<T>(BuildContext context) {
  try {
    return Provider.of<T>(context, listen: false);
  } on ProviderNotFoundException {
    return null;
  }
}

/// A section heading in the Hearth style, upper-cased, with an optional
/// note pinned to the right ("vs. equipped") or a widget beside it.
class HearthSectionLabel extends StatelessWidget {
  const HearthSectionLabel(this.title, {super.key, this.hint, this.trailing});

  final String title;
  final String? hint;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                title.toUpperCase(),
                style: HearthText.sectionLabel.copyWith(
                  color: palette.textMuted,
                ),
              ),
              ?trailing,
            ],
          ),
        ),
        // pinned to the right edge, capped so a long note can't squeeze
        // the heading out
        if (hint != null && hint!.isNotEmpty) ...[
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 180),
            child: Text(
              hint!,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: palette.textMuted),
            ),
          ),
        ],
      ],
    );
  }
}

/// A small filled tile: a muted label over a number.
class HearthStatTile extends StatelessWidget {
  const HearthStatTile({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
    this.large = false,
  });

  final String label;
  final String value;
  final Color? valueColor;

  /// The headline rates read bigger than plain counts.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: EdgeInsets.all(large ? 12 : 10),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // shrinks rather than cuts: four across a narrow popup would
          // otherwise read "Defe…"
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(fontSize: 12, color: palette.textMuted),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: large ? 20 : 16,
                fontWeight: FontWeight.w600,
                color: valueColor ?? palette.text,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// [children] in one row of equal-width cells, [gap] apart.
Widget hearthTileRow(List<Widget> children, {double gap = 8}) => Row(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    for (var i = 0; i < children.length; i++) ...[
      if (i > 0) SizedBox(width: gap),
      Expanded(child: children[i]),
    ],
  ],
);

/// The top of a detail page: the item's tile, its name (in its quality's
/// colour where it has one) over what kind of thing it is, and a close
/// button.
class DetailHeader extends StatelessWidget {
  const DetailHeader({
    super.key,
    required this.tile,
    required this.name,
    required this.subtitle,
    this.nameColor,
    this.extraLines = const [],
    this.showClose = true,
  });

  /// Off where the page is not a dialog of its own (the bench's info tab),
  /// so there is no route for it to close. Left out inside an [InfoSheet]
  /// either way: the sheet has its own, in its bottom bar.
  final bool showClose;

  final Widget tile;
  final String name;
  final String subtitle;
  final Color? nameColor;

  /// More short lines under the subtitle (gear's quality and slot).
  final List<Widget> extraLines;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      children: [
        tile,
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: nameColor ?? palette.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                key: const ValueKey('detail-subtitle'),
                style: TextStyle(fontSize: 13, color: palette.textMuted),
              ),
              ...extraLines,
            ],
          ),
        ),
        // inside an info sheet the close is in the sheet's bottom bar,
        // where the thumb is
        if (showClose && !InfoSheet.isInside(context)) ...[
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Close',
            style: IconButton.styleFrom(
              backgroundColor: palette.raised,
              fixedSize: const Size(44, 44),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.of(context).pop(),
            icon: Icon(Icons.close, size: 18, color: palette.text),
          ),
        ],
      ],
    );
  }
}

/// What using an item does, as a card: a heading ("When you drink it"),
/// the headline number beside what it moves, and the fine print under it.
class EffectCard extends StatelessWidget {
  const EffectCard({
    super.key,
    required this.title,
    this.value,
    this.label,
    this.lines = const [],
    this.valueColor,
  });

  final String title;

  /// The headline's colour: the heal green by default (what a potion or a
  /// food gives you); a price passes the coin gold.
  final Color? valueColor;

  /// The big number ("+10"); null for an effect said only in words.
  final String? value;
  final String? label;
  final List<Widget> lines;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final game = context.gameColors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.border, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HearthSectionLabel(title),
          if (value != null) ...[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  value!,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: valueColor ?? game.heal,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (label != null) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      label!,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: palette.text,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
          if (lines.isNotEmpty) ...[
            const SizedBox(height: 6),
            DefaultTextStyle.merge(
              style: TextStyle(fontSize: 13, color: palette.textMuted),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final line in lines)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: line,
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// One recipe an item takes part in: what it makes, its ingredients with
/// how many you hold of each, and the skill level it opens at — with a
/// lock when you haven't reached it, and its xp when you have.
class RecipeUseCard extends StatelessWidget {
  const RecipeUseCard({
    super.key,
    required this.recipe,
    this.titleByInputs = false,
  });

  final CraftingRecipe recipe;

  /// Title the card by what goes in ("Copper Ore + Tin Ore") rather than
  /// by what comes out: on the made item's own page the output is the page
  /// itself, and the inputs are what the reader came for.
  final bool titleByInputs;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final crafting = context.read<CraftingController>();
    final details = crafting.recipeDetails(recipe.id);
    final open = crafting.meetsRecipeLevelRequirement(recipe.id);
    final output = recipe.output.isEmpty ? null : recipe.output.first.id;
    const short = Color(0xFFC9594A);

    final radius = BorderRadius.circular(14);
    return Padding(
      key: ValueKey('recipe-card-${recipe.id}'),
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: palette.border, width: 1.5),
        ),
        child: InkWell(
          borderRadius: radius,
          // the recipe's own page: odds, ingredients' sources, rates
          onTap: () => showRecipeDetailDialog(context, recipe.id),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Opacity(
                  opacity: open ? 1 : 0.55,
                  child: output == null
                      ? const SizedBox(width: 52, height: 52)
                      : ItemStackTile<ItemId>(size: 52, id: output, count: 0),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titleByInputs
                            ? details.materials.map((m) => m.name).join(' + ')
                            : recipe.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: open ? palette.text : palette.textMuted,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final m in details.materials)
                            Container(
                              key: ValueKey('recipe-input-${m.itemId.name}'),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: palette.surfaceSunken,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: m.isShort ? short : palette.border,
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconRenderer(size: 18, id: m.itemId),
                                  const SizedBox(width: 6),
                                  Text(
                                    Util.formatShortCount(m.held),
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: m.isShort
                                          ? statLossColor
                                          : palette.text,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    ' / ${Util.formatShortCount(m.required)}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: palette.textMuted,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      skillDisplayName(recipe.skill),
                      style: TextStyle(
                        fontSize: 11.5,
                        color: palette.textMuted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (open) ...[
                      Text(
                        'Lv ${recipe.levelRequirement}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: palette.text,
                        ),
                      ),
                      Text(
                        '+${Util.formatShortCount(recipe.xp.round())} xp',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: context.gameColors.xp,
                        ),
                      ),
                    ] else
                      Container(
                        key: const ValueKey('recipe-locked'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: palette.borderStrong,
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.lock,
                              size: 12,
                              color: palette.textMuted,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Lv ${recipe.levelRequirement}',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: palette.textMuted,
                              ),
                            ),
                          ],
                        ),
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

/// A titled list of [RecipeUseCard]s, showing the first [cap] with a
/// button for the rest.
class RecipeListSection extends StatefulWidget {
  const RecipeListSection({
    super.key,
    required this.title,
    required this.recipes,
    this.cap = 3,
    this.titleByInputs = false,
  });

  final String title;
  final List<CraftingRecipe> recipes;
  final int cap;

  /// See [RecipeUseCard.titleByInputs].
  final bool titleByInputs;

  @override
  State<RecipeListSection> createState() => _RecipeListSectionState();
}

class _RecipeListSectionState extends State<RecipeListSection> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final recipes = widget.recipes;
    final shown = _all || recipes.length <= widget.cap
        ? recipes
        : recipes.take(widget.cap).toList();
    final n = recipes.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // the count is on the page's tiles and on the Show all button
        HearthSectionLabel(widget.title),
        const SizedBox(height: 8),
        for (final r in shown)
          RecipeUseCard(recipe: r, titleByInputs: widget.titleByInputs),
        if (shown.length < n)
          TextButton(
            key: const ValueKey('recipe-show-all'),
            onPressed: () => setState(() => _all = true),
            child: Text('Show all $n recipes'),
          ),
      ],
    );
  }
}

/// The entities that drop an item: each found one by name, with how many
/// stand found and where; each still to find as "???".
class DroppedBySection extends StatelessWidget {
  const DroppedBySection({super.key, required this.sources});

  final List<DropSource> sources;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final unknown = sources.where((s) => !s.known).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const HearthSectionLabel('Dropped by'),
        const SizedBox(height: 4),
        for (final s in sources.where((s) => s.known))
          _droppedByRow(context, s),
        // the ones still to find, as one line: how many is all there is
        // to say about them
        if (unknown > 0)
          ConstrainedBox(
            key: const ValueKey('dropped-by-unknown'),
            constraints: const BoxConstraints(minHeight: 56),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: palette.borderStrong, width: 1.5),
                  ),
                  child: Text(
                    '?',
                    style: TextStyle(fontSize: 16, color: palette.textMuted),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        unknown == 1
                            ? '1 more source'
                            : '$unknown more sources',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w500,
                          color: palette.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Not yet discovered · explore to reveal',
                        style: TextStyle(
                          fontSize: 12.5,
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
    );
  }

  Widget _droppedByRow(BuildContext context, DropSource s) {
    final palette = context.palette;
    final opener = maybeReadProvider<EntityOpener>(context);
    final zone = s.zone;
    final goes =
        s.visitable && zone != null && opener != null && opener.canOpen;
    return InkWell(
      key: ValueKey('dropped-by-${s.entity.name}'),
      borderRadius: BorderRadius.circular(10),
      // the row goes to the entity's own screen, where it stands;
      // one there is nowhere to open (a dungeon's, or none standing)
      // shows its details instead
      onTap: () {
        if (goes && opener.open(s.entity, zone)) return;
        _showEntityInfo(context, s.entity);
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Row(
          children: [
            // the icon reads the entity's details, without leaving
            ItemStackTile<EntityId>(
              key: ValueKey('dropped-by-icon-${s.entity.name}'),
              size: 40,
              id: s.entity,
              count: 0,
              onTap: () => _showEntityInfo(context, s.entity),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          s.entity.definition.name,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w500,
                            color: palette.text,
                          ),
                        ),
                      ),
                      if (s.standing > 0) ...[
                        const SizedBox(width: 8),
                        _CountPill(count: s.standing),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (s.zone != null) s.zone!.definition.name,
                      'Lv ${s.level}',
                    ].join(' · '),
                    style: TextStyle(fontSize: 12.5, color: palette.textMuted),
                  ),
                ],
              ),
            ),
            // an arrow where the row leaves for the entity's screen, a
            // chevron where it only opens its details here
            Icon(
              goes ? infoGoToIcon : infoPageLinkIcon,
              key: ValueKey(
                goes
                    ? 'dropped-by-go-${s.entity.name}'
                    : 'dropped-by-info-${s.entity.name}',
              ),
              size: 18,
              color: palette.chevron,
            ),
          ],
        ),
      ),
    );
  }
}

void _showEntityInfo(BuildContext context, EntityId id) {
  final entity = id.build();
  if (entity is EncounterEntity) showEntityInfoDialog(context, entity);
}

/// How many of an entity stand found, as the zone tiles print it.
class _CountPill extends StatelessWidget {
  const _CountPill({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      decoration: BoxDecoration(
        color: palette.surfaceSunken,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.border),
      ),
      child: Text(
        Util.formatShortCount(count),
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: palette.text,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// The parts every item's page shares below its own: the recipes that make
/// it, the ones that use it, and who drops it. Each is left out when the
/// screen has no controller to read it from, or nothing to list.
class ItemSourceSections extends StatelessWidget {
  const ItemSourceSections({
    super.key,
    required this.item,
    this.madeFromTitle = 'Made from',
  });

  final ItemId item;

  /// Gear calls it "How to get".
  final String madeFromTitle;

  @override
  Widget build(BuildContext context) {
    final crafting = maybeReadProvider<CraftingController>(context);
    final world = maybeReadProvider<WorldController>(context);
    final making = crafting?.recipesMaking(item) ?? const <CraftingRecipe>[];
    final using = crafting?.recipesUsing(item) ?? const <CraftingRecipe>[];
    final enchants = enchantRecipesUsing(item);
    final sources = world?.dropSources(item) ?? const <DropSource>[];

    final sections = <Widget>[
      if (making.isNotEmpty)
        RecipeListSection(
          key: const ValueKey('item-made-from'),
          title: madeFromTitle,
          recipes: making,
          titleByInputs: true,
        ),
      if (using.isNotEmpty)
        RecipeListSection(
          key: const ValueKey('item-used-in'),
          title: 'Used in',
          recipes: using,
        ),
      // the bench's tiers are a catalog of their own, so dust and the
      // rest would otherwise read as used in nothing
      if (enchants.isNotEmpty)
        EnchantListSection(
          key: const ValueKey('item-used-in-enchanting'),
          title: using.isEmpty ? 'Used in' : 'Used in enchanting',
          recipes: enchants,
        ),
      if (sources.isNotEmpty)
        DroppedBySection(
          key: const ValueKey('item-dropped-by'),
          sources: sources,
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final s in sections)
          Padding(padding: const EdgeInsets.only(top: 18), child: s),
      ],
    );
  }
}

/// The enchanting bench's tiers that take [item], lowest level first: the
/// part of an item's "Used in" the crafting recipes don't cover.
List<EnchantRecipe> enchantRecipesUsing(ItemId item) => [
  for (final r in EnchantmentCatalog().recipes)
    if (r.inputs.containsKey(item)) r,
]..sort((a, b) => a.levelRequirement.compareTo(b.levelRequirement));

/// A titled list of [EnchantUseCard]s.
class EnchantListSection extends StatelessWidget {
  const EnchantListSection({
    super.key,
    required this.title,
    required this.recipes,
  });

  final String title;
  final List<EnchantRecipe> recipes;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HearthSectionLabel(title),
        const SizedBox(height: 8),
        for (final r in recipes) EnchantUseCard(recipe: r),
      ],
    );
  }
}

/// One enchanting tier an item goes into, read the way [RecipeUseCard]
/// reads a recipe: what it does to a piece, what it eats with how many you
/// hold of each, and the Enchanting level it opens at.
class EnchantUseCard extends StatelessWidget {
  const EnchantUseCard({super.key, required this.recipe});

  final EnchantRecipe recipe;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final inventory = maybeReadProvider<InventoryController>(context);
    final level = maybeReadProvider<PlayerDataController>(
      context,
    )?.getSkillLevel(SkillId.ENCHANTING);
    final open = level == null || level >= recipe.levelRequirement;
    const short = Color(0xFFC9594A);

    return Padding(
      key: ValueKey('enchant-card-${recipe.id}'),
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: palette.border, width: 1.5),
        ),
        child: Row(
          children: [
            Opacity(
              opacity: open ? 1 : 0.55,
              child: Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: palette.surfaceSunken,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: IconRenderer(size: 32, id: SkillId.ENCHANTING),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe.name,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: open ? palette.text : palette.textMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '+${recipe.statTotal} stat points on a piece of gear',
                    style: TextStyle(fontSize: 12.5, color: palette.textMuted),
                  ),
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final input in recipe.inputs.entries)
                        Builder(
                          builder: (context) {
                            final held =
                                inventory?.getItemCount(input.key) ?? 0;
                            final isShort =
                                inventory != null && held < input.value;
                            return Container(
                              key: ValueKey(
                                'enchant-input-${recipe.id}-${input.key.name}',
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: palette.surfaceSunken,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isShort ? short : palette.border,
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconRenderer(size: 18, id: input.key),
                                  const SizedBox(width: 6),
                                  Text(
                                    Util.formatShortCount(held),
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: isShort
                                          ? statLossColor
                                          : palette.text,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    ' / ${Util.formatShortCount(input.value)}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: palette.textMuted,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  skillDisplayName(SkillId.ENCHANTING),
                  style: TextStyle(fontSize: 11.5, color: palette.textMuted),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!open) ...[
                      Icon(Icons.lock, size: 12, color: palette.textMuted),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      'Lv ${recipe.levelRequirement}',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: open ? palette.text : palette.textMuted,
                      ),
                    ),
                  ],
                ),
                if (open)
                  Text(
                    '+${formatXp(recipe.xp)} xp',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: context.gameColors.xp,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A buff's length as an effect card prints it: "30 min", "90s".
String effectDurationLabel(Duration d) {
  if (d.inMinutes >= 1 && d.inSeconds % 60 == 0) return '${d.inMinutes} min';
  return '${d.inSeconds}s';
}

/// What consuming [def] does, as effect cards: one per stat a potion
/// raises, or what a food heals. Empty for anything else. [activeLine]
/// goes under a potion's duration (the time left on one already drunk).
List<Widget> consumableEffectCards(ItemDefinition def, {Widget? activeLine}) {
  if (def is BuffItemDefinition) {
    return [
      for (final bonus in def.skillBonus.entries)
        EffectCard(
          key: ValueKey('item-effect-${bonus.key.name}'),
          title: 'When you drink it',
          value: '+${Util.formatShortCount(bonus.value)}',
          label: skillDisplayName(bonus.key),
          lines: [
            Text('Lasts ${effectDurationLabel(def.duration)}'),
            ?activeLine,
          ],
        ),
    ];
  }
  if (def is FoodItemDefinition) {
    return [
      EffectCard(
        key: const ValueKey('item-effect-food'),
        title: 'When you eat it',
        value: '+${def.restoreAmount}',
        label: def.restoreSkill == SkillId.HITPOINTS
            ? 'HP, instantly'
            : skillDisplayName(def.restoreSkill),
      ),
    ];
  }
  return const [];
}

/// Xp as every page prints it: whole when it is ("3"), to one place when
/// it isn't ("3.3"), so a recipe reads the same on its card and its page.
String formatXp(double xp) {
  final rounded = (xp * 10).round() / 10;
  return rounded == rounded.roundToDouble()
      ? '${rounded.round()}'
      : rounded.toStringAsFixed(1);
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../catalogs/enchantments/enchantments.dart';
import '../catalogs/items/items.dart';
import '../controllers/enchanting_controller.dart';
import '../catalogs/recipes/recipes.dart';
import '../controllers/action_timing_controller.dart';
import '../controllers/crafting_controller.dart';
import '../controllers/player_data_controller.dart';
import '../data/skill_data.dart';
import '../theme/hearth_text.dart';
import '../utilities/util.dart';
import 'explore_card.dart';
import 'icon_renderer.dart';
import 'item_stack_tile.dart';

/// Colours of the recipe picker sheet. Its own dark surface, the same in
/// every zone, so they live here rather than on the palette.
abstract final class _Sheet {
  static const Color background = Color(0xFF1D1914);
  static const Color border = Color(0xFF3A3226);
  static const Color handle = Color(0xFF4A3F30);
  static const Color closeFill = Color(0xFF211C16);
  static const Color muted = Color(0xFFB0A38C);
  static const Color cardFill = Color(0xFF211C16);
  static const Color cardBorder = Color(0xFF2F281F);
  static const Color lockedFill = Color(0xFF1A1612);
  static const Color iconFill = Color(0xFF262019);
  static const Color iconBorder = Color(0xFF43382A);
  static const Color chipFill = Color(0xFF15130F);
  static const Color chipShortBorder = Color(0xFF6A3328);
  static const Color have = Color(0xFFF2EADB);
  static const Color needed = Color(0xFF8F836E);
  static const Color short = Color(0xFFE8806B);
  static const Color xp = Color(0xFFE8C766);
  static const Color crafting = Color(0xFF9BCB4F);
  static const Color onCrafting = Color(0xFF16200A);
  static const Color text = Color(0xFFF2EADB);
}

/// Opens the recipe picker as a bottom sheet. The same sheet serves every
/// crafting station; only the [title], [skill] and [recipes] change.
Future<void> showRecipePickerSheet(
  BuildContext context, {
  required String title,
  required SkillId skill,
  required List<CraftingRecipe> recipes,
  required void Function(CraftingRecipe recipe) onSelected,
  bool Function(CraftingRecipe recipe)? isPicked,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    isDismissible: true,
    enableDrag: true,
    backgroundColor: _Sheet.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      side: BorderSide(color: _Sheet.border),
    ),
    clipBehavior: Clip.antiAlias,
    builder: (ctx) => RecipePickerSheet(
      title: title,
      skill: skill,
      recipes: recipes,
      isPicked: isPicked,
      // a sheet picking several keeps open: each tap toggles one
      onSelected: (recipe) {
        onSelected(recipe);
        if (isPicked == null) Navigator.of(ctx).pop();
      },
    ),
  );
}

/// The tab a recipe belongs to: the skill a potion buffs or the stat a fire
/// burns for, or, read from its id, the metal of a blacksmithing recipe
/// (`smelt_copper_bar`, `forge_iron_helmet`) or the gem of a jewelcrafting
/// one (`jc_ruby_radiant_ring`) — null for recipes with none of these, which
/// is every other station's. A leatherworking recipe goes under the leather
/// tier it tans into or stitches from.
String? _metalOf(CraftingRecipe recipe) {
  if (recipe.skill == SkillId.LEATHERWORKING) {
    final tier = _leatherTierOf(recipe);
    return tier == null ? null : leatherTierLabel(tier);
  }
  if (recipe.skill == SkillId.FIREMAKING || recipe.skill == SkillId.ALCHEMY) {
    final out = recipe.output.first.id.definition;
    final skill = switch (out) {
      PotionDefinition() => out.skill,
      FireItemDefinition() when out.skillBonus.isNotEmpty =>
        out.skillBonus.keys.first,
      _ => null,
    };
    return skill == null ? null : skillDisplayName(skill);
  }
  final m = RegExp(r'^(?:smelt|forge|jc)_([a-z]+)_').firstMatch(recipe.id);
  if (m == null) return null;
  final name = m.group(1)!;
  return name[0].toUpperCase() + name.substring(1);
}

/// The leather tier a tanning recipe makes or a stitching recipe eats.
LeatherTier? _leatherTierOf(CraftingRecipe recipe) {
  for (final tier in LeatherTier.values) {
    if (recipe.inputs.containsKey(tier.leather) ||
        recipe.output.any((o) => o.id == tier.leather)) {
      return tier;
    }
  }
  return null;
}

/// A leather tier's tab name: its leather without the trailing "Leather" or
/// "Hide" (Rough, Tanned … Wildhide, Ancient, Mythic).
@visibleForTesting
String leatherTierLabel(LeatherTier tier) =>
    tier.leather.definition.name.replaceFirst(RegExp(r' (Leather|Hide)$'), '');

class RecipePickerSheet extends StatefulWidget {
  const RecipePickerSheet({
    super.key,
    required this.title,
    required this.skill,
    required this.recipes,
    required this.onSelected,
    this.isPicked,
  });

  final String title;
  final SkillId skill;
  final List<CraftingRecipe> recipes;
  final void Function(CraftingRecipe recipe) onSelected;

  /// Set for a sheet that picks several: which recipes are in. Each tap then
  /// toggles one, and the sheet stays open until it is closed.
  final bool Function(CraftingRecipe recipe)? isPicked;

  @override
  State<RecipePickerSheet> createState() => _RecipePickerSheetState();
}

/// Where a skill's picker was left: its tab and how far down the list it
/// was scrolled. Kept per loaded save, so reopening the picker puts the
/// player back where they were rather than at the top of "All", while
/// another save opens its pickers fresh.
class _PickerPlace {
  String? metal;
  double offset = 0;
}

final _disenchantId = EnchantingController.disenchantRecipeId;

/// The places, keyed by the save's [PlayerDataController]: every loaded save
/// builds its own, so switching saves leaves the old save's places behind.
var _places = Expando<Map<SkillId, _PickerPlace>>();

/// Forgets where every recipe picker was left. For tests, which share one
/// isolate and so would otherwise inherit each other's tabs.
@visibleForTesting
void resetRecipePickerPlaces() => _places = Expando();

class _RecipePickerSheetState extends State<RecipePickerSheet> {
  late final _PickerPlace _place;
  late final ScrollController _scroll;

  @override
  void initState() {
    super.initState();
    final save = context.read<PlayerDataController>();
    final places = _places[save] ??= {};
    _place = places.putIfAbsent(widget.skill, _PickerPlace.new);
    _scroll = ScrollController(initialScrollOffset: _place.offset)
      ..addListener(() => _place.offset = _scroll.offset);
  }

  /// The metal tab showing; null is every metal.
  String? get _metal => _place.metal;
  set _metal(String? metal) {
    _place.metal = metal;
    // a new tab is a new list: start it at its top
    _place.offset = 0;
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  String get title => widget.title;
  SkillId get skill => widget.skill;
  void Function(CraftingRecipe recipe) get onSelected => widget.onSelected;

  @override
  Widget build(BuildContext context) {
    final level = context.watch<PlayerDataController>().getSkillLevel(skill);
    // a toggle changes what is picked, so a multi-pick sheet follows it
    final isPicked = widget.isPicked;
    if (isPicked != null) context.watch<CraftingController>();
    // one tab per metal, lowest-opening first; a station whose recipes have
    // no metals gets none
    final metalLevels = <String, int>{};
    for (final r in widget.recipes) {
      final metal = _metalOf(r);
      if (metal == null) continue;
      final low = metalLevels[metal];
      if (low == null || r.levelRequirement < low) {
        metalLevels[metal] = r.levelRequirement;
      }
    }
    final metals = metalLevels.keys.toList()
      ..sort((a, b) => metalLevels[a]!.compareTo(metalLevels[b]!));
    final showTabs = metals.length > 1;
    // a remembered tab the station no longer offers falls back to "All"
    if (_metal != null && !(showTabs && metals.contains(_metal))) {
      _place.metal = null;
    }
    final recipes = _metal == null
        ? widget.recipes
        : [
            for (final r in widget.recipes)
              if (_metalOf(r) == _metal) r,
          ];
    // lowest level first; List.sort is not stable, so ties keep data order
    // by comparing the original index
    final indexed = recipes.asMap().entries.toList()
      ..sort((a, b) {
        final byLevel = a.value.levelRequirement.compareTo(
          b.value.levelRequirement,
        );
        return byLevel != 0 ? byLevel : a.key.compareTo(b.key);
      });
    final sorted = [for (final e in indexed) e.value];
    final media = MediaQuery.of(context);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: media.size.height * _maxSheetHeight,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 12 + media.viewPadding.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SheetHeader(
              title: title,
              subtitle: isPicked == null
                  ? '${skillDisplayName(skill)} · Lv $level'
                  : 'Pick any to keep topped up · Lv $level',
            ),
            if (showTabs) ...[
              const SizedBox(height: 14),
              _MetalTabs(
                metals: metals,
                selected: _metal,
                onChanged: (m) => setState(() => _metal = m),
              ),
            ],
            const SizedBox(height: 14),
            Flexible(
              child: PullDownToClose(
                child: ListView.separated(
                  controller: _scroll,
                  shrinkWrap: true,
                  itemCount: sorted.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final r = sorted[i];
                    return RecipePickerCard(
                      recipe: r,
                      skill: skill,
                      locked: level < r.levelRequirement,
                      selected: isPicked?.call(r) ?? false,
                      onTap: () => onSelected(r),
                    );
                  },
                ),
              ),
            ),
            const SheetCloseButton(),
          ],
        ),
      ),
    );
  }
}

/// How much of the screen a picker sheet may take. Short of the top, so a
/// strip of the screen above it is left to tap the sheet away.
const double _maxSheetHeight = 0.8;

/// A full-width Close at the foot of a picker sheet, where a thumb reaches
/// it one-handed; the header's close is at the far end of the screen.
class SheetCloseButton extends StatelessWidget {
  const SheetCloseButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SizedBox(
        height: 48,
        child: OutlinedButton(
          key: const ValueKey('sheet-close-bottom'),
          onPressed: () => Navigator.of(context).pop(),
          style: OutlinedButton.styleFrom(
            backgroundColor: _Sheet.closeFill,
            foregroundColor: _Sheet.text,
            side: const BorderSide(color: _Sheet.border),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text(
            'Close',
            style: TextStyle(
              fontFamily: HearthText.body,
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
        ),
      ),
    );
  }
}

/// Closes the sheet when its list, already at the top, is pulled further
/// down - so a sheet whose list fills it still drags away from anywhere,
/// not only from the handle.
class PullDownToClose extends StatefulWidget {
  const PullDownToClose({super.key, required this.child});

  final Widget child;

  /// How far past the top the list is pulled before the sheet goes.
  static const double threshold = 72;

  @override
  State<PullDownToClose> createState() => _PullDownToCloseState();
}

class _PullDownToCloseState extends State<PullDownToClose> {
  double _pulled = 0;
  bool _closed = false;

  bool _onScroll(ScrollNotification n) {
    if (_closed || n.depth != 0) return false;
    if (n is ScrollStartNotification) _pulled = 0;
    // clamping physics: the pull arrives as overscroll
    if (n is OverscrollNotification && n.dragDetails != null) {
      if (n.overscroll < 0) _pulled -= n.overscroll;
    }
    // bouncing physics: the list itself runs past its top
    if (n is ScrollUpdateNotification && n.dragDetails != null) {
      final past = n.metrics.minScrollExtent - n.metrics.pixels;
      if (past > _pulled) _pulled = past;
    }
    if (_pulled >= PullDownToClose.threshold) {
      _closed = true;
      Navigator.of(context).maybePop();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: widget.child,
    );
  }
}

/// The top of every picker sheet: the grab handle, the title with its
/// subtitle, and the close button.
class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 40,
            height: 5,
            decoration: BoxDecoration(
              color: _Sheet.handle,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 48,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: HearthText.pixel,
                        fontWeight: FontWeight.w600,
                        fontSize: 24,
                        height: 1.1,
                        color: _Sheet.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontFamily: HearthText.body,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                        color: _Sheet.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Semantics(
                button: true,
                label: 'Close',
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _Sheet.closeFill,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _Sheet.border),
                    ),
                    child: const Icon(
                      Icons.close,
                      size: 20,
                      color: _Sheet.text,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One row of the enchanting bench's recipe list, in the standard recipe
/// card: an enchant tier, or the disenchant action when [recipe] is null.
/// The picker lists them and the bench shows the picked one the same way.
class EnchantRecipeRow extends StatelessWidget {
  const EnchantRecipeRow({
    super.key,
    required this.recipe,
    required this.have,
    required this.onTap,
    this.locked = false,
    this.selected = false,
  });

  final EnchantRecipe? recipe;
  final int Function(ItemId) have;
  final VoidCallback onTap;
  final bool locked;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final r = recipe;
    if (r == null) {
      return PickerRowCard(
        name: 'Disenchant',
        subtitle: 'Destroy an item for materials',
        icon: const Icon(Icons.auto_fix_off, size: 30, color: _Sheet.text),
        inputs: const {},
        have: have,
        level: 1,
        locked: false,
        selected: selected,
        onTap: onTap,
      );
    }
    return PickerRowCard(
      name: r.name,
      subtitle: '+${r.statTotal} random stats',
      icon: const Icon(Icons.auto_awesome, size: 30, color: _Sheet.xp),
      inputs: r.inputs,
      have: have,
      level: r.levelRequirement,
      xp: _formatXp(r.xp),
      locked: locked,
      selected: selected,
      onTap: onTap,
    );
  }
}

/// Opens the enchanting bench's picker in the standard sheet: the disenchant
/// action first, then each enchant tier, lowest level first. Tapping a row
/// picks it and closes the sheet.
Future<void> showEnchantPickerSheet(
  BuildContext context, {
  required List<EnchantRecipe> recipes,
  required bool disenchantSelected,
  required String? selectedRecipeId,
  required int Function(ItemId) have,
  required void Function(String recipeId) onSelected,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    isDismissible: true,
    enableDrag: true,
    backgroundColor: _Sheet.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      side: BorderSide(color: _Sheet.border),
    ),
    clipBehavior: Clip.antiAlias,
    builder: (ctx) {
      final level = ctx.read<PlayerDataController>().getSkillLevel(
        SkillId.ENCHANTING,
      );
      final media = MediaQuery.of(ctx);
      void pick(String id) {
        onSelected(id);
        Navigator.of(ctx).pop();
      }

      return ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: media.size.height * _maxSheetHeight,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            12 + media.viewPadding.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SheetHeader(
                title: 'Enchanting Bench',
                subtitle: '${skillDisplayName(SkillId.ENCHANTING)} · Lv $level',
              ),
              const SizedBox(height: 14),
              Flexible(
                child: PullDownToClose(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: recipes.length + 1,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final r = i == 0 ? null : recipes[i - 1];
                      return EnchantRecipeRow(
                        recipe: r,
                        have: have,
                        locked: r != null && level < r.levelRequirement,
                        selected: r == null
                            ? disenchantSelected
                            : !disenchantSelected && r.id == selectedRecipeId,
                        onTap: () => pick(r?.id ?? _disenchantId),
                      );
                    },
                  ),
                ),
              ),
              const SheetCloseButton(),
            ],
          ),
        ),
      );
    },
  );
}

class _MetalTabs extends StatelessWidget {
  const _MetalTabs({
    required this.metals,
    required this.selected,
    required this.onChanged,
  });

  final List<String> metals;
  final String? selected;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget tab(String label, String? value) {
      final on = value == selected;
      return Semantics(
        button: true,
        selected: on,
        label: '$label tab',
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(value),
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? _Sheet.border : _Sheet.closeFill,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: on ? _Sheet.muted : _Sheet.border),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontFamily: HearthText.body,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: on ? _Sheet.text : _Sheet.muted,
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          tab('All', null),
          for (final m in metals) ...[const SizedBox(width: 8), tab(m, m)],
        ],
      ),
    );
  }
}

String _formatXp(double xp) =>
    xp == xp.roundToDouble() ? '${xp.round()}' : xp.toStringAsFixed(1);

/// One recipe: output first, ingredients underneath. The picker lists them,
/// and the crafting screen shows the selected one in the same form.
class RecipePickerCard extends StatelessWidget {
  const RecipePickerCard({
    super.key,
    required this.recipe,
    required this.skill,
    required this.locked,
    required this.onTap,
    this.selected = false,
  });

  final CraftingRecipe recipe;
  final SkillId skill;
  final bool locked;
  final VoidCallback onTap;

  /// Marks the card the action button runs, where several are on screen at
  /// once (the firepit's fire and cook cards).
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final crafting = context.watch<CraftingController>();
    final isCrafting =
        !locked &&
        crafting.activeRecipeId == recipe.id &&
        context.watch<ActionTimingController>().isRunning;
    final outputId = recipe.output.first.id;
    return PickerRowCard(
      name: outputId.definition.name,
      icon: IconRenderer(size: 36, id: outputId),
      infoId: outputId,
      statChipsId: outputId,
      inputs: recipe.inputs,
      have: crafting.getItemCountInPlayerInventory,
      level: recipe.levelRequirement,
      xp: _formatXp(recipe.xp),
      locked: locked,
      selected: selected,
      active: isCrafting,
      onTap: onTap,
    );
  }
}

/// The picker's row, whatever it picks: an icon, a name, what one costs
/// (with how much the bag holds) and the level and xp on the right. A
/// crafting recipe, an enchant tier and the disenchant action all wear it.
class PickerRowCard extends StatelessWidget {
  const PickerRowCard({
    super.key,
    required this.name,
    required this.icon,
    required this.inputs,
    required this.have,
    required this.level,
    required this.locked,
    required this.onTap,
    this.infoId,
    this.statChipsId,
    this.xp,
    this.subtitle,
    this.selected = false,
    this.active = false,
  });

  final String name;
  final Widget icon;
  final Map<ItemId, int> inputs;
  final int Function(ItemId) have;
  final int level;

  /// The xp one run gives, formatted; null shows the level alone.
  final String? xp;

  /// A line of its own under the name, for a row with no ingredients.
  final String? subtitle;

  /// The item the icon opens the info dialog of; null leaves it inert.
  final ItemId? infoId;

  /// The item whose stat chips sit on the icon (a fire's or food's stats).
  final ItemId? statChipsId;
  final bool locked;
  final VoidCallback onTap;

  /// Marks the card the action button runs, where several are on screen at
  /// once (the firepit's fire and cook cards).
  final bool selected;

  /// Marks the row being worked right now.
  final bool active;

  // 60% of the way to greyscale
  static const ColorFilter _greyscale = ColorFilter.matrix(<double>[
    0.6 * 0.2126 + 0.4, 0.6 * 0.7152, 0.6 * 0.0722, 0, 0, //
    0.6 * 0.2126, 0.6 * 0.7152 + 0.4, 0.6 * 0.0722, 0, 0, //
    0.6 * 0.2126, 0.6 * 0.7152, 0.6 * 0.0722 + 0.4, 0, 0, //
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    final isCrafting = active;
    final xp = this.xp;

    final semantics = locked
        ? '$name, locked, requires level $level'
        : '$name, level $level${xp == null ? '' : ', $xp xp'}'
              '${isCrafting ? ', crafting now' : ''}';

    final card = Container(
      constraints: const BoxConstraints(minHeight: 84),
      padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
      decoration: BoxDecoration(
        color: locked ? _Sheet.lockedFill : _Sheet.cardFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCrafting
              ? _Sheet.crafting
              : selected
              ? _Sheet.text
              : (locked ? _Sheet.border : _Sheet.cardBorder),
          width: isCrafting || selected ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          // opaque, and open even while the recipe is locked: the icon reads
          // the item, where the rest of the card picks the recipe
          Semantics(
            button: infoId != null,
            label: '$name, details',
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: infoId == null
                  ? null
                  : () => showItemInfoDialog(context, infoId!),
              child: Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _Sheet.iconFill,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _Sheet.iconBorder),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    _maybeGrey(icon),
                    // a fire's or food's stats, top-left as on every item
                    // tile, so a fire in the picker still says what it burns
                    // for
                    if (statChipsId != null && StatChips.hasAny(statChipsId!))
                      Positioned(
                        left: 3,
                        top: 3,
                        child: StatChips(id: statChipsId!, tileSize: 52),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: HearthText.body,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _Sheet.text,
                        ),
                      ),
                    ),
                    if (isCrafting) ...[
                      const SizedBox(width: 8),
                      const _CraftingTag(),
                    ],
                  ],
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    style: const TextStyle(
                      fontFamily: HearthText.body,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _Sheet.muted,
                    ),
                  ),
                ],
                if (inputs.isNotEmpty) ...[
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final input in inputs.entries)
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
          ),
          const SizedBox(width: 12),
          locked ? _requires() : _levelAndXp(xp),
        ],
      ),
    );

    return Semantics(
      button: true,
      enabled: !locked,
      label: semantics,
      excludeSemantics: true,
      child: Opacity(
        opacity: locked ? 0.6 : 1,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: locked ? null : onTap,
          child: card,
        ),
      ),
    );
  }

  Widget _maybeGrey(Widget child) =>
      locked ? ColorFiltered(colorFilter: _greyscale, child: child) : child;

  Widget _levelAndXp(String? xp) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          'Lv $level',
          style: const TextStyle(
            fontFamily: HearthText.body,
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: _Sheet.text,
          ),
        ),
        if (xp != null) ...[
          const SizedBox(height: 4),
          Text.rich(
            TextSpan(
              text: '+$xp ',
              style: const TextStyle(
                fontFamily: HearthText.body,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: _Sheet.xp,
              ),
              children: const [
                TextSpan(
                  text: 'xp',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _requires() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Text(
          'Requires',
          style: TextStyle(
            fontFamily: HearthText.body,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: _Sheet.needed,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          height: 24,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _Sheet.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock, size: 12, color: _Sheet.muted),
              const SizedBox(width: 4),
              Text(
                'Lv $level',
                style: const TextStyle(
                  fontFamily: HearthText.body,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: _Sheet.muted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CraftingTag extends StatelessWidget {
  const _CraftingTag();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 18,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: _Sheet.crafting,
        borderRadius: BorderRadius.circular(5),
      ),
      child: const Text(
        'CRAFTING',
        style: TextStyle(
          fontFamily: HearthText.body,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
          color: _Sheet.onCrafting,
        ),
      ),
    );
  }
}

/// One recipe input as a pill: its icon, how many are held and how many one
/// craft needs ("12 / 10"), outlined red when the bag is short. Tapping it
/// opens the item's info.
class IngredientChip extends StatelessWidget {
  const IngredientChip({
    super.key,
    required this.id,
    required this.have,
    required this.needed,
  });

  final ItemId id;
  final int have;
  final int needed;

  @override
  Widget build(BuildContext context) {
    final short = have < needed;
    const base = TextStyle(
      fontFamily: HearthText.body,
      fontSize: 12,
      fontWeight: FontWeight.w700,
    );
    return Semantics(
      button: true,
      label: '${id.definition.name}: have $have, need $needed',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => showItemInfoDialog(context, id),
        child: Container(
          height: 26,
          padding: const EdgeInsets.only(left: 4, right: 8),
          decoration: BoxDecoration(
            color: _Sheet.chipFill,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: short ? _Sheet.chipShortBorder : _Sheet.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: Center(child: IconRenderer(size: 18, id: id)),
              ),
              const SizedBox(width: 5),
              Text(
                Util.formatShortCount(have),
                style: base.copyWith(color: short ? _Sheet.short : _Sheet.have),
              ),
              const SizedBox(width: 5),
              Text(
                '/ ${Util.formatShortCount(needed)}',
                style: base.copyWith(color: _Sheet.needed),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'equipment_info_dialog.dart';
import 'scouting_result_dialog.dart';
import 'chest_loot_dialog.dart';
import 'package:provider/provider.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/controllers/buff_controller.dart';
import 'package:rpg/controllers/inventory_controller.dart';
import 'package:rpg/widgets/icon_renderer.dart';
import 'package:rpg/widgets/jewellery_icon.dart';
import 'package:rpg/widgets/repeat_press_button.dart';
import '../utilities/image_resolver.dart';
import '../data/skill_data.dart';
import '../theme/hearth_theme.dart';
import '../utilities/util.dart';
import '../widgets/countdown_timer.dart';
import 'explore_card.dart';
import 'item_detail_parts.dart';
import '../controllers/crafting_controller.dart';

/// Border color used to signal rarity — an entity's, or the tier a piece of
/// equipment rolled, which are one ladder. A rare vein and a rare sword are
/// framed in the same blue. Common has no special color (falls back to the
/// theme outline).
/// Common's outline: a soft silver rather than pure white, so a bag full of
/// commons doesn't glare.
const Color kCommonBorderColor = Color(0xFFC4C4C4);

/// Junk's outline: a dark, grimy taupe, well clear of common's silver so the
/// worthless stuff reads as such at a glance.
const Color kJunkBorderColor = Color(0xFF5F574C);

Color? rarityBorderColor(Rarity rarity) {
  switch (rarity) {
    case Rarity.JUNK:
      return kJunkBorderColor;
    case Rarity.COMMON:
      return kCommonBorderColor;
    case Rarity.UNCOMMON:
      return Colors.green;
    case Rarity.RARE:
      return Colors.blue;
    case Rarity.EPIC:
      return Colors.purple;
    case Rarity.LEGENDARY:
      return Colors.orange;
  }
}

/// The outline an entity's portrait wears: its rarity's color, except that
/// a common entity goes unframed. Items frame every tier, common included.
Color? entityBorderColor(Rarity rarity) =>
    rarity == Rarity.COMMON ? null : rarityBorderColor(rarity);

/// The tint for text naming something at [rarity]: its border color, except
/// that common keeps the default text color, since white text vanishes on a
/// light palette.
Color? rarityTextColor(Rarity rarity) =>
    rarity == Rarity.COMMON ? null : rarityBorderColor(rarity);

/// Opens the details for [id] that tapping its tile would: the equipment
/// dialog, with the piece's stats, for something wearable; the item dialog
/// for anything else.
void showItemInfoDialog(BuildContext context, ItemId id) {
  final item = id.build();
  if (item is EquipmentItem) {
    showEquipmentInfoDialog(context, item);
    return;
  }
  ItemStackTile(size: 48, count: 0, id: id)._showInfoDialog(context);
}

class ItemStackTile<T extends Enum> extends StatelessWidget {
  const ItemStackTile({
    super.key,
    required this.size,
    this.id,
    required this.count,
    this.onTap,
    this.showInfoDialogOnTap = true,
    this.title,
    this.description,
    this.isTimerStackTile = false,
    this.expirationTime,
    this.buffExpirationTime,
    this.borderColor,
    this.quality,
    this.depleted = false,
    this.alwaysShowCount = false,
    this.compactCount = true,
  });

  final double size;

  /// The rarity this tile's contents rolled, or null for a tile showing a
  /// bare id that nothing has rolled — a recipe's output, a drop table line
  /// — which falls back to whatever the item's definition declares.
  ///
  /// Null and [Rarity.COMMON] are genuinely different answers, which is why
  /// this is nullable: the Goblin Crown is a legendary by definition, so a
  /// tile that was told nothing has to show it as one, while a tile holding
  /// an instance that actually rolled common has to show that instead.
  /// [EquipmentItem.quality] resolves the same two cases the same way.
  ///
  /// It frames the tile when no [borderColor] overrides it, and it is the
  /// tier the info dialog prices the stats at. An entity tile leaves it
  /// alone and is framed by its own rarity instead.
  final Rarity? quality;

  /// [quality] if this tile was handed one, else whatever the item declares
  /// for itself.
  Rarity get _effectiveQuality {
    final currentId = id;
    if (currentId is ItemId) {
      final def = currentId.definition;
      // a piece whose tier is its rarity wears it however the tile was told
      if (def is EquipmentItemDefinition && def.fixedRarity != null) {
        return def.fixedRarity!;
      }
    }
    final rolled = quality;
    if (rolled != null) return rolled;
    return currentId is ItemId ? currentId.definition.quality : Rarity.COMMON;
  }

  /// The enum id for this stack (e.g., Items.copperOre, Skills.blacksmithing, etc.)
  final T? id;

  final int count;
  final DateTime? expirationTime;
  final bool isTimerStackTile;

  /// When this item's own buff is running, when it runs out. Puts a
  /// countdown in the bottom-left corner, opposite the count badge, so a
  /// potion you have active reads as active from the inventory grid.
  ///
  /// Distinct from [expirationTime], which replaces the count badge outright
  /// ([isTimerStackTile]) for a tile that *is* a timer — an active buff in
  /// the buff row. This one sits alongside the count.
  final DateTime? buffExpirationTime;

  final VoidCallback? onTap;

  final bool showInfoDialogOnTap;
  final String? title;
  final String? description;

  /// Overrides the tile border, e.g. to show equipment quality. An entity
  /// tile needs no override: it takes its border from its own rarity.
  final Color? borderColor;

  /// Renders the tile as spent: the art is darkened and the count badge
  /// stays up even at zero, so a used-up entity reads as unusable rather
  /// than as an ordinary single-item stack.
  final bool depleted;

  /// Keeps the count badge up even at 1. Off by default — a lone inventory
  /// item needs no "1" — but a recipe's amounts are the point of the tile,
  /// so a one-of input has to say so rather than read as unquantified.
  final bool alwaysShowCount;

  /// Shrinks the count badge and abbreviates the number
  /// ([Util.formatShortCount]). For dense preview rows of small tiles, where
  /// a six-digit count at full size covers the art it is counting and the
  /// reader only wants the magnitude anyway.
  final bool compactCount;

  /// The smallest tile that carries a food's heal badge.
  static const double _healBadgeMinTile = 36;

  void _showInfoDialog(BuildContext context) {
    final currentId = id;
    if (currentId is! ItemId) return;
    final itemDef = currentId.definition;
    // wearable: the equipment dialog, with the piece's stats at the tier
    // this tile was handed, set against what is worn
    if (itemDef is EquipmentItemDefinition) {
      final piece = currentId.build();
      if (piece is EquipmentItem) {
        piece.quality = _effectiveQuality;
        showEquipmentInfoDialog(context, piece);
        return;
      }
    }
    final inventoryController = context.read<InventoryController>();
    final buffController = context.read<BuffController>();
    final devCountController = TextEditingController(
      text: '${inventoryController.getItemCount(currentId)}',
    );
    // read through the controllers rather than the providers: the dialog
    // sits on its own route, and holding Drink has to rebuild it in place
    // as the stack drains and the buff climbs
    showDialog<void>(
      context: context,
      builder: (dialogContext) => ListenableBuilder(
        listenable: Listenable.merge([inventoryController, buffController]),
        builder: (_, _) => _buildInfoDialog(
          context,
          dialogContext,
          currentId,
          itemDef,
          inventoryController,
          buffController,
          devCountController,
        ),
      ),
    );
  }

  Widget _buildInfoDialog(
    BuildContext screenContext,
    BuildContext dialogContext,
    ItemId currentId,
    ItemDefinition itemDef,
    InventoryController inventoryController,
    BuffController buffController,
    TextEditingController devCountController,
  ) {
    // what the player is holding, which is not the tile's own [count]: that
    // is whatever the screen is quantifying — a recipe's inputs, a shop's
    // stock — so a potion you do not own must not offer a drink just
    // because a recipe listed it, and the dialog's badge must not claim you
    // have one because a recipe asked for one
    final held = inventoryController.getItemCount(currentId);
    final canDrink = inventoryController.isDrinkable(currentId) && held > 0;
    // what this potion is putting up right now, if anything — drinking
    // extends it, so this is what climbs while the button is held
    final activeBuff = inventoryController.isDrinkable(currentId)
        ? buffController.getGlobalBuff(currentId)
        : null;
    final canUse = inventoryController.isUsable(currentId) && held > 0;
    final canOpen = inventoryController.isOpenable(currentId) && held > 0;
    final palette = screenContext.palette;
    final quality = _effectiveQuality;
    final junk = quality == Rarity.JUNK || itemDef.quality == Rarity.JUNK;
    final crafting = maybeReadProvider<CraftingController>(screenContext);
    final usedIn = crafting?.recipesUsing(currentId).length;
    final mapZone = ScoutingMaps.zoneFor(currentId);
    final mapPreview = mapZone == null
        ? null
        : inventoryController.scoutingPreview(currentId);

    return AlertDialog(
      backgroundColor: palette.bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: palette.border),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      contentPadding: const EdgeInsets.fromLTRB(18, 20, 18, 8),
      content: SizedBox(
        width: 358,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // the same badge the tiles wear, on the big icon: how many you
              // are holding is the thing the dialog is most often opened to
              // check, and it has to follow a drink down
              DetailHeader(
                tile: ItemStackTile<ItemId>(
                  size: 64,
                  id: currentId,
                  count: held,
                  alwaysShowCount: true,
                  quality: quality,
                  showInfoDialogOnTap: false,
                ),
                name: itemDef.name,
                // junk's own taupe vanishes on a dark page, so its name
                // reads muted instead
                nameColor: junk ? palette.textMuted : rarityTextColor(quality),
                subtitle: _kindLabel(currentId, itemDef, crafting),
              ),
              if (itemDef.description != null) ...[
                const SizedBox(height: 12),
                Text(
                  itemDef.description!,
                  style: TextStyle(fontSize: 13.5, color: palette.textMuted),
                ),
              ],

              // what using it does
              for (final card in consumableEffectCards(
                itemDef,
                // what is actually on the clock, next to what one dose is
                // worth. drinking extends rather than restarts, so this is
                // what grows as Drink is held
                activeLine: activeBuff == null
                    ? null
                    : Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          CountdownTimer(
                            expirationTime: activeBuff.expirationTime,
                          ),
                          const Text(' left'),
                        ],
                      ),
              ))
                Padding(padding: const EdgeInsets.only(top: 16), child: card),
              if (mapZone != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: EffectCard(
                    key: const ValueKey('item-effect-map'),
                    title: 'When you read it',
                    lines: [
                      if (mapPreview != null)
                        Text(
                          'Scouts ${_mapDuration(mapPreview.duration)} of '
                          'exploring: ${mapPreview.explores} '
                          '${mapPreview.explores == 1 ? 'explore' : 'explores'}, '
                          'revealing ${mapPreview.finds} '
                          '${mapPreview.finds == 1 ? 'find' : 'finds'} at your '
                          'current speed and level.',
                          key: const ValueKey('item-map-preview'),
                        ),
                      Text(
                        'Adds encounters to ${mapZone.definition.name}. '
                        "Can reveal entities you haven't found yet.",
                      ),
                    ],
                  ),
                ),

              // junk is only ever sold, so its price is the headline
              if (junk) ...[
                const SizedBox(height: 16),
                EffectCard(
                  key: const ValueKey('item-effect-junk'),
                  title: 'Sell to any shop',
                  value: '${Util.formatShortCount(itemDef.value)}g',
                  valueColor: screenContext.gameColors.xp,
                  label: 'each',
                ),
                const SizedBox(height: 8),
                hearthTileRow([
                  HearthStatTile(
                    label: 'Owned',
                    value: Util.formatShortCount(held),
                  ),
                  HearthStatTile(
                    label: 'Total value',
                    value: '${Util.formatShortCount(held * itemDef.value)}g',
                    valueColor: screenContext.gameColors.xp,
                  ),
                ]),
              ] else ...[
                const SizedBox(height: 16),
                hearthTileRow([
                  HearthStatTile(
                    label: 'Owned',
                    value: Util.formatShortCount(held),
                  ),
                  // nothing to say for an item no recipe takes
                  if (usedIn != null && usedIn > 0)
                    HearthStatTile(
                      label: 'Used in',
                      value: usedIn == 1 ? '1 recipe' : '$usedIn recipes',
                    ),
                  HearthStatTile(
                    key: const ValueKey('item-value'),
                    label: 'Sells for',
                    value: '${Util.formatShortCount(itemDef.value)}g',
                    valueColor: screenContext.gameColors.xp,
                  ),
                ]),
              ],

              ItemSourceSections(item: currentId),

              // dev tool: force the player-inventory stack count, folded
              // away so it doesn't sit between the page and its actions
              const SizedBox(height: 8),
              Theme(
                data: Theme.of(
                  dialogContext,
                ).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  key: const ValueKey('item-dev-tools'),
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(
                    'Dev tools',
                    style: TextStyle(fontSize: 12, color: palette.textMuted),
                  ),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: devCountController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              isDense: true,
                              labelText: 'Dev: stack count',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            final count = int.tryParse(devCountController.text);
                            if (count != null) {
                              inventoryController.devSetItemCount(
                                currentId,
                                count,
                              );
                            }
                            Navigator.of(dialogContext).pop();
                          },
                          child: const Text('Set'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        // stays open on a drink, and holding it drinks the stack down —
        // drinkPotion is a no-op once the last one is gone, which is what
        // RepeatPressButton's repeat relies on
        if (canUse)
          TextButton(
            key: const ValueKey('item-use-button'),
            onPressed: () => _useItem(
              screenContext,
              dialogContext,
              inventoryController,
              currentId,
            ),
            child: const Text('Use'),
          ),
        // a bird's nest opens like a dungeon chest: one or all, then the haul
        if (canOpen)
          TextButton(
            key: const ValueKey('item-open-button'),
            onPressed: () {
              Navigator.of(dialogContext).pop();
              showDialog<void>(
                context: screenContext,
                builder: (_) => ChestLootDialog(
                  title: itemDef.name,
                  remaining: () => inventoryController.getItemCount(currentId),
                  open: ({int? max}) =>
                      inventoryController.openNests(currentId, max: max),
                ),
              );
            },
            child: const Text('Open'),
          ),
        if (canDrink)
          RepeatPressButton(
            label: 'Drink',
            // the one thing a held potion's page is opened to do
            filled: true,
            onPressed: () => inventoryController.drinkPotion(currentId),
          ),
      ],
    );
  }

  /// What kind of thing an item is, under its name: "Potion · Alchemy",
  /// "Material · Blacksmithing", "Junk".
  static String _kindLabel(
    ItemId id,
    ItemDefinition def,
    CraftingController? crafting,
  ) {
    if (def.quality == Rarity.JUNK) return 'Junk';
    final zone = ScoutingMaps.zoneFor(id);
    if (zone != null) return 'Scouting map · ${zone.definition.name}';
    if (def is PotionDefinition) return 'Potion · Alchemy';
    if (def is BuffItemDefinition) return 'Potion';
    if (def is FoodItemDefinition) return 'Food · Cooking';
    final users = crafting?.skillsUsing(id) ?? const <SkillId>[];
    if (users.isNotEmpty) {
      return 'Material · ${users.map(skillDisplayName).join(', ')}';
    }
    return 'Item';
  }

  /// Uses one [itemId] and shows what it did, over the bag rather than the
  /// item dialog, which closes: a map is spent, and the dialog's count with it.
  static String _mapDuration(Duration d) {
    if (d.inMinutes < 60) {
      return '${d.inMinutes} ${d.inMinutes == 1 ? 'minute' : 'minutes'}';
    }
    final h = d.inHours;
    return '$h ${h == 1 ? 'hour' : 'hours'}';
  }

  void _useItem(
    BuildContext screen,
    BuildContext dialogContext,
    InventoryController inventoryController,
    ItemId itemId,
  ) {
    final result = inventoryController.useItem(itemId);
    final zone = ScoutingMaps.zoneFor(itemId);
    // the item dialog is on its own route; the screen that opened it is
    // what stays underneath to show the next one
    Navigator.of(dialogContext).pop();
    if (result != null) {
      showScoutingResultDialog(screen, result);
    } else if (zone != null) {
      showNothingToScoutDialog(screen, zone);
    }
  }

  ImageProvider? _resolveImage() {
    final currentId = id;
    if (currentId == null) return null;

    return EnumImageProviderLookup.resolveDynamic(currentId);
  }

  /// An entity frames itself: its rarity is a property of the entity, not
  /// of the screen showing it, so every tile in the game picks the color
  /// up without its caller having to know about rarity at all. Anything
  /// else is framed by the [quality] it was handed, unless [borderColor]
  /// overrides the lot to say something that is not about rarity.
  Color? get _effectiveBorderColor {
    if (borderColor != null) return borderColor;
    final currentId = id;
    if (currentId is EntityId) {
      return entityBorderColor(currentId.definition.rarity);
    }
    return rarityBorderColor(_effectiveQuality);
  }

  @override
  Widget build(BuildContext context) {
    final resolvedImage = _resolveImage();
    final effectiveBorderColor = _effectiveBorderColor;

    final currentId = id;
    Widget icon =
        (currentId == null ? null : JewelleryIcon.forId(currentId)) ??
        _IconOrFallback(imageProvider: resolvedImage);
    if (depleted) {
      // srcATop paints only where the sprite is opaque, so the art dims
      // without laying a black rectangle over its transparent edges
      icon = ColorFiltered(
        colorFilter: ColorFilter.mode(
          Colors.black.withValues(alpha: 0.65),
          BlendMode.srcATop,
        ),
        child: icon,
      );
    }

    final child = SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          // Background + icon
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.0),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  width: effectiveBorderColor != null ? 2 : 1,
                  color:
                      effectiveBorderColor ??
                      Theme.of(
                        context,
                      ).colorScheme.outline.withOpacity(depleted ? 0.25 : 0.5),
                ),
              ),
              child: Padding(padding: const EdgeInsets.all(6), child: icon),
            ),
          ),

          // Count badge
          if (isTimerStackTile)
            Positioned(
              right: 4,
              bottom: 4,
              child: CountdownTimer(
                expirationTime: expirationTime!,
                size: .25 * size,
              ),
            )
          else
            Positioned(
              right: 4,
              bottom: 4,
              child: _CountBadge(
                count: count,
                depleted: depleted,
                alwaysShow: alwaysShowCount,
                compact: compactCount,
                tileSize: size,
              ),
            ),

          // a food says how much it heals, top-left, clear of the count and
          // the buff timer along the bottom. a tile too small for three
          // corners keeps the count and leaves this out
          // and a buff says what it raises, in the same corner
          if (size >= _healBadgeMinTile && StatChips.hasAny(id))
            Positioned(
              left: 4,
              top: 4,
              child: StatChips(id: id, tileSize: size),
            ),

          // this item's own buff, ticking down in the corner opposite the
          // count. no clock icon: the two corners share one tile's width,
          // and the count is the one that must never be crowded out
          if (buffExpirationTime != null)
            Positioned(
              left: 4,
              bottom: 4,
              child: _BuffTimerBadge(
                expirationTime: buffExpirationTime!,
                tileSize: size,
              ),
            ),
        ],
      ),
    );

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap:
          onTap ??
          (showInfoDialogOnTap ? () => _showInfoDialog(context) : null),
      child: child,
    );
  }
}

/// The chips an item wears top-left on every tile that shows it: a food's
/// heal, or one chip per stat a buff raises, stacked in the order the item
/// lists them. Bag tiles, recipe rows and a burning fire all use this, so an
/// item reads the same wherever it is drawn. Nothing for anything else.
class StatChips extends StatelessWidget {
  const StatChips({super.key, required this.id, required this.tileSize});

  final Enum? id;

  /// The tile the chips sit on; they scale with it.
  final double tileSize;

  /// Whether [id] has anything to wear.
  static bool hasAny(Enum? id) =>
      id != null &&
      (HealBadge.amountFor(id) != null ||
          (BuffBadge.bonusFor(id)?.isNotEmpty ?? false));

  @override
  Widget build(BuildContext context) {
    final currentId = id;
    if (currentId == null) return const SizedBox.shrink();
    if (HealBadge.amountFor(currentId) case final heal?) {
      return HealBadge(amount: heal, tileSize: tileSize);
    }
    final bonus = BuffBadge.bonusFor(currentId);
    if (bonus == null || bonus.isEmpty) return const SizedBox.shrink();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, stat) in bonus.entries.indexed) ...[
          if (i > 0) SizedBox(height: tileSize * 0.03),
          BuffBadge(skill: stat.key, amount: stat.value, tileSize: tileSize),
        ],
      ],
    );
  }
}

/// How much a food heals: a heart and the amount in green, on the same dark
/// backing the count wears, scaled with the tile the way the count is.
/// Every tile that shows a food wears one, top-left.
class HealBadge extends StatelessWidget {
  const HealBadge({super.key, required this.amount, required this.tileSize});

  /// How much [id] heals when eaten; null for anything that isn't food.
  static int? amountFor(Enum id) {
    if (id is! ItemId) return null;
    final def = id.definition;
    return def is FoodItemDefinition ? def.restoreAmount : null;
  }

  final int amount;
  final double tileSize;

  @override
  Widget build(BuildContext context) {
    final fontSize = _StatChip.fontSizeFor(tileSize);
    return _StatChip(
      label: 'Heals $amount',
      amount: amount,
      tileSize: tileSize,
      icon: Icon(Icons.favorite, size: fontSize, color: context.gameColors.hp),
    );
  }
}

/// What a buff raises, one stat a chip: the stat's sprite and the amount,
/// on the chip a food's heal wears. A potion or a fire with two stats wears
/// two, stacked in the same corner.
class BuffBadge extends StatelessWidget {
  const BuffBadge({
    super.key,
    required this.skill,
    required this.amount,
    required this.tileSize,
  });

  /// The stats [id] raises while its buff runs, in the order the item
  /// lists them; null for anything that isn't a buff.
  static Map<SkillId, int>? bonusFor(Enum? id) {
    if (id is! ItemId) return null;
    final def = id.definition;
    return def is BuffItemDefinition ? def.skillBonus : null;
  }

  final SkillId skill;
  final int amount;
  final double tileSize;

  @override
  Widget build(BuildContext context) {
    final fontSize = _StatChip.fontSizeFor(tileSize);
    return _StatChip(
      label: '${skillDisplayName(skill)} +$amount',
      amount: amount,
      tileSize: tileSize,
      icon: IconRenderer<SkillId>(size: fontSize * 1.2, id: skill),
    );
  }
}

/// The chip a tile's stat readouts share: an icon and an amount in the heal
/// green, on the count's dark backing, sized off the tile.
class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.label,
    required this.amount,
    required this.tileSize,
    required this.icon,
  });

  final String label;
  final int amount;
  final double tileSize;
  final Widget icon;

  static double fontSizeFor(double tileSize) =>
      (tileSize * 0.16).clamp(9.0, 28.0);

  @override
  Widget build(BuildContext context) {
    final fontSize = fontSizeFor(tileSize);
    final colors = context.gameColors;

    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: fontSize * 0.35,
          vertical: fontSize * 0.11,
        ),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(fontSize * 0.9),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon,
            SizedBox(width: fontSize * 0.2),
            Text(
              Util.formatShortCount(amount),
              style: TextStyle(
                color: colors.heal,
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
                height: 1.0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The time left on this item's own buff, worn in the tile's bottom-left
/// corner. Shaped like [_CountBadge] so the two corners read as a pair, and
/// tinted so an active potion stands out from the plain count opposite it.
class _BuffTimerBadge extends StatelessWidget {
  const _BuffTimerBadge({required this.expirationTime, required this.tileSize});

  final DateTime expirationTime;

  /// The tile this badge sits on. Matches [_CountBadge]'s scaling so the
  /// two corners stay the same size as each other on every tile.
  final double tileSize;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fontSize = (tileSize * 0.16).clamp(7.0, 28.0);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: fontSize * 0.45,
        vertical: fontSize * 0.11,
      ),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(fontSize * 0.9),
      ),
      child: DefaultTextStyle(
        style: TextStyle(color: scheme.onPrimary, fontWeight: FontWeight.w700),
        // CountdownTimer sizes its text at 0.8 of what it is given, and it
        // ticks itself, so the corner stays live without the tile rebuilding
        child: CountdownTimer(
          expirationTime: expirationTime,
          size: fontSize / 0.8,
          showIcon: false,
        ),
      ),
    );
  }
}

class _IconOrFallback extends StatelessWidget {
  const _IconOrFallback({required this.imageProvider});

  final ImageProvider? imageProvider;

  @override
  Widget build(BuildContext context) {
    if (imageProvider == null) {
      return const Center(child: Icon(Icons.help_outline));
    }

    return Image(
      image: imageProvider!,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.none, // nice for pixel art
      errorBuilder: (_, __, ___) =>
          const Center(child: Icon(Icons.broken_image_outlined)),
    );
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge({
    required this.count,
    required this.tileSize,
    this.depleted = false,
    this.alwaysShow = false,
    this.compact = false,
  });

  final int count;
  final bool depleted;
  final bool alwaysShow;
  final bool compact;

  /// The tile this badge sits on. The badge scales with it so the count is
  /// still readable on a 200px portrait, and the 9pt floor keeps the small
  /// inventory tiles looking exactly as they did.
  final double tileSize;

  @override
  Widget build(BuildContext context) {
    // nothing left to count: a spent tile already reads as spent from its
    // darkened art, so a "0" only adds noise to it
    if (count <= 0) return const SizedBox.shrink();

    // a lone item needs no "1", unless the tile is quantifying something
    // (a recipe's amounts), where the number is the point
    if (count <= 1 && !depleted && !alwaysShow) return const SizedBox.shrink();

    // the compact floor goes under the usual 9pt one: on a 30px preview
    // tile a 9pt badge is most of the tile, and these rows are read as a
    // group rather than a number at a time
    final fontSize = (tileSize * 0.16).clamp(compact ? 7.0 : 9.0, 28.0);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: fontSize * 0.45,
        vertical: fontSize * 0.11,
      ),
      decoration: BoxDecoration(
        color: depleted
            ? Theme.of(context).colorScheme.error
            : Colors.black.withOpacity(0.75),
        borderRadius: BorderRadius.circular(fontSize * 0.9),
      ),
      child: Text(
        compact ? Util.formatShortCount(count) : '$count',
        style: TextStyle(
          color: Colors.white,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

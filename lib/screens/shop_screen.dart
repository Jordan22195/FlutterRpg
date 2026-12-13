import 'dart:async';

import 'package:flutter/material.dart';
import 'package:rpg/data/ObjectStack.dart';
import 'package:rpg/widgets/action_dock.dart';
import 'package:rpg/widgets/primary_button.dart';
import 'package:rpg/widgets/travel_row.dart';
import 'package:provider/provider.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/controllers/equipment_controller.dart';
import 'package:rpg/controllers/shop_controller.dart';
import 'package:rpg/controllers/world_controller.dart';
import 'package:rpg/services/shop_service.dart';
import 'package:rpg/widgets/countdown_timer.dart';
import 'package:rpg/widgets/equipment_picker.dart';
import 'package:rpg/widgets/icon_renderer.dart';
import 'package:rpg/widgets/item_detail_parts.dart';
import 'package:rpg/widgets/item_stack_tile.dart';
import 'package:rpg/widgets/repeat_press_button.dart';

/*
shop screen contents:
-header with shop name, back button and sort button
-coin balance and restock countdown
-search field: as you type, every list keeps only the rows whose name
 contains the text (any case)
-Buy / Sell tabs under the search field, with the tab's "buy all" / "sell
 all" toggle beside them; each tab shows only its own list
-"for sale" list: shop stock with buy buttons (price = value + markup); the
 "buy all" toggle makes each button buy the whole slot
-"sell" list: the player's items with sell buttons (price = value); the
 "sell all" toggle makes each button sell its whole stack
-equipment, on either list, wears the gear screen's card: its stats, with
 each one's change against what is worn in that slot
*/

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  /// The sell row under a held button, kept on the list in its place after
  /// its stack runs out, until the finger comes off. Without it the row
  /// would vanish mid-hold and the next one would slide under the finger
  /// and start selling instead. [_heldIndex] is where it sat.
  ItemId? _heldItem;
  EquipmentItem? _heldEquipment;
  int _heldIndex = 0;

  /// What the search field holds, lowercased; empty shows every row.
  String _query = '';

  /// Which tab is showing: the shelf to buy from, or the player's items to sell.
  bool _sellTab = false;

  bool _matches(String name) =>
      _query.isEmpty || name.toLowerCase().contains(_query);

  /// How many trades each row has made, by row id; a row flashes when its
  /// count changes.
  final Map<Object, int> _pulses = {};

  /// A button's action: runs [act] and, when it traded, flashes row [id].
  VoidCallback _trade(Object id, bool Function() act) => () {
    if (act()) setState(() => _pulses[id] = (_pulses[id] ?? 0) + 1);
  };

  void _holdItem(ItemId id, int index, bool held) => setState(() {
    _heldItem = held ? id : null;
    _heldIndex = index;
  });

  void _holdEquipment(EquipmentItem item, int index, bool held) => setState(() {
    _heldEquipment = held ? item : null;
    _heldIndex = index;
  });

  /// [onPressed] null greys the button out, which is what a shop read from
  /// a zone away does with every row: the stock is worth reading before you
  /// make the trip, but the counter is not in reach until you are standing
  /// at it — and this screen has no action bar to offer the trip on.
  ///
  /// [soldOut] keeps a bought-out shelf slot in its place, greyed, with the
  /// price swapped for a disabled "Sold out" until the restock.
  ///
  /// [equipment] draws the row as the gear screen's card instead of
  /// [tile] and the name, with the trade button at its right edge.
  Widget _tradeRow({
    required BuildContext context,
    Widget? tile,
    required String name,
    required String buttonLabel,
    required VoidCallback? onPressed,
    required Object flashId,
    bool soldOut = false,
    bool unaffordable = false,
    String soldOutLabel = 'Sold out',
    Key? key,
    ValueChanged<bool>? onHoldChanged,
    EquipmentItem? equipment,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final button = RepeatPressButton(
      label: soldOut ? soldOutLabel : buttonLabel,
      onPressed: soldOut ? null : onPressed,
      onHoldChanged: onHoldChanged,
      // a price you can't pay reads red; a bought-out slot just
      // dims, so the two never look alike
      disabledColor: unaffordable ? scheme.error : null,
    );
    final row = _FlashCard(
      key: key,
      pulse: _pulses[flashId] ?? 0,
      // the whole card is the button: a tap anywhere on it trades, the
      // same as the label does. gear wears the gear screen's card, its
      // stats set against what wearing it would take off
      child: equipment != null
          ? EquipmentPickerCard(
              item: equipment,
              baseline: maybeReadProvider<EquipmentController>(
                context,
              )?.counterpartFor(equipment),
              onTap: soldOut ? null : onPressed,
              trailing: button,
            )
          : InkWell(
        onTap: soldOut ? null : onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            children: [
              ?tile,
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  name,
                  overflow: TextOverflow.ellipsis,
                  style: soldOut
                      ? const TextStyle(decoration: TextDecoration.lineThrough)
                      : null,
                ),
              ),
              button,
            ],
          ),
        ),
      ),
    );
    // one wrapper either way, so a row that empties under a held button
    // keeps its element, and with it the hold
    return Opacity(key: key, opacity: soldOut ? 0.5 : 1, child: row);
  }

  /// The tab's toggle, beside the Buy / Sell tabs: it turns every button
  /// on the list below from one unit a press into the whole stack or slot.
  Widget _allToggle({
    required String label,
    required Key toggleKey,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label),
        Switch(key: toggleKey, value: value, onChanged: onChanged),
      ],
    );
  }

  /// The piece a shelf slot sells, when it sells gear, so the row can show
  /// its stats; its count is the slot's. Null for anything else.
  EquipmentItem? _shelfPiece(ShopStockSlot entry) {
    final item = entry.itemId.build();
    if (item is! EquipmentItem) return null;
    item.count = entry.count;
    return item;
  }

  /// Asks before selling every junk stack at once, naming how many items go
  /// and for how much; the sale itself is the controller's.
  Future<void> _confirmSellJunk(
    BuildContext context,
    ShopController controller,
  ) async {
    final junk = controller.junkTotal();
    if (junk.count <= 0) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sell junk?'),
        content: Text(
          'Sell ${junk.count} junk ${junk.count == 1 ? 'item' : 'items'} '
          'for ${junk.coins}c?',
          key: const ValueKey('shop-sell-junk-summary'),
        ),
        actions: [
          TextButton(
            key: const ValueKey('shop-sell-junk-cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('shop-sell-junk-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Sell'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    controller.sellJunk();
  }

  /// One control for the whole screen: the shelf and both sell lists read
  /// in whatever order is picked here. A menu rather than a cycling button,
  /// so the orderings on offer are readable without tapping through them.
  Widget _sortButton(ShopController controller) {
    final mode = controller.sortMode();
    return PopupMenuButton<ShopSortMode>(
      tooltip: 'Sort',
      initialValue: mode,
      onSelected: controller.setSortMode,
      itemBuilder: (_) => [
        for (final option in ShopSortMode.values)
          PopupMenuItem<ShopSortMode>(value: option, child: Text(option.label)),
      ],
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.sort),
          const SizedBox(width: 4),
          Text(mode.label),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ShopController>();
    final canTrade = context.watch<WorldController>().isViewingCurrentZone;
    final stock = controller
        .stock()
        .where((e) => _matches(controller.itemName(e.itemId)))
        .toList();
    final sellableItems = [
      ...controller.sellableItems().where(
        (s) => _matches(controller.itemName(s.id)),
      ),
    ];
    final sellableEquipment = [
      ...controller.sellableEquipment().where((e) => _matches(e.name)),
    ];

    // a held row whose stack just ran out stays where it was, at zero
    final heldItem = _heldItem;
    if (heldItem != null && sellableItems.every((s) => s.id != heldItem)) {
      sellableItems.insert(
        _heldIndex.clamp(0, sellableItems.length),
        ObjectStack(id: heldItem, count: 0),
      );
    }
    final heldEquipment = _heldEquipment;
    if (heldEquipment != null &&
        sellableEquipment.every(
          (e) => e.instanceId != heldEquipment.instanceId,
        )) {
      sellableEquipment.insert(
        _heldIndex.clamp(0, sellableEquipment.length),
        heldEquipment,
      );
    }
    final nextRestockAt = controller.nextRestockAt();
    final sellAll = controller.sellAllMode();
    final buyAll = controller.buyAllMode();
    final junk = controller.junkTotal();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      controller.shopName(),
                      style: Theme.of(context).textTheme.titleLarge,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  _sortButton(controller),
                ],
              ),
            ),

            // coin balance and time until the shelf rerolls
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  _CoinBalance(coins: controller.playerCoins()),
                  const Spacer(),
                  const Text("Restock "),
                  if (nextRestockAt != null)
                    CountdownTimer(expirationTime: nextRestockAt),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: TextField(
                key: const ValueKey('shop-search'),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                onChanged: (text) =>
                    setState(() => _query = text.trim().toLowerCase()),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: SegmentedButton<bool>(
                      key: const ValueKey('shop-tabs'),
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: false,
                          label: Text('Buy', key: ValueKey('shop-tab-buy')),
                        ),
                        ButtonSegment(
                          value: true,
                          label: Text('Sell', key: ValueKey('shop-tab-sell')),
                        ),
                      ],
                      selected: {_sellTab},
                      onSelectionChanged: (v) =>
                          setState(() => _sellTab = v.first),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // the showing tab's all-at-once toggle
                  if (_sellTab)
                    _allToggle(
                      label: "Sell all",
                      toggleKey: const ValueKey('shop-sell-all-toggle'),
                      value: sellAll,
                      onChanged: controller.setSellAllMode,
                    )
                  else
                    _allToggle(
                      label: "Buy all",
                      toggleKey: const ValueKey('shop-buy-all-toggle'),
                      value: buyAll,
                      onChanged: controller.setBuyAllMode,
                    ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                key: const ValueKey('shop-list'),
                children: [
                  if (!_sellTab) ...[
                    if (stock.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(
                          _query.isEmpty ? "Sold out." : "No matches.",
                        ),
                      ),
                    for (final entry in stock)
                      _tradeRow(
                        context: context,
                        flashId: ('buy', entry.itemId),
                        equipment: _shelfPiece(entry),
                        soldOut: entry.count <= 0,
                        unaffordable:
                            canTrade &&
                            entry.count > 0 &&
                            controller.affordableCount(entry) <= 0,
                        tile: ItemStackTile(
                          size: 48,
                          count: entry.count,
                          id: entry.itemId,
                          // bought out: the art darkens with the row
                          depleted: entry.count <= 0,
                        ),
                        name: controller.itemName(entry.itemId),
                        // buying all prices what the purse actually covers: the
                        // whole slot, or as much of it as the coins reach
                        buttonLabel: buyAll
                            ? "Buy all ${controller.buyPrice(entry.itemId) * controller.affordableCount(entry)}c"
                            : "Buy ${controller.buyPrice(entry.itemId)}c",
                        onPressed: !canTrade
                            ? null
                            : buyAll
                            ? (controller.affordableCount(entry) > 0
                                  ? _trade((
                                      'buy',
                                      entry.itemId,
                                    ), () => controller.buyAll(entry))
                                  : null)
                            : (controller.canAfford(entry.itemId)
                                  ? _trade((
                                      'buy',
                                      entry.itemId,
                                    ), () => controller.buy(entry))
                                  : null),
                      ),
                  ],

                  if (_sellTab) ...[
                    // one press clears the bag of junk; hidden when there
                    // is none to sell
                    if (junk.count > 0)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FilledButton.tonalIcon(
                            key: const ValueKey('shop-sell-junk'),
                            icon: const Icon(Icons.delete_sweep),
                            label: Text('Sell junk (${junk.count})'),
                            onPressed: canTrade
                                ? () => _confirmSellJunk(context, controller)
                                : null,
                          ),
                        ),
                      ),
                    if (sellableItems.isEmpty && sellableEquipment.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(
                          _query.isEmpty ? "Nothing to sell." : "No matches.",
                        ),
                      ),
                    for (final (index, item) in sellableItems.indexed)
                      _tradeRow(
                        context: context,
                        key: ValueKey(('sell', item.id)),
                        flashId: ('sell', item.id),
                        onHoldChanged: (held) =>
                            _holdItem(item.id, index, held),
                        // sold down to nothing under a held button
                        soldOut: item.count <= 0,
                        soldOutLabel: 'None left',
                        tile: ItemStackTile(
                          size: 48,
                          count: item.count,
                          id: item.id,
                          depleted: item.count <= 0,
                        ),
                        name: controller.itemName(item.id),
                        buttonLabel: sellAll
                            ? "Sell all "
                                  "${controller.sellPrice(item.id) * item.count}c"
                            : "Sell ${controller.sellPrice(item.id)}c",
                        onPressed: !canTrade
                            ? null
                            : sellAll
                            ? _trade((
                                'sell',
                                item.id,
                              ), () => controller.sellAll(item.id))
                            : _trade((
                                'sell',
                                item.id,
                              ), () => controller.sellOne(item.id)),
                      ),
                    for (final (index, item) in sellableEquipment.indexed)
                      _tradeRow(
                        context: context,
                        key: ValueKey(('sell', item.instanceId)),
                        flashId: ('sell', item.instanceId),
                        onHoldChanged: (held) =>
                            _holdEquipment(item, index, held),
                        // sold out of the bag under a held button
                        soldOut: controller.sellableEquipment().every(
                          (e) => e.instanceId != item.instanceId,
                        ),
                        soldOutLabel: 'None left',
                        equipment: item,
                        name: item.name,
                        buttonLabel: sellAll
                            ? "Sell all ${item.value * item.count}c"
                            : "Sell ${item.value}c",
                        onPressed: !canTrade
                            ? null
                            : sellAll
                            ? _trade(
                                ('sell', item.instanceId),
                                () => controller.sellAllEquipment(
                                  item.instanceId,
                                ),
                              )
                            : _trade(
                                ('sell', item.instanceId),
                                () => controller.sellOneEquipment(
                                  item.instanceId,
                                ),
                              ),
                      ),
                  ],
                ],
              ),
            ),

            // a shop a zone away trades nothing until the player has walked
            // there, so under the shelves is the way there: the road, and
            // the travel button that walks it
            if (!canTrade)
              ActionDock(
                travelMap: true,
                banner: const TravelRow(),
                buttons: ActionButtonRow(
                  padding: EdgeInsets.zero,
                  // away from the zone this is always the travel button; the
                  // shop has no action of its own to start
                  actionButton: ActionOrTravelButton(
                    enabled: true,
                    label: 'Trade',
                    startActionFunction: () {},
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The purse: a coin icon and a big balance in a chip, with the last change
/// floating beside it ("−12c", "+40c") for a moment. Drawn as an icon rather
/// than an item tile — coins stay an inventory item, but this is a readout,
/// not a stack to tap.
class _CoinBalance extends StatefulWidget {
  const _CoinBalance({required this.coins});

  final int coins;

  @override
  State<_CoinBalance> createState() => _CoinBalanceState();
}

class _CoinBalanceState extends State<_CoinBalance> {
  int _delta = 0;
  Timer? _fade;

  @override
  void didUpdateWidget(_CoinBalance old) {
    super.didUpdateWidget(old);
    final change = widget.coins - old.coins;
    if (change == 0) return;
    // changes inside one window add up, so a held button reads as one total
    _delta += change;
    _fade?.cancel();
    _fade = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _delta = 0);
    });
  }

  @override
  void dispose() {
    _fade?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: scheme.secondaryContainer,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconRenderer<ItemId>(size: 28, id: ItemId.COINS),
              const SizedBox(width: 6),
              Text(
                '${widget.coins}',
                key: const ValueKey('shop-coin-balance'),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        if (_delta != 0)
          Text(
            _delta > 0 ? '+${_delta}c' : '−${-_delta}c',
            key: const ValueKey('shop-coin-delta'),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: _delta > 0 ? Colors.green : scheme.error,
            ),
          ),
      ],
    );
  }
}

/// A [Card] that washes briefly with the theme's accent each time [pulse]
/// changes, so a trade reads on the row it happened on.
class _FlashCard extends StatefulWidget {
  const _FlashCard({super.key, required this.pulse, required this.child});

  final int pulse;
  final Widget child;

  @override
  State<_FlashCard> createState() => _FlashCardState();
}

class _FlashCardState extends State<_FlashCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flash = AnimationController(
    vsync: this,
    value: 1, // at rest
    duration: const Duration(milliseconds: 350),
  );

  @override
  void didUpdateWidget(_FlashCard old) {
    super.didUpdateWidget(old);
    if (widget.pulse != old.pulse) _flash.forward(from: 0);
  }

  @override
  void dispose() {
    _flash.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = theme.cardTheme.color ?? theme.colorScheme.surface;
    final accent = Color.alphaBlend(
      theme.colorScheme.primary.withValues(alpha: 0.4),
      base,
    );
    return AnimatedBuilder(
      animation: _flash,
      builder: (context, child) => Card(
        key: const ValueKey('shop-row-card'),
        clipBehavior: Clip.antiAlias,
        color: Color.lerp(accent, base, Curves.easeOut.transform(_flash.value)),
        child: child,
      ),
      child: widget.child,
    );
  }
}

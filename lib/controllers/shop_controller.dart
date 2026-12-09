import 'package:flutter/foundation.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/data/ObjectStack.dart';
import 'package:rpg/data/inventory_data.dart';
import 'package:rpg/data/player_data.dart';
import 'package:rpg/data/world_data.dart';
import 'package:rpg/services/inventory_service.dart';
import 'package:rpg/services/shop_service.dart';
import 'package:rpg/services/exploration_service.dart';

// controllers coordinate between ui and systems or services

class ShopController extends ChangeNotifier {
  // data
  final PlayerData _playerState;
  final WorldData _worldState;
  final InventoryData _inventoryState;

  // catalogs

  // services
  final ExplorationService _explorationService;
  final InventoryService _inventoryService;
  final ShopService _shopService;

  ShopController({
    required PlayerData playerState,
    required WorldData worldState,
    required InventoryData inventoryState,
    required ExplorationService explorationService,
    required InventoryService inventoryService,
    required ShopService shopService,
  }) : _playerState = playerState,
       _worldState = worldState,
       _inventoryState = inventoryState,
       _explorationService = explorationService,
       _inventoryService = inventoryService,
       _shopService = shopService;

  // the shop the player is viewing, restocked first when its timer is
  // due. null when the viewed entity isn't a shop
  ShopEntity? _currentShop() {
    final entity = _explorationService.getSelectedEntity(
      _playerState,
      _worldState,
    );
    if (entity is! ShopEntity) return null;

    final def = _shopDefinition(entity.id);
    if (def != null) {
      _shopService.restockIfDue(entity, def);
    }
    return entity;
  }

  ShopEntityDefinition? _shopDefinition(EntityId id) {
    final def = id.definition;
    return def is ShopEntityDefinition ? def : null;
  }

  String shopName() {
    return _currentShop()?.name ?? "";
  }

  String shopIconAsset() {
    return _playerState.currentEntityViewId.definition.iconAsset;
  }

  // how the screen's three lists are ordered. it lives on the controller
  // rather than in the screen so the choice survives walking from one
  // counter to the next
  ShopSortMode _sortMode = ShopSortMode.CATALOG;

  ShopSortMode sortMode() => _sortMode;

  void setSortMode(ShopSortMode mode) {
    if (mode == _sortMode) return;
    _sortMode = mode;
    notifyListeners();
  }

  // whether a buy button buys the whole slot (as much of it as the purse
  // covers) rather than one unit. held across counters, not saved
  bool _buyAll = false;

  bool buyAllMode() => _buyAll;

  void setBuyAllMode(bool on) {
    if (on == _buyAll) return;
    _buyAll = on;
    notifyListeners();
  }

  // whether a sell button sells the whole stack rather than one unit. like
  // the sort, it lives here so it holds from one counter to the next, and
  // like the sort it is not saved
  bool _sellAll = false;

  bool sellAllMode() => _sellAll;

  void setSellAllMode(bool on) {
    if (on == _sellAll) return;
    _sellAll = on;
    notifyListeners();
  }

  List<ShopStockSlot> stock() {
    return _shopService.sortedForDisplay(
      _currentShop()?.stock ?? const [],
      _sortMode,
      (slot) => slot.itemId,
    );
  }

  DateTime? nextRestockAt() {
    return _currentShop()?.nextRestockAt;
  }

  int playerCoins() {
    return _inventoryService.getItemCount(_inventoryState, ItemId.COINS);
  }

  String itemName(ItemId itemId) {
    return itemId.build().name;
  }

  int buyPrice(ItemId itemId) {
    final def = _shopDefinition(_playerState.currentEntityViewId);
    if (def == null) return 0;
    return _shopService.buyPrice(itemId, def);
  }

  int sellPrice(ItemId itemId) {
    return _shopService.sellPrice(itemId);
  }

  bool canAfford(ItemId itemId) {
    return playerCoins() >= buyPrice(itemId);
  }

  bool buy(ShopStockSlot entry) {
    final shop = _currentShop();
    final def = _shopDefinition(_playerState.currentEntityViewId);
    if (shop == null || def == null) return false;

    final bought = _shopService.buyItem(shop, entry, def, _inventoryState);
    if (bought) {
      notifyListeners();
    }
    return bought;
  }

  /// How many of [entry] a buy-all press would buy: the whole slot, or as
  /// many as the player's coins cover.
  int affordableCount(ShopStockSlot entry) {
    final def = _shopDefinition(_playerState.currentEntityViewId);
    if (def == null) return 0;
    return _shopService.affordableCount(entry, def, _inventoryState);
  }

  /// Buys as much of [entry] as the player can afford, up to the whole slot.
  bool buyAll(ShopStockSlot entry) {
    final shop = _currentShop();
    final def = _shopDefinition(_playerState.currentEntityViewId);
    if (shop == null || def == null) return false;

    final bought = _shopService.buyItems(
      shop,
      entry,
      def,
      _inventoryState,
      entry.count,
    );
    if (bought > 0) notifyListeners();
    return bought > 0;
  }

  bool sellOne(ItemId itemId) {
    final sold = _shopService.sellItem(itemId, _inventoryState);
    if (sold) {
      notifyListeners();
    }
    return sold;
  }

  /// Sells the player's whole stack of [itemId].
  bool sellAll(ItemId itemId) {
    final sold = _shopService.sellItems(
      itemId,
      _inventoryState.itemMap[itemId] ?? 0,
      _inventoryState,
    );
    if (sold > 0) notifyListeners();
    return sold > 0;
  }

  /// How much junk the player holds and what it would sell for, for the
  /// Sell junk button and its confirmation. Zero count means no junk.
  ({int count, int coins}) junkTotal() =>
      _shopService.junkTotal(_inventoryState);

  /// Sells every junk stack in the bag in one go. Returns what went.
  ({int count, int coins}) sellJunk() {
    final sold = _shopService.sellJunk(_inventoryState);
    if (sold.count > 0) notifyListeners();
    return sold;
  }

  /// Sells every piece in the equipment stack [instanceId].
  bool sellAllEquipment(String instanceId) {
    final sold = _shopService.sellEquipmentStack(instanceId, _inventoryState);
    if (sold > 0) notifyListeners();
    return sold > 0;
  }

  bool sellOneEquipment(String instanceId) {
    final sold = _shopService.sellEquipment(instanceId, _inventoryState);
    if (sold) {
      notifyListeners();
    }
    return sold;
  }

  // stackable inventory the player can sell (everything but coins)
  List<ObjectStack<ItemId>> sellableItems() {
    return _shopService.sortedForDisplay(
      [
        for (final entry in _inventoryState.itemMap.entries)
          if (entry.key != ItemId.COINS && entry.value > 0)
            ObjectStack(id: entry.key, count: entry.value),
      ],
      _sortMode,
      (stack) => stack.id,
    );
  }

  // unique equipment stacks the player can sell
  List<EquipmentItem> sellableEquipment() {
    return _shopService.sortedForDisplay(
      _inventoryState.equipment,
      _sortMode,
      (item) => item.id,
    );
  }
}

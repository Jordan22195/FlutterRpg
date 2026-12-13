import 'package:rpg/catalogs/entities/entity_id.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/data/equipment_data.dart';
import 'package:rpg/catalogs/entities/definition/shop_stock_entry.dart';
import 'package:rpg/catalogs/entities/model/shop_entity.dart';
import 'package:rpg/catalogs/entities/definition/entity_definition.dart';

/// What a gathering or skilling tool (an axe, pickaxe, rod, sickle or
/// compass — anything worn in [ArmorSlots.TOOL]) costs at a shop, as a
/// multiple of the usual value-plus-markup price (2026-12-12). Selling one
/// back still pays its value.
const toolShopPriceMultiplier = 5;

/// Whether [id] is a tool, priced at [toolShopPriceMultiplier] in shops.
/// Skilling clothing (the [SkillingGearDefinition] sets) is priced the same
/// way (2026-12-12).
bool isShopPricedTool(ItemId id) => switch (id.definition) {
  SkillingGearDefinition() => true,
  final EquipmentItemDefinition d => d.armorSlot == ArmorSlots.TOOL,
  _ => false,
};

class ShopEntityDefinition extends EntityDefinition {
  /// Buy price multiplier applied to an item's value (1.25 = 25% over).
  final double priceMarkup;

  /// How often the shop rerolls its stock.
  final Duration restockInterval;

  /// How many random item stacks a restock puts on the shelf.
  final int stockSlots;

  /// List of items the shop restocks from
  final List<ShopStockEntry> shopStockPool;

  const ShopEntityDefinition({
    required super.name,
    required super.iconAsset,
    super.rarity,
    required this.shopStockPool,
    this.priceMarkup = 1.25,
    this.restockInterval = const Duration(hours: 6),
    this.stockSlots = 10,
  });

  @override
  ShopEntity toEntity(EntityId id) => ShopEntity(id: id);

  @override
  ShopEntityDefinition copyWith({
    String? name,
    String? iconAsset,
    Rarity? rarity,
    double? priceMarkup,
    Duration? restockInterval,
    int? stockSlots,
    List<ShopStockEntry>? shopStockPool,
  }) {
    return ShopEntityDefinition(
      name: name ?? this.name,
      iconAsset: iconAsset ?? this.iconAsset,
      rarity: rarity ?? this.rarity,
      priceMarkup: priceMarkup ?? this.priceMarkup,
      restockInterval: restockInterval ?? this.restockInterval,
      stockSlots: stockSlots ?? this.stockSlots,
      shopStockPool: shopStockPool ?? this.shopStockPool,
    );
  }
}

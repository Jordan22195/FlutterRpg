import 'package:rpg/data/equipment_data.dart';
import 'package:rpg/data/combat_tuning.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/catalogs/items/item_id.dart';
import 'package:rpg/catalogs/rarity.dart';
import 'package:rpg/catalogs/items/model/weapon_item.dart';
import 'package:rpg/catalogs/items/definition/equipment_item_definition.dart';
import 'package:rpg/catalogs/items/definition/equipment_material.dart';
import 'package:rpg/catalogs/items/definition/weapon_type.dart';

/// A weapon or a tool: the one piece of gear defined by two things at once.
/// [materialId] sets the rung it starts from and [weaponType] sets what the
/// shape is worth over that rung, what it swings at, and how fast — so a
/// copper sword is the pair, and neither half is written out by hand.
class WeaponItemDefinition extends EquipmentItemDefinition {
  final WeaponTypeId weaponType;

  /// Set only by a weapon that swings at a speed its type does not, and read
  /// through [actionInterval].
  final Duration? _actionInterval;

  /// How long one swing takes. Its type's, unless the definition overrode it.
  Duration get actionInterval =>
      _actionInterval ?? weaponType.parameters.actionInterval;

  /// A weapon is held where its shape is held — there is no such thing as a
  /// greatsword worn on the head.
  @override
  ArmorSlots get defaultSlot => weaponType.parameters.slot;

  /// A weapon splits by what it is, not what it is made of: copper is a
  /// defensive metal, and a copper sword is still an attacking weapon.
  ///
  /// Every fighting weapon — a smithed dagger, sword or greatsword, or a
  /// material-less boss unique of one of those shapes — carries its budget
  /// as Attack on top of its damage, so no weapon is all swing and no stat.
  /// Tools and shapes with a split of their own keep their type's.
  @override
  Map<SkillId, int> get defaultStatWeights {
    final type = weaponType.parameters;
    if (type.statWeight.isEmpty && isCombatWeapon) {
      return const {SkillId.ATTACK: 1};
    }
    return type.statWeight;
  }

  /// Whether this is a fighting weapon: it deals damage and is wielded with
  /// Attack. Everything but the gathering tools and the compass.
  bool get isCombatWeapon => usesDamage && skillRequirement == SkillId.ATTACK;

  /// A fighting weapon's stats are priced off its tier and its slot, not its
  /// shape: the shape already buys a slower, harder swing, and its damage
  /// alone lands the same per second as every other shape of its tier. The
  /// slot still counts — a two-hander fills both hands, so it carries its
  /// slot's two extra rungs of stats on top of its damage, the way a
  /// chestplate outranks a helmet, and out-hits a one-hander of its tier by
  /// that much. That holds for a boss unique as much as a smithed piece.
  @override
  int get budgetRung =>
      isCombatWeapon ? materialRung + armorSlot.fibOffset : fibLevel;

  /// Wielded with the skill its shape is wielded with — the level it asks
  /// for is still the metal's, which is why only the skill moves here.
  @override
  SkillId get skillRequirement => weaponType.parameters.skillRequirement;

  @override
  int get fibOffset => super.fibOffset + weaponType.parameters.fibOffset;

  /// Whether a swing of this weapon deals [damageAt]. Off for the sickle,
  /// which rolls a skill rather than hit a pool.
  bool get usesDamage => weaponType.parameters.usesDamage;

  /// The rung this weapon is made from: its own rung less what its shape
  /// adds over the metal. A copper greatsword is copper, whatever its shape
  /// is worth on the stat ladder.
  int get materialRung => fibLevel - fibOffset;

  /// What one swing deals before the attack multiplier, at [rarity]: the
  /// rung's damage per second times how long the swing takes, so a slower
  /// shape hits harder by exactly what it gives up in speed. A tool carries
  /// its type's share of it; a better roll scales it by
  /// [Rarity.primaryMultiplier], the way it scales any piece's primary stats.
  double damageAt(Rarity rarity) {
    if (!usesDamage) return 0;
    final seconds = actionInterval.inMicroseconds / 1e6;
    return weaponDamageForRung(materialRung) *
        seconds *
        weaponType.parameters.damageScale *
        rarity.primaryMultiplier;
  }

  /// See [WeaponEquipmentParameters.speedAffinity].
  double get speedAffinity => weaponType.parameters.speedAffinity;

  /// See [WeaponEquipmentParameters.strengthAffinity].
  double get strengthAffinity => weaponType.parameters.strengthAffinity;

  const WeaponItemDefinition({
    required super.name,
    required super.value,
    required this.weaponType,
    Duration? actionInterval,
    super.armorSlot,
    super.materialId,
    super.fibTier,
    super.statWeights,
    super.description,
    super.iconAsset,
    super.quality,
    super.catalogSecondaries,
  }) : _actionInterval = actionInterval;

  @override
  WeaponItemDefinition copyWith({
    String? name,
    int? value,
    String? description,
    String? iconAsset,
    double? xpValue,
    Rarity? quality,
    ArmorSlots? armorSlot,
    EquipmentMaterialId? materialId,
    WeaponTypeId? weaponType,
    int? fibTier,
    Map<SkillId, int>? statWeights,
    Duration? actionInterval,
  }) {
    return WeaponItemDefinition(
      name: name ?? this.name,
      value: value ?? this.value,
      description: description ?? this.description,
      iconAsset: iconAsset ?? this.iconAsset,
      quality: quality ?? this.quality,
      armorSlot: armorSlot ?? this.armorSlot,
      materialId: materialId ?? this.materialId,
      weaponType: weaponType ?? this.weaponType,
      fibTier: fibTier ?? this.fibTier,
      statWeights: statWeights ?? this.statWeights,
      actionInterval: actionInterval ?? _actionInterval,
      catalogSecondaries: catalogSecondaries,
    );
  }

  @override
  WeaponItem toItem(ItemId id) => WeaponItem(id: id);
}

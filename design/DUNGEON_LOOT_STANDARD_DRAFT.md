# Dungeon loot standard — draft (2026-11-20)

Status 2026-11-20: the item definitions and the drop tables are built (boss `extraBonusDrops`, chest rolls and `uniques` lists). Rates reuse the old per-band numbers as placeholders until a sim re-measures them. Art is still missing for the new items. It replaces the per-boss layout in DUNGEON_LOOT_GUIDE.md if accepted.

## The standard

- **Boss 1** drops a helm, **boss 2** a chest piece, **boss 3** legs, each at the focus stat, plus one fixed **flavor piece** from six non-core slots: neck, back, wrist, hands, feet and ring. Waist is left out of the pool. Each dungeon's flavor pieces sit in three different slots, and the slots are spread evenly across dungeons (see "Flavor slot spread"). The flavor piece follows the boss's theme and may lean off-focus.
- **The full-clear chest** drops shoulders and a weapon or offhand (the two core slots no boss covers) at the chest rarity and the one below. It also re-rolls all six boss items at the chest rarity.
- A **4th boss** drops extra loot outside the set. All five core pieces share the dungeon's stat focus. No set bonuses.
- Chest rarity is set by the final boss's rung: uncommon through 7, rare 8 to 10, epic 11 and up. Bosses drop the two rarities below the chest (the lower more often, the higher rarely). Where a boss pair cannot sit below the chest, the chest matches the boss's top rarity.
- Drop rates use the time targets in DUNGEON_LOOT_GUIDE.md section 6 for the band shown. Rates in this draft are not chosen yet.
- `*` marks an item that does not exist yet. Unmarked items exist and need a restat to the new focus and rarity.

## Rarity by dungeon

| Dungeon | Final boss | Rung | Boss rarities | Chest rarity | Chest exclusives | Rate band |
|---|---|---|---|---|---|---|
| Grainery | L13 | 5 | common / uncommon | uncommon | common / uncommon | Early |
| Wolf Den | L21 | 6 | common / uncommon | uncommon | common / uncommon | Mid |
| Reedmaze | L34 | 7 | common / uncommon | uncommon | common / uncommon | Mid |
| Spider Den, Silt Warrens | L55 | 8 | uncommon / rare | rare | uncommon / rare | Mid |
| Drowned Fen, Brinedeep Caves | L89 | 9 | uncommon / rare | rare | uncommon / rare | Mid / Late |
| Tempest Reach, Haunted Ruins, Old Sorrow Mine | L144 | 10 | uncommon / rare | rare | uncommon / rare | Late |

Rungs 8 to 10 share one pattern: the bosses drop uncommon and rare, and the chest drops rare, so the chest's boss-piece re-roll matches the bosses' top rarity there. The chest's edge in those dungeons is the exclusives (shoulders and weapon or offhand) and its re-roll of all six boss pieces.
| Redwall Eyrie | L233 | 11 | uncommon / rare | epic | rare / epic | Late |
| Gaunt Tor | L233 | 11 | uncommon / rare | epic | rare / epic | Endgame |
| Spinehold, Ashen Vaults | L377 | 12 | uncommon / rare | epic | rare / epic | Endgame |
| Hoarfrost, Thunderhall, Caldera | L610 | 13 | uncommon / rare | epic | rare / epic | Endgame |

Goblin Camp is unchanged (one boss, small loot table). Goblin Queen's Lair is excluded.

## Loot tables

### Grainery — Defence

| Source | Core piece | Flavor piece |
|---|---|---|
| Big Red | Rooster Crest Cap* (head) | Chicken Charm (neck) |
| Bo | Cowhide Jerkin* (chest) | Mood Ring (finger) |
| Brainless | Scarecrow Leggings* (legs) | Farmhand's Gloves (hands) |
| Chest | Haybale Pauldrons* (shoulder), Wood Shield (offhand) | |

Displaced: Pitchfork (2h).

### Wolf Den — Attack / Speed

| Source | Core piece | Flavor piece |
|---|---|---|
| Cave Bear | Wolf Den Helm (head) | Bear Hide Bracers (wrist, Str/Rec) |
| Den Alpha Wolf | Wolf Den Chestguard (chest) | Wolf Den Boots (feet) |
| Grotto Fungal Monster | Wolf Den Legguards (legs) | Redcap Ring (finger, Str/Rec) |
| Chest | Wolf Den Mantle* (shoulder), Den Fang* (dagger) | |

Displaced: Wolf Hide Bracers, Wolf Den Gloves. Trash drops Wolf Den Cloak and Wolf Hide Belt stay as they are.

### The Reedmaze — Attack / Defence balanced + Strength

Three bosses: boss 1 drops the chest piece, boss 2 the legs, and boss 3 (the Wellspring, added 2026-12-08 as the last floor so saved floor progress keeps its place) the helm.

| Source | Core piece | Flavor piece |
|---|---|---|
| Old Croaker | Croaker's Hide Vest* (chest) | Croaker's Charm (neck) |
| Old Snapjaw | Snapjaw Greaves* (legs) | Turtleshell Cloak* (back) |
| Wellspring Elemental | Rivermist Helm (head) | Eddyglass Cuffs (wrist) |
| Chest | Rivercane Mantle (shoulder), Snapjaw Shell (offhand) | |

### Spider Den — Attack / Speed

| Source | Core piece | Flavor piece |
|---|---|---|
| Thicket Weaver | Weaver's Hood* (head) | Webbed Cloak (back) |
| Cocooned Zombie | Cocoonmail* (chest) | Venomfang Ring (finger) |
| Spider Broodmother | Broodsilk Leggings (legs) | Webbed Bracers (wrist) |
| Chest | Broodmother's Mantle (shoulder), Venomfang Dagger* (dagger) | |

Displaced: Spider Silk Necklace.

### The Silt Warrens — Defence / Strength

| Source | Core piece | Flavor piece |
|---|---|---|
| Old Mudclaw | Siltscale Coif (head) | Mudclaw Grips (hands) |
| Wallow Bull | Wallowhide Hauberk* (chest) | Wallowhide Treads (feet) |
| Mudmaw | Mudmaw Hide Leggings* (legs) | Crocskin Cloak* (back) |
| Chest | Mudflat Pauldrons* (shoulder), Mudmaw Jawblade (sword) | |

### Drowned Fen — Attack / Defence balanced + Strength

| Source | Core piece | Flavor piece |
|---|---|---|
| Fenmaw Bloom | Thornpetal Circlet* (head) | Snaretendril Bracers (wrist) |
| Primordial Ooze | Murkhide Cuirass (chest) | Ooze-Slick Gloves* (hands) |
| Mossheart Colossus | Mossbound Legguards* (legs) | Mossheart Charm* (neck) |
| Chest | Murkjaw Pauldrons (shoulder), Fenreaver* (sword) | |

Displaced: Ooze-Slick Belt.

### Brinedeep Caves — Attack / Strength

| Source | Core piece | Flavor piece |
|---|---|---|
| Brinecrusher | Brinecrusher Helm* (head) | Brineclaw Bracers (wrist) |
| Naga Tidecaller | Pearlscale Cuirass (chest) | Saltscale Sandals (feet) |
| Leviathan | Leviathan Scale Greaves* (legs) | Leviathan Tooth Ring* (ring) |
| Chest | Coralplate Pauldrons* (shoulder), Brinecrusher's Claw (greatsword) | |

Displaced: Tidecaller's Scepter, Leviathan's Fang, Leviathan Girdle.

### Tempest Reach — Attack / Speed

| Source | Core piece | Flavor piece |
|---|---|---|
| Orc Warlord | Warlord's Warhelm (head) | Warlord's Collar* (neck, Str) |
| Sabertooth Alpha | Sabertooth Hide Jerkin* (chest) | Alpha's Mantle (back) |
| Tempest | Stormhide Legs (legs) | Galewrap Gauntlets (hands) |
| Chest | Stormcaller Pauldrons* (shoulder), Stormcaller's Scepter (scepter) | |

Displaced: Warlord's Cleaver, Alpha's Fang.

### Haunted Ruins — Attack / Strength

| Source | Core piece | Flavor piece |
|---|---|---|
| The Gravekeeper | Gravekeeper's Cowl* (head) | Gravekeeper's Keyring (finger) |
| The Shrouded Wraith | Wraithcloth Robe* (chest) | Weeping Rosary (neck) |
| The Undying Abbot | Ossuary Greaves* (legs) | Reliquary Gauntlets (hands) |
| Chest | Ossuary Pauldrons (shoulder), Shroudreaver (greatsword) | |

Displaced: Gravekeeper's Greatcoat, Abbot's Grimoire.

### Old Sorrow Mine — Defence / Strength

Four bosses; the fourth drops loot outside the set.

| Source | Core piece | Flavor piece |
|---|---|---|
| The Packrat King | Prospector's Hardhat* (head) | Packrat's Trinket (finger) |
| Duskwing Matriarch | Duskwing Jerkin* (chest) | Duskwing Cuffs (wrist) |
| The Borer | Borer Shell Greaves* (legs) | Borer-Shell Boots* (feet) |
| The Lode Golem (4th) | Heart of the Lode (offhand), Mother Lode Nugget (neck) | |
| Chest | Borer's Shell Pauldrons (shoulder), Lodestone Maul (greatsword) | |

Displaced: Borer's Mandible, Prospector's Duster.

### The Redwall Eyrie — Attack / Strength

Four bosses; the fourth drops loot outside the set.

| Source | Core piece | Flavor piece |
|---|---|---|
| Old Stonegaze | Gazeglass Helm* (head) | Gazeglass Pendant* (neck) |
| The Ledge Warden | Redwall Cuirass (chest) | Eyrie Windcloak (back) |
| The Arch Chimera | Ledgewalker Greaves (legs) | Chimera Claw Boots* (feet) |
| Redwing, the Matriarch (4th) | Redwing's Crest (head), Matriarch's Brooch* (neck) | |
| Chest | Eagle-Pinion Pauldrons* (shoulder), Redwing's Talon (greatsword) | |

Displaced: Basilisk Fang, Chimera's Horn, Gazeglass Ring.

### Gaunt Tor — Defence / Strength

| Source | Core piece | Flavor piece |
|---|---|---|
| Thunderhorn | Thunderhorn Helm (head) | Ramhide Mantle (back) |
| The Cairnwarden | Ironroot Cuirass (chest) | Cairnwarden's Signet (finger) |
| The Hill King | Cairnstone Greaves (legs) | Giantbone Bracers* (wrist) |
| Chest | Hillstone Pauldrons* (shoulder), Hill King's Cudgel (sword) | |

Displaced: Giantbone Girdle.

### Spinehold Caverns — Attack / Speed

| Source | Core piece | Flavor piece |
|---|---|---|
| Bridge Troll | Archwarden's Helm (head) | Trollhide Treads (feet) |
| Steel Sentinel | Sentinel's Plate* (chest) | Sentinel's Gorget (neck) |
| Greyspine Drake | Drakescale Greaves* (legs) | Wyrmcrest Ring (finger) |
| Chest | Ridgewatch Pauldrons* (shoulder), Drakefang Greatsword (greatsword) | |

Displaced: Tollkeeper's Belt, Sentinel's Bulwark.

### The Ashen Vaults — Defence / Strength

| Source | Core piece | Flavor piece |
|---|---|---|
| Ash Wyvern | Wyvern Skull Helm* (head) | Wyvernwing Cloak (back) |
| Slag Warden | Ashweave Hauberk (chest) | Slagplate Bracers (wrist) |
| Heart of the Ridge | Ridgeheart Greaves* (legs) | Ridgeheart Gauntlets (hands) |
| Chest | Slagplate Pauldrons (shoulder), Emberforged Bulwark* (offhand) | |

Displaced: Cinderfang, Emberglass Pendant.

### Hoarfrost Hollow — Attack / Strength (all new; tier 7 gear is not designed yet)

| Source | Core piece | Flavor piece |
|---|---|---|
| Yeti Patriarch | Yeti Hide Helm* (head) | Yeti Claw Charm* (neck) |
| Frost Giant | Frostgiant Cuirass* (chest) | Frostgiant Boots* (feet) |
| Frost Wyrm | Wyrmscale Greaves* (legs) | Wyrmscale Gauntlets* (hands) |
| Chest | Rimeplate Pauldrons* (shoulder), Frostbite Greatsword* (greatsword) | |

### Thunderhall — Attack / Speed (all new)

| Source | Core piece | Flavor piece |
|---|---|---|
| Roc Broodmother | Rocfeather Helm* (head) | Rocplume Cloak* (back) |
| Thunderbird | Stormfeather Cuirass* (chest) | Thunderbird Talon Gauntlets* (hands) |
| Storm Giant | Stormgiant Greaves* (legs) | Stormgiant Boots* (feet, Str) |
| Chest | Thunderhall Pauldrons* (shoulder), Stormspike* (dagger) | |

### The Caldera — Defence / Strength (all new)

| Source | Core piece | Flavor piece |
|---|---|---|
| Lesser Demon | Imp-Horn Helm* (head) | Ember Signet* (finger) |
| Greater Demon | Hellplate Cuirass* (chest) | Demonhide Bracers* (wrist) |
| Dragon | Dragonscale Greaves* (legs) | Dragonclaw Gauntlets* (hands) |
| Chest | Cinderplate Pauldrons* (shoulder), Dragonward Bulwark* (offhand) | |

## Flavor slot spread

| Slot | Count | Dungeons |
|---|---|---|
| Neck | 8 | Grainery, Reedmaze, Drowned Fen, Tempest Reach, Haunted Ruins, Redwall Eyrie, Spinehold, Hoarfrost |
| Back | 8 | Reedmaze, Spider Den, Silt Warrens, Tempest Reach, Redwall Eyrie, Gaunt Tor, Ashen Vaults, Thunderhall |
| Wrist | 9 | Reedmaze, Wolf Den, Spider Den, Drowned Fen, Brinedeep, Old Sorrow Mine, Gaunt Tor, Ashen Vaults, Caldera |
| Hands | 9 | Grainery, Silt Warrens, Drowned Fen, Tempest Reach, Haunted Ruins, Ashen Vaults, Hoarfrost, Thunderhall, Caldera |
| Feet | 8 | Wolf Den, Silt Warrens, Brinedeep, Old Sorrow Mine, Redwall Eyrie, Spinehold, Hoarfrost, Thunderhall |
| Ring | 9 | Grainery, Wolf Den, Spider Den, Brinedeep, Haunted Ruins, Old Sorrow Mine, Gaunt Tor, Spinehold, Caldera |

51 flavor pieces in all. The first five dungeons (Grainery, Wolf Den, Reedmaze, Spider Den, Silt Warrens) have two necks between them.

Displaced belts and girdles (no waist flavor slot): Wolf Hide Belt (trash drop, unchanged), Ooze-Slick Belt, Leviathan Girdle, Giantbone Girdle, Tollkeeper's Belt.

## Notes

Items marked `*` are new, existing items need a restat, and displaced uniques either retire or move to trash drops. Counts are not tallied yet.

# Dungeon loot guide

Read this before designing the loot for a new dungeon or changing an existing one. The rules here are enforced by the `loot curve` and `loot structure` groups in `test/catalog_integrity_test.dart`. If a rule changes, change the test with it.

## 1. Reading an item's power

Every monster and every piece of gear sits on the same Fibonacci ladder (`Util.fibonacciCache`).

- **Monster rung** is `CombatEntityDefinition.fibLevel`. Its level is `fib(rung)`: rung 8 = L55, 9 = L89, 10 = L144, 11 = L233, 12 = L377, 13 = L610.
- **Item rung** is `EquipmentItemDefinition.fibLevel`. A common piece's stat total is about `fib(rung)`.
- **Item tier** is `EquipmentItemDefinition.fibTier`: the base rung a definition declares (or takes from its material), before the slot is counted. A definition never states a final rung. `fibLevel = fibTier + fibOffset`, so a head, chest and gloves at tier 1 are all on the same tier and the slot's bonus is applied when the item is built. Tier is the same scale as the material ladder:

| Tier | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|---|
| Metal / leather | copper / rough leather | iron / tanned leather | steel / thick leather | mithril / rugged leather | adamant / hardened leather | rune / wildhide | dragon / ancient hide | primal hide | mythic hide |
| Wear level | 0–1 | 20 | 40 | 60 | 70 | 80 | 90 | 95 | 99 |

Slot offsets:
- +1: chest, legs, shoulder, neck.
- +2: offhand.
- 0: everything else.

Weapon shape offsets:
- 0: dagger.
- +1: sword and scepter.
- +2: greatsword and pitchfork.

So a rung-5 legs piece is tier 4.

**Wear requirement.** A piece made of no material (a unique) asks for the level of the material its tier matches. This comes from `EquipmentItemDefinition.skillLevelRequirement`. Tier 0 and below is free. Cloth opts out with `ungated: true`, and jewellery is gated at the bench instead.

## 2. Where a dungeon sits

- **Monster rung → item tier.** Every piece of gear a monster drops (boss or trash, unique or material) sits on the tier its rung sets. `test/monster_drop_rung_test.dart` holds every drop to it exactly, and `ceilingFor` in the `loot curve` group caps the chests:

| Monster fib | 0–6 | 7–8 | 9+ |
|---|---|---|---|
| Item's `fibTier` | 0 | 2 | monster fib − 6 (9 → 3, 10 → 4, 11 → 5, 12 → 6, 13 → 7) |

  Material gear follows the same rule: pick the material on that tier (copper or light leather at 0, iron or heavy leather at 2, steel or light dragonhide at 3, mithril at 4). An archetype whose monsters span bands can't share one gear table; the variant across the line writes its own. A unique that drops from monsters in more than one band has no single tier, so give each band its own piece.
- **Bands** set the rarity pair every unique in the dungeon drops at, and how long the grind is:

| Band | Item tiers | Rarity pair | Dungeons today |
|---|---|---|---|
| Early | 0–1 | Common / Uncommon | Grainery (t0), Goblin Camp (t1), Wolf Den (t0; its bosses stop at rung 6, but it keeps the Uncommon / Rare pair) |
| Mid | 2–3 | Uncommon / Rare | The Reedmaze (t2), Spider Den (t2), The Silt Warrens (t2), Drowned Fen (t3) |
| Late | 4–5 | Rare / Epic | Tempest Reach (t4), Brinedeep Caves (t4), Haunted Ruins (t4), Old Sorrow Mine (t4), The Redwall Eyrie (t5, Redwing t6), Goblin Queen's Lair (t5) |
| Endgame | 6–7 | Rare / Epic | Spinehold Caverns, Ashen Vaults, Gaunt Tor (t6, built); Hoarfrost Hollow, Thunderhall, The Caldera (t7). Tier-7 gear not designed yet. |

## 3. The shape of a dungeon's loot

Since 2026-12-18 every dungeon drops **one unique per boss and one in the chest**, nothing else. The other pieces each kit defines (`test/dungeon_loot_standard_test.dart`) stay in the catalog, since item ids are the save format, but nothing drops them.

**Each boss:**
- owns **exactly one unique**. No other boss drops it, and trash monsters drop no uniques.
- drops it at the **band's two rarities**, as two `DropRoll`s: the lower one more often, the higher one rarely.
- carries it in its bonus rolls (`bonusDrops` / `extraBonusDrops`). Its main table (`itemDrops`) is the material haul: logs, ore, hides, food. Material gear such as an iron dagger can sit there; it doesn't count as a unique.
- drops at the same pair as every other boss in its dungeon.

**The full-clear chest:**
- gives **exactly one unique**, its own, which no boss drops, at two rarities one step apart. It gives none of the bosses' pieces.
- keeps its bulk material rolls (20–80 of the zone's resources).

The `loot structure` group in `test/catalog_integrity_test.dart` enforces both.

A dungeon carries 4–5 uniques across 13 slots. Smithed metal and crafted leather fill the rest of a kit, so a full kit is always a mix.

## 4. Stats

**Combat stats:** Attack, Defence. **Core stats:** Speed, Strength, Stamina, Recovery.

A unique is built the way crafted gear is: a **primary** budget plus **secondaries** by rarity.

| Rarity | Primary (× material budget) | Secondaries (each 0.2 × budget) |
|---|---|---|
| Common | 1.0 | 0 |
| Uncommon | 1.0 | 1 |
| Rare | 1.2 | 2 |
| Epic | 1.4 | 3 |
| Legendary | 1.6 | 4 |

Crafted gear rolls each secondary at random from the four core stats. A unique sets them in the catalog instead (`catalogSecondaries`):

1. **The primary is combat stats only.** `statWeights` names Attack, Defence, or both, as a ratio: `{ATTACK: 1}`, `{DEFENCE: 2, ATTACK: 1}`, `{ATTACK: 3, DEFENCE: 1}`. Pick it to fit the item and its source (a shell defends, a fang attacks), and vary the split so a tier's pieces aren't all alike.
2. **Every unique lists four secondaries**, in the order the tiers unlock them: an uncommon carries the first, a rare the first two, a legendary all four. The first is the piece's lean. A stat can repeat, so `[SPEED, SPEED, STAMINA, SPEED]` is a speed piece with a touch of stamina. Damage weapons carry them too (`catalog_integrity_test` checks).
   A piece never carries both Strength and Speed: it leans one or the other (`catalog_integrity_test` checks).
3. **Pure Defence is the smith's.** Only metal armour is Defence and nothing else. A unique with a Defence primary still carries its secondaries.
4. **Coverage.** Strength and Speed each lead a unique within any 2–3 adjacent tiers. Not every tier needs every stat.
5. **Stamina and Recovery are minor.** They lead a piece only where it fits the theme (a cow's ring, a banner, an ooze), and otherwise ride later in the list.
6. **Mirror same-tier siblings.** Two or three dungeons at one tier match piece for piece: the same rungs and four secondaries each, but different slots and leans. Spider Den and Drowned Fen pair this way, enforced by `test/drowned_fen_test.dart` (since the 2026-11-16 monster rebalance lowered the Spider Den's bosses, its Webbed Cloak sits a rung under the Fen's Ooze-Slick Belt; the test allows the Fen up to one rung above its twin); Brinedeep Caves mirrors Tempest Reach (its bosses stop at L89, so the Leviathan's pair sits a rung under the Tempest's) and the Silt Warrens' trims mirror the Fen's, enforced by `test/west_coast_dungeons_test.dart`; the Haunted Ruins are the tier's third dungeon but not a strict mirror: one weapon instead of three, the Gravekeeper's chest piece shares its slot with the Pearlscale Cuirass (on a different lead), and the chest's Reliquary Gauntlets take the hands, the one slot no tier-4 dungeon filled, checked by `test/haunted_ruins_loot_test.dart`; Old Sorrow Mine is the fourth, also not a strict mirror: four bosses, the first two with one trim each, and every piece on a slot and lead no other unique at its tier holds (the tier's only shoulder piece and tier-5 greatsword, a Stamina duster on the back beside the Speed-led Alpha's Mantle), checked by `test/old_sorrow_mine_test.dart`. Neither replaces the other.

Weights are a ratio, not amounts: only each weight's share of the total matters. A leather piece splits its budget exactly (crafted leather 2 Attack : 1 Defence), so leather uniques like the Wolf Den set are worth precisely their crafted counterpart's primary and only split it differently. Leather is tanned at the Tannery from generic tier hides: a regular beast drops tier `rung − 6`, a dungeon boss `rung − 5` (see `CombatEntityDefinition.hideDrop`).

## 5. Weapons

- Damage is derived: `weaponDamageForRung(materialRung) × swing seconds × damageScale × primary multiplier`. So **a dagger, a sword and a greatsword deal the same damage per second at a tier**. A faster swing hits for less.
- Pick the tier with `fibLevel`, and the feel with the shape. Never override a weapon's `actionInterval` (`loot curve` checks).
- A shape that both hits and carries stats takes a reduced hit. The scepter's `damageScale` is 0.5 because its stat budget is the other half; any new hybrid shape follows the same rule (`loot curve` checks).
- Tools (axe, pickaxe, rod) hit at 0.5 scale; the sickle doesn't hit.

## 6. Drop rates: time, not kills

Rates are a **target time between drops**, and the grind grows with the band:

| Drop | Early | Mid | Late | Endgame |
|---|---|---|---|---|
| Boss unique, lower rarity | ~20 min | ~1 h | ~2 h | ~4 h |
| Boss unique, higher rarity | ~1 h | ~3 h | ~8 h | ~12 h |
| Chest exclusive, lower rarity | ~30 min | ~2 h | ~4 h | ~8 h |
| Chest exclusive, higher rarity | ~2 h | ~6 h | ~16 h | ~24 h |
| Chest boss-piece roll | ~1 h | ~3 h | ~6 h | ~10 h |

For boss rows the time counts from looping that boss's floor. For chest rows it counts from full clears.

Convert each target with **`chance = 1 / (kills or chests per hour × target hours)`**.

Measure kills per hour with a throwaway sim:
1. Copy how `test/offline_segments_test.dart` settles a looping dungeon.
2. Give the player the band's wear level in every combat skill, the tier's smithed metal (helmet, chest, legs, boots, gloves, shield, sword), and the tier's cooked fish.
3. Call `setLoopDungeon` and settle 8 hours.
4. Read `dungeonProgress.runsFor` per floor and `chestsWaiting`.

Keep the sim out of the repo.

**Measured (2026-11), full clears per hour:**
- Grainery ~9
- Goblin Camp ~35 (one floor)
- Wolf Den ~1
- Spider Den and Drowned Fen ~1.1
- Tempest Reach ~0.125
- Goblin Queen's Lair: never clears (the Queen out-scales the gear)
- The five new dungeons: stall on their first trash

**The late and endgame rates in the catalog are placeholders** until late combat is retuned: 17% / 4% per boss kill, 25% / 6% chest exclusive. Re-measure and convert once a full clear fits in an hour or two.

Current early and mid rates:

| | Boss lower / higher | Chest exclusive lower / higher | Chest boss pieces (retired 2026-12-18) |
|---|---|---|---|
| Grainery | 10% / 3.5% | 20% / 5% | 10% |
| Goblin Camp | 8% / 3% | 5% / 1.5% | 3% |
| Wolf Den | 33% / 11% | 50% / 15% | 30% |
| Spider Den, Drowned Fen | 30% / 10% | 50% / 15% | 30% |
| The Reedmaze, The Silt Warrens (unmeasured: sibling rates) | 30% / 10% | 50% / 15% | 30% |

## 7. Adding a dungeon at tier N

If it follows this guide, **existing dungeons need no rebalancing**. Every rule is per tier, and monster stats come from `fibLevel`.

1. **Place it.** Every boss in a zone dungeon stands at one level, the top of the zone's level range (`test/bug_batch_2026_12_26_test.dart`). Bosses go at rung N + 5. Trash a rung or two below drops material gear about 6 rungs under itself. The band gives the rarity pair and the rate column.
2. **Fill gaps; don't stack.** Read tiers N − 1 to N + 1 in the table in section 8.
   - Give the bosses the stats that window lacks.
   - If it has all four, lean on Speed and Strength, the scarce ones.
3. **Write each piece's weights under section 4's rules:** combat stat leads when present, no pure Defence, Stamina and Recovery second.
4. **Mirror any sibling** at the same tier.
5. **Pick the chest exclusive's slot** from what this tier's dungeons leave open.
6. **New items get new ids.** Never rename an existing id; the enum names are the save format. Add their art to `knownMissingArt` in the integrity test until it is drawn, and take it off once it is.
7. **Measure a lap and set the rates** (section 6).
8. **Run** `flutter test test/catalog_integrity_test.dart` plus the dungeon's own drops test (model: `test/wolf_den_set_test.dart`), then update section 8.

**When existing content does need touching:**
- **Tier 7+ has no smithing.** Metal stops at dragon (tier 6). Either add a metal tier (material ladder, `blacksmithing_recipes.dart`, ore and veins), or accept dragon plate as the endgame Defence lane.
- **Tier 8 is the ceiling.** Wear levels run out at 99. A rung-14+ dungeon needs the ladder extended first.
- **Slot collision is allowed.** Under the standardized loot (design/DUNGEON_LOOT_STANDARD_DRAFT.md) several dungeons share a stat focus, so two same-tier pieces can share a slot and lead. The old per-dungeon collision tests are retired.

## 8. Current loot (keep this up to date)

One piece per boss, in floor order, and the chest's one (picked 2026-12-18).

| Dungeon (tier, band) | Boss pieces, floor by floor | Chest |
|---|---|---|
| Grainery (t0, C/U) | Chicken Charm · Mood Ring · Scarecrow Leggings | Haybale Pauldrons |
| Wolf Den (t0, C/U) | Bear Hide Bracers · Wolf Den Chestguard · Redcap Ring | Wolf Den Mantle |
| Goblin Camp (t0, C/U) | Warband Belt | Camp Banner Cloak |
| The Reedmaze (t2, C/U) | Croaker's Charm · Turtleshell Cloak · Rivermist Helm | Snapjaw Shell |
| Spider Den (t2, U/R) | Webbed Cloak · Cocoonmail · Broodsilk Leggings | Venomfang Dagger |
| The Silt Warrens (t2, U/R) | Mudclaw Grips · Wallowhide Treads · Crocskin Cloak | Mudmaw Jawblade |
| Drowned Fen (t3, U/R) | Thornpetal Circlet · Ooze-Slick Gloves · Mossbound Legguards | Murkjaw Pauldrons |
| Brinedeep Caves (t3, U/R) | Brinecrusher Helm · Saltscale Sandals · Leviathan Scale Greaves | Brinecrusher's Claw |
| Old Sorrow Mine (t4, U/R) | Prospector's Hardhat · Duskwing Jerkin · Borer Shell Greaves · Mother Lode Nugget | Lodestone Maul |
| Tempest Reach (t4, U/R) | Warlord's Warhelm · Alpha's Mantle · Galewrap Gauntlets | Stormcaller Pauldrons |
| Haunted Ruins (t4, U/R) | Gravekeeper's Cowl · Weeping Rosary · Ossuary Greaves | Shroudreaver |
| Goblin Queen's Lair (t5, R/E) | Goblin Crown | Queen's Train |
| Gaunt Tor (t5, U/R; chest R/E) | Thunderhorn Helm · Ironroot Cuirass · Giantbone Bracers | Hill King's Cudgel |
| The Redwall Eyrie (t5, U/R; chest R/E) | Gazeglass Pendant · Eyrie Windcloak · Ledgewalker Greaves · Redwing's Crest | Eagle-Pinion Pauldrons |
| Spinehold Caverns (t6, U/R; chest R/E) | Troll-Hide Treads · Sentinel's Plate · Drakescale Greaves | Drakefang Greatsword |
| The Ashen Vaults (t6, U/R; chest R/E) | Wyvern Skull Helm · Ashweave Hauberk · Ridgeheart Greaves | Emberforged Bulwark |
| Hoarfrost Hollow (t7, U/R; chest R/E) | Yeti Claw Charm · Frostgiant Cuirass · Wyrmscale Greaves | Rimeplate Pauldrons |
| Thunderhall (t7, U/R; chest R/E) | Rocplume Cloak · Thunderbird Talon Gauntlets · Stormgiant Boots | Stormspike |
| The Caldera (t7, U/R; chest R/E) | Ember Signet · Demonhide Bracers · Dragonscale Greaves | Cinderplate Pauldrons |

The stat-coverage tables below predate the one-piece cut and may overstate coverage.

**Stat coverage by tier.** ● means some piece leads with the stat; ○ means it only appears as a second weight.

| Tier | Attack | Defence | Strength | Speed |
|---|---|---|---|---|
| 0 | ● | ● | ● | ○ |
| 1 | ● | ● | ○ | weapon (dagger) |
| 2 | ● | ● | ● | ● |
| 3 | ● | ● | ● | ● (+ first weapon) |
| 4 | ● | ● | ● | ● |
| 5 | ● | ● | ○ | ● |
| 6 | ● | ● | ● | ● |
| 7 | not designed yet | | | |

Under the combat-leads rule, Speed leads only on pure-core pieces: Broodsilk Leggings, Queen's Train, Croaker's Charm and Saltscale Sandals. Pure-core Speed pieces are the lever if Speed coverage needs to grow.

Spinehold Caverns and the Ashen Vaults are built (above). The other dungeons' proposed focuses, as a brief for whoever builds them:

| Dungeon | Boss focuses | Chest exclusive |
|---|---|---|
| Hoarfrost Hollow (t7) | Yeti Patriarch → Strength · Frost Giant → Defence · Frost Wyrm → Attack | Speed boots |
| Thunderhall (t7) | Roc Broodmother → Speed · Thunderbird → Attack · Storm Giant → Strength (2h) | Defence legs |
| The Caldera (t7) | Lesser Demon → Attack · Greater Demon → Strength · Dragon → Defence (+ weapon) | Speed cloak |

Hoarfrost Hollow, Thunderhall and The Caldera are three dungeons at one tier, so mirror them (rule 5) before any ships.

The Ashen Vaults' Warden and Heart stand on shoulder and hands rather than a shield and a ring, because Spinehold's Sentinel's Bulwark (offhand, Stamina) and Wyrmcrest Ring (finger, Strength) already hold those slots and leads at tier 6 (`test/ashen_vaults_test.dart` checks for collisions).

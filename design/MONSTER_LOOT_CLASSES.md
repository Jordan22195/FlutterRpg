# Monster loot classes

Status: **built 2026-11-30.** Decisions are in §7, and what was built is in §8.

Each archetype gets a **loot class**. The class builds the monster's common
loot from its rung, the same way `reagentDrop` and `hideDrop` already do. The
archetype's own `itemDrops` shrink to a few **signature lines**, such as
venom gland or bowstring sinew, that only that kind of creature drops.

## 1. Rules

1. Every monster has **at least 3 distinct items** it can drop.
2. Every monster drops **at least 1 crafting material**, meaning an item that some recipe takes as an input.
3. **Beasts** drop the generic tiered hide (`LeatherTier`). They may also drop meat and alchemy reagents.
4. **Elementals** drop enchanting materials and alchemy materials.
5. **Golems** drop blacksmithing materials: ore, bars and coal.
6. **Humanoids** drop coins and second-tier crafting materials: cooked food, potions and bars.

A catalog-integrity test enforces rules 1 and 2 over every `EntityId`, the
way `monster_drop_rung_test.dart` holds the gear rung.

## 2. How a drop rolls today (unchanged)

- **Main table** (`itemDrops`): exactly one weighted pick per kill, guaranteed.
- **Bonus rolls** (`rolledBonusDrops`): each one fires on its own chance. The derived reagent roll fires 50% of the time (always for a boss, 2–4 of them). The derived hide roll fires 100% of the time (2–4 for a boss).
- **Archetype scaling:** an archetype's lines are written for `lootFibLevel` and scaled by `lootSteps`. Class lines are **not** scaled this way. They're picked directly from the monster's rung (§3), so they need no `lootFibLevel`.

## 3. The material ladder by rung

Material tier = `rung − 6`, clamped to 0 or above. A boss uses `rung − 5`. This
is the trash-material rule `LeatherTier.forRung` already uses. Potions and
reagents keep `ReagentGrade.forRung` (`rung − 5`).

| Rung (lvl) | Tier | Hide | Bar / ore | Enchanting | Potion grade | Cooked food |
|---|---|---|---|---|---|---|
| 0–2 (1–3) | 0 | Thin hide | Copper | Dust | Minor | Cooked chicken / minnow |
| 3 (5) | 0 | Thin hide | Copper | Dust | Minor | Cooked beef / carp |
| 4 (8) | 0 | Thin hide | Copper | Dust | Minor | Cooked crayfish |
| 5 (13) | 0 | Thin hide | Copper | Dust | Minor | Cooked bluegill |
| 6 (21) | 0 | Thin hide | Copper | Dust | (normal) | Cooked trout / pike |
| 7 (34) | 1 | Coarse hide | Iron | Essence | Super | Cooked salmon |
| 8 (55) | 2 | Thick hide | Steel | Essence | Greater | Cooked catfish / bass |
| 9 (89) | 3 | Rugged pelt | Mithril | Rune | Grand | Cooked whitefish / sturgeon |
| 10 (144) | 4 | Tough pelt | Adamant | Rune | Supreme | Cooked tuna |
| 11 (233) | 5 | Wild pelt | Rune | Prism | Supreme | Cooked swordfish |
| 12 (377) | 6 | Ancient pelt | Dragon | Prism | Supreme | Cooked shark |
| 13 (610) | 7 | Primal pelt | Dragon | Soul shard | Supreme | Cooked shark |

Coins: `fib(rung)` to `3 × fib(rung)` per drop.

## 4. Class templates

Weights are main-table weights (one pick per kill). "Derived" means a bonus
roll built from the rung, like today's reagent and hide.

### Beast
| Line | Where | Weight / chance | Count |
|---|---|---|---|
| Tiered hide | derived | 100% | 1 (boss 2–4) |
| Reagent of its family | derived | 50% | 1 (boss 2–4) |
| Meat | main | 3 | 1–2 |
| Signature lines | main | 1 each | as written |

Only the furred, scaled and hooved group (today's `dropsHide`) gets the hide.
Feathered and shelled beasts meet the rules with reagent, meat and their
signature lines instead, so for them the reagent is the crafting material.

### Elemental
| Line | Where | Weight / chance | Count |
|---|---|---|---|
| Enchanting material, own tier | main | 3 | 1–2 |
| Enchanting material, a tier down | main | 2 | 2–4 |
| Element herb (from the herb table at its band) | main | 2 | 1–3 |
| Ichor reagent | derived | 50% | 1 |
| Element shard (e.g. Storm Shard for air) | bonus | 5% | 1 |

### Golem
| Line | Where | Weight / chance | Count |
|---|---|---|---|
| Ore, own tier | main | 3 | 2–4 |
| Bar, own tier | main | 2 | 1–2 |
| Coal | main | 2 | 2–5 |
| Gem (`gemDropTable`) | bonus | 5% | 1 |
| Reagent of its family | derived | 50% | 1 |

### Humanoid
| Line | Where | Weight / chance | Count |
|---|---|---|---|
| Coins | main | 4 | per §3 |
| Cooked food, own band | main | 2 | 1–2 |
| Bar, own tier | main | 1 | 1–2 |
| Potion, own grade (any of the 10 stats) | main | 1 | 1 |
| Material gear (existing tables, by the drop rung rule) | bonus | 3–10% | 1 |
| Reagent, if tagged (orc, troll, giant…) | derived | 50% | 1 |

### Undead
Undead overlap with humanoids (coins, gear) and with elementals (enchanting).

| Line | Where | Weight / chance | Count |
|---|---|---|---|
| Coins | main | 3 | per §3 |
| Enchanting material, own tier | main | 2 | 1–2 |
| Grave scrap (existing table) | main | 2 | as written |
| Material weapons and armor (existing tables, by the drop rung rule) | bonus | 5–10% | 1 |
| Ichor reagent | derived | 50% | 1 |

Oozes use the **Elemental** template, with Slime Core as a signature line.

### Fiend (deferred)
Fiends get their own drop items later. There's only one active demon today, so
for now imp, lesserDemon and greaterDemon keep their current tables.

## 5. Classification (all 79 archetypes)

| Class | Archetypes |
|---|---|
| **Beast: furred, scaled or hooved** (18) | cow, giantRat, fieldRat, wolf, bear, murkjaw, mireHippo, rockRam, crocodile, sabertooth, seaSerpent, basilisk, cliffChimera, yeti, wyvern, drake, dragon, frostWyrm |
| **Beast: feathered** (8) | chicken, bigRed, giantBat, carrionCrow, harpy, griffin, roc, thunderbird |
| **Beast: shell, chitin or skin** (12) | riverToad, waterStrider, spider, spiderBroodmother, crab, snappingTurtle, rattlesnake, giantScorpion, rockCrawler, gemCrawler, theBorer, kraken |
| **Elemental** (8) | earthElemental, fireElemental, waterElemental, dustDevil, tempest, slime, ooze, fungalMonster |
| **Golem** (7) | mossGolem, stoneGolem, ironGolem, steelGolem, lodeGolem, gargoyle, scarecrow |
| **Humanoid** (18) | goblin, goblinScout, goblinSeargent, goblinQueen, kobold, orc, orcWarlord, troll, ogre, minotaur, hillGiant, cloudGiant, frostGiant, stormGiant, centaur, naga, mudlurc, darkWizard |
| **Undead** (5) | skeleton, zombie, wraith, banshee, lich |
| **Fiend** (3, deferred) | imp, lesserDemon, greaterDemon |

Some placements may be arguable:
- I put **scarecrow** with the golems because it's a construct. It already drops logs and iron ore.
- I put **gargoyle** with the golems.
- I put **harpy** with the beasts, not the humanoids.

## 6. Meat and cooking

Today only chicken and cow meat cook. Bear rump, toad legs, crab, turtle
and hippo rump drop but have no recipe. There are two options:

- **A. Tiered generic meat** (**chosen**). This mirrors hides: its own `MeatTier` ladder of 10 meats, finer than the hide's at the low end. Regular monsters drop by level: Scrawny L1–3 (heals 3), Gamey L5–13 (5), Lean L21–34 (13), then one tier per rung (Marbled L55 … Primal L610). Bosses drop one tier up, and only they drop Mythic, each with one cooking recipe whose level matches the cooked-food band in §3. Every beast gets meat for free. The existing species meats stay as signature lines and get a recipe each (5 new).
- **B. Meat per species.** Each beast or family gets its own meat and recipe. This adds more flavor, but it means about 30 new items and recipes, and birds, bugs and serpents each need their own.

## 6b. Archetype junk

Every archetype's main table carries **two junk items of its own**: one common
and one scarcer. They fill out the table so a kill doesn't always land on the
same material. Junk follows the existing JUNK items (Burnt Food, Old Boot…):
`Rarity.JUNK`, it only sells, and nothing crafts with it.

| | Common junk | Scarcer junk |
|---|---|---|
| Main-table weight | 2 | 1 |
| Count | 1–2 | 1 |
| Sell value | `fib(lootFibLevel)` | 3 × `fib(lootFibLevel)` |

- Junk is written on the archetype, so a higher-rung monster gets bigger stacks through `lootSteps` like any other non-equipment line.
- Junk counts toward rule 1 (3 items). It never counts toward rule 2 (crafting material).
- Icons: see [MONSTER_LOOT_ICONS.md](MONSTER_LOOT_ICONS.md). Twenty junk items reuse existing items and their art, and the rest share 15 tinted family sprites. Some names in this table were changed to fit the items being reused.

| Archetype | Common | Scarcer |
|---|---|---|
| chicken | Eggshell Shards | Chicken Foot |
| bigRed | Cockscomb | Prize Ribbon |
| cow | Matted Tail | Cowbell |
| giantRat | Rat Tail | Gnawed Button |
| fieldRat | Chewed Twine | Nibbled Grain |
| scarecrow | Straw Stuffing | Moth-Eaten Hat |
| riverToad | Toad Wart | Slimy Pebble |
| waterStrider | Pond Scum | Strider Leg |
| spider | Web Clump | Husked Fly |
| spiderBroodmother | Egg Sac Husk | Silk-Wrapped Bones |
| wolf | Tufted Fur | Wolf Claw |
| giantBat | Guano Clump | Bat Wing |
| carrionCrow | Black Quill | Shiny Bauble |
| harpy | Tangled Hair | Stolen Trinket |
| crab | Cracked Carapace | Barnacle Cluster |
| snappingTurtle | Shell Flake | Creek Moss |
| bear | Matted Fur | Bear Claw |
| murkjaw | Leech | Scaly Plate Shard |
| mireHippo | Duckweed | Tusk Chip |
| rockRam | Burr-Matted Wool | Horn Shavings |
| crocodile | Crocodile Tooth | Swallowed Stone |
| rattlesnake | Shed Skin | Serpent Fang |
| giantScorpion | Chitin Flake | Stinger Tip |
| sabertooth | Frozen Pelt Scrap | Broken Saber Tip |
| seaSerpent | Sea Kelp | Sea-Worn Scale |
| basilisk | Molted Crest | Petrified Mouse |
| cliffChimera | Singed Mane Tuft | Goat Bell |
| griffin | Griffin Down | Lion's Tail Tuft |
| yeti | Frozen Fur Clump | Icicle Shard |
| roc | Nest Twigs | Roc Eggshell |
| wyvern | Scorched Scale | Barbed Tail Tip |
| drake | Dull Scale | Ember-Blackened Claw |
| kraken | Sucker Ring | Ink-Stained Shell |
| dragon | Charred Bone | Tarnished Hoard Goblet |
| frostWyrm | Frostbitten Scale | Hoarfrost Crystal |
| thunderbird | Scorched Feather | Fulgurite |
| rockCrawler | Chitin Scrap | Gnawed Pebble |
| gemCrawler | Glittering Grit | Cloudy Gem Chip |
| theBorer | Bore Dust | Ringed Plate Chip |
| earthElemental | Loose Gravel | Fossil Fragment |
| fireElemental | Cinders | Melted Slag Bead |
| waterElemental | Smooth River Stone | Lake Sponge |
| dustDevil | Tumbleweed | Sand-Scoured Glass |
| tempest | Wind Mote | Fused Sand |
| slime | Slime Residue | Dissolved Coin |
| ooze | Ooze Film | Corroded Buckle |
| fungalMonster | Spore Puff | Red Cap Mushroom |
| mossGolem | Mossy Clump | Twig Bundle |
| stoneGolem | Rubble | Runed Pebble |
| ironGolem | Rusted Rivet | Bent Plate |
| steelGolem | Sheared Bolt | Gear Fragment |
| lodeGolem | Slag Lump | Spent Fuse |
| gargoyle | Chipped Stonework | Pigeon Nest |
| goblin | Rusty Spoon | Crude Totem |
| goblinScout | Scout's Scribbles | Bent Spyglass |
| goblinSeargent | Tin Medal | Broken War Horn |
| goblinQueen | Paste Jewel | Tarnished Sceptre Head |
| kobold | Candle Stub | Chipped Pickhead |
| orc | Rusty Chain Links | Crude War Paint |
| orcWarlord | Dented Battle Standard | Trophy Skull |
| troll | Troll Toenail | Gnawed Femur |
| ogre | Greasy Bone | Spit-Polished Skull |
| minotaur | Labyrinth Chalk | Nose Ring |
| hillGiant | Boulder Chip | Giant's Toothpick |
| cloudGiant | Wisp of Cloud | Oversized Button |
| frostGiant | Frozen Beard Braid | Ice-Locked Pebble |
| stormGiant | Rain-Soaked Rag | Lightning-Struck Stone |
| centaur | Broken Arrow | Centaur Hoof |
| naga | Shed Scale | Coral Fragment |
| mudlurc | Fish Skeleton | Marsh Frog |
| darkWizard | Spoiled Scroll | Burnt-Out Wand |
| skeleton | Bone Fragment | Rusted Buckle |
| zombie | Rotten Flesh | Torn Burial Shroud |
| wraith | Ectoplasm Smear | Grave Moss |
| banshee | Tear-Stained Veil | Wailing Locket |
| lich | Moldering Tome Page | Cracked Phylactery Shard |
| imp | Brimstone Chip | Torn Contract |
| lesserDemon | Smouldering Ash | Cracked Horn Tip |
| greaterDemon | Charred Chain | Infernal Sigil |

## 7. Decisions (2026-11-30)

- **Hides:** only furred, scaled and hooved beasts drop them. Feathered and shelled beasts don't.
- **Undead:** their own class. It overlaps humanoids and enchanting, and drops coins, weapons and armor.
- **Oozes:** use the Elemental template.
- **Fiends:** their own items, deferred. There's only one active demon today.
- **Meat:** generic tiered meat (option A).

- **Rules 1 and 2 are about what a monster *can* drop.** They're checked over the whole loot: main table, bonus rolls, and the derived hide and reagent rolls. A single kill doesn't have to yield a crafting material.

- **Existing hand-written tables** (mossGolem, mudlurc, skeleton, goblin supplies, scarecrow, naga…) stay as signature lines on top of the class loot.
- **Every archetype gets its own junk** to fill out its table (§6b).

## 8. As built

- `LootClass` (`lib/catalogs/entities/loot_class.dart`) derives each class's main-table lines and bonus rolls from the monster's rung. Material tier is `rung − 6` (a boss `rung − 5`).
- `CombatArchetype` has a required `lootClass` and a `junk` list. `dropsHide` stays, because not every beast has a hide.
- `CombatEntityDefinition.itemDrops` is built as `[...baseItemDrops, ...classItemDrops, ...junkDrops, ...extraItemDrops]`:
  - `baseItemDrops` is the written or inherited table.
  - Junk scales by `lootSteps` like other archetype loot, so a monster that writes its own table still drops junk.
  - Class bonus rolls join `rolledBonusDrops`: a 5% gem for golems, and 5% plain metal gear for humanoids and undead, held to the drop rung rule.
- `MeatTier` (`lib/catalogs/items/definition/meat_tier.dart`) is the tiered meat, its own ladder apart from `LeatherTier`. There are 10 raw and 10 cooked meats, plus cooked versions of the 5 species meats, each with a cooking recipe. Gamey Meat (L5–13) was added on 2026-11-30 at the user's request: Scrawny now heals 3, and Lean moved to L21–34 and opens at Cooking 20.
- Elementals get no element shard: Storm Shard is the only one that exists.
- Rotten Flesh is now `Rarity.JUNK`, since it's the zombie's common junk.
- Coins: `catalog_integrity_test` used to forbid coin drops. It now allows them from humanoids and undead.
- No duplicates: `classItemDrops` skips any item the written table already lists. Naga, Shore Crab and 23 bosses had written lines for the reagent or hide their automatic rolls already pay; those lines were removed on 2026-11-30. The uncommon wolf and bear keep their bulk Thin Hide stacks on purpose.
- `test/monster_loot_rules_test.dart` covers:
  - rules 1 and 2 for every combat monster
  - each class's material kinds
  - hide and meat by tier
  - two junk items each
  - every meat cooks
  - every icon is on disk
  - no written line repeats the monster's automatic reagent or hide
- Not done: regenerating `design/MONSTER_DROPS.md`. Its generator isn't in the repo.

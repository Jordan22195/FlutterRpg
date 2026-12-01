# Monster loot icons: reuse plan

Status: **built 2026-11-30**, with placeholder family sprites. This is the companion to
[MONSTER_LOOT_CLASSES.md](MONSTER_LOOT_CLASSES.md). That spec adds 158 junk
items (§6b) and 10 tiered meats (§6). This doc covers how to get their icons
without painting 174 new sprites.

**Result:**
- **Junk:** 18 revived items with their own art, plus 15 greyscale family sprites tinted per item.
- **Meat:** 2 greyscale sprites tinted per tier.
- **Total: 17 new sprites** instead of 174.

## 1. Two kinds of reuse

### A. Revive dead items (their art is already done)
Some `ItemId`s that nothing drops, crafts or tests have their own finished
icon. A dead item becomes the junk item outright:
- set `quality: Rarity.JUNK` and the value from the junk rule
- add it to the archetype's table
- keep the **id unchanged**, since ids are never renamed

These 18 qualify. Each was checked with no reference outside `item_id.dart`,
except Rotten Flesh, which is already a live drop:

| Item (id) | Icon | Goes to |
|---|---|---|
| Rat Tail (`RAT_TAIL`) | rat_tail | giantRat, common |
| Toad Wart (`TOAD_WART`) | toad_wart | riverToad, common |
| Strider Leg (`STRIDER_LEG`) | strider_leg | waterStrider, scarcer |
| Bat Wing (`BAT_WING`) | bat_wing | giantBat, scarcer |
| Bear Claw (`BEAR_CLAW`) | bear_claw | bear, scarcer |
| Wolf Claw (`WOLF_CLAW`) | wolf_claw | wolf, scarcer |
| Crocodile Tooth (`CROCODILE_TOOTH`) | crocodile_tooth | crocodile, common |
| Centaur Hoof (`CENTAUR_HOOF`) | centaur_hoof | centaur, scarcer |
| Sea Kelp (`SEA_KELP`) | sea_kelp | seaSerpent, common |
| Serpent Fang (`SERPENT_FANG`) | serpent_fang | rattlesnake, scarcer |
| Duckweed (`DUCKWEED`) | duckweed | mireHippo, common |
| Leech (`LEECH`) | leech | murkjaw, common |
| Marsh Frog (`MARSH_FROG`) | marsh_frog | mudlurc, scarcer |
| Creek Moss (`CREEK_MOSS`) | creek_moss | snappingTurtle, scarcer |
| Grave Moss (`GRAVE_MOSS`) | grave_moss | wraith, scarcer |
| Red Cap Mushroom (`RED_CAP_MUSHROOM`) | red_cap_mushroom | fungalMonster, scarcer |
| Lake Sponge (`LAKE_SPONGE`) | lake_sponge | waterElemental, scarcer |
| Wind Mote (`WIND_MOTE`) | wind_mote | tempest, common |
| Rotten Flesh (`ROTTEN_FLESH`, already a live drop) | rotten_flesh | zombie, common |

Rotten Flesh is shared rather than revived. It's already a JUNK-style drop in
the grave-scrap table.

**Name swaps:** most of these replace a junk name proposed in §6b, so that spec
changes to match:
- bear: Honeycomb Scrap → Bear Claw
- wolf: Gnawed Bone → Wolf Claw
- giantBat: Torn Wing Membrane → Bat Wing
- centaur: Worn Horseshoe → Centaur Hoof
- rattlesnake: Snake Rattle → Serpent Fang
- mireHippo: Swamp Muck → Duckweed
- murkjaw: Bog Weed → Leech
- mudlurc: Muddy Scale → Marsh Frog
- snappingTurtle: Mossy Stone → Creek Moss
- wraith: Grave Candle → Grave Moss
- fungalMonster: Rotting Cap → Red Cap Mushroom
- waterElemental: Sea Glass → Lake Sponge
- tempest: Wind-Torn Rag → Wind Mote

**Not reused:**
- `SCALE`, `SILK`, `CLAW`, `VENOM`: `test/potion_test.dart` pins them as reagents.
- The legacy hides (`COW_HIDE`, `WOLF_PELT`, `ANIMAL_PELT`, `SERPENT_SCALE`…): saves may still hold them, and they tan as legacy stock.
- Dead items that borrow a reagent's icon (`BAT_FANG` → small_fang, `ORC_TUSK` → thick_horn, `SLIME_CORE` → small_ichor…): as junk they'd look like a reagent.
- Live items such as Old Boot, Tin Can, bird's nests and geodes: two different items must never share one picture.

### B. Tinted family sprites (the other 138)
Junk that is "the same kind of thing" shares one greyscale sprite, and each
item has its own tint. A frozen fur clump and a singed mane tuft are then one
drawing in two colors.

**As built:** the tint is applied offline, not at runtime. Over 50 places read
`iconAsset` directly, and a runtime tint widget would miss them.
- `tool/loot_icons/generate.py` multiplies each item's tint into its family sprite and writes an ordinary PNG to `assets/icons/items/`.
- `tool/loot_icons/junk_manifest.json` holds each junk item's family, tint, value and archetype.
- To redraw a family, replace its sprite in `tool/loot_icons/families/` and re-run the script.
- The current family sprites are **placeholders**: greyscale copies of existing icons (listed in the script's `SOURCES`).

| Family sprite | Items (archetype) |
|---|---|
| **Fur tuft** | Matted Tail (cow), Tufted Fur (wolf), Matted Fur (bear), Burr-Matted Wool (rockRam), Frozen Pelt Scrap (sabertooth), Singed Mane Tuft (cliffChimera), Lion's Tail Tuft (griffin), Frozen Fur Clump (yeti), Tangled Hair (harpy), Frozen Beard Braid (frostGiant) |
| **Feather** | Black Quill (carrionCrow), Griffin Down (griffin), Scorched Feather (thunderbird), Cockscomb (bigRed, tinted red) |
| **Scale chip** | Scaly Plate Shard (murkjaw), Shed Scale (naga), Scorched Scale (wyvern), Sea-Worn Scale (seaSerpent), Dull Scale (drake), Frostbitten Scale (frostWyrm), Molted Crest (basilisk), Shed Skin (rattlesnake) |
| **Shell / chitin chip** | Eggshell Shards (chicken), Roc Eggshell (roc), Egg Sac Husk (spiderBroodmother), Husked Fly (spider), Cracked Carapace and Barnacle Cluster (crab), Coral Fragment (naga), Shell Flake (snappingTurtle), Chitin Flake (giantScorpion), Chitin Scrap (rockCrawler), Ringed Plate Chip (theBorer), Ink-Stained Shell (kraken) |
| **Bone** | Chicken Foot (chicken), Silk-Wrapped Bones (spiderBroodmother), Fish Skeleton (mudlurc), Bone Fragment (skeleton), Gnawed Femur (troll), Greasy Bone (ogre), Spit-Polished Skull (ogre), Trophy Skull (orcWarlord), Charred Bone (dragon), Petrified Mouse (basilisk) |
| **Horn / tooth tip** | Tusk Chip (mireHippo), Horn Shavings (rockRam), Broken Saber Tip (sabertooth), Stinger Tip (giantScorpion), Barbed Tail Tip (wyvern), Ember-Blackened Claw (drake), Cracked Horn Tip (lesserDemon), Troll Toenail (troll), Giant's Toothpick (hillGiant), Sucker Ring (kraken), Broken War Horn (goblinSeargent) |
| **Stone** | Slimy Pebble (riverToad), Swallowed Stone (crocodile), Gnawed Pebble (rockCrawler), Loose Gravel and Fossil Fragment (earthElemental), Rubble and Runed Pebble (stoneGolem), Chipped Stonework (gargoyle), Boulder Chip (hillGiant), Ice-Locked Pebble (frostGiant), Lightning-Struck Stone (stormGiant), Smooth River Stone (waterElemental), Slag Lump (lodeGolem), Mossy Clump (mossGolem) |
| **Crystal / glass** | Sand-Scoured Glass (dustDevil), Fused Sand (tempest), Fulgurite (thunderbird), Melted Slag Bead (fireElemental), Cloudy Gem Chip (gemCrawler), Hoarfrost Crystal (frostWyrm), Icicle Shard (yeti), Brimstone Chip (imp), Cracked Phylactery Shard (lich) |
| **Dust / ash heap** | Cinders (fireElemental), Smouldering Ash (lesserDemon), Bore Dust (theBorer), Glittering Grit (gemCrawler), Guano Clump (giantBat), Labyrinth Chalk (minotaur), Crude War Paint (orc), Spore Puff (fungalMonster) |
| **Goo smear** | Slime Residue (slime), Ooze Film (ooze), Ectoplasm Smear (wraith), Pond Scum (waterStrider), Wisp of Cloud (cloudGiant) |
| **Metal scrap** | Rusted Rivet and Bent Plate (ironGolem), Sheared Bolt and Gear Fragment (steelGolem), Spent Fuse (lodeGolem), Rusted Buckle (skeleton), Corroded Buckle (ooze), Rusty Chain Links (orc), Charred Chain (greaterDemon), Rusty Spoon (goblin), Chipped Pickhead (kobold), Bent Spyglass (goblinScout) |
| **Trinket** | Gnawed Button (giantRat), Shiny Bauble (carrionCrow), Stolen Trinket (harpy), Paste Jewel and Tarnished Sceptre Head (goblinQueen), Tin Medal (goblinSeargent), Wailing Locket (banshee), Dissolved Coin (slime), Oversized Button (cloudGiant), Nose Ring (minotaur), Cowbell (cow), Goat Bell (cliffChimera), Tarnished Hoard Goblet (dragon), Infernal Sigil (greaterDemon), Candle Stub (kobold) |
| **Cloth rag** | Moth-Eaten Hat (scarecrow), Web Clump (spider), Chewed Twine (fieldRat), Prize Ribbon (bigRed), Torn Burial Shroud (zombie), Tear-Stained Veil (banshee), Rain-Soaked Rag (stormGiant), Dented Battle Standard (orcWarlord) |
| **Paper** | Scout's Scribbles (goblinScout), Spoiled Scroll (darkWizard), Moldering Tome Page (lich), Torn Contract (imp) |
| **Twig / straw** | Straw Stuffing (scarecrow), Nest Twigs (roc), Twig Bundle (mossGolem), Pigeon Nest (gargoyle), Tumbleweed (dustDevil), Crude Totem (goblin), Broken Arrow (centaur), Burnt-Out Wand (darkWizard), Nibbled Grain (fieldRat, renamed from Nibbled Crust) |

That's 15 sprites. Two items in one family must tint far enough apart to tell
them apart on the same tile. The integrity test checks that no two junk items
share a family and a tint.

The table above follows the swaps in §A. Its 139 items, the 18 revivals and
Rotten Flesh together cover all 158 junk lines, two per archetype. This was
checked by script.

## 2. Meat

There are 10 generic tiered meats (raw), each with a cooked result, so 20 icons.

- **Recommended: two greyscale sprites.** One raw cut and one cooked cut, each tinted per tier like the junk families. Raw goes pale pink to deep red to near-black for mythic. Cooked goes golden to dark roast. The 7 species meats keep their own art (chicken, cow, bear rump, toad legs, crab, turtle, hippo rump), so a species meat never looks like a tiered one.
- Not recommended: sharing species art across tiers, such as Cow Meat's icon for tier 1. A cow drops both its species meat and its tier meat, so the stack would show two identical icons.
- The 5 species meats with no recipe yet need **cooked** icons. Bear rump, toad legs, crab, turtle and hippo rump can use the cooked sprite tinted to suit, so they add no new art.

## 3. Totals

| | Naive | With reuse |
|---|---|---|
| Junk icons | 158 | 15 sprites (18 revived items plus Rotten Flesh reuse finished art) |
| Meat icons (10 raw + 10 cooked + 5 species cooked) | 25 | 2 sprites |
| **New art** | **183** | **17** |

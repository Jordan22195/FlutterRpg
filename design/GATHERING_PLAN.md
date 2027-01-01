# Gathering plan

Status (2026-12-31): **built.** The pacing table puts all four skills at 449 to 451 hours. Overall pacing targets for every skill are in [PACING_PLAN.md](PACING_PLAN.md).

## Goals

1. Woodcutting, Mining, Fishing and Herbalism each take **450 hours** from 1 to 99 **in the previous tier's full skilling set**: no set to level 20, Basic from 20, Novice from 40, Apprentice from 60 and Advanced from 80. The tool matches the player's level.
2. Early levels are quick. The aim is about 5 minutes for 1–5, 10 for 5–10 and 30 for 10–20.
3. Skilling gear matters. Without it a new tree, vein or water is hard to work.
4. Each tree, vein, fish and herb carries its own xp value, and that number is what the player gets.
5. Herbalism plays differently: a pick gives 0 to 6 herbs, decided by Herbalism against the herb's defence.

## Rules

- **Trees and veins** carry **xp per HP**: xp for each point of HP taken off.
- **Fish** carry **xp per fish** caught. The water carries none.
- **Herbs** carry **xp per herb** picked.
- HP does not change on anything.
- Xp per HP on trees and veins is nearly flat from the easiest to the hardest. That is what makes early levels quick without speeding up the late ones.
- Defence sits somewhat above the unlock level. The unlock level itself does not move.
- In the previous tier's set, a new tree, vein or main water is the best xp per hour as soon as the player can reach it. With no set, the older one stays better for some levels.
- Every herb is the best xp per hour at some level in the previous tier's set. It need not be when it unlocks.
- The rates in `xpRates` for the four skills go to **1**. They stay as one dial per skill: 0.9 slows a whole skill by a tenth without touching each entity.
- There is no level-based xp boost.

## Expected times

| | 1–5 | 5–10 | 10–20 | 20–40 | 40–60 | 60–80 | 80–99 | Total |
|---|--:|--:|--:|--:|--:|--:|--:|--:|
| Woodcutting, previous tier's set | 13 min | 19 min | 63 min | 4.5 h | 21 h | 86 h | 336 h | **450 h** |
| Mining, previous tier's set | 12 min | 17 min | 65 min | 5.0 h | 23 h | 91 h | 331 h | **451 h** |
| Fishing, previous tier's set | 15 min | 20 min | 67 min | 4.8 h | 23 h | 101 h | 321 h | **451 h** |
| Herbalism, previous tier's set | 5 min | 9 min | 30 min | 3.2 h | 17 h | 94 h | 335 h | **450 h** |
| Woodcutting, full set | 9 min | 17 min | 54 min | 4.4 h | 19 h | 76 h | 300 h | 401 h |
| Mining, full set | 8 min | 15 min | 61 min | 4.8 h | 20 h | 80 h | 281 h | 388 h |
| Fishing, full set | 10 min | 17 min | 60 min | 4.7 h | 21 h | 91 h | 287 h | 406 h |
| Herbalism, full set | 4 min | 8 min | 26 min | 3.1 h | 16 h | 88 h | 243 h | 350 h |
| Woodcutting, no set | 13 min | 19 min | 63 min | 5.0 h | 24 h | 105 h | 450 h | 585 h |
| Mining, no set | 12 min | 17 min | 65 min | 5.4 h | 26 h | 114 h | 472 h | 618 h |
| Fishing, no set | 15 min | 20 min | 67 min | 5.3 h | 26 h | 121 h | 488 h | 642 h |
| Herbalism, no set | 5 min | 9 min | 30 min | 3.4 h | 19 h | 106 h | 540 h | 669 h |

How these were worked out:

- Simulated from the game's own formulas. The [pacing table](PACING_TABLE.md), built from the live game, agrees within 2 hours on every total.
- The player works non-stop in the better stance, with a tool, Strength and Speed matching their level. "Full set" is all six pieces of the highest tier they can wear, and "previous tier's set" is all six of the tier below that.
- They count when each zone can be reached, but assume nodes never run out. They leave out the time to make the set, and potions and bonfires.

Until 20 there is no previous tier, so those levels are timed with the tool alone. Wearing the Basic set from the start is quicker.

**Levels 1–20 miss the aim** in three skills: about 95 minutes in Woodcutting, 94 in Mining and 102 in Fishing, against 45. Paying more there also pays more at 99, because players stay on whatever pays best, and pulls the total under 450. Herbalism hits the aim.

## Trees

| | Unlocks | HP | Xp per HP | Defence before | New defence | Hit, tool only | Hit, previous set | Hit, full set |
|---|--:|--:|--:|--:|--:|--:|--:|--:|
| Tree | 1 | 5 | **0.75** | 1 | **1** | 70% | 70% | 99% |
| Oak | 10 | 15 | **0.79** | 10 | **14** | 51% | 51% | 89% |
| Willow, Bog | 20 | 25 | **0.80** | 20 | **26** | 52% | 82% | 89% |
| Maple | 30 | 35 | **0.86** | 30 | **38** | 52% | 77% | 84% |
| Yew | 45 | 45 | **0.98** | 45 | **55** | 54% | 79% | 90% |
| Magic | 60 | 55 | **1.10** | 60 | **72** | 55% | 87% | 95% |

With no set, the older tree stays better until about 31 for Willow, 41 for Maple, 53 for Yew and 70 for Magic.

## Veins

| | Unlocks | HP | Xp per HP | Defence before | New defence | Hit, tool only | Hit, previous set | Hit, full set |
|---|--:|--:|--:|--:|--:|--:|--:|--:|
| Copper | 1 | 5 | **0.82** | 1 | **1** | 70% | 70% | 99% |
| Iron | 10 | 15 | **0.76** | 10 | **14** | 51% | 51% | 89% |
| Coal, Gold | 20 | 25, 30 | **0.78** | 20 | **26** | 52% | 82% | 89% |
| Mithril, Gem | 40 | 40, 30 | **0.86** | 40 | **50** | 52% | 80% | 91% |
| Adamantite | 55 | 50 | **0.99** | 55 | **67** | 54% | 76% | 88% |
| Runite | 70 | 60 | **1.12** | 70 | **84** | 55% | 85% | 93% |
| Dragonite | 85 | 70 | **1.24** | 85 | **102** | 54% | 91% | 97% |

- Coal and Gold share one value, and so do Mithril and Gem.
- Iron pays less than Copper per HP but more per hour, because Copper's 5 HP wastes most of a swing.
- No zone with Iron opens before 25, so the player is on Copper until then and moves to Coal or Gold.

## Fishing

**Xp belongs to the fish, not the water.** Every fish caught pays its own xp, wherever it was caught. Junk, reagents and caches pay nothing.

| Fish | Unlocks | Caught in | Xp per fish |
|---|--:|---|--:|
| Minnow | 1 | Pond | **1.9** |
| Carp | 5 | Pond | **2.0** |
| Crayfish | 7 | Creek | **2.2** |
| Bluegill | 10 | Creek | **2.3** |
| Trout | 15 | Creek, Delta Channels | **2.4** |
| Pike | 20 | Delta Channels, River | **4.9** |
| Bog Eel | 20 | Delta Channels, Murky Marsh | **6.1** |
| Salmon | 35 | River | **5.0** |
| Catfish | 45 | Small Lake | **8.3** |
| Bass | 55 | Small Lake | **8.7** |
| Whitefish | 60 | Lake | **12.7** |
| Sturgeon | 70 | Lake | **13.2** |
| Tuna | 80 | Ocean | **17.5** |
| Swordfish | 86 | Ocean | **18.3** |
| Shark | 93 | Ocean | **19.0** |

Unlocking a fish never lowers the average xp of the fish in that water. In all but the Delta, each new fish also pays more than the last; there, Pike (25) pays less than Bog Eel (20).

The water decides how hard a cast is and how many fish it lands: one for each full or part measure of the water's HP the cast deals.

| Water | Unlocks | HP | Defence before | New defence | Hit, tool only | Hit, previous set | Hit, full set | Average xp per catch |
|---|--:|--:|--:|--:|--:|--:|--:|--:|
| Pond | 1 | 5 | 2 | **2** | 60% | 60% | 98% | 1.5 → 1.7 |
| Creek | 7 | 5 | 10 | **10** | 53% | 53% | 94% | 1.8 → 2.0 |
| Delta Channels | 15 | 8 | 20 | **20** | 52% | 52% | 88% | 1.9 → 3.3 |
| River | 20 | 10 | 31 | **26** | 52% | 84% | 89% | 3.9 → 4.2 |
| Murky Marsh | 20 | 10 | 31 | **26** | 52% | 84% | 89% | 3.3 → 2.7 |
| Small Lake | 45 | 15 | 78 | **56** | 52% | 78% | 90% | 6.6 → 7.2 |
| Lake | 60 | 20 | 115 | **73** | 54% | 86% | 95% | 10.2 → 11.0 |
| Ocean | 80 | 25 | 176 | **96** | 54% | 92% | 98% | 14.0 → 15.7 |

Average xp per catch counts the junk and reagents that pay nothing. The arrow runs from the level the water opens to when all its fish are unlocked.

- River, Marsh, Small Lake, Lake and Ocean **lost** defence. Before, a rod alone hit an Ocean 11% of the time on the level it opens.
- **Delta Channels** shares Trout, Pike and Bog Eel with other waters, so its pay follows theirs. It sits a little under the River, except around 33 and 34, when it leads by a hair.
- **The Marsh** pays 18% to 30% less than the Creek, because about half its catches are reagents. Raising Bog Eel would fix that but would also make the Delta beat the River and the Small Lake.

## Herbs

A pick makes **6 tries, and each success is one herb**. Xp is the number of herbs times the herb's xp. The chance of a try comes from total Herbalism (level, gear and buffs) against the herb's defence:

`chance = 1 ÷ (1 + ((defence + 8) ÷ (Herbalism + 8))⁴ × 1.4)`

This is the same curve every other skill hits on, set so equal numbers succeed 2.5 times in 6 instead of 70% of the time.

| Herbalism ÷ defence | ½ | ¾ | **1** | 1¼ | 1½ | 2 | 3 |
|---|--:|--:|--:|--:|--:|--:|--:|
| Average herbs per pick | 0.4 | 1.3 | **2.5** | 3.7 | 4.5 | 5.4 | 5.9 |

- To average 5 herbs, Herbalism must beat defence by about 0.63 × (defence + 8). For 5.5 it is 0.98 × (defence + 8).
- At equal numbers about 1 pick in 25 gives nothing. A pick of 0 still uses up the plant and pays no xp.

| | Unlocks | Defence | Xp per herb | Best xp, previous set | Best xp, full set | Best xp, no set |
|---|--:|--:|--:|--:|--:|--:|
| Meadowsweet | 1 | **1** | **0.73** | 1–10 | 1–10 | 1–10 |
| Bramblewort | 5 | **10** | **1.06** | 11–24 | 11–24 | 11–25 |
| Reedmint | 13 | **16** | **1.20** | 25–32 | 25–26 | 26–41 |
| Duskthorn | 18 | **23** | **1.29** | 33–38 | 27–32 | 42–47 |
| Silt Lily | 21 | **31** | **1.43** | 39–43 | 33–39 | 48–59 |
| Mirecap | 25 | **34** | **1.47** | 44–54 | never | 60–67 |
| Saltwort | 30 | **44** | **1.60** | 55–59 | 40–44 | 68–69 |
| Bluestem | 35 | **52** | **1.73** | 60–69 | 45–59 | 70–89 |
| Glimmercap | 50 | **62** | **1.81** | 70–79 | 60–69 | 90–99 |
| Bloodroot | 55 | **98** | **2.15** | 80–84 | 70–79 | never |
| Frostbloom | 80 | **165** | **3.64** | 85–88 | 80–88 | never |
| Emberroot | 89 | **178** | **5.43** | 89–99 | 89–99 | never |

The levels start where the herb's zone can be reached. The middle herbs are close in xp, so players can usually pick whichever they need without losing much. In the full set Mirecap never quite leads; with no set, Bloodroot, Frostbloom and Emberroot never do.

Those three sit well above their unlock level so players grow into them. Average herbs per pick:

| | Previous set, at first | Previous set, 98 | Full set, at first | Full set, 98 | No set, 98 |
|---|--:|--:|--:|--:|--:|
| Bloodroot (60) | 3.1 | 5.6 | 4.4 | 5.8 | 4.8 |
| Frostbloom (80) | 3.0 | 4.1 | 4.5 | 5.1 | 2.1 |
| Emberroot (89) | 2.8 | 3.7 | 4.3 | 4.8 | 1.7 |

The other 15 herbs are in no real zone. They hold placeholder values read off the herbs either side of their unlock level. Fit each one's defence and xp when it is placed, or it will squeeze a neighbour out of its stretch.

## Effect on supplies

These come from the defence and herb changes, not the xp values. The previous tier's set falls between the two columns. Change in what a node gives per hour, against before:

| | Full set, at unlock | Full set, 98 | Tool only, at unlock |
|---|--:|--:|--:|
| Tree, Copper, Pond, Creek, Delta | none | none | none |
| Oak to Magic | −3% to −8% | up to −4% | −13% to −16% |
| Iron to Dragonite | −3% to −8% | up to −6% | −13% to −17% |
| River, Marsh | +4% | +3% | +22% |
| Small Lake | +17% | +7% | +63% |
| Ocean | +40% | +28% | ×3.4 |

Herbs per pick, before and after:

| | Full set, at first | Full set, 98 | No set, at first |
|---|--:|--:|--:|
| Meadowsweet to Silt Lily | 4.9–5.0 → 4.9–5.8 | 5.0 → 6.0 | 4.4–4.8 → 3.2–4.9 |
| Mirecap to Glimmercap | 4.7–4.8 → 3.2–4.6 | 5.0 → 6.0 | 4.2–4.4 → 1.5–2.2 |
| Bloodroot to Emberroot | 4.9–5.0 → 4.3–4.5 | 5.0 → 4.8–5.8 | 4.5–4.6 → 0.9–1.2 |

So Cooking gets more high-level fish, and Alchemy gets fewer new herbs but more old ones. Hours to 99 with materials gathered, before and after:

| | Before | After |
|---|--:|--:|
| Cooking | 2,208 | 1,576 |
| Blacksmithing | 1,525 | 1,395 |
| Enchanting | 264 | 253 |
| Alchemy | 121 | 114 |
| Jewelcrafting | 117 | 107 |
| Firemaking | 42 | 38 |

Part of the change is the table itself, which now gathers in a skilling set. Crafting has not been retuned.

**Regrowth did not change.** It used to be worked out from a node's defence, so it now reads the unlock level instead.

## Where it lives

| What | Where |
|---|---|
| Unlock level, defence and xp per HP of trees and veins | `requiredLevel`, `defence` and `xpPerHp` in `lib/catalogs/entities/entity_id.dart` |
| Unlock level and defence of waters and herbs | the same file |
| Xp of a fish or herb | `xpValue` in `lib/catalogs/items/item_id.dart` |
| Tries per pick, and the average at equal numbers | `herbTries` and `herbsAtParity` in `lib/services/encounter_service.dart` |
| One dial per skill | `xpRates` in `lib/data/xp_tuning.dart` |

After changing a value, run `flutter test tool/pacing_table.dart` and read the "Gathering by skilling set" section.

Tests that hold the rules: `woodcutting_`, `mining_`, `fishing_` and `herbalism_xp_curve_test` (what pays best, and that gear matters), `herbalism_test` (picks of 0 to 6), `skill_unlocks_test` (unlock levels) and `catalog_integrity_test` (nothing is missing an xp value).

## Open points

- **The Lake** (Fishing 60) is only in the developer zone. Players fish the Small Lake from 45 to 80. Its values are ready for when it is placed.
- **No new tree after 60.** Magic covers about 420 of Woodcutting's 450 hours.
- **Getting the sets.** The targets assume each tier's set is owned by the time the next one unlocks: Basic by 20, Novice by 40, Apprentice by 60 and Advanced by 80. Making them is not timed.
- **Nodes running out.** The hours assume a full supply. Working one zone round the clock, held to what it regrows, takes 1,059 hours for Woodcutting, 949 for Mining and 723 for Herbalism (the pacing table's Sustained column).
- **Exploration nodes** are being changed in a separate session, which could move when zones and their nodes are reached.

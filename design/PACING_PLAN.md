# Pacing plan

Status (2026-12-31): the **levers** and **step 1, gathering**, are built; combat, crafting and Exploration are still at the old pace. The "Now" column below is the pace before any retune. Current hours are in [PACING_TABLE.md](PACING_TABLE.md); rebuild it with `flutter test tool/pacing_table.dart`.

## Targets

Hours from level 1 to 99, gathering the materials included. Gathering is timed in the previous tier's skilling set. Crafting is faster than gathering, as in RuneScape.

| Skill | Now | Target | Average xp change | Tier |
|---|--:|--:|--:|---|
| **Combat** | | | | |
| Attack | 114 | ~455 | ÷4 | Slow |
| Defence | 171 | ~685 | ÷4 | Slow, same rate as Attack |
| Hitpoints | 341 | ~1,140, shared | half of combat xp, up from a third | Alongside |
| **Exploration** | | | | |
| Exploration | 117 | 450 | ÷4.2 | Slow |
| **Gathering** | | | | |
| Woodcutting | 76 | 450 | ÷6 | Slow |
| Mining | 68 | 450 | ÷6.6 | Slow |
| Fishing | 22 | 450 | ÷20 | Slow |
| Herbalism | 18 | 450 | ÷25 | Slow |
| **Crafting** | | | | |
| Blacksmithing | 1,525 | 300 | ×5 | Medium |
| Cooking | 2,208 | 300 | ×7.4 | Medium |
| Leatherworking | 894 | 300 | ×3 | Medium |
| Firemaking | 42 | 300 | ÷7 | Medium |
| Alchemy | 121 | 125 | none | Fast |
| Enchanting | 264 | 125 | ×2 | Fast |
| Jewelcrafting | 123 | 125 | none | Fast |

Exploration's cut is a little more than 450 ÷ 117 because lower zone levels open better-paying nodes sooner. Core skills (Stamina, Speed, Strength, Recovery) have no target.

## Curve

Gathering and crafting skills aim for these hours per stretch of levels. Combat and Exploration take one even cut instead.

| | 1–20 | 20–40 | 40–60 | 60–80 | 80–99 | Total |
|---|--:|--:|--:|--:|--:|--:|
| Slow | 0.8 | 3 | 15 | 77 | 354 | 450 |
| Medium | 0.6 | 2 | 10 | 52 | 236 | 300 |
| Fast | 0.2 | 0.8 | 4 | 21 | 98 | 125 |
| Attack at 0.25 | 2 | 4 | 19 | 84 | 344 | ~455 |

## Levers

One number per skill, all in one table (`xpRates` in `lib/data/xp_tuning.dart`): an **xp rate** that multiplies whatever the skill's actions pay. Base xp on gathering entities, recipes and zones sets how sources compare with each other; the rate sets the pace. Hours to 99 move in exact inverse: double the rate, half the hours. Everything that pays or shows xp reads the same table.

| Skill | Rate multiplies | Rate for its target |
|---|---|--:|
| Attack, Defence | 1 xp per damage | 0.25 each |
| Hitpoints | 1 xp per damage | 0.125 (half of Attack's) |
| Exploration | xp per landed explore | 0.24 |
| Woodcutting | xp per HP of the tree | 1 |
| Mining | xp per HP of the vein | 1 |
| Fishing | xp per fish caught | 1 |
| Herbalism | xp per herb picked | 1 |
| Blacksmithing | recipe xp | 5 |
| Cooking | recipe xp | 7.4 |
| Leatherworking | recipe xp | 3 |
| Firemaking | recipe xp | set after reshaping |
| Enchanting | enchant and disenchant xp | 2 |
| Alchemy, Jewelcrafting | recipe xp | 1 |

`flutter test tool/pacing_table.dart` prints the rate each skill needs for its target. Turning the rates breaks about 25 tests that pin the old xp amounts or expect a level-up within a set time; fix them with each step.

A rate cannot change the shape of the climb. Woodcutting, Mining and Fishing had their base xp reshaped for this; Firemaking still needs it. Exploration's rate also moves when players reach each zone, so zone levels are recalculated whenever it changes much.

## Gathering

The full design, with every value, the build steps and the tests, is in [GATHERING_PLAN.md](GATHERING_PLAN.md). It is built. In short: each tree and vein has its own xp per HP, each fish and herb has its own xp, defence sits above the unlock level so skilling gear matters, and 450 hours is measured in the previous tier's skilling set.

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

## Rules

- Combat pays **0.25 xp per damage** (now 1) for every monster, Attack and Defence alike. No custom xp for starter monsters. Level 2 on Field Rats with a copper dagger takes about 10 minutes of fighting.
- Hitpoints gets half of combat xp.
- Each tree and vein has its own xp per HP, and each fish and herb its own xp. HP does not change, and trees and veins still pay on every hit. Monsters do not get custom values.
- Every herb is the best xp per hour at some level in the previous tier's set; a new one need not be when it unlocks.
- The hardest tree, vein or fish in reach is the best xp per hour for a player in the previous tier's skilling set. With only the tool it takes some levels more.
- Gathering defence sits somewhat above the unlock level, so skilling gear is worth making.
- Better recipes must pay better at high levels (Mithril Greatsword and Cooked Pike are still the best xp at 90).

## Order

1. Gathering: Woodcutting, Mining, Fishing, Herbalism. Built ([GATHERING_PLAN.md](GATHERING_PLAN.md)).
2. Combat: Attack, Defence, Hitpoints.
3. Crafting: Blacksmithing, Cooking, Leatherworking, Firemaking, Enchanting.
4. Exploration, with the zone levels below.

After each step: run that skill's xp tests, rebuild the table, and aim for within 10% of target. One commit per step.

## Zone levels

The 2026-12-27 rule at the new Exploration xp: a zone opens one level below what a player reaches on opening the previous zone's last road. The method lands within 2 levels of today's zones. Recalculate once the final Exploration xp is in.

| Zone | Now | New |
|---|--:|--:|
| Southglen | 1 | 1 |
| Southwood | 11 | 7 |
| Reedwater, Forest Mine, Darkwood, Blackmire | 25 | 17 |
| Mudmouth | 31 | 22 |
| Mistgrave | 33 | 23 |
| Forest Mine Depths | 34 | 24 |
| Saltwind | 35 | 24 |
| Stormgrass, Maplewater Lake | 37 | 26 |
| Yew Grove | 41 | 30 |
| Witchlight | 42 | 30 |
| Copperdust, Ironroot Hills | 59 | 48 |
| Redwall | 60 | 49 |
| Greyspine, Ironroot Mine | 63 | 52 |
| Ashridge | 64 | 53 |
| Frostcrown, Stormcrown | 67 | 56 |
| Moltenspire | 68 | 57 |

**Open: ore nodes.** These levels assume the high-level ore nodes drop with their zones. Stormgrass's last road needs one of its two; at their current 60 and 70 the player spends about 22 hours there, against about 8 if they drop.

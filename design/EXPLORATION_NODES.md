# Exploration nodes

Status: the fishing-style rework was built 2026-12-05. The **caps and progress** revision (agreed 2026-12-20) is designed here but **not built yet**; every rule it changes is marked *(2026-12-20)*. This replaces every earlier version of the doc: discovery fights, surveys, rate upgrades, stocking, weakest-first targeting and the Explorer's Chest are all gone. Numbers are tuning constants on `NodeService` and `ExplorationSystem`.

## 1. Summary

A zone is a set of named **nodes** (Root Cellar, Fieldstone Quarry, North Pasture…). Each node is a **drop table of entities** (`NodeDefinition.rates`, one `NodeRate` per row). Exploring works like fishing: one action is cast at the **selected node**, and it misses or rolls entities off that table. Each roll is a **discovery**. It raises the node's respawn rate for that entity, up to a cap, and stands a minute's worth of the new rate in the zone at once.

The zone's farm pools (`zone.discoveredEntities`) regrow at the sum of every node's current rate for their entity, up to a cap. Exploring is progression: more discoveries mean faster farming, and *(2026-12-20)* a zone's **explored %** opens its roads. *(2026-12-20, later)* The dungeon no longer opens on explored %; it opens with a key dropped by one monster (§6).

## 2. A node

| Stat | Default | Override on `NodeDefinition` |
|---|---|---|
| Defence | none: authored on every node, never below its zone's Exploration level | `defence` (required) |
| HP | the on-level, bare-handed max hit at that defence (`weaponMaxHit(unarmedDamage, d, d)`) | `hp` |
| XP | `round(zone.xpPerExplore × 1.5 / 0.7)` per landed action | `xp` |
| Table | its `rates`: each row's `scale` is both its weight on the table and its base-rate multiplier | — |

- *(2026-12-31)* Nodes have no level requirement. Defence is a node's only level: any node can be explored at any Exploration level, and one far above the player misses more and finds less. The old `unlockLevel`s became the defences.
- **Zone levels (2026-12-27):** each zone opens one level below what a player is estimated to reach on opening the last road of the zone before it, walking only that route with the best compass for their level: Southglen 1, Southwood 11, Reedwater / Forest Mine / Darkwood / Blackmire 25, Mudmouth 31, Mistgrave 33, Forest Mine Depths 34, Saltwind 35, Stormgrass / Maplewater Lake 37, Yew Grove 41, Witchlight 42, Copperdust / Ironroot Hills 59, Redwall 60, Greyspine / Ironroot Mine 63, Ashridge 64, Frostcrown / Stormcrown / Saddlegate 67, Moltenspire 68. Nodes keep their gap above the zone. Nodes authored 10 or more above it (mostly ore) keep their own level, raised to the zone's if below it. No node's defence is below its zone's level.
- A table may name an entity more than once (Fieldstone Quarry's two copper veins). Each row is its own **entry** (`NodeEntry`: entity + ordinal): its own cell on the tile, its own roll chance (`chanceAt`), discoveries and rate (`rateAt`). Every entry for an entity feeds the zone's one farm pool for it, which grows at their sum (`rateOf`).
- Dungeon nodes (`NodeService.isDungeon`, only the dev entrance) are not explored. They are left out of the grid, the zone % and the gates.

## 3. One action

On the selected node N (`NodeService.selectedNode`):

1. Settle the zone's pools at the old rates (`NodeService.settle`).
2. Roll to land with the combat rules: Exploration level against N's defence. The compass sits in the **exploration tool slot** (`equipedTools[EXPLORATION]`); without one, the bare hand.
3. **Discoveries** *(2026-12-20, built; replaces ⌈damage ÷ hp⌉)*: a landed action makes
   `x = (damage ÷ damagePerDiscovery(N)) × (level ÷ defence(N))^0.5`
   discoveries (`NodeService.discoveriesFor`), taken fractionally: ⌊x⌋, plus one more with chance x − ⌊x⌋ (`wholeDiscoveries`; 2.4 → 2, and a 40% chance of 3). A miss is 0.
   - `damagePerDiscovery` = (hp + 1) ÷ 2, the mean on-level bare-handed hit, so an on-level bare-handed landed action still averages one discovery. The out-level term (`outLevelFactor`, `outLevelExponent` = 0.5) is below 1 under the node's level.
   - A landed action can roll 0 discoveries when x < 1. It still pays XP.
   - Offline and batched actions settle at the level the batch starts at; levels gained during it don't raise the bonus.
   - Why: node hp is only 2–5, so the old ceiling moved in coarse whole steps; a copper compass could beat bare hands by 0.2 a cast, and doubling the level gave only ~1.7× discoveries. The fraction makes every damage upgrade count, and the √ out-level term makes higher Exploration feel better.
   - Bare-handed discoveries per action on a defence-34 node: 0.70 on level, 1.26 at 1.5× level, 1.73 at 2×, 2.53 at 3×. A rune compass at 2× level: ~7.8. (Linear out-level scaling, 2.44 / 11.0 at 2×, was rejected as making old zones trivial.)
4. For each discovery, roll an entry off N's table **by its authored weight**, and call `NodeService.discover`:
   - *(2026-12-20)* rolls keep their weights even when an entry is capped: capped entries are **not** removed from the table. Slow rare entries are the reason to level and gear up (user's call).
   - if the entry is under its cap: `discoveries[e] += 1`, and the rate becomes `base × discoveries`.
   - `⌈1 minute × current rate⌉` of `e` is added to the zone pool at once. *(2026-12-20)* The grant **stops at the pool cap** (§4); it no longer pushes past it. A capped entry still grants.
5. If anything landed, pay `xp(N)` once. Several discoveries in one action pay no more. A fully explored node still pays XP.
6. Roll once for a hidden cache (`cacheChancePerAction` = 2%). Its tier is `tierForZoneLevel(defence(N))`, so harder nodes give deeper caches. The cache stands as a tile and opens the chest dialog.

Nothing else pays out: no item drop, no scouting map, no flat zone XP.

**Offline and batched actions** work like `_settleFishing`:
- landed = round(n × hit chance)
- entries = round(landed × mean discoveries per landed action), the mean taken from the formula in step 3
- entries are split across the table by weight (`NodeService.rollEntries`), each applied as in step 4
- one cache roll per action
- XP = landed × xp(N)

## 4. Rates, pools and caps

- **Base rate per discovery** is the entity's full node rate (its regen at 40% uptime for an on-level player, × the row's `scale`) over `discoveriesToFullRate` = 100.
- **Rate cap** *(2026-12-20)*: an entry stops at `discoveriesToFullRate` = 100 discoveries, so its rate stops at the full node rate. Discoveries past the cap are not counted.
- **Undiscovered** means 0 discoveries, so rate 0. On the tile it shows as `???`.
- A zone's rate for an entity is the sum over its nodes (`typeRegenPerMinute`). Pools regrow lazily off `Zone.regenClocks`.
- **Pool cap:** 8 hours of that total rate (`NodeService.capHours`). Regen pauses at the cap, and *(2026-12-20)* discovery grants stop there too.

## 5. Progress *(2026-12-20)*

- **Entry progress** = 0.25 for being uncovered (≥ 1 discovery) + 0.75 × discoveries ÷ cap. Uncovering an entity is a big jump in progress while its rate moves only one discovery's worth.
- **Capped** = discoveries at the cap (progress 1.0).
- **Node progress** = the mean of its entries' progress. **Fully explored** = every entry capped (`NodeService.isCompleted`).
- **Zone %** = the mean progress of every entry on every explorable node, each entry weighted equally (so a node with more entities counts for more).

## 6. Gates *(2026-12-20, built)*

- Zone % for gates is `NodeService.zonePercent`: zone progress as a whole percent, rounded down, so a gate shown as met is met.
- **Roads:** road k of m (cheapest first) opens at zone % ≥ ⌈100 × (k+1)/(m+1)⌉ (`PathDiscoveryService.percentToOpen`): one road at 50%, two at 34% and 67%. The road's Exploration level gate stays. Replaces counting fully explored nodes. The road card shows "42%/50%" on a ten-segment bar, and its dialog reads "42% / 50% of this zone explored".
- ~~**The zone dungeon** opens at zone % ≥ `NodeService.dungeonPercent` = 75.~~ Built, then **superseded** (2026-12-20) by the dungeon key below. Exploration plays no part in opening the dungeon.

### Dungeon key *(2026-12-20, built)*

- Each zone's dungeon opens with a **one-time key**: a named item dropped by **one designated monster** in that zone. That monster is the only way to get the key.
- **No bad-luck protection:** a flat drop chance per kill, with no rise on repeated kills.
- **No exploration fallback:** zone % does not open the dungeon or grant the key.
- Picking up the key opens the dungeon for good. The key then leaves the monster's drop table, so it never drops again.
- The key gets its own line at the top of the offline summary.
- The dungeon tile stays visible. While it is locked, its banner names the monster that drops the key.
- **Why:** the key gives the player a reason to fight in the zone.
- **Code:** `ZoneDefinition.dungeonKey` (`DungeonKey`: holder, 1-in-N, key item) on each zone; found keys are `WorldData.dungeonKeys` (saved as `dungeonKeys`), read through `WorldData.dungeonOpen`. `EncounterSystem._rollDungeonKey` rolls it after a kill of a zone's farm pool, so a dungeon member or another zone's copy of the holder never rolls. A batch rolls once at 1 − (1 − p)^kills. The key item goes in the bag as a keepsake; the offline summary leads with a "Dungeon opened" section.
- **Saves from before keys** (no `dungeonKeys` list) keep every dungeon they could already enter: any run or clear on record, or the zone at the old 75% (`NodeService.legacyDungeonPercent`).
- The explore tab no longer shows a dungeon goal card; the locked banner on the Encounters tab says "Key drops from …".
- All 17 keys use the Goblin Queen Key icon for now.
- **Key holder:** the highest-level monster on the zone's own roster. Dungeon monsters don't count.
- **Tie-break (agreed 2026-12-20):** when several monsters share the top level, the key goes to the one with the highest kill rate once the zone is fully explored, so a slow respawner (Iron Golem 2/h, Stone Golem 2.6/h) never throttles the grind. 8 of the 17 dungeon zones tie.
- **The key is zone-scoped, not monster-scoped.** Several key holders also live in other zones (Fire Elemental in Moltenspire, Ogre in Frostcrown, Giant Scorpion in Redwall). The drop has to check the zone the kill happened in, not hang off the monster's definition.

#### Drop chances *(2026-12-20, built as drafted)*

Method: pick a **target median** in hours of farming the holder in a fully explored zone (1h for the starter zones, then 2h, 3h, 4h by tier). The chance is ln 2 ÷ (target h × kills/h), rounded to a tidy 1/N. Kills/h is the holder's full-explore respawn rate (`baseRateAt` × 100, summed over the zone's nodes). The holder's respawn is the limit, not the player's kill speed.

| Zone | Dungeon | Key holder | Level | Kills/h (fully explored) | Target median | Chance | Median kills | Median h | 90% h | Tied at top level |
|---|---|---|---|---|---|---|---|---|---|---|
| Southglen Meadow | Grainery | Rotwood Scarecrow | 8 | 60.7 | 1h | 1/90 | 62 | 1.0 | 3.4 | — |
| Southwood Forest | Wolf Den | Forest Wolf | 8 | 322 | 1h | 1/475 | 329 | 1.0 | 3.4 | Bear L8, 98/h |
| Reedwater Vale | Reedmaze | Snapping Turtle | 34 | 17 | 2h | 1/50 | 35 | 2.0 | 6.8 | — |
| Mudmouth Delta | Silt Warrens | Crocodile | 55 | 34 | 2h | 1/100 | 69 | 2.0 | 6.8 | — |
| Saltwind Coast | Brinedeep Caves | Sea Serpent | 89 | 53.5 | 2h | 1/150 | 104 | 1.9 | 6.5 | — |
| Darkwood Forest | Spider Den | Zombie | 34 | 40.6 | 2h | 1/120 | 83 | 2.0 | 6.8 | — |
| Blackmire Swamp | Drowned Fen | Moss Golem | 89 | 10.1 | 2h | 1/30 | 21 | 2.1 | 6.8 | — |
| Stormgrass Prairie | Tempest Reach | Sabertooth | 89 | 53.5 | 3h | 1/225 | 156 | 2.9 | 9.7 | Dust Devil 32/h, Centaur 27/h |
| Copperdust Flats | Old Sorrow Mine | Giant Scorpion | 89 | 53.6 | 3h | 1/225 | 156 | 2.9 | 9.7 | Dust Devil 32/h |
| Mistgrave Hollow | Haunted Ruins | Wailing Banshee | 89 | 148.9 | 3h | 1/650 | 451 | 3.0 | 10.1 | Mist Wraith 32/h, Grave Ghoul 19/h |
| Ironroot Hills | Gaunt Tor | Hill Giant | 233 | 9.5 | 3h | 1/40 | 28 | 2.9 | 9.7 | — |
| Redwall Bluffs | Redwall Eyrie | Roc Fledgling | 233 | 15.1 | 3h | 1/65 | 45 | 3.0 | 9.9 | — |
| Greyspine Mountain | Spinehold Caverns | Ogre | 233 | 19 | 4h | 1/110 | 76 | 4.0 | 13.3 | Stone Golem 2.6/h |
| Ashridge Mountains | Ashen Vaults | Fire Elemental | 233 | 46.6 | 4h | 1/275 | 191 | 4.1 | 13.6 | Earth Elemental 4.0/h |
| Frostcrown Peaks | Hoarfrost Hollow | Yeti | 377 | 6.8 | 4h | 1/40 | 28 | 4.1 | 13.5 | — |
| Stormcrown Peaks | Thunderhall | Roc | 377 | 21.5 | 4h | 1/120 | 83 | 3.9 | 12.9 | Wyvern 11/h |
| Moltenspire Peaks | The Caldera | Drake | 377 | 10.8 | 4h | 1/60 | 42 | 3.9 | 12.8 | Iron Golem 2.0/h |

- With a flat chance, the **90th-percentile** wait is 3.3× the median and the **99th** is 6.6×. So the unluckiest 1 in 100 waits ~6.6h in Southglen and ~26h in a 4h-target zone.
- Kills/h scales with the holder's discoveries (a node at 30/100 respawns at 30% of these rates), so a player who hasn't explored much waits longer in real time. The odds per kill are the same.
- The pool fills to 8h of respawn while the player is away, so a longer wait can be banked offline.

## 7. UI

- The exploration screen shows the road goal cards, then a two-column grid of node tiles (`ExploreNodeTile`, lowest defence first), then cache tiles.
- A tile shows its name, its defence ("Def 13"), and a grid of entity cells. An undiscovered cell shows `???`. A thin bar under the tile tracks the running action.
- Entities rolled by the last action flash briefly (`discovery-flash-E`), and several can flash at once.
- The first tap selects a tile. Tapping the selected tile opens the detail sheet (`node_detail_sheet.dart`): defence, HP, XP, hit chance and discoveries per hit, then for each entity its roll chance, discoveries, base and current rate, and how many stand in the zone against the cap.

Changes *(2026-12-20, built)*:
- **Rate text** is per hour, two significant figures, 2–4 characters plus the unit (under 0.1 reads `<0.1/h`): `0.4/h`, `4.2/h`, `42/h`, `420/h`, `4.2k/h` (replaces `0.028/m`-style per-minute labels, `ExploreNodeTile.rate`).
- **Entity cell:** a progress bar for the entry's progress (§5), yellow while filling, green when capped. The rate text keeps its colour.
- **Node tile:** its node % in the header (rounded down), replaced by a green ✓ (`node-complete`) when fully explored. The defence stays beside it.
- **Zone:** the header reads "EXPLORED 42%" over a 20-segment bar, "100% · Complete" at the end (replaces the Places found count); each road goal card reads "Next road at X%" against it.
- **Detail sheet:** shows discoveries as `n / 100`.
- **Selection:** only a node picked before (`zone.pickedTarget`, read through `NodeService.pickedNode`) is selected on entry. With nothing picked, nothing is selected, the Explore dock is hidden, and the grid says "Tap a place to explore". The explore action itself (`selectedNode`) keeps its fallback to the node of lowest defence, so an explore already running, or an older save's, still has a node; the screen can only start one once a node is picked. This applies only to the Explore action; road and cache tiles keep their current tap behaviour.
- **Miss indicator:** a missed action flashes a short "miss" (in the miss blue) rising over the tile.
- **New dot:** the first find of an entity in a zone adds it to `Zone.unseenFinds` (saved). Its Encounters tile wears a green dot, and so does the Encounters tab while any remain. Tapping the tile clears it.

## 8. Saves

- `NodeState` saves `{'discoveries': {KEY: n}}` by entry key: the first entry for an entity is its plain name (`COPPER`), later ones `COPPER#2`, `COPPER#3`. A save from before entries were counted apart loads onto each entity's first entry.
- *(2026-12-20)* Discoveries above the cap are **clamped** to it on load, so rates (and the 8h pool caps) drop back to the full node rate.
- An older save's `surveys` count becomes discoveries, walked round-robin over the node's distinct entities in authored order (5 surveys over 3 entities → 2/2/1). The old `found`, `damage` and `upgrades` keys are ignored.
- Retired node ids fold their discoveries into `NodeId.retiredSuccessor`.
- `Zone.explorersChestClaimed` is no longer read or written.

## 9. Build order *(2026-12-20)*

1. Caps, progress, zone %, clamping on load, and grants stopping at the pool cap. (built)
2. Fractional discoveries with the √ out-level term. (built)
3. Roads on zone %. (built; the dungeon part was replaced by the dungeon key in §6, built 2026-12-20)
4. The UI pieces, each shippable on its own. (built)

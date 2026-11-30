# Zone nodes: how a zone's nodes are authored

Status: **design only, not built.** Started 2026-11-29. This doc is about *content*: which nodes a zone has, what each one feeds, and what it unlocks. For how nodes work (rates, surveys, upgrades, reveal), see EXPLORATION_NODES.md and NODE_REVEAL.md. Numbers marked *(placeholder)* still need tuning.

The first two zones are worked through in §4 and §5. They replace the node lists in `node_id.dart` for `TUTORIAL_FARM` and `SOUTHWOOD_FOREST`.

## 1. Philosophy

**A node is a place, not a spawner.** A Hen House has hens, and rats in the feed. A Thorn Gully has bramblewort, oaks on its lip, and a creek at the bottom. A node feeds the things that would plausibly live there, and it can also hold a fixed thing: a station, a fishing spot or a dungeon door.

**Mapping a zone is the progression.** A fresh zone has almost nothing in it. You get a firepit and a list of rumours. Everything else, including what spawns there, its waters, stations and dungeons, is found. Each find permanently makes the zone richer.

**Low is common, mid is less common, high is uncommon.** A zone's weakest monsters turn up in many nodes at full rate. Its mid monsters turn up in fewer nodes at half rate. Its top monster turns up in a few nodes at a quarter rate. When the map is complete:

- The trash is plentiful.
- The mid monsters keep you busy.
- The top monster is still regen-bound. Surveys, maps and upgrades remain the way to push it further.

**Gathering follows the zone's theme, not its level.** A meadow is thick with herbs and thin on ore. A forest is thick with wood and thin on ore. A quarry zone would be the reverse. Each zone picks a rarity band for each gathering entity, to suit what the place is.

**Few nodes, each worth finding.** A zone should have a handful of nodes and never more than 12, not counting roads. Every node except a road feeds 2–5 entities. Nodes that differ only by name are cut. If two nodes would feed the same mix, merge them or change one of them.

## 2. Rules

### 2.1 Shape of a zone

| Rule | Value |
|---|---|
| Nodes per zone | 6–12, counting dungeon nodes but not roads |
| Roads | One node per road out of the zone, holding only the road (§2.6) |
| Entities a node feeds | 2–5. A dungeon node counts its entrance as one |
| Gathering-led nodes | 2–4: nodes whose headline (§2.2) is a gathering entity |
| Hidden nodes | 0–1. This is the capstone: the zone in miniature, with the most entities |
| First node | Opens at the zone's own Exploration level, and is cheap. It must be findable within the first minute |
| Always standing | The firepit's fire slots only. Every other permanent entity is behind a node (§2.4) |

### 2.2 The headline

Each node's **first rate is its headline**. The headline is the entity the node is drawn as, and the entity its HP is weighed from (`NodeService.weight`).

- On a combat-led node, the headline is the **highest-level** monster it feeds. That way a node that feeds scarecrows costs scarecrow-HP to find, even though most of what it adds is rats.
- On a node that holds a dungeon, the headline is the entrance (dungeon weight).
- **A node opens no earlier than everything it feeds.** Its unlock level is at least the zone's unlock for every entity in its rates. Rats can show up in a scarecrow field, but scarecrows can't show up in the first rat cellar.

### 2.3 Rarity bands

Every entity in a zone gets **one band**, and it uses that band's scale on every node that feeds it. Authors pick the band, not a raw number.

| Band | Scale | Monsters | Zone total when mapped (Σ scale) | What that means at 40% uptime per 1.0 |
|---|---|---|---|---|
| **Common** | 1.0 | The zone's lowest rung | 3–5 | 120–200%. Never the bottleneck once a few nodes are found |
| **Less common** | 0.5 | The middle rung | ~1.5 | ~60%. Busy, but you can outpace it |
| **Uncommon** | 0.25 | The top rung | 0.75–1.0 | 30–40%. Regen-bound even when the map is complete |

Gathering entities take whatever band suits the theme, using the same scales and totals.

**The Σ column is the main authoring check.** It is what the whole zone produces of that entity once every node is found, before upgrades. Each node's §4/§5 table ends with that tally.

### 2.4 Unlocks: stations, waters and dungeons

Fishing spots, crafting stations and dungeon entrances are no longer permanent. Each one sits on exactly **one** node. Finding that node puts it in the zone for good.

- **Fishing spots and stations ride on an ordinary node** that fits them. The pond is on the Millstream Bank, the anvil is at the Fieldstone Quarry, and the tannery is by the Lower Pasture. They don't get a node of their own, so they don't use up a node slot and the place feels lived in.
- **Each dungeon gets its own node.** That node is the entrance plus 1–2 entities that live around it. It keeps dungeon weight and the **DUNGEON FOUND** reveal.
- **The firepit stays permanent.** A fire is the one thing you bring with you.
- **Shops** stay permanent for now. See §6.1.
- **Order:** an unlock should arrive about when the player first needs it. For example, the tannery comes with the first cow node, because cows drop the first hides.

### 2.5 Names and hints

- Names are places you could point at on a farm or in a wood ("Lower Pasture", "Thorn Gully"), not descriptions of a spawn ("Cow Area").
- A hint describes what you notice, not what you'll find: "Hoofprints head down to the low field."
- A node that holds an unlock hints at that too: "A farrier's anvil rings by the cut."

### 2.6 Roads

**Each road out of a zone is its own node.** A road node holds only the road. It feeds no entities and has no unlocks.

- **Finding it opens the road** and puts the zone at the other end on the map, the same as discovered paths do now. There are no more `pendingPaths` rolls or `pathPity`.
- **Its HP is set by the destination,** at `pathWeight` (2.5). A road toward a harder zone is harder to find. The destination's skill gates still apply.
- **Its Exploration level is at least the destination's entry level.** You can't find a road into a zone you can't explore yet.
- **It isn't surveyed.** Once a road is open, there's nothing left to explore there. Its tile becomes the travel button.
- **It counts in the zone's time budget (§9.4) and toward the zone meter (§9.2).** Weigh it at `pathWeight` in the Σweight that budgets are set from. A zone isn't fully mapped until its roads are found.
- **The two directions are one road.** Opening Southglen → Southwood also opens Southwood → Southglen. Only the far end's roads onward still need finding.
- **Towns are unchanged.** Their signpost still reads roads off the player's level, so a road into a town from the wild can also open from the town's side.
- **Ids** follow `<ZONE>_ROAD_TO_<DESTINATION>` and add a `road: ZoneId` field to `NodeDefinition` in place of `rates`.

## 3. Reading the tables

- **Exp** is the node's Exploration unlock level (`unlockLevel`).
- **Feeds** lists the node's rates in authored order, so the first one is the headline. Each entry shows its band scale.
- **Unlocks** lists the permanent entities the node puts in the zone.
- **Id** is the existing `NodeId` where one fits. Ids marked *new* are new enum values. Ids marked *retired* are listed under each zone, and §6.6 covers their saves.

## 4. Southglen Meadow (`TUTORIAL_FARM`, Exploration 1)

**Theme:** a working farm. Herbs are everywhere, there's timber in the hedges and orchard, and a little copper in the field walls.

| Entity | Rung | Band | Zone unlock |
|---|---|---|---|
| Field Rat | L1 | Common 1.0 | 1 |
| Chicken | L3 | Common 1.0 | 2 |
| Cow | L5 | Less common 0.5 | 3 |
| Rotwood Scarecrow | L8 | Uncommon 0.25 | 4 |
| Meadowsweet | herb 1 | Common 1.0 | 2 |
| Tree | wc 1 | Less common 0.5 | 2 |
| Copper Vein | mine 1 | Less common 0.5 | 1 |

| # | Node | Id | Exp | Feeds (headline first) | Unlocks | Hint |
|---|---|---|---|---|---|---|
| 1 | Root Cellar | `SOUTHGLEN_ROOT_CELLAR` | 1 | Rat 1.0, Copper 0.5 | — | Gnawed turnips by the cellar door |
| 2 | Fieldstone Quarry | `SOUTHGLEN_FIELDSTONE_QUARRY` | 1 | Copper 0.5, Rat 1.0 | **Anvil** | Green streaks in the stone; an anvil rings by the cut |
| 3 | Hedgerow | `SOUTHGLEN_HEDGEROW` | 2 | Meadowsweet 1.0, Tree 0.5 | — | A sweet smell along the lane |
| 4 | Millstream Bank | `SOUTHGLEN_MILLSTREAM_BANK` | 2 | Meadowsweet 1.0, Tree 0.5 | **Tranquil Pond** | White flowers by still water |
| 5 | Orchard | `SOUTHGLEN_ORCHARD` | 2 | Tree 0.5, Chicken 1.0 | — | Fallen apples in the grass |
| 6 | Hen House | `SOUTHGLEN_HEN_HOUSE` | 2 | Chicken 1.0, Rat 1.0 | — | Clucking behind the barn |
| 7 | North Pasture | `SOUTHGLEN_NORTH_PASTURE` | 3 | Cow 0.5, Chicken 1.0, Meadowsweet 1.0 | — | A bell on the hill |
| 8 | Lower Pasture | `SOUTHGLEN_LOWER_PASTURE` | 3 | Cow 0.5, Rat 1.0 | **Tannery** | Hides drying on the low fence |
| 9 | Scarecrow Field | `SOUTHGLEN_SCARECROW_FIELD` | 4 | Scarecrow 0.25, Chicken 1.0 | — | Something stands very still in the wheat |
| 10 | Grainery Yard | `SOUTHGLEN_GRAINERY_YARD` *new* | 4 | **Grainery entrance**, Scarecrow 0.25, Rat 1.0 | (dungeon) | The big barn's doors hang open |
| 11 | Hayrick *(hidden)* | `SOUTHGLEN_HAYRICK` | 5 | Scarecrow 0.25, Cow 0.5, Chicken 1.0, Meadowsweet 1.0 | — | — |
| R1 | Southwood Track | `SOUTHGLEN_ROAD_TO_SOUTHWOOD` *new* | 5 | — (road) | **Road → Southwood Forest** | Cart ruts run toward the dark trees |

**Tally when mapped:**

| Entity | Fed by | Σ scale | Band target |
|---|---|---|---|
| Rat | Cellar, Quarry, Hen House, Lower Pasture, Grainery Yard | 5.0 | ✓ common, top end |
| Chicken | Orchard, Hen House, North Pasture, Scarecrow Field, Hayrick | 5.0 | ✓ common, top end |
| Cow | North Pasture, Lower Pasture, Hayrick | 1.5 | ✓ |
| Scarecrow | Scarecrow Field, Grainery Yard, Hayrick | 0.75 | ✓ |
| Meadowsweet | Hedgerow, Millstream, North Pasture, Hayrick | 4.0 | ✓ |
| Tree | Hedgerow, Millstream, Orchard | 1.5 | ✓ |
| Copper | Cellar, Quarry | 1.0 | Slightly under. That's deliberate, see below |

**Notes**

- The first minute plays out as **Root Cellar, then Fieldstone Quarry**. Both open at Exploration 1. Copper arrives with the anvil, so the first bar can be smelted right away.
- **Copper's Σ of 1.0 is low on purpose.** It makes the opening smithing loop a little regen-bound, which teaches surveys and maps. Southwood adds more copper. If playtesting says it's too slow, raise copper's band to common in this zone, not on more nodes.
- The **tannery is on the Lower Pasture**, one of the zone's two cow nodes. Both open at Exploration 3 and cost the same cow HP, since HP is weighed off the headline alone. Weakest-first breaks the tie by catalog order, so put the Lower Pasture first and the tannery arrives with the first hides.
- **The Hayrick is hidden.** It's the meadow in miniature, the one 4-entity node in the zone, and it shows the **SECRET FOUND** reveal.
- **Retired:** `SOUTHGLEN_WINDBREAK_ROW` (merged into the Hedgerow), `SOUTHGLEN_COOP_YARD` (the Hen House), `SOUTHGLEN_GRAIN_LOFT` and `SOUTHGLEN_FEED_SHED` (the Cellar, the Hen House and the Grainery Yard). All four were mixes that another node already covered.
- **Now behind nodes:** Anvil, Tannery, Tranquil Pond, Grainery. **Still permanent:** Firepit, Farmer's Stall (§6.1).

## 5. Southwood Forest (`SOUTHWOOD_FOREST`, Exploration 5)

**Theme:** old woodland. Oak and bramble are everywhere, ore is scarce, there are goblins on the trails, wolves on the ridges and bears in the deep hollows.

| Entity | Rung | Band | Zone unlock |
|---|---|---|---|
| Goblin | L5 | Common 1.0 | 10 |
| Forest Wolf | L8 | Less common 0.5 | 12 |
| Bear | L8 (heavier) | Uncommon 0.25 | 13 |
| Oak Tree | wc 7 | Common 1.0 | 7 |
| Bramblewort | herb 5 | Common 1.0 | **5** (from 6, §6.7) |
| Copper Vein | mine 1 | Uncommon 0.25 | 5 |

Wolf and bear share a rung. The bear is the zone's "high" monster because it is the heavier fight and the rarer spawn. If that reads wrong, swap their bands. The Σ targets still hold either way.

| # | Node | Id | Exp | Feeds (headline first) | Unlocks | Hint |
|---|---|---|---|---|---|---|
| 1 | Bramble Patch | `SOUTHWOOD_BRAMBLE_PATCH` | 5 | Bramblewort 1.0, Copper 0.25 | — | Thorns snag at the path's edge |
| 2 | Thorn Gully | `SOUTHWOOD_THORN_GULLY` | 7 | Bramblewort 1.0, Oak 1.0 | **Creek** | Running water below the briars |
| 3 | Old Oak Stand | `SOUTHWOOD_OLD_OAK_STAND` | 7 | Oak 1.0, Copper 0.25 | — | Roots split a mossy stone |
| 4 | Goblin Trail | `SOUTHWOOD_GOBLIN_TRAIL` | 10 | Goblin 1.0, Oak 1.0 | — | Hacked stumps and small bootprints |
| 5 | Burnt Clearing | `SOUTHWOOD_BURNT_CLEARING` | 10 | Goblin 1.0, Copper 0.25 | — | Smoke where no fire should be |
| 6 | Goblin Camp | `SOUTHWOOD_GOBLIN_CAMP` | 10 | **Goblin Camp entrance**, Goblin 1.0 | (transient dungeon, §6.4) | Crude banners through the trees |
| 7 | Wolf Run | `SOUTHWOOD_WOLF_RUN` | 12 | Wolf 0.5, Goblin 1.0 | — | Tracks, and something dragged |
| 8 | Howling Ridge | `SOUTHWOOD_HOWLING_RIDGE` | 12 | Wolf 0.5, Bramblewort 1.0 | — | Howls carry down from the ridge |
| 9 | Wolf Den | `SOUTHWOOD_WOLF_DEN` *new* | 13 | **Wolf Den entrance**, Wolf 0.5, Bear 0.25 | (dungeon) | Bones at the mouth of a cave |
| 10 | Bear Hollow | `SOUTHWOOD_BEAR_HOLLOW` | 13 | Bear 0.25, Oak 1.0 | — | Claw marks high on the bark |
| 11 | Berry Thicket *(hidden)* | `SOUTHWOOD_BERRY_THICKET` | 13 | Bear 0.25, Bramblewort 1.0, Goblin 1.0 | — | — |
| R1 | Haven Road | `SOUTHWOOD_ROAD_TO_SOUTH_HAVEN` *new* | 6 | — (road) | **Road → South Haven** | Chimney smoke beyond the eastern trees |
| R2 | River Path | `SOUTHWOOD_ROAD_TO_REEDWATER` *new* | 11 | — (road) | **Road → Reedwater Vale** | The ground turns soft to the south-west |

**Tally when mapped:**

| Entity | Fed by | Σ scale | Band target |
|---|---|---|---|
| Goblin | Trail, Clearing, Camp, Wolf Run, Thicket | 5.0 | ✓ common, top end |
| Wolf | Wolf Run, Ridge, Wolf Den | 1.5 | ✓ |
| Bear | Wolf Den, Hollow, Thicket | 0.75 | ✓ |
| Oak | Gully, Oak Stand, Goblin Trail, Hollow | 4.0 | ✓ |
| Bramblewort | Patch, Gully, Ridge, Thicket | 4.0 | ✓ |
| Copper | Patch, Oak Stand, Clearing | 0.75 | ✓ uncommon (forest theme) |

**Notes**

- **Arrival:** the zone opens at Exploration 5, and so does the Bramble Patch, so there is always a cheap first find. Exploration levels 5–9 are gathering only: bramble, then oak and the creek at 7. Goblins open at 10. That keeps the old curve, where the wood comes first and the camp-fighting comes second.
- **The creek is on the Thorn Gully at 7**, which is the creek's own Fishing level.
- **The Wolf Den node opens at 13**, after both wolf-and-goblin nodes. By the time you find the den, you have already farmed wolves.
- **Retired:** `SOUTHWOOD_MOSSY_OUTCROP`. Copper now rides on three nodes at the uncommon band. The outcrop was a lone copper node at Exploration 1 in a level-5 zone.
- **Now behind nodes:** Creek, Wolf Den, Goblin Camp. **Still permanent:** Firepit. The zone has no stations. That is deliberate: Southwood is somewhere you go out to, not somewhere you live.

## 6. Suggestions and open questions

### 6.1 Shops stay permanent *(recommend)*

The Farmer's Stall sells the stone axe, stone pickaxe and fishing rod, and hands out free cooked chicken. Putting it behind a node would stack two gates on the tutorial: you would have to find the shop before you could buy the tool before you could gather. Shops aren't stations, so this doc keeps them permanent.

**Alternative:** put the stall on the Hen House at Exploration 1 ("eggs for sale at the door"), and move the Hen House to 1 with Rat as its headline.

### 6.2 Separate `unlocks` from `rates` *(needed for §2.4)*

Right now a dungeon entrance is a rate on its node, and `NodeService.isDungeon` makes the whole node rateless. Instead, add `NodeDefinition.unlocks: List<EntityId>`:

- When the node is found, its unlocks join the zone's standing entities. Its rates feed the zone as usual. A dungeon node can then also feed the wolves around its door.
- `ZoneDefinition.permanentEntities` shrinks to the firepit (plus shops, §6.1). Everything else is derived from the found nodes' `unlocks`.
- **Weight:** the max of the headline's weight and each unlock's weight. A dungeon unlock counts as `dungeonWeight`, and a station or water counts as +0.5 *(placeholder)*.
- **Reveal:** a new significance between "another node" and "dungeon". The ribbon reads **NEW STATION** or **NEW WATERS**, and the payoff row names the station.

### 6.3 Weight survey drops by rate, not evenly

A survey takes one drop from a fed entity, picked evenly. That means a node feeding Scarecrow at 0.25 and Chicken at 1.0 gives scarecrow loot on half of its surveys. It would make surveys the best source of scarecrow loot, which undercuts "uncommon high". Pick the drop **weighted by the node's rates** instead, so survey loot follows the same bands as the spawns do. §7 builds on this.

The other option is to keep the even pick on purpose, as "surveying a high node is how you hunt its rare drops". If so, write that down as intended.

### 6.4 Transient dungeons re-arm from surveys

The Goblin Camp is consumed when it's cleared. As a node, it stays found, but its entrance is used up. To bring it back, each survey of the Goblin Camp node has a **1-in-20** chance *(placeholder)* to raise a fresh camp. The node keeps feeding goblins in between. This replaces the old 0.01-weight discovery roll and gives the camp node a reason to be surveyed.

### 6.5 Make the rules catalog tests

Each rule in §2 can be checked against the catalog, so each becomes a case in `test/catalog_integrity_test.dart`:

- A zone has 6–12 nodes, not counting roads.
- Every node except a road feeds 2–5 entities.
- Every travel-graph edge out of a wild zone has exactly one road node, at or above the destination's entry level.
- No node opens before the zone unlock of any entity it feeds.
- A zone's lowest node unlock equals its Exploration level.
- Every non-firepit permanent entity (stations, waters, dungeons) is unlocked by exactly one node, and the firepit by none.
- A zone has at most one hidden node.
- Each entity's Σ scale falls within its band's range. This only works once bands are named (§6.8).

### 6.6 Retiring node ids without losing saves

Removing an enum value drops its found flag on load. Per the no-renames rule, keep each retired id with a `replacedBy: NodeId` field and no rates. On load, a found retired node marks its replacement found (without a second discovery grant), and it never shows up in the zone. Retired ids stay in the enum for good.

### 6.7 Bramblewort opens at 5 in Southwood

The zone's entry is Exploration 5, but its herb was gated at 6, so a player arriving at 5 had nothing to find. Bramblewort's Herbalism requirement is already 5.

### 6.8 Named bands instead of raw scales

Make `NodeRate(entity, band: Band.UNCOMMON)` the authored form, with the scales on `NodeService` like its other placeholders. That lets one tuning pass move every uncommon in the game. It also lets the §6.5 Σ test read the band.

### 6.9 The legacy `discoverableEntities` table

The legacy `discoverableEntities` table can lose its weights now that nodes are authoritative. All it still does is list which entities a zone may hold (`definedEntityIds`) and give each one its zone unlock (§2.2). The weights and counts aren't read by node exploring any more. Either cut them, or derive both lists from the zone's nodes.

### 6.10 Open

- Should Scarecrow Field and Grainery Yard both open at 4? They could stagger: the field at 4, the yard at 5 with the Hayrick at 6, so the dungeon arrives after the first scarecrow kills.
- Wolf or bear as Southwood's uncommon (§5)?
- Is common Σ 5.0 too generous for rats and goblins? It's harmless for trash, but it waters down survey drops if §6.3 is not taken.

## 7. Surveys

This section replaces the survey rewards in EXPLORATION_NODES.md ("Surveys replace stocking"). The rest of how surveys work stays: a found node can be surveyed again and again, at its own fixed HP.

### 7.1 Principle: the player makes the zone stronger

Surveying should feel like investment. Under the current build, that investment happens on its own: one survey in eight quietly upgrades a rate, offline included, and the player only finds out by reading a stat line.

The new rule is that **surveys earn upgrades, and the player spends them.** An upgrade drops as an item. Using it is the button that makes the zone stronger, and it's the player's choice where it goes.

### 7.2 What a survey pays

Each survey defeat pays:

| Reward | Rule | Change from today |
|---|---|---|
| Exploration XP | The find lump × the node's weight | Unchanged |
| **Zone materials** | See §7.3 | Replaces "one drop from a random fed entity's main table" |
| **Survey stakes** (the upgrade item) | 1 in 8 *(placeholder)*. The rarity roll is in §7.4 | Replaces the automatic rate upgrade |
| Hidden cache | 2%, tier from the node's level | Unchanged |
| Scouting map | 5%, common, this zone | Unchanged |
| Goblin Camp re-arm | 1 in 20, Goblin Camp node only (§6.4) | New |

### 7.3 Zone materials, paced by regen

A survey pays out the **crafting materials** of the entities the node feeds: hides, feathers, bones, logs, herbs and ore. It never pays equipment, coins or food.

**How much** follows the node's **base** regen. It works like a share of what the node would respawn, before any stakes, while you survey it:

```
rolls per survey = surveySeconds × Σ(node's base rates, per second) × surveyYield
```

- **Base rates only** *(decided 2026-11-29)*. A base rate is the node's derived rate × its band scale. Stakes never change survey loot. Since stakes are unlimited (§7.6), reading the upgraded rate would make every stake a material multiplier as well, and survey income would have no ceiling.
- **`surveyYield`** is 0.5 *(placeholder)*. Surveying should pay about half as many materials as fighting or gathering what respawns. It's a side income, not a replacement for farming.
- **Whole rolls** are paid out each time. The fraction left over carries to the next survey, so nothing is lost to rounding.
- **Which entity each roll uses** is picked weighted by the node's base rates (§6.3). An uncommon headline stays uncommon in the loot, however heavily it's staked.
- **Each roll** pays one material from that entity's own drop table, with equipment filtered out.

A harder node takes longer to survey, so it pays more rolls per survey. That keeps every node's loot per hour flat at the same share of its base regen.

### 7.4 Survey stakes: the upgrade item

**What it is.** A new item: **Survey Stakes**. You drive them in to claim more of a place. There is one item id per zone per rarity, following the scouting map pattern (`SCOUTING_MAP_<ZONE>`), for example `SURVEY_STAKES_TUTORIAL_FARM` and its rarity variants. "Stakes" keeps the name clear of maps and caches.

**Using one.** Tap Use and pick an **entity in that zone** ("Scarecrow"). Its zone rate goes up by the stake's bonus, applied to the entity's base Σ. You can use a stake from the zone screen, the node screen or the bag. The zone doesn't have to be the one you're currently in.

**Bonus by rarity** (unchanged from today):

| Rarity | Bonus |
|---|---|
| Common | +2% |
| Uncommon | +5% |
| Rare | +10% |
| Epic | +25% |
| Legendary | +50% |

**Rarity odds come from the node, not the zone.** Today the odds are a flat 60/25/10/4/1. That's fine as the base on the zone's lowest node. Each step of node weight above 1 then moves about 5 points from common to the rarer tiers *(placeholder)*. Surveying the Hayrick drops better stakes than surveying the Root Cellar.

That matters because stakes can be used on any entity in the zone. Without it, the cheapest node would be the best place to farm upgrades for everything.

**Offline.** Stakes earned offline wait in the bag. The offline summary lists them, and returning to the game means a handful of upgrades to spend. That turns coming back into a moment of choice.

### 7.5 Scope: where a stake can be used

| | **Node-bound** (the node that dropped it) | **Zone-wide** *(lean)* | **World-wide** |
|---|---|---|---|
| Choice | None: it's the same as the auto-upgrade, plus a tap | Pick any entity in the zone | Pick any entity anywhere |
| Pros | Simple. Can't be gamed. No targeting UI | Real intent: surveying mid nodes can buy top-monster upgrades. A stockpile is a plan. Fits "the zone gets stronger", since the stakes are the zone's own | Never wasted. One currency for everything |
| Cons | Not much of a decision. Lots of item ids or per-node state | The cheapest node can fund everything. Fixed by the node-weighted odds in §7.4. Needs an entity picker | Easy zones fund hard ones. Southglen rats would pay for late-game upgrades. Erases zone identity. Breaks "uncommon high" everywhere |
| Inventory | Worst: one stack per node × rarity | One stack per zone × rarity | One stack per rarity |

**Recommendation: zone-wide, targeting an entity rather than a node.**

- Rates already add up per entity across a zone's nodes, and that total is the number the player feels.
- Upgrading "Scarecrow in Southglen" says what the player actually wants. "Scarecrow Field's scarecrow rate" says the same thing in a more roundabout way.
- That needs one change to `NodeState.upgrades`: upgrades are stored per zone × entity, not per node × rate.

### 7.6 Limits: none *(decided 2026-11-29)*

Stakes stack **without limit**, with no cap and no diminishing returns. Each one adds its bonus to the entity's base Σ, however many came before.

**Why that's safe:**

- **Kill rate is the ceiling.** Once an entity respawns faster than you can kill or gather it, more rate does nothing. That holds live and offline, since offline yield is `min(kill rate, regen) × time`. Stakes past that point are banked against a future kill rate. As you level and gear up, they start to matter again, so a staked zone keeps up as you outlevel it.
- **Survey loot can't grow without limit.** It reads base rates (§7.3), so stakes can't turn surveys into a material engine. Stakes come from survey *defeats*, not rolls, so there's no loop where stakes earn more stakes.

**What it costs:** a player can pour every stake into the uncommon top monster and make it spawn like a common. That's allowed. It's what stakes are for, and it costs a lot of stakes. Watch for it in playtesting. If it flattens the bands too fast, the fix is a per-band stake multiplier (for example ×0.5 on uncommon entities), not a cap.

**What reads the upgraded rate** *(decided 2026-11-29)*:

- **Scouting maps** add their duration × the zone's **upgraded** rate at once. Staking an entity makes every map of that zone bigger, which makes maps a second payoff for staking. Maps are limited by their own drop rates (5% common per survey; rarer ones only from the zone's hidden cache), so this stays bounded.
- **The 24h pool cap** is 24 hours of the upgraded rate, so the bank you come back to grows with what you've built.
- **The discovery grant** is unaffected in practice, because stakes can only target entities the zone already has.

Survey loot (§7.3) is the only reward that reads base rates.

**UI:** show the entity's total bonus, and show whether it's past the player's current kill rate ("Scarecrow +140% · regen outpaces you"). A player can then see that a stake would be banked rather than felt, and spend it elsewhere if they want.

### 7.7 Optional: combining stakes

You could combine five stakes of one rarity into one of the next rarity, either at the zone's anvil or from the bag. A pile of common stakes from easy nodes would then still slowly turn into something useful. Without it, commons are only worth +2% each, and players may stop bothering with them. Leave it out of v1 unless playtesting shows commons piling up unused.

### 7.8 Open

- What is `surveyYield`? 0.5 is a starting point. The test is that surveying a node for an hour should pay noticeably less in materials than farming its spawns for an hour.
- Should a stake show what it would do before it's used ("Scarecrow 0.19 → 0.20 /min")? *Lean: yes. The number going up is the whole point of pressing the button.*
- Should upgrades already rolled under the current build carry over? They'd carry with no cap, like stakes. The proposal is to convert each saved per-node upgrade into an upgrade on that rate's entity in the zone.

## 8. Unlocks by level

The level is the Exploration level at which each node can be explored for. **Bold** marks what a find adds to the zone besides spawns: a station, water or dungeon. *First:* marks the first node in its zone to feed an entity.

| Exp | Southglen Meadow | Southwood Forest |
|---|---|---|
| 1 | Root Cellar (*first:* Rat, Copper) · Fieldstone Quarry → **Anvil** | — |
| 2 | Hedgerow (*first:* Meadowsweet, Tree) · Millstream Bank → **Tranquil Pond** · Orchard (*first:* Chicken) · Hen House | — |
| 3 | North Pasture (*first:* Cow) · Lower Pasture → **Tannery** | — |
| 4 | Scarecrow Field (*first:* Scarecrow) · Grainery Yard → **Grainery** (dungeon) | — |
| 5 | Hayrick *(hidden)* · Southwood Track → **Road to Southwood** | *Zone opens.* Bramble Patch (*first:* Bramblewort, Copper) |
| 6 | — | Haven Road → **Road to South Haven** |
| 7 | — | Thorn Gully (*first:* Oak) → **Creek** · Old Oak Stand |
| 10 | — | Goblin Trail (*first:* Goblin) · Burnt Clearing · Goblin Camp → **Goblin Camp** (transient dungeon) |
| 11 | — | River Path → **Road to Reedwater** |
| 12 | — | Wolf Run (*first:* Wolf) · Howling Ridge |
| 13 | — | Wolf Den → **Wolf Den** (dungeon) (*first:* Bear) · Bear Hollow · Berry Thicket *(hidden)* |

**What the table shows**

- **Southglen is mapped by Exploration 5, the level Southwood opens.** The handoff is clean: you finish one zone just as the next opens. That's the pattern every pair of neighbouring zones should follow.
- **Roads fill two of Southwood's gaps.** The Haven Road takes 6 and the River Path takes 11. The River Path opens a level after Reedwater's entry (Exploration 10), so you reach Reedwater with a little Southwood still left to map.
- **Southwood still has nothing new at 8–9.** You can survey the nodes you already have during that stretch, which §7 makes worth doing. Alternatively, move the Old Oak Stand to 8.
- **Within a zone, first finds follow the bands.** The common entities open first, then the less common, then the uncommon, and each zone's dungeon arrives with or after its uncommon monster.

## 9. Progress

This section covers what one explore action feels like, and how progress builds up from a single action, to an area, to a zone, to the skill. "Area" means a node.

**Decided 2026-11-29:**
- **The action is a fill bar (option D below).** Loot comes only when a node is defeated: when a find or a survey completes. Individual explores pay nothing.
- **The loop stays as it is.** Finding a node and surveying a found node remain two separate steps (EXPLORATION_NODES.md, and §7 here). The merged loop, where each explore raises one spawn's rate, was considered and not taken.

### 9.1 What one action feels like

| | **A. Chip** (combat) | **B. Roll** (fishing) | **C. Trail** (ramping chance) | **D. Fill** *(decided)* |
|---|---|---|---|---|
| How it works | Each explore deals damage to the area's HP, using hit chance and max hit. The area is found at 0 | Each explore has an X% chance to complete the area. There's no meter | Each explore has a chance to complete. Every miss raises it ("the trail warms"), and a find resets it | Each explore adds **progress** to a bar that **fills**: the same hit/max-hit maths as A, drawn upward. Loot only on completion |
| Feel | A fight. Steady. A bar draining down | A slot machine. Streaky. Every cast could be the one | Suspense with a guaranteed end. Cold, warm, hot | Steady building toward a payout |
| Predictable | Fully: "40 explores left" | No. Long dry streaks happen | A hard ceiling, but the exact moment is hidden | Fully |
| Shows as | An HP bar going down (the awkward part) | Nothing, or a chance % | A warmth meter that flickers and resets | A "Mapped 63%" bar filling |
| Offline | Clean closed form | Clean expected value | Clean expected value, with pity | Clean closed form |
| Rare unlock risk | None | High. A 1% area can take 400 explores or 40 | Bounded by pity | None |
| Reuses | `swingAt`, defence and hit chance as built | Fishing's hit-is-catch roll | New | `swingAt` as built |
| Main cost | Feels like combat, not discovery | Unlocks become luck. Bad at gating progression | Harder to read. Another new mechanic | Nothing happens between completions except the bar moving |

**Decided: D.**

- **Progress has to be reliable.** Unlocks gate stations, dungeons and Exploration levels, and the time budgets in §9.4 only hold if the explore count is predictable. B leaves that to luck.
- **Randomness belongs to the rewards, not the progress.** Fishing already plays as the "every action is a gamble" skill. Exploring should be the skill where you watch something get built, and get paid when it's done.
- **Keep the stats underneath.** It's the same maths as A, so Defence still matters, the compass still matters, and offline still works. A missed swing adds nothing to the bar.
- **Loot only on defeat.** A find pays what it pays today: the reveal, the xp lump and the discovery grant. A survey pays §7.2 when it completes. No explore pays loot on its own.
- **Surveys fill too.** A survey is the same bar, filling to "Survey complete". It pays out (§7.2), and the bar starts again.

C is worth keeping in mind as a skin for **hidden areas only**: "Something's here... warmer... warmer." That gives secrets their own feel without changing how normal areas work.

### 9.2 Units

| Unit | What it is | Built from |
|---|---|---|
| **Progress per explore** | One explore's progress (the old damage) | Exploration level and compass against the area's defence, as `swingAt` does now |
| **Area progress** | Progress needed to complete an area (the old HP) | `exploresPerDiscovery × weight × on-level progress per explore`. On-level, a weight-1 area takes 20 explores, about 1 minute |
| **Zone mapped %** | Total progress across all areas ÷ the zone's total | Every area of the zone, hidden ones and roads included. Hidden areas count, but don't say where they are |
| **Exploration xp** | Skill xp | §9.3 |

**What fills, and where:**

- **The action bar.** It fills each action, the same as every other skill.
- **The area bar.** It fills with each explore that lands and shows "+N" floaters.
- **The zone meter.** It sits on the zone screen and the zone mode of the explore screen.

Nothing on the explore screen counts down.

### 9.3 Exploration xp

**The rule:** mapping a zone on-level pays about the xp from its entry level to the next zone's entry level. Mapping should carry a player into the next zone's opening level and not much further.

- **Per explore: 60% of the band.** This is spread evenly over the zone's explores on-level: `xpPerExplore = 0.6 × bandXp ÷ explores to map`.
- **On completing an area: 40% of the band.** It's split across the zone's areas by weight: `0.4 × bandXp × weight ÷ Σweight`. A scarecrow area pays about 3–4× a rat area.
- **After the zone is mapped:** surveys keep paying `xpPerExplore` per explore, plus a lump of 10 explores' worth on each survey completion. A mapped zone trains at about 65% of what mapping it paid per hour. You can always train there, but mapping a new zone is faster.
- **Outlevelled:** progress per explore grows with level, so explores per area fall, and xp per hour falls with them. That's natural pressure to move on, with no hard cutoff.

**Worked numbers** (on the standard xp curve):

| Zone | Band | Band xp | Target time | Explores (3s) | xp/explore | Today |
|---|---|---|---|---|---|---|
| Southglen | Exp 1 → 5 | 388 | 12 min | ~240 | **~1.0** | 3 |
| Southwood | Exp 5 → 13 | 1,445 | 40 min | ~800 | **~1.1** | 5 |

Today's values are about 3–4× too high. They level you through Southglen into the 10s before Southwood even opens. The table also shows that **xpPerExplore stays roughly flat across early zones**, while the explore count grows with each zone's time budget.

### 9.4 Time to map a zone

On-level, bare-handed or with an on-tier compass, before any surveying:

| Stage | Zones | Target | Feel |
|---|---|---|---|
| Starter | Southglen | 10–15 min | One sitting |
| Early | Southwood, Reedwater | 30–60 min | An evening |
| Mid | Mudmouth → Darkwood | 1–3 h | A couple of sessions, or one idle stretch |
| Late | 55+ | 4–8 h | Overnight is fine here, and only here |

- **The total is set first, and areas are derived from it.** Each zone sets its target time, and `exploresPerDiscovery` is worked out per zone from that target and the zone's Σweight. It's no longer a global 20. A zone with more or heavier areas doesn't get longer to map. Each of its areas just takes a bit less.
- **The first area stays fixed at ~1 minute** in every zone, so the first find always comes quickly.
- **A catalog test** checks that each zone's on-level mapping time falls inside its stage's range.

### 9.5 Open

- Should hidden areas use the C trail skin?

## 10. Gaps and open decisions *(2026-11-29)*

These are things the doc doesn't settle yet, most important first. Each one needs an answer before the part it touches is built.

### 10.1 Would break something

1. **Roads** *(addressed 2026-11-29)*. Each road is now its own node (§2.6), listed in §4, §5 and §8. Roads count in the zone's time budget (§9.4) and toward its zone meter (§9.2).

   Southwood can only be reached by finding Southglen's road, or from South Haven's signpost.
2. **Old saves would lose stations.** The Anvil, Tannery, Tranquil Pond, Grainery, Creek and Wolf Den are permanent today. Under §2.4 they disappear until their node is found. That needs a load rule, for example: in any zone the save has already explored, nodes that hold an unlock load as found, without a discovery grant. This goes through `create()`, like the rest of the save loading.
3. **§9 contradicts itself.** §9.2 says a weight-1 area takes 20 explores. §9.4 says `exploresPerDiscovery` is derived per zone, which comes to about 12 in Southglen (~240 explores over Σweight ~20). §9.2 should defer to §9.4. §9.3's claim that outlevelling lowers xp per hour is also wrong: xp is paid per explore and explores take fixed time, so outlevelling doesn't change it. That one is left for now.
4. **The time budget hasn't been checked against the proposals.** §4 and §5 don't give each node's weight, explores or minutes, so nothing shows that Southglen maps in 10–15 minutes or Southwood in 30–60. Add per-node estimates and a zone total to each table.
5. **The baseline isn't defined.** §9.4 says "bare-handed or with an on-tier compass", but compasses exist (`COPPER_COMPASS`, `IRON_COMPASS`), and the two give very different times. Pick one baseline. The lean is the compass a player at that zone's level would have, with bare-handed as the floor only for the starter zone.

### 10.2 Not specified yet

6. **Using a stake:** the entity picker, where it opens from (zone screen, node screen, bag), the before → after preview, and how stakes appear in the offline summary.
7. **Before a station is found.** Does a node's rumour or tile say it holds an anvil, pond or dungeon? §2.5 gives it a hint line, but the tile doesn't show it.
8. **The first five minutes in Southglen.** At first the player has a firepit, the Farmer's Stall and a list of rumours. Write out the first explore, the first find (Root Cellar), the first station (Anvil at the Quarry) and the first fish (Pond at the Millstream), with times.
9. **Stake rarity from node weight.** §7.4 says each step of weight moves "about 5 points" from common to the rarer tiers. It needs an exact rule, an upper limit, and the odds for the heaviest node in each zone.
10. **Stake item ids and art.** Five rarities per zone, following `SCOUTING_MAP_<ZONE>`, plus icons.
11. **Survey length follows discovery HP.** Survey HP equals discovery HP, so deriving `exploresPerDiscovery` per zone (§9.4) also changes how long a survey takes. That changes how often stakes drop, how much material arrives per hour, and survey xp. Check those knock-ons together.
12. **Tests for §7 and §9.** §6.5 only lists catalog checks. Also needed, as tests:
    - stakes raise the chosen entity's zone rate;
    - survey materials read base rates;
    - maps and the pool cap read the upgraded rate;
    - a find adds its node's unlocks;
    - the xp rule lands on the next zone's entry level;
    - offline exploring stays the same as live.

### 10.3 Scope

13. **The other zones.** Only Southglen and Southwood follow these rules. Reedwater, Mudmouth, Saltwind and Darkwood still have old-style nodes, one entity each with no unlocks. They need a rollout order, and a note on how towns (permanent, unchanged) and mine zones fit.
14. **Superseded text in EXPLORATION_NODES.md.** Most of it is now overridden by this doc or by its own revision notes. Add a short "what's current" index at the top of this doc, pointing to the sections that still hold.

### 10.4 Decisions still open

| Decision | Where | Lean |
|---|---|---|
| Do shops stay permanent? | §6.1 | Yes |
| Wolf or bear as Southwood's uncommon? | §5, §6.10 | Bear |
| Do Scarecrow Field and Grainery Yard both open at 4, or stagger? | §6.10 | Stagger: 4, 5, then the Hayrick at 6 |
| How to fill Southwood's empty levels (8–9) | §8 | Move the Old Oak Stand to 8 |
| How much a survey pays in materials (`surveyYield`) | §7.3, §7.8 | 0.5 |
| Can stakes be combined into the next rarity? | §7.7 | Not in v1 |
| Should a stake show a preview before it's used? | §7.8 | Yes |
| Do hidden areas use the "warmer… warmer" trail? | §9.1, §9.5 | Open |
| Does outlevelling reduce xp? | §9.3 | Left for now |
| Do upgrades from the current build carry over? | §7.8 | Yes, converted to zone × entity |

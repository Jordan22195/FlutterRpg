# Exploration nodes

Status: design, not built. Brainstormed 2026-11-27. Numbers marked *(placeholder)* show the shape of the system and still need tuning.

> **Revised 2026-11-27 (after the first build).** Nodes have no rarity tiers (§5). A target is picked by entering its explore encounter, which runs on the standard gathering screen; once that node is found, exploring stays on it and stocks it past its cap (2026-11-28); only a found road or dungeon entrance falls back on the whole zone, weakest first. The zone screen's Explore button explores the zone as a whole. There is no target picker and no defeat toast. At zero a fight waits on regen like gathering does: the player's action interval stands still, nothing swings, and the fight picks up when one grows back (2026-11-28). The zone view has no explore banner. Sections below that mention tiers or upgrades are superseded.
>
> **Node tiles (2026-11-27, later).** Node tiles are exploration's only. Every tile opens its node's explore encounter. A rumour's encounter finds it. A found node's encounter shows its stats (stock, cap, regen) and its Explore button **stocks that node**: every `damagePerStock` of damage adds one past the regen cap. This replaces "you can't explore toward one entity" (§8). The pick holds until something else is picked, live and offline. Fights and gathering run only from the entity's Farm card.

> **Nodes are rates (2026-11-28, later).** A node holds no entities. It is a set of regen rates (`NodeDefinition.rates`, one `NodeRate` per entity), and it can feed several entities. Finding a node adds its rates to the zone's. Each farm pool grows at the zone's **total** rate for its entity, the sum over every found node that feeds it, lazily off a per-entity clock (`Zone.regenClocks`). A pool's cap is **24 hours of that rate** (`NodeService.capHours`). A find stands **an hour of the node's own rate** for each entity it feeds, at once (`NodeService.discoveryGrant`, 2026-11-29); the pool grows on from there. Exploring a found node adds one of a **random entity it feeds** (picked evenly) every `damagePerStock`. Stocking the whole zone lands on its pools weighted by their rates. Both stock past the cap, and regen pauses above it. A node's discovery HP is weighed off its first entity, the one it is drawn as. Southglen Meadow's nodes each feed a mix: their namesake at the full rate, and the others at half. Per-node stock, per-node caps and the "filled to its cap" fill (§3, §4, §8) are superseded.

> **Surveys replace stocking (2026-11-28, latest).** Stocking is gone. Exploring a found node **surveys** it: a repeatable fight at the node's own fixed HP (`surveyHp` = its discovery HP, never growing), so easy nodes stay grindable.
>
> - **Rewards per survey defeat:**
>   - Exploration XP: the find lump × the node's weight, so harder nodes pay more per defeat.
>   - One drop from the main table of a random entity the node feeds. Equipment is left out for now.
>   - A 2% chance at a hidden cache. Its tier follows the **node's** level (`tierForZoneLevel(nodeLevel)`), so harder nodes drop deeper caches. Caches no longer come from hits.
>   - A 5% chance at a common scouting map of the zone.
>   - A 1-in-8 chance to **upgrade** one of the node's rates, picked evenly.
> - **Upgrade rarity odds:** common 60, uncommon 25, rare 10, epic 4, legendary 1. They add +2%, +5%, +10%, +25% or +50% of the rate's base.
> - **Upgrades stack** with no diminishing returns (`NodeState.upgrades`). Each rate shows the rarity of the best upgrade it has rolled.
> - **Targeting:** the zone's Explore takes undiscovered nodes and roads first, weakest first. Once none are left, it surveys the found node it finishes fastest. A picked found node is surveyed for as long as the pick holds.
> - **Scouting maps add entities again.** Using one grows every pool a found node feeds by the map's duration of the zone's rate, at once and past the cap.
>
> All of these numbers are placeholders, set as constants on `NodeService` and `ExplorationSystem`.
>
> **Built 2026-11-30: the progress bar replaces rate upgrades.** Surveys no longer roll upgrades. The switch is `NodeService.rateUpgradesEnabled`, which is off, and while it is off any upgrades already saved don't count toward a rate. Instead, each found node has a progress bar. Each survey fills 1/`surveysToFill` of it (10 surveys, reusing the saved `NodeState.surveys` count), and a full bar doubles every rate the node feeds (`filledRateMultiplier`). It doubles once only. The bar shows on the node's card and on its explore screen.

> **Built 2026-11-30: the Explorer's Chest.** A one-time chest in every wild zone. It is ready once every node there is found and, except dungeon entrances, has a full progress bar (`NodeService.isFullyExplored`). It shows as a locked tile among the zone's caches, labelled "n/N nodes fully explored", and once it is opened it is gone for good (`Zone.explorersChestClaimed`, saved). It pays a big haul: the zone's cache lining, at ×5 the picks of its cache (`explorersChestLiningMultiplier`) and ×3 the stack sizes (`explorersChestStackMultiplier`). It also pays one certain Explorer's set piece a tier above the zone's caches, capped at Master (`explorersChestTier`). This makes it the Explorer's set's second source, next to caches. The loot is in `lib/catalogs/hidden_cache_loot.dart`.

> **Built 2026-12-01: roads open off node finds, not fights.** A wild zone's road is no longer an explore target with HP, and `pathHp`, `pathWeight` and `PathTargetTile` are gone. Each road not yet found is a tile under Roads on the Exploration tab. It opens once enough of the zone's nodes are found and the player's Exploration reaches its discovery level. The roads out are spread evenly over the zone's nodes, cheapest first: road k of m wants ⌈total × (k+1)/(m+1)⌉ nodes found, and never fewer than 1 (`PathDiscoveryService.nodesToOpen`). For example, three roads out of a six-node zone open at 2, 3 and 5 nodes. Tapping the tile shows the road's details (nodes found against nodes needed, and the Exploration level, each ticked when met). Its Open button closes the dialog, opens the road both ways and plays the reveal on the map (`WorldController.openPath`). Saved `pathDamage` is now unused.
>
> **Proposed 2026-11-29:** ZONE_NODES.md §7 changes the survey rewards above. Upgrades drop as Survey Stakes items that the player uses on an entity anywhere in that zone, and the main-table drop becomes zone materials paced by the node's regen. Not built yet.

## 1. Summary

A zone is a set of **named nodes**, such as North Pasture, Grain Loft and Fieldstone Quarry. Each node holds one entity type and **regenerates up to a cap** over time.

- **Exploring is combat against nodes.** Undiscovered nodes have HP and Defense, and the compass is your weapon.
- **Defeating a node** discovers it, or raises it a rarity tier. A higher tier means a higher cap and faster regen.
- **When nothing is worth attacking,** exploring **stocks** the zone instead, adding mobs and resources to random nodes.

The aim is to move exploring from **fuel** to **capital**.

- **Today (fuel):** an explore adds to one count per entity per zone, which you then farm down. Exploring refills a tank.
- **New (capital):** each find permanently raises how fast the zone can be farmed. Exploring is progression.

## 2. Goals and non-goals

Goals:
- Exploring is progression you can feel: a second cow node doubles your cow income.
- Every explore action has a solid, visible result: damage on a bar, like combat.
- Less babysitting. No explore-then-farm swapping just to keep a count above zero.
- Zones get geography and identity through named areas.
- Exploring stays farmable forever, so the skill can always be trained.

Non-goals:
- Mixed-type nodes. Every node holds one entity type (see §14).
- A multi-node idle queue. You farm **by entity type**, not by node.
- Passive or time-based Exploration XP.
- Changes to dungeons. Dungeons keep their own entity-queue cards.

## 3. Nodes

A node is an authored, named area of a zone.

| Field | Meaning |
|---|---|
| id | A new enum value with a const definition, following the catalog convention. The enum name is the save format |
| name | The area's name: "North Pasture" |
| entity | The one entity type it holds: cow, copper vein, oak tree, a fishing pool, a herb patch |
| base cap | The common-tier cap |
| base regen | The common-tier respawn period |
| rarity | The current tier, from common to legendary. Undiscovered nodes have no tier |
| count | Current stock, which can exceed the cap (§8) |
| lastUpdated | The timestamp regen is worked out from |

All node types work this way: combat, mining, woodcutting, herbalism and fishing.

- Fishing keeps its infinite farm. The ceiling becomes the zone's total pool regen.
- Fishing junk, reagents and sunken caches stay as they are. They are rolls on a catch, not on a node.

### Regen

Regen is worked out lazily when the node is read, with no ticking:

```
count = count >= cap ? count : min(cap, count + floor((now - lastUpdated) / period))
```

Regen only runs **below the cap**. Stock above the cap (from stocking, §8) is kept, but it pauses regen until farming brings the node back under the cap.

**Tuning rule.** Set regen relative to the entity's kill or gather time, never as a flat "1 per minute".

- A single node should support about **30–50% uptime** for a fresh, on-level player.
- When regen is above your kill rate, regen never limits you, and extra nodes add nothing.
- The design depends on the player being regen-bound while on-level, and hitting the regen wall once they outlevel the zone.

### Farming by entity type

The player idles on an **entity type within the zone** ("Cows"), not on a node. Farming pulls from whichever node of that type has stock.

When every node of that type is empty, the player never sits idle. Farming falls back to another target. The fallback rule is still to be decided (§14).

## 4. Discovery is combat

Every undiscovered node, and every next-tier upgrade, is a target with **HP and Defense**, like a monster.

- **Attack:** the exploration tool's damage, multiplied by the Exploration skill (§7).
- **Defense:** lowers hit chance. Whether it also takes a flat amount off each hit decides whether a second tool type is worth having (§7).
- **Nodes don't hit back.** The UI should make clear that the player takes no damage.
- **Defeating a common target discovers the node** at the common tier, filled to its cap. The node's name appears.

Node HP and Defense are **derived, not authored**. They come from the zone's rung, the way monster stats do, times a per-entity weight (a scarecrow field is harder than a rat loft), times the rarity multiplier (§5). Authors only write names, entities, caps and regen.

Before a node is discovered, it shows as a **rumour**: a type icon and a hint ("??? — tracks lead north"). This is what lets the player pick a target. One or two rare nodes per zone can stay fully hidden until they are found.

## 5. Rarity tiers — removed

Cut 2026-11-27 after the first build. Nodes have **no rarity and no tier progression**: every node is common, it is found once, and finding it is all the progression it has. Its cap and regen are fixed (derived as in §4). Exploring's long game is stocking (§8) and the roads out (§9). Saves written while tiers existed read any tier as "found".

## 6. Targeting: weakest-first

Exploring targets **one pool** that holds undiscovered nodes, next-tier upgrades and paths together. There is no "discover everything, then upgrade" phase, so one hard undiscovered node can never block cheap upgrades.

- **The default target is the weakest one.** "Weakest" means expected explores to defeat **at the player's current stats**, counting Defense against Attack, not raw HP. Ties break by catalog order, so the order is deterministic.
- **Picking a target by hand is a one-off.** When that target falls, the pick goes back to weakest-first.
- **When a target falls, exploring moves straight on** to the next weakest. It never auto-switches to farming.
- **Paths have a priority flag,** so a road doesn't wait behind every rat loft.
- **Stall rule:** if the weakest remaining target has a near-zero hit chance, the player doesn't grind it. Exploring falls to stocking (§8), and the UI says "the rest of this zone is beyond you for now".

Weakest-first also spreads upgrades out on its own. Tier costs grow faster than the gaps between nodes, so every rat loft goes uncommon before any of them goes rare.

## 7. Exploration tools

Exploration gets a tool, like the other gathering skills.

- It's a new `WeaponTypeId` in the `ArmorSlots.TOOL` slot, with `skillRequirement: SkillId.EXPLORATION` and `damageScale: toolDamageScale`. This is the same pattern as `AXE`, `PICKAXE` and `FISHING_ROD` in `lib/catalogs/items/definition/weapon_type.dart`.
- The tool's metal rung sets its damage, and its `actionInterval` sets how often you explore.
- **The Explorer's set** (Exploration skilling gear, sourced only from hidden caches) works as the skill multiplier, as the other skilling sets do.
- **Crafting:** forged at Smithing, one compass per metal, following the pickaxe path. That needs no new systems.
- **Exploring is never locked behind an item,** because it's how paths are found. The player needs a bare-handed baseline, or a starter compass in the opening kit.
- **One tool or two:** a slow, hard-hitting spyglass beside a fast compass only matters if Defense takes a flat amount off each hit, like greatsword versus dagger. If Defense only lowers hit chance, ship one tool.

## 8. Stocking: the infinite layer

Explore damage is always spent on something:

1. **On target HP:** discovering a node, raising its tier or opening a path. This part is finite per zone.
2. **On stocking:** every X damage adds one stock to a node. X is set per zone. This part is infinite.

Stocking is what exploring does once there's no target worth attacking: the zone is mastered, or the stall rule has kicked in.

- **The target node is random, weighted by regen rate.**
  - Stock lands in proportion to what the zone produces, so rare entities stay rare through their low regen weight.
  - Upgraded nodes get a bigger share, so a tier pays twice.
- **Stock goes to every node type,** including ore, trees and fish, whatever skill the player cares about.
- **Stock can go over the cap.** Regen pauses on an over-cap node until farming brings it back under. Banking costs action time 1:1, so it can't double-dip with regen.
- **You can't explore toward one entity.** To farm cows faster, discover and upgrade cow nodes. Stocking is a general boost.

## 9. Paths

A path is a node with **no rarity** (one tier only) and a unique road or signpost border.

- Defeating it opens the road and reveals the zone at its end, as discovered paths work now.
- **Its HP comes from the destination zone's rung,** so a road toward a harder zone is harder to find. The existing skill gates still stay.
- It carries the priority flag (§6).
- This replaces `Zone.pendingPaths` rolls and `pathPity`. Exploring the path's HP is deterministic, so pity is no longer needed.
- Towns are unchanged. Their signpost still reads roads off the player's level.

## 10. Scouting maps

Maps are kept as items, with no id changes. A map becomes a **packet of stored explore damage** delivered to its zone, sized by rarity. That's the same "a rarity's worth of explores at base speed" it is now, expressed as damage.

- The damage goes to that zone's targets in weakest-first order, then to stocking.
- The player can use a map on a zone they haven't walked to yet, which fits pushing into a new region.
- Sources are unchanged: rarer maps only come from the zone's own hidden cache.

## 11. Hidden caches

Caches become loot from exploring.

- **Each explore hit** has a small chance to turn up a cache.
- **Defeating a node or tier** has a guaranteed chance.
- Tier is set by zone level, and lining is derived from the zone, as now. Caches are dropped as loot items from the node entity. they go into your ball like all other loot. 

## 12. Skill and XP

- xp is based on damage done, just like the other gathering skills. 

## 13. Offline progress

The target order is deterministic at the player's current stats, so offline exploring simulates cleanly:

1. Spend damage on targets in weakest-first order, recomputing the order as levels go up.
2. When nothing is worth attacking, spend the rest on stocking.
3. Roll caches and forage from the number of hits.

Offline farming has a closed form per entity type:

```
yield = starting stock + min(kill rate, total regen of that type's nodes) × time
```

There's also a pacing decision to make. One night of offline exploring can cover a whole starter zone's tier progression. Either accept that (waking up to upgraded nodes feels good) or give offline exploring a reduced rate.

## 14. Open questions

Decided 2026-11-27, and built that way:

- **Farming fallback:** none. When every node of a gathering type is empty, the farm keeps running and waits for the next regen; the encounter screen shows "Regrowing · next in …". A fight does not wait: it stops when its count hits zero (changed 2026-11-27).
- **Defense:** works exactly as it does in combat — the same hit-chance and max-hit rolls, Exploration against the node's defence, with the compass's damage (a bare hand's without one). One tool.
- **Offline exploring:** full rate.
- **Node content:** every zone has named nodes now.

Still open (built with placeholders in `NodeService` / `ExplorationSystem`):

- The value of X, the damage per stock, per zone (placeholder: three on-level explores' worth).
- Mixed nodes as rare specials ("Old Barn: rats with a scarecrow chance"). Not in v1, because they push the player toward idling on nodes and the queue it brings.

## 15. Example: Tutorial Farm (`TUTORIAL_FARM`)

| Node | Entity | Common HP *(placeholder)* |
|---|---|---|
| Grain Loft | Rats | 60 |
| Root Cellar | Rats | 60 |
| Feed Shed | Rats | 60 |
| Hayrick | Rats | 60 |
| Orchard | Trees | 80 |
| Windbreak Row | Trees | 80 |
| Hen House | Chickens | 100 |
| Coop Yard | Chickens | 100 |
| Fieldstone Quarry | Mining | 120 |
| North Pasture | Cows | 160 |
| Lower Pasture | Cows | 160 |
| Scarecrow Field | Scarecrows | 260 |
| Road to Reedwater | Path (priority) | 200, from the destination zone |

That's about 1,500 HP of commons and path, and about 20,500 damage to take every node to legendary.

The first node in every zone must be cheap. A discovery inside the first minute is what makes the system click.

## 16. Walkthrough


## 17. Fit with existing code and save data

- **The zone model.** `Zone.discoveredEntities` currently holds one `EncounterEntity` per id, with a stacking count (`ExplorationService.addEntityToZone`). That becomes a list of node states: id, rarity, count, lastUpdated.
- **Save loading goes through `create()`.** `Zone.fromJson` already skips stale entities and rebuilds from the catalog, and node state should load the same way. Node definitions live on the new node enum, so only the per-node state is saved.
- **Migration.** Fold each existing entity count into stock on that entity's first node, discovered at common, so no one loses what they've explored. Saved `pendingPaths` become discovered path nodes.
- **No renames.** Node ids are new enum values. Existing entity, zone and map ids are not renamed. The user plays working-tree builds.
- **What's retired.** `findsPerExplore`, `rollFindCount` and the entity drop-table rolls in `ExplorationService` give way to damage against targets. The item drop table stays, for forage per hit. `pathPity` goes.
- **Dungeons are untouched.**

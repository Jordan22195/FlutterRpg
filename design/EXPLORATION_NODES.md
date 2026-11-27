# Exploration nodes

Status: design, not built. Brainstormed 2026-11-27. Numbers marked *(placeholder)* show the shape of the system and still need tuning.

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

## 5. Rarity tiers

Once a node is discovered, exploring it again raises it a tier. Each tier costs **×1.6** the previous one (about φ, so it follows the Fibonacci ladder).

| Tier | HP multiplier | Cumulative |
|---|---|---|
| Common (discovery) | 1.0 | 1.0 |
| Uncommon | 1.6 | 2.6 |
| Rare | 2.56 | 5.2 |
| Epic | 4.1 | 9.3 |
| Legendary | 6.55 | 15.8 |

- **Each tier raises the cap and the regen.** A placeholder is regen ×1.3 per tier, so legendary is about 2.9× common, plus a cap bump. *(placeholder)*
- **An upgrade fills the node to its new cap,** so it pays out right away.
- **Node cards use the item rarity colours.**
- Taking a node to legendary costs about **16× its discovery cost**, so roughly 94% of a zone's exploring is upgrades. Discovery is the short opening and upgrading is the long game.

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

- Which target the farming fallback in §3 moves to when every node of a type is empty: the next type in the zone, or exploring.
- Whether Defense subtracts a flat amount (two tools) or only lowers hit chance (one tool).
- The offline exploring rate.
- The value of X, the damage per stock, per zone.
- Whether epic and legendary tiers add something besides numbers: an elite or rare spawn chance, a bonus drop roll, a higher gathering tier.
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

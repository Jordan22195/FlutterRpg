# Exploration nodes

Status: built 2026-12-05 (the fishing-style rework). This replaces every earlier version of the doc: discovery fights, surveys, progress bars, rate upgrades, stocking, weakest-first targeting and the Explorer's Chest are all gone. Numbers are tuning constants on `NodeService` and `ExplorationSystem`.

## 1. Summary

A zone is a set of named **nodes** (Root Cellar, Fieldstone Quarry, North Pasture…). Each node is a **drop table of entities** (`NodeDefinition.rates`, one `NodeRate` per row). Exploring works like fishing: one action is cast at the **selected node**, and it misses or rolls entities off that table. Each roll is a **discovery**. It raises the node's respawn rate for that entity and stands a minute's worth of the new rate in the zone at once.

The zone's farm pools (`zone.discoveredEntities`) regrow at the sum of every node's current rate for their entity, up to a cap. Exploring is progression: more discoveries mean faster farming.

## 2. A node

| Stat | Default | Override on `NodeDefinition` |
|---|---|---|
| Unlock level | `unlockLevel`: the Exploration level needed to explore it | — |
| Defence | `max(zone exploration level, unlockLevel)` | `defence` |
| HP | the on-level, bare-handed max hit at that defence (`weaponMaxHit(unarmedDamage, d, d)`) | `hp` |
| XP | `round(zone.xpPerExplore × 6 / 0.7)` per landed action | `xp` |
| Table | its `rates`: each row's `scale` is both its weight on the table and its base-rate multiplier | — |

- Unlock and defence are separate. Unlock only gates exploring the node.
- A table may name an entity more than once (Fieldstone Quarry's two copper veins). Each row is its own **entry** (`NodeEntry`: entity + ordinal): its own cell on the tile, its own roll chance (`chanceAt`), discoveries and rate (`rateAt`). Every entry for an entity feeds the zone's one farm pool for it, which grows at their sum (`rateOf`). A node is fully explored only when every entry is discovered.
- Dungeon nodes (`NodeService.isDungeon`, only the dev entrance) are not explored. They are left out of the grid and the gates.

## 3. One action

On the selected node N (`NodeService.selectedNode`: the picked node if it is unlocked, otherwise the first unlocked one):

1. Settle the zone's pools at the old rates (`NodeService.settle`).
2. Roll damage with the combat rules: Exploration level against N's defence, with the compass's damage. The compass sits in the **exploration tool slot** (`equipedTools[EXPLORATION]`); without one, the bare hand.
3. Discoveries = `EncounterService.catchesFor(damage, hp(N))` = ⌈damage ÷ hp⌉. A miss is 0.
4. For each discovery, roll an entry off N's table and call `NodeService.discover`:
   - `discoveries[e] += 1`
   - the rate becomes `base × discoveries`
   - `⌈1 minute × new rate⌉` of `e` is added to the zone pool at once, even past the cap.
5. If anything landed, pay `xp(N)` once. Several discoveries in one action pay no more.
6. Roll once for a hidden cache (`cacheChancePerAction` = 2%). Its tier is `tierForZoneLevel(defence(N))`, so harder nodes give deeper caches. The cache stands as a tile and opens the chest dialog.

Nothing else pays out: no item drop, no scouting map, no flat zone XP.

**Offline and batched actions** work like `_settleFishing`:
- landed = round(n × hit chance)
- entries = round(landed × mean discoveries per landed action)
- entries are split across the table by weight (`NodeService.rollEntries`)
- one cache roll per action
- XP = landed × xp(N)

## 4. Rates, pools and the cap

- **Base rate per discovery** is the entity's full node rate (its regen at 40% uptime for an on-level player, × the row's `scale`) over `discoveriesToFullRate` = 100. A node reaches its full rate after 100 discoveries of that entity, roughly ten minutes of on-level exploring. The rate keeps growing past that. (2026-12-05 playtest: a whole full rate per roll put Root Cellar's rats at 25/min within 30 seconds.)
- Tile labels show the rate per minute to two significant figures (0.028/m, 2.8/m, 34/m).
- **Undiscovered** means 0 discoveries, so rate 0. On the tile it shows as `???` with no label.
- **Fully explored** means every entity on the node's table is discovered (`NodeService.isCompleted`).
- A zone's rate for an entity is the sum over its nodes (`typeRegenPerMinute`). Pools regrow lazily off `Zone.regenClocks`.
- **Cap:** 8 hours of that total rate (`NodeService.capHours`). Regen pauses above the cap, and a discovery's grant can push a pool past it.

## 5. Gates

- **The zone dungeon** tile is always shown. It stays locked until every explorable node is fully explored (`NodeService.dungeonOpen`).
- **Roads** count fully explored nodes (`PathDiscoveryService.nodesFound`). Road k of m wants ⌈total × (k+1)/(m+1)⌉, and the Exploration gate stays as before.

## 6. UI

- The exploration screen shows the road goal cards, then a two-column grid of node tiles (`ExploreNodeTile`, unlocked first), then cache tiles.
- A tile shows its name, its unlock level when locked, and a grid of entity cells. A discovered cell shows the sprite and `N/m`; an undiscovered one shows `???`. A thin bar under it tracks the running action.
- Entities rolled by the last action flash briefly (`discovery-flash-E`), and several can flash at once.
- The first tap selects a tile. Tapping the selected tile opens the detail sheet (`node_detail_sheet.dart`): level, defence, HP, XP, hit chance and discoveries per hit, then for each entity its roll chance, discoveries, base and current rate, and how many stand in the zone against the cap.
- The dock's Explore button explores the selected node.
- **The miss indicator** is still to be decided. Nothing shows for now.

## 7. Saves

- `NodeState` saves `{'discoveries': {KEY: n}}` by entry key: the first entry for an entity is its plain name (`COPPER`), later ones `COPPER#2`, `COPPER#3`. A save from before entries were counted apart loads onto each entity's first entry.
- An older save's `surveys` count becomes discoveries, walked round-robin over the node's distinct entities in authored order (5 surveys over 3 entities → 2/2/1). The old `found`, `damage` and `upgrades` keys are ignored.
- Retired node ids fold their discoveries into `NodeId.retiredSuccessor`.
- `Zone.explorersChestClaimed` is no longer read or written.

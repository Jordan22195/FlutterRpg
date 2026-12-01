# Node reveal

Status: **Removed 2026-11-30.** The user asked for no animation after a find, so the A2 reveal and its tally were deleted, and finding a node now leaves the explore stage as it was. The rest of this doc is kept as a record only.

Was: **A2 built on the explore stage** 2026-11-28 (`lib/data/node_reveal.dart`, `lib/widgets/node_reveal.dart`, hooked into `ExploreNodeScreen`; tests in `test/node_reveal_test.dart`). Not built yet: the off-stage parts (§3: tile reveal, `revealSeen`, offline Discoveries), streaks (§5) and the zone-mapped capstone. Timings are marked *(placeholder)* until they've been tried on a device.

As built, A2 differs from the text below in three ways. The herd size comes from the find's significance (dungeon 1, road 3, another node 4, new farm or secret 5), not the cap, because caps are 24h of regen and would always clamp to 5. There is no stock count-up, because a find adds no stock. The name locks on the stage's foot, not in the screen title.

This is the moment an explore finishes a target: a rumour becomes a named node, or a road opens. Today the silhouette just swaps to the sprite, the title swaps from "? ? ?" to the name, and a `_Note` says "Found." Discovery is meant to feel like **capital** (EXPLORATION_NODES.md §1), so it gets the biggest payoff on the screen.

## 1. Rules

- **It plays where the player is looking. There are no toasts.** It plays on the explore stage, on the node's tile, or in the offline summary. It never pops up over another screen (that was decided 2026-11-27).
- **It never blocks the loop.** Exploring keeps running underneath. After a node is found the pick stays on it and the next explore stocks it, so the action bar keeps filling during the reveal. The player doesn't have to tap anything to continue.
- **Show the progression, not just the name.** The best part is the farm getting bigger: "Cows: 1 → 2 nodes · 0.8 → 1.6 /min". Every reveal ends on that delta.
- **Bigger finds get bigger reveals** (§4). With no rarity tiers, significance has to come from what the find *does*.
- **Reduced motion** (`MediaQuery.disableAnimationsOf`) skips to the final frame with one flash, the same way `ChestLootDialog` does.

## 2. The sequence (on the explore stage)

About 2.4s in total *(placeholder)*. The beats run as phases of one `AnimationController`.

| # | Beat | Time | What happens |
|---|---|---|---|
| 0 | **Anticipation** | before the blow | Once the explore bar passes 80%, the silhouette trembles. The tremble gets wider as the bar fills. The hint line glows in `gameColors.exploration`. The HP bar's fill brightens. This tells the player "one more". |
| 1 | **Final blow** | 0–150ms | **Hit-stop:** the stage freezes for 90ms. Then the stage shakes (3 jolts that shrink each time) and a white flash covers the sprite. `HapticFeedback.heavyImpact()`. The damage number is drawn 1.5× and stays up longer. |
| 2 | **Shatter** | 150–650ms | The black silhouette breaks into pixel squares that fly out and fade, the same square sparks as the chest burst (`_OpeningPainter`). The full-colour sprite is underneath. It scales in from 0.85 to 1.08 and settles at 1.0. Light rays start turning slowly behind it in the exploration colour. |
| 3 | **Name lock** | 600–1100ms | The title "? ? ?" turns into the name like a slot machine. Each letter cycles through random glyphs, then the letters lock left to right, one every 40ms. When they're all locked, a **DISCOVERED** ribbon drops in over the stage top with an overshoot. |
| 4 | **Fill** | 1100–1700ms | The corner `StageCountPill` counts up from 0 to the node's cap. It speeds up as it goes and does a `selectionClick` haptic every few counts. The pill flashes when it reaches the cap. |
| 5 | **Payoff** | 1500–2400ms | A tally card rises under the stage. Its rows pop in on `LootPop` timing: **farm delta** (nodes and /min before → after), **+XP** (the defeat lump, counted up), and **any cache** that dropped, as a loot tile. |
| 6 | **Settle** | 2400ms+ | The rays fade out. The ribbon stays as a small "Discovered" chip for the rest of this visit. The tally card folds into the found node's normal stats panel. The stage is now the found-node layout. |

### Shape of the code

- `NodeRevealOverlay` sits in `StagePanel`'s stack above the sprite. It is keyed on `world.exploreSequence`, like `FindFlash`, and it plays when the last `ExploreResult.events` contains this screen's target.
- `NodeReveal` is a value object built **when the event happens**, so the "before" numbers are still correct. It holds the node or path, the entity, cap, regen/min, the farm before and after (`FarmGroupView` minus this node), `isFirstOfType`, `wasHidden`, `zoneComplete`, `bonusXp` and caches. `ExplorationSystem` adds it to `ExploreResult`. The UI never works the delta out after the fact.
- The beat timings live as constants on `NodeRevealOverlay`, the way `LootPop.pop/step` do.

### Style options (pick one)

§2 is written as **A**. B and C keep the same rules, the same beat 0 (anticipation), the same ribbon and the same payoff tally. Only beats 1–4 change.

| | A · Shatter | B · Card flip | C · Fog lift |
|---|---|---|---|
| **Reveal** | The silhouette breaks into pixel shards, and the sprite is underneath | A face-down "?" card shakes, then flips with an overshoot to show the node card (sprite and name) | The stage is fogged. A compass needle spins faster and faster, locks, and a circle of light opens from it to show the node |
| **Name** | Slot-machine scramble that locks left to right | Printed on the card's face | Stamps down from 2× with a stage thud |
| **Exit** | Folds into the found-node layout | The card shrinks and flies to the Exploration grid, where its tile lands | The fog clears, and what's left is the found-node layout |
| **Feel** | Loud and punchy. Reads as a kill | Pack opening. The node reads as something you now own | Atmospheric and suspenseful. Reads as discovery |
| **Best for** | Many small finds (rat lofts) | Collection: a zone as a set to complete | Roads and hidden nodes |
| **Reuse** | `_OpeningPainter` sparks | A new card painter. `LootPop` for the landing | A new fog painter. The compass also gives the Exploration tool an identity |
| **Cost** | Lowest | Medium: the fly-to-grid needs the tile's position | Medium: the circle needs a clip path |

**A2 · Herd shatter** is a variant of A. The stage holds **3–5 small silhouettes** instead of one big one, scattered across a ground ellipse. The lower ones are drawn a little larger and on top, for depth, and each one bobs gently.

- **Count:** the node's cap, clamped to 3–5 *(placeholder rule)*. That way the herd *is* the stock: every pop adds `cap / count` to the corner pill, and the pill bumps on each one.
- **Blow:** one flash and a stage jolt, as in A.
- **Cascade:** the silhouettes shatter one at a time, left to right, about 170ms apart *(placeholder)*. Each one pops to colour with its own small shake, a ring and a `selectionClick` haptic. The **last** pop is the big one: a larger shake, more shards, a `heavyImpact` haptic, and the rays start behind the group.
- **Then** the name scramble, ribbon and tally run as in A.
- **Hidden node:** "?" glyphs instead of silhouettes, with gold sparks on every pop. **Road:** small signposts.
- **Why:** a node is a *place full of things*, and the cascade turns "filled to cap" into something you can see and count. It also has a rhythm (tick, tick, tick, BOOM) that one big shatter doesn't.
- **Cost:** about the same as A. The stage needs a herd layout per count (3, 4 or 5 fixed slots) and drawing in y order.

**Mixing them** is an option: A for ordinary nodes and C for roads and hidden nodes. That gives the §4 escalation its own look instead of just a different ribbon.

## 3. Off the stage

| Where the player is | What plays |
|---|---|
| **Zone mode** (`ExploreNodeScreen.zone`) | The same sequence on the zone stage. The found node's sprite comes out of the zone portrait, and the title locks to the node's name before it goes back to the zone's name. |
| **Exploration tab** | The tile does a small version of the reveal: the silhouette shatters, the name locks and the stock pill fills, in about 900ms. It plays the **first time the tile is built after the find**, so it works when the player comes back later. Needs a `revealSeen` flag on `NodeState` (a new field that defaults to true when loading, so old saves don't replay). |
| **Anywhere else** | No toast. The zone-screen tab and the dock's zone row get a dot, and the dot leads to the tile reveal above. |
| **Offline summary** | A **Discoveries** section in `OfflineProgressDialog`. Each find is a small tile that goes through silhouette → shatter → sprite one after another (`LootPop.step`), followed by one combined farm-delta line per entity type. |

## 4. Bigger finds, bigger reveals

These stack on top of §2. Pick the highest one that applies. Only one capstone (zone mapped) can play on top of another.

| Find | Extra |
|---|---|
| **Another node** of a type already farmed | The base sequence. The delta line is the headline. |
| **New farm** (first node of its entity in the zone) | The ribbon reads **NEW FARM**. The delta reads "Cows unlocked · 0.8 /min". After the reveal, the Entities tab's new Farm card gets a pulsing border until it's opened. |
| **Hidden node** (`hidden: true`, no rumour) | Starts from a "?" glyph instead of a silhouette. The shatter is gold, with twice the sparks. The ribbon reads **SECRET FOUND**. |
| **Dungeon entrance** | The stage frame changes to the boss frame (`GameColors.bossFrame`) during beats 2–6. The ribbon reads **DUNGEON FOUND**. Beat 4 is skipped because entrances have no stock. The payoff row is the dungeon's name and level range. |
| **Road** | The signpost shakes, then the ribbon **unrolls** into a banner in the *destination* zone's `ZonePalette`, with the zone's name and level range locking in letter by letter. The payoff row is "New zone on the map" with a **View** button. That's the one tap in the whole design, and it's optional. The map tab gets a dot. |
| **Zone mapped** (last node or road in the zone) | Capstone, 1s after the find's reveal: a **ZONE MAPPED** stamp lands on the stage. Its payoff is the zone's total regen /min, summed across every type. Rare by design: it happens once per zone. |

## 5. Streaks

A cheap first node ("a discovery inside the first minute", §15 of the spec) can be followed by several more in a row. When a find happens within 10s *(placeholder)* of the last one, the ribbon reads **×2**, **×3** and so on, and each step makes the shake bigger. The count resets when 10s pass with no find.

## 6. Tests

These are the checks to write. Each is a widget test, using `pump` with the beat durations:

- When a defeat event lands on the matching screen, the overlay mounts. Pumping past each beat shows its key: `node-reveal-shatter`, `node-reveal-ribbon`, `node-reveal-tally`.
- The tally's delta matches the before and after of `FarmGroupView` at the moment of the event. A new farm reads "unlocked".
- Reduced motion shows the final frame straight away, with no running controller.
- A result for a different target doesn't mount the overlay.
- The exploration tab tile plays when `revealSeen` is false, sets the flag to true, and doesn't play again. An old save loads with every node already seen.
- The offline dialog lists each find in Discoveries, in the order they were found.
- Road: the ribbon uses the destination zone's palette, and View opens the map on that zone.
- Exploring keeps running during the reveal: `exploreSequence` moves on while the overlay is mounted.

## 7. Open questions

- Should the reveal be skippable by tapping the stage (jump to beat 6)? *Lean: yes. It costs nothing, and it helps once the hundredth rat loft is found.*
- Should the streak count persist through offline? *Lean: no. Offline gets its own summary.*
- Sound: the game has no audio package. Haptics carry the impact for now. If audio comes later, the blow, the letter locks and the fill ticks are the three sounds to add.

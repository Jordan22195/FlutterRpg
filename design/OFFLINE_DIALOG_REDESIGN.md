# Offline progress dialog redesign

The "While you were away" dialog rebuilt to say what happened, in order of
importance, with a rollout reveal. Mockup (design canvas):
https://claude.ai/artifact/CJg4GYLqVoouYd34eTz1BQ

**Activity history is on hold.** This screen may later replace the activity
history entry, but `ActivityLogEntry`, its save format and the history screen
stay as they are for now.

## Layout (top to bottom)

1. **Header.** "While you were away" (Pixelify 24), then what the activity was
   in the history log's own words (`ActivityHistoryService.headline`: "Ran Silt
   Warrens in Mudmouth", "Crafted Copper Bar in Copperdust", "Explored
   Reedwater") with its icon, then the time away and the action count. "Only
   the first 8h counted." when capped.
2. **Banner: why the loop stopped.** Died (who, when; shakes in), or stopped
   early (when, and the material that ran out when one hit zero). No banner
   when the loop ran the whole gap.
3. **Highlights.** News that changes what the player can do next. Each fact
   appears once in the dialog.
   - Chests earned (dungeon full clears)
   - Dungeon opened (its key dropped)
   - Road ready to open (exploration % crossed a road's need)
   - First find of a node's entity (`ExploreResult.firstDiscoveries`)
   - Hidden caches found
   - First boss kill (a boss floor's lifetime clears went 0 → n)
   - Buffs and bonfires that ran out while away (quiet style: dashed frame,
     muted text)
   - Bonfires still burning, with time left

   Kept out: level-ups and unlocks (Experience), rare drops (Gained), repeat
   boss kills (floor cards), death and stop reason (banner), boost (own
   section). The section is left out when nothing qualifies.
4. **Boost and stamina.** Two plain rows.
   - Boost: which stance and multiplier, how long it held, and what came after
     ("Then normal speed for 4h 36m"), or "No boost".
   - Stamina: where it ended (`60 / 500`), with a few words on how it got there
     ("Ran dry, then refilled", "Down from 500", "Refilled from 210"). The
     number counts through its path as the row lands.
5. **Experience.** Skills that levelled get a full row: 40px ring, name, xp in
   xp gold, a "Level up!" / "+N levels" badge, and unlock chips outlined in the
   skill's colour. Skills that only moved sit on one compact line of small
   rings.
6. **Gained.** New items and rare ones first, then the rest. Capped at three
   rows with a "+N" tile that expands.
7. **Spent.** Food, potions, materials. Counts in red.
8. **Activity.** Dungeons: one card per floor (name, clears, kills, the death
   if it happened there). Otherwise: defeated tiles. Exploring: found tiles and
   the zone's explored % before → after. Damage dealt for fights.
9. **Footer.** One primary button: Skip during the rollout, Continue after.

## Rules (Hearth spec)

- Every xp number is `xp` gold; only rings carry skill colours.
- Green `accent` only on Skip/Continue. Open and Relight are raised buttons.
- One meaning per colour: purple = rare, gold = xp/chests/badges, cream = NEW,
  red = death/spent.
- Tiles use the spec frames (creature tint on floor cards, crafting tint on
  inputs), radius 12.
- Section labels 12/700, 0.12em tracking. Rings 40px, 3px stroke, 13/800.

## Rollout

Sections reveal in order and the dialog scrolls to follow. Ordinary tiles
ripple in quickly; only special things take a beat of their own.

- **Rings all fill at once.** A ring that levels fills a level at a time; as
  it closes the level ticks over and the ring pops (the app's `SkillTile` pop:
  900 ms, white flash, 1 → 1.25 → elastic settle, 12 sparks) at the same
  instant, then that level's unlock chips pop in.
- **New items** drop in with a cream burst and a NEW tag.
- **Rare items** (rare quality and up, uniques, bosses) spin in with a purple
  burst and keep a purple frame.
- Skip jumps to the end. Reduce Motion shows the finished dialog at once.
- Target length: about 10–15 s for a busy dungeon, under 10 s otherwise.

## Data

The report gains, beside what it already holds:

| Field | Source |
|---|---|
| `activity` (headline, icon) | the bound action when the settle starts |
| `stoppedAfter` | the settle loop ending with time left and the loop stopped |
| `outOf` | a consumed item whose stack reached zero |
| `foodEaten` | `EncounterSystem.onEat`, chained beside the activity log |
| `spent` | inventory before + gained − after, per item |
| `chestsEarned` | `DungeonProgressData.chests` before → after |
| `floorClears`, `floorDefeated`, `diedOnFloor` | `DungeonProgressData.runs` diff; kills recorded with the running floor |
| `firstBossKills` | boss floors whose lifetime clears went 0 → n |
| `roadsOpenable` | `WorldController.openablePaths` before → after |
| `exploredFrom`/`exploredTo` | `WorldController.zonePercent` before → after |
| `firstFinds` | `ExploreResult.firstDiscoveries` |
| `buffsExpired`, `firesBurning` | `BuffData` before → after |
| `damageDealt` | `EncounterActionResult.damageDone` summed |
| `boost` | stance, multiplier, boosted / normal / resting seconds |
| `staminaStart`/`staminaEnd`/`staminaMax`/`staminaEmptied` | the settle |
| `levelsFrom` | each skill's level when the settle started |
| `newItems` | items the player held none of before (stack was absent) |

Two reports that merge (a second gap while the dialog is up) add counts and
durations, keep the first report's start values and the second's end values,
and shift `stoppedAfter` / `diedAfter` by the first gap's length.

### Unlocks get their NEW marks

`LevelUpController.rebaseline()` used to swallow offline levels, so their
unlocks never got NEW marks. The settle now calls `absorbOffline()`, which
marks every unlock crossed as NEW (no ribbon, no haptic: the dialog is the
celebration).

## Phases

1. **Layout and Spent.** New dialog body, sections, Hearth styling, Skip /
   Continue. Spent from the inventory diff and the food hook.
2. **Unlocks.** Unlock chips from `unlocksForSkill`; `absorbOffline` NEW marks.
3. **Stop reason.** Banner for died / stopped early / out of a material.
4. **Boost and stamina.** Record the stance, multiplier, boosted, normal and
   resting seconds, and stamina start, empty and end in
   `OfflineProgressSystem`; the two-row section.
   - Tests: a locked speed boost that runs out partway (two stretches adding
     up to the gap, Speed and Stamina xp of multiplier × seconds and seconds);
     no boost (one normal stretch, stamina up); a strength boost charged per
     action; a boost kept up by potions; two reports merging.
5. **Dungeons.** Floor cards, chests, first boss kills, death floor, damage.
6. **Exploration.** Found tiles, explored % bar, roads openable, first finds,
   caches.
7. **Fires and buffs.** Expired buffs and burning fires in Highlights.
8. **Rollout.** The serial reveal, parallel rings with the app's pop,
   new/rare reveals, auto-scroll, Reduce Motion.
9. **Later (on hold):** save the new fields on `ActivityLogEntry` and reuse
   this layout (static, no buttons) for activity history entries.

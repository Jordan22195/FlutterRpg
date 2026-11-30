# Pending test updates

Tests left failing on purpose until updates are asked for. Newest layout:
Exploration tab = one `NodeGroupHeader` per entity (art, name, level
corner, found/total), then that entity's `NodeTile`s in a `StationGrid`.
A `NodeTile` has no sprite: name, `Lv <unlockLevel> · <regen>/min`, and a
stock pill (found) or HP (rumour).

## test/entity_card_level_test.dart

- [ ] **a combat card shows the entity level, not "Combat"** (L262):
  `showsLevel` looks inside the node tile; the level corner is now on the
  group header (`node-group-<ENTITY>`).
- [ ] **a gathering card reads "Lv" and the node defence** (L277): the
  "Lv defence" corner is on the header now. The tile's "Lv N" is the
  Exploration unlock level.
- [ ] **discoveries are horizontal tiles, two to a row** (L558): node
  tiles are now a full-width list under each header (a `Column`, not a
  `StationGrid`), so "two to a row" and the half-width check are wrong. The tile
  has no sprite (`zone-entity-sprite` is gone; the header has
  `node-group-sprite`) and no `TileCorner`. Rewrite for header-then-tiles.
- [ ] **without its tool, a tree or the pond wears a lock** (L898): the
  tool lock is on the group header, not the node tile.
- [ ] **a discovery's count is a dark pill holding the number alone**
  (L1004): node tiles no longer carry a count pill; the entity's total
  standing is one `CountPill` on the header (`node-group-count`). The
  tile's level/regen line also holds a "·" now.
- [ ] **a locked discovery still shows how many are standing** (~L963):
  looks for the `CountPill` in the tree's node tile; it is on the header.
- [ ] **discoveries are horizontal tiles, two to a row** also expects a
  `CountPill` in each tile (see above).
- [ ] **a fight's level is coloured by how it reads against yours**
  (L1026): the `TileCorner` is on the header.
- [ ] **a node tile is lit while exploring it, not while farming** (L1088):
  the node tile's active bar key is now `node-tile-progress`. Its failure
  leaks a ticker that cascades into the next 8 tests (unfound dungeon
  banner, the two town tests, the five "explore encounters" tests); rerun
  those once it is fixed.

- [ ] **undiscovered nodes stand as rumours** (~L381, "never a name"):
  undiscovered node tiles now show the node's real name. Only a group
  header whose entity has no found node still reads "? ? ?". The test
  also looks for a `PlaceGrid` (node tiles are in `StationGrid`s now).

## Failing before these changes (not from the node layout)

- entity_card_level_test **a tap on a banner piece opens its details, not
  the dungeon** (L688): finds no `Dialog`.
- hidden_cache_test **every wild zone holds one cache**: a zone has 2.
- nested_drop_table_test: doesn't compile
  (`mediumLeatherMinorArmorDropTable` undefined).

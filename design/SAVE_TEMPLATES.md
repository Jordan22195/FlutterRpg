# Save templates

Status (2026-12-31): built. Replaces the earlier save generator design.

Six fixed starting points for testing. Settings → Debug → **New save from template** lists them; picking one makes a new save in a new slot and opens it. The section shows in debug builds and TestFlight.

A template is not a save. It has no slot, is never in the save list and can't be opened or changed by playing. Make as many saves from one as you like.

| Template | Stands in | Home zone explored | Gear | Food |
|---|---|--:|---|---|
| Level 1 | Southglen Meadow | 0% | Copper | Cooked chicken |
| Level 20 | Southwood | 50% | Iron | Cooked lean meat |
| Level 40 | Stormgrass Prairie | 50% | Steel | Cooked marbled meat |
| Level 60 | Copperdust Flats | 50% | Mithril | Cooked whitefish |
| Level 80 | Moltenspire Peaks | 50% | Rune | Cooked tuna |
| Level 99 | Stormcrown Peaks | 100% | Dragon | Cooked shark |

"Explored" is a minimum: a zone is explored further when its roads need it.

Each one has:

- **Skills**: everything on the Skills screen at the level. Hitpoints is 10 at level 1, as in any new game. Recipes unlock with the skills.
- **World**: every road the level can open is open. Zones already passed are fully explored with their dungeon keys found. The home zone's key is still to be won, except at 99.
- **Worn**: the full metal set, sword, shield, leather cloak, all five tools and, from level 20, a necklace and two rings. All common.
- **Bag**: a greatsword and the matching leather set, 500 food, 20 of each potion, 200 of each material, coins. There is something to craft in every crafting skill.

## Code

- `lib/catalogs/save_template.dart`: the six templates, written out by hand. **Edit this to change one.**
- `lib/systems/save_template_builder.dart`: turns one into a save.
- `SaveSlotController.createFromTemplate`: puts it in a new slot and opens it.
- `test/save_template_test.dart`: checks each template after a real load.

Open roads are worked out from the level, not listed, so retuning zone levels can't strand a template. If a retune puts a home zone, a piece of gear or a material out of a template's reach, its test fails and names it.

The debug max skill level is not carried into a save made from a template, or a level 60 save could read as level 10.

## Not included

Dungeon clears, uniques, enchanted gear and rarities above common.

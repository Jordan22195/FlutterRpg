# Node consolidation, 2026-11-30

Every zone's nodes were folded so that each entity is the headline (first rate, drawn as it) of exactly one node. Each node also feeds 1–3 other entities that open no later than it, preferring the zone's most common ones. Southglen was done separately (six nodes, see ZONE_NODES.md §4). Dungeon entrances and the dev zones were left as they were.

**Rates.** Each entity's zone total (Σ scale) is unchanged, within rounding to 0.01. About 60% of it sits on the entity's own node, and the rest is split evenly over the nodes it rides on. An entity that rides on no other node keeps 100% on its own node.

**Ids.** For each entity, the node that survives is its earliest-opening visible node, keeping that node's id, name, hint and Exploration level. If an entity's only node was hidden, that node survives and stays hidden. Every other node goes into `NodeId.retiredSuccessor`, so saves carry its finds, surveys and damage over to the survivor.

**Known gap.** A zone's earliest node has nothing that opens before it, so it feeds the next entity to open even though that entity opens later (for example, Frostcrown's Icebound Rune at 80 feeds ogres, which open at 90).

## Southwood Forest (11 → 7 nodes)

| Node | Exp | Feeds (headline first) | Took in |
|---|---|---|---|
| Mossy Outcrop | 1 | Copper 0.6, Bramblewort 0.16 | — |
| Bramble Patch | 6 | Bramblewort 1.2, Copper 0.13 | Thorn Gully |
| Old Oak Stand | 7 | Oak Tree 1, Bramblewort 0.16, Copper 0.13 | — |
| Goblin Trail | 10 | Goblin 1.2, Bramblewort 0.16, Copper 0.13 | Burnt Clearing |
| Wolf Run | 12 | Forest Wolf 1.2, Bramblewort 0.16, Goblin 0.4 | Howling Ridge |
| Bear Hollow | 13 | Bear 2, Bramblewort 0.16, Goblin 0.4, Forest Wolf 0.8 | Berry Thicket |
| *dungeon entrance* | | SOUTHWOOD_GOBLIN_CAMP | unchanged |

## Reedwater Vale (11 → 6 nodes)

| Node | Exp | Feeds (headline first) | Took in |
|---|---|---|---|
| Mint Shallows | 10 | Reedmint 0.6, River Toad 0.24, Water Strider 0.24 | — |
| Toad Pools | 10 | River Toad 1.8, Water Strider 0.24, Reedmint 0.2 | Lily Marsh, Croaking Reeds |
| Still Pond | 10 | Water Strider 1.8, River Toad 0.24, Reedmint 0.2 | Reed Channel, Glassy Backwater |
| Mudlurc Weir | 11 | Mudlurc Fisher 1.2, River Toad 0.24, Water Strider 0.24 | Fishing Shacks |
| Turtle Rock *(hidden)* | 12 | Snapping Turtle 1, River Toad 0.24, Water Strider 0.24 | — |
| Rusted Bank | 20 | Iron 1, River Toad 0.24, Water Strider 0.24, Mudlurc Fisher 0.8 | — |

## Mudmouth Delta (7 → 4 nodes)

| Node | Exp | Feeds (headline first) | Took in |
|---|---|---|---|
| Silt Flats | 15 | Silt Lily 0.6, Mud Crab 0.4 | — |
| Crab Mudbanks | 15 | Mud Crab 1.8, Silt Lily 0.13 | Low Tide Flats, Drowned Jetty |
| Hippo Wallow | 16 | Mire Hippo 1.2, Mud Crab 0.4, Silt Lily 0.13 | Deep Mire |
| Basking Sandbar | 17 | Crocodile 1, Mud Crab 0.4, Mire Hippo 0.8, Silt Lily 0.13 | — |

## Saltwind Coast (9 → 5 nodes)

| Node | Exp | Feeds (headline first) | Took in |
|---|---|---|---|
| Salt Marsh | 20 | Saltwort 0.6, Shore Crab 0.3 | — |
| Tidepools | 20 | Shore Crab 1.8, Saltwort 0.2 | Shingle Beach, Wreck Cove |
| Naga Grotto | 21 | Naga 1.2, Shore Crab 0.3, Saltwort 0.2 | Coral Steps |
| Surge Rocks | 22 | Tidal Elemental 1.2, Shore Crab 0.3, Naga 0.4 | Foam Point |
| Serpent's Reach *(hidden)* | 23 | Sea Serpent 1, Shore Crab 0.3, Naga 0.4, Tidal Elemental 0.8 | — |

## Darkwood Forest (15 → 7 nodes)

| Node | Exp | Feeds (headline first) | Took in |
|---|---|---|---|
| Weeping Willows | 20 | Willow Tree 1.8, Giant Bat 0.2, Giant Spider 0.27 | Black Creek Bend, Willow Hollow |
| Bat Roost | 20 | Giant Bat 1.8, Willow Tree 0.2, Giant Spider 0.27 | Hollow Oak, Dark Canopy |
| Webbed Glade | 20 | Giant Spider 1.2, Willow Tree 0.2, Giant Bat 0.2 | Silk Thicket |
| Duskthorn Briar | 21 | Duskthorn 1, Willow Tree 0.2, Giant Bat 0.2 | — |
| Barrow Mounds | 23 | Skeleton 2, Willow Tree 0.2, Giant Bat 0.2 | Old Battlefield |
| Rotting Glade | 24 | Zombie 2, Willow Tree 0.2, Giant Bat 0.2 | Sunken Graves |
| Charred Seam | 40 | Coal Vein 2, Willow Tree 0.2, Giant Bat 0.2, Giant Spider 0.27 | Old Charcoal Pit |

## Swamp (20 → 9 nodes)

| Node | Exp | Feeds (headline first) | Took in |
|---|---|---|---|
| Bog Woods | 25 | Bog Tree 1.8, Mudlurc 0.15, Slime 0.4 | Drowned Grove, Stilt Roots |
| Mudlurc Burrows | 25 | Mudlurc 1.8, Bog Tree 0.15, Slime 0.4 | Sucking Mud, Reed Huts |
| Slime Pits | 25 | Slime 1.8, Bog Tree 0.15, Mudlurc 0.15 | Green Pools, Bubbling Mire |
| Crow Gibbet | 25 | Carrion Crow 3, Bog Tree 0.15, Mudlurc 0.15 | Dead Tree Roost, Carrion Field |
| Mirecap Rings | 25 | Mirecap 1, Bog Tree 0.15, Mudlurc 0.15 | — |
| Spore Hollow | 26 | Fungal Monster 3, Bog Tree 0.15, Mudlurc 0.15 | Fungal Grotto, Puffball Glen |
| Ooze Sink | 27 | Ooze 2, Bog Tree 0.15, Mudlurc 0.15 | Tar Seep |
| Murkjaw Pool | 28 | Murkjaw 1, Bog Tree 0.15, Mudlurc 0.15 | — |
| Moss-grown Ruin *(hidden)* | 29 | Moss Golem 1, Bog Tree 0.15, Mudlurc 0.15, Slime 0.4 | — |

## Maplewater Lake (6 → 4 nodes)

| Node | Exp | Feeds (headline first) | Took in |
|---|---|---|---|
| Red Maple Shore | 30 | Maple Tree 1.8, Tree 0.13, Oak Tree 0.13, Willow Tree 0.13 | Sugar Grove, Lakeside Maples |
| Fisher's Copse | 30 | Tree 0.6, Maple Tree 0.4, Oak Tree 0.13, Willow Tree 0.13 | — |
| Lone Oak Point | 30 | Oak Tree 0.6, Maple Tree 0.4, Tree 0.13, Willow Tree 0.13 | — |
| Willow Inlet | 30 | Willow Tree 0.6, Maple Tree 0.4, Tree 0.13, Oak Tree 0.13 | — |

## Yew Grove (4 → 2 nodes)

| Node | Exp | Feeds (headline first) | Took in |
|---|---|---|---|
| Elder Yews | 40 | Yew Tree 1.8, Maple Tree 0.4 | Yew Circle, Shrine Path |
| Maple Edge | 40 | Maple Tree 0.6, Yew Tree 1.2 | — |

## Magic Grove (5 → 3 nodes)

| Node | Exp | Feeds (headline first) | Took in |
|---|---|---|---|
| Glimmering Ring | 55 | Glimmercap 0.6, Magic Tree 0.6, Yew Tree 0.2 | — |
| Witchlight Trees | 55 | Magic Tree 1.8, Glimmercap 0.2, Yew Tree 0.2 | Glowing Heart, Silver Boughs |
| Old Yew Gate | 55 | Yew Tree 0.6, Magic Tree 0.6, Glimmercap 0.2 | — |

## Forest Mine (10 → 6 nodes)

| Node | Exp | Feeds (headline first) | Took in |
|---|---|---|---|
| Copper Gallery | 1 | Copper 1.8, Giant Spider 0.16 | Upper Drift, Cart Tunnel |
| Web Shaft | 18 | Giant Spider 1.2, Copper 0.24 | Collapsed Crosscut |
| Geode Pocket *(hidden)* | 19 | Gem Vein 1, Copper 0.24, Giant Spider 0.16 | — |
| Iron Seam | 20 | Iron 1.2, Copper 0.24, Giant Spider 0.16 | Pump Shaft |
| Glittering Stope | 25 | Gold Vein 1, Copper 0.24, Giant Spider 0.16 | — |
| Coal Face | 40 | Coal Vein 1, Copper 0.24, Giant Spider 0.16, Iron 0.8 | — |

## Forest Mine Depths (8 → 5 nodes)

| Node | Exp | Feeds (headline first) | Took in |
|---|---|---|---|
| Lower Iron Seam | 20 | Iron 1.8, Gold Vein 0.1 | Flooded Drift, Rust Chamber |
| Gold Stope | 25 | Gold Vein 0.6, Iron 0.3 | — |
| Crystal Pocket *(hidden)* | 30 | Gem Vein 1, Iron 0.3, Gold Vein 0.1 | — |
| Deep Coal Face | 40 | Coal Vein 1.2, Iron 0.3, Gold Vein 0.1 | Black Gallery |
| Blue Seam | 60 | Mithril Vein 1, Iron 0.3, Coal Vein 0.8, Gold Vein 0.1 | — |

## Challenging Mountain (6 → 3 nodes)

| Node | Exp | Feeds (headline first) | Took in |
|---|---|---|---|
| Copper Scree | 1 | Copper 1.2, Tree 0.4 | Switchback Cut |
| Pine Slope | 30 | Tree 1.2, Copper 0.4 | Scrub Ledge |
| Goblin Lookout | 33 | Goblin 2, Copper 0.4, Tree 0.4 | Rock Shelter |

## Foothills (15 → 8 nodes)

| Node | Exp | Feeds (headline first) | Took in |
|---|---|---|---|
| Snake Rocks | 35 | Rattlesnake 1.8, Orc 0.17 | Sunbaked Wash, Rattling Grass |
| Orc Camp | 35 | Orc 1.8, Rattlesnake 0.17 | War Path, Burned Farmstead |
| Bluestem Meadow | 36 | Bluestem 1, Rattlesnake 0.17, Orc 0.17 | — |
| Sabertooth Den | 37 | Sabertooth 1.2, Rattlesnake 0.17, Orc 0.17 | Tall Grass |
| Centaur Range | 37 | Centaur 2, Rattlesnake 0.17, Orc 0.17 | Thunder Plain |
| Whirlwind Flats | 38 | Dust Devil 1, Rattlesnake 0.17, Orc 0.17 | — |
| Storm-split Boulder | 60 | Mithril Vein 2, Rattlesnake 0.17, Orc 0.17 | Prairie Sinkhole |
| Tempest Crater *(hidden)* | 70 | Adamantite Vein 1, Rattlesnake 0.17, Orc 0.17, Sabertooth 0.8 | — |

## Copperdust Flats (10 → 5 nodes)

| Node | Exp | Feeds (headline first) | Took in |
|---|---|---|---|
| Panning Creek | 25 | Gold Vein 1.2, Rattlesnake 0.3 | Gold Bluff |
| Dust Burrows | 35 | Rattlesnake 1.8, Gold Vein 0.27 | Cracked Basin, Scrub Wash |
| Scorpion Hollows | 36 | Giant Scorpion 1.8, Rattlesnake 0.3, Gold Vein 0.27 | Red Dunes, Bone Field |
| Glass Sands *(hidden)* | 37 | Gem Vein 1, Rattlesnake 0.3, Giant Scorpion 0.6 | — |
| Dust Bowl | 38 | Dust Devil 1, Rattlesnake 0.3, Giant Scorpion 0.6, Gold Vein 0.27 | — |

## Mistgrave Hollow (11 → 5 nodes)

| Node | Exp | Feeds (headline first) | Took in |
|---|---|---|---|
| Ossuary | 35 | Restless Skeleton 1.8, Zombie 0.3 | Broken Crypts, Bone Road |
| Open Graves | 35 | Zombie 1.8, Restless Skeleton 0.3 | Plague Pit, Mourners' Lane |
| Ghoul Warrens | 37 | Grave Ghoul 1.2, Restless Skeleton 0.3, Zombie 0.3 | Charnel House |
| Weeping Chapel | 37 | Wailing Banshee 2, Restless Skeleton 0.3, Zombie 0.3 | Bell Tower |
| Mistmere | 38 | Mist Wraith 1, Restless Skeleton 0.3, Zombie 0.3, Grave Ghoul 0.8 | — |

## Ironroot Hills (11 → 6 nodes)

| Node | Exp | Feeds (headline first) | Took in |
|---|---|---|---|
| Hill Coal Seam | 40 | Coal Vein 1.2, Rock Ram 0.24 | Charcoal Kilns |
| Ram Ledges | 50 | Rock Ram 1.8, Coal Vein 0.16 | Butting Crags, High Pasture |
| Troll Bridge | 52 | Troll 1.2, Rock Ram 0.24, Coal Vein 0.16 | Troll Caves |
| Living Rock | 52 | Earth Elemental Uncommon 2, Rock Ram 0.24, Coal Vein 0.16 | Tremor Field |
| Giant's Seat | 55 | Hill Giant 1, Rock Ram 0.24, Coal Vein 0.16 | — |
| Ironroot Outcrop | 70 | Adamantite Vein 1, Rock Ram 0.24, Coal Vein 0.16, Troll 0.8 | — |

## Ironroot Mine (7 → 4 nodes)

| Node | Exp | Feeds (headline first) | Took in |
|---|---|---|---|
| Main Coal Gallery | 40 | Coal Vein 1.8, Mithril Vein 0.27 | Lamp Room Seam, Fire-damp Drift |
| Mithril Stope | 60 | Mithril Vein 1.2, Coal Vein 0.4 | Silver Vein |
| Green Seam | 70 | Adamantite Vein 0.6, Coal Vein 0.4, Mithril Vein 0.27 | — |
| Runic Vault *(hidden)* | 80 | Runite Vein 1, Coal Vein 0.4, Mithril Vein 0.27, Adamantite Vein 0.4 | — |

## Redwall Bluffs (10 → 6 nodes)

| Node | Exp | Feeds (headline first) | Took in |
|---|---|---|---|
| Bloodroot Terrace | 50 | Bloodroot 0.6, Cliff Chimera 0.24, Giant Scorpion 0.16 | — |
| Red Sand Nests | 50 | Giant Scorpion 1.2, Cliff Chimera 0.24, Bloodroot 0.2 | Sunstone Ledge |
| Chimera Aerie | 50 | Cliff Chimera 1.8, Giant Scorpion 0.16, Bloodroot 0.2 | Cliff Face, Broken Arch |
| Basilisk Lair | 52 | Basilisk 1.2, Cliff Chimera 0.24, Giant Scorpion 0.16 | Petrified Gully |
| Roc Nest | 55 | Roc Fledgling 1, Cliff Chimera 0.24, Giant Scorpion 0.16 | — |
| Redwall Seam | 70 | Adamantite Vein 1, Cliff Chimera 0.24, Giant Scorpion 0.16, Basilisk 0.8 | — |

## Greyspine Mountain (13 → 7 nodes)

| Node | Exp | Feeds (headline first) | Took in |
|---|---|---|---|
| Greyspine Coal | 40 | Coal Vein 1.2, Troll 0.2 | Black Scar |
| Troll Hold | 70 | Troll 1.8, Minotaur 0.24, Coal Vein 0.27 | Cave Mouth, Boulder Field |
| Labyrinth Gate | 70 | Minotaur 1.8, Troll 0.2, Coal Vein 0.27 | Horned Pass, Bull Ring |
| Spine Seam | 70 | Adamantite Vein 1, Troll 0.2, Minotaur 0.24 | — |
| Ogre Kitchen | 72 | Ogre 2, Troll 0.2, Minotaur 0.24 | Rubble Valley |
| Golem Quarry | 75 | Stone Golem 1, Troll 0.2, Minotaur 0.24 | — |
| Rune Ledge | 80 | Runite Vein 1, Troll 0.2, Minotaur 0.24, Coal Vein 0.27 | — |

## Ashridge Mountains (13 → 7 nodes)

| Node | Exp | Feeds (headline first) | Took in |
|---|---|---|---|
| Ash Coal Seam | 40 | Coal Vein 1.2, Mithril Vein 0.4 | Smoking Cut |
| Cinder Seam | 60 | Mithril Vein 0.6, Coal Vein 0.2 | — |
| Gargoyle Spires | 70 | Gargoyle 1.8, Dark Wizard 0.3, Coal Vein 0.2 | Ruined Cathedral, Ash Gutters |
| Wizard's Tower | 70 | Dark Wizard 1.8, Gargoyle 0.3, Coal Vein 0.2 | Ritual Circle, Ember Library |
| Shifting Scree | 72 | Earth Elemental 2, Gargoyle 0.3, Dark Wizard 0.3 | Stone Heart |
| Ember Vent | 75 | Fire Elemental 1, Gargoyle 0.3, Dark Wizard 0.3 | — |
| Ashen Rune Vein | 80 | Runite Vein 1, Gargoyle 0.3, Dark Wizard 0.3, Coal Vein 0.2 | — |

## Frostcrown Peaks (11 → 6 nodes)

| Node | Exp | Feeds (headline first) | Took in |
|---|---|---|---|
| Icebound Rune | 80 | Runite Vein 0.6, Ogre 0.24 | — |
| Frostbloom Shelf | 90 | Frostbloom 1, Ogre 0.24, Water Elemental 0.3 | — |
| Ogre Igloos | 90 | Ogre 1.8, Water Elemental 0.3, Runite Vein 0.13 | Frozen Camp, Bone Drift |
| Meltwater Falls | 90 | Water Elemental 1.8, Ogre 0.24, Runite Vein 0.13 | Ice Lake, Frozen Spring |
| Frost Wyrm Scar *(hidden)* | 90 | Dragonite Vein 1, Ogre 0.24, Water Elemental 0.3 | — |
| Yeti Caves | 92 | Yeti 2, Ogre 0.24, Water Elemental 0.3, Runite Vein 0.13 | Whiteout Ridge |

## Stormcrown Peaks (8 → 5 nodes)

| Node | Exp | Feeds (headline first) | Took in |
|---|---|---|---|
| Lightning Rune | 80 | Runite Vein 0.6, Griffin 0.3 | — |
| Griffin Eyries | 90 | Griffin 1.8, Runite Vein 0.1, Dragonite Vein 0.4 | Wind Shelf, Thunder Crag |
| Stormscar | 90 | Dragonite Vein 0.6, Griffin 0.3, Runite Vein 0.1 | — |
| Roc Heights | 92 | Roc 1.2, Griffin 0.3, Runite Vein 0.1 | Storm Nest |
| Wyvern Spire *(hidden)* | 95 | Wyvern 1, Griffin 0.3, Roc 0.8, Runite Vein 0.1 | — |

## Moltenspire Peaks (9 → 6 nodes)

| Node | Exp | Feeds (headline first) | Took in |
|---|---|---|---|
| Molten Rune | 80 | Runite Vein 0.6, Fire Elemental 0.24 | — |
| Emberroot Vents | 90 | Emberroot 0.6, Fire Elemental 0.24, Runite Vein 0.08 | — |
| Lava Rivers | 90 | Fire Elemental 1.8, Runite Vein 0.08, Emberroot 0.4 | Ember Fields, Flame Pits |
| Dragonite Caldera | 90 | Dragonite Vein 1, Fire Elemental 0.24, Runite Vein 0.08 | — |
| Drake Roost | 92 | Drake 1.2, Fire Elemental 0.24, Runite Vein 0.08 | Obsidian Ridge |
| Forgotten Forge *(hidden)* | 95 | Iron Golem 1, Fire Elemental 0.24, Drake 0.8, Runite Vein 0.08 | — |

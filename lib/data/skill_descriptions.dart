import 'skill_data.dart';

/// Plain-language skill blurbs for the skill page's info popup. Each is a few
/// short paragraphs; one that opens with a label in [kSkillDescriptionLabels]
/// ("What it does:", "How to train:") has that label shown in bold.
const List<String> kSkillDescriptionLabels = [
  'What it does:',
  'Good to know:',
  'How to train:',
];

const Map<SkillId, String> kSkillDescriptions = {
  SkillId.STAMINA:
      'Stamina is how long you can keep pushing hard. Boosting spends it.\n\n'
      'What it does: Every point of stamina adds 10 to your stamina bar. Hold '
      'the action button to boost your action speed. The boost drains stamina, '
      'and when the bar hits zero the boost stops.\n\n'
      'Good to know: Pair it with speed or strength, since a bigger boost '
      'burns stamina faster. Stamina potions and fires built with Dry Twigs '
      'raise it for a while.\n\n'
      'How to train: Boost. You earn xp for every second your boost bar is '
      'above empty.',
  SkillId.SPEED:
      'Speed is how fast you work. It powers the fast stance.\n\n'
      'What it does: In the fast stance, each point of speed makes your '
      'actions quicker, and it makes your boost stronger too. Travel is '
      'faster as well.\n\n'
      'Good to know: Light tools like a dagger use all of your speed. Heavy '
      'ones like a greatsword use only half. A stronger boost burns stamina '
      'faster. Speed potions and fires built with Dry Leaves raise it for a '
      'while.\n\n'
      'How to train: Boost while in the fast stance. The harder you boost, '
      'the more xp you get.',
  SkillId.STRENGTH:
      'Strength is raw power. It powers every stance except fast.\n\n'
      'What it does: In the offensive, defensive and strong stances, strength '
      'adds points to the skill you are using: attack, defence, or '
      'mining, woodcutting and fishing. Boosting adds even more. In the '
      'offensive and strong stances it also raises your biggest hit.\n\n'
      'Good to know: Heavy weapons like a greatsword make the most of '
      'strength. Strength potions and fires built with Acorns raise it for a '
      'while.\n\n'
      'How to train: Boost while in any stance except fast. You earn xp for '
      'every second you boost.',
  SkillId.RECOVERY:
      'Recovery is how quickly you catch your breath.\n\n'
      'What it does: It refills your stamina bar over time. Each point '
      'restores half a stamina per second. It only works while you are not '
      'boosting.\n\n'
      'Good to know: It keeps refilling while you are away from the game. '
      'Recovery potions and fires built with Pine Resin raise it for a '
      'while.\n\n'
      'How to train: Spend stamina by boosting, then let it refill. You earn '
      '1 xp for every point of stamina you get back.',
  SkillId.EXPLORATION:
      'Exploration is knowing where to look. It finds the monsters, ore, '
      'trees and herbs in each zone, and the roads between zones.\n\n'
      'What it does: Exploring turns up things to fight and gather in the '
      'zone you are in. Some roads on the map stay hidden until your '
      'exploration is high enough to find them. Rare finds need a higher '
      'level too.\n\n'
      'Good to know: The higher you are above a zone\'s level, the more each '
      'explore finds. Scouting maps run a stretch of exploring at once, but '
      'give no xp.\n\n'
      'How to train: Explore. Each explore pays xp for its first find. '
      'Travelling pays nothing.',
  SkillId.HITPOINTS:
      'Hitpoints is how much damage you can take.\n\n'
      'What it does: Each point is worth 3 health. A new character has 10 '
      'hitpoints, or 30 health. Health does not refill by itself. It carries '
      'from fight to fight and comes back from food and healing potions.\n\n'
      'Good to know: If a hit takes you to 0 health you die. You go back to '
      'the map with 1 health. Auto-eat eats your equipped food when your '
      'health drops low (75% by default). More health gives your food more '
      'room to keep up.\n\n'
      'How to train: Fight. You earn 1 xp for every 3 damage you deal.',
  SkillId.ATTACK:
      'Attack is how well you hit. It decides how often you land a hit and '
      'how hard it is.\n\n'
      'What it does: Your attack is measured against the monster\'s defence. '
      'If they are equal, you hit 7 swings in 10. Higher attack hits more '
      'often and harder.\n\n'
      'Good to know: Your weapon sets your base damage. Slow weapons hit '
      'harder, and fast ones hit more often. The offensive stance adds '
      'strength to your attack. Attack gear, potions and fires built with Oak '
      'Galls raise it.\n\n'
      'How to train: Fight. You earn 1 xp for each point of damage. The '
      'offensive stance sends it all to attack. The fast stance splits it '
      'with defence. The defensive stance sends none.',
  SkillId.RANGED:
      'Ranged is your skill with bows and other ranged weapons. It decides '
      'how often your shots land and how hard they hit.\n\n'
      'How to train: Land ranged hits in combat.',
  SkillId.MAGIC:
      'Magic is your skill with spells. It decides how often your spells '
      'land and how hard they hit.\n\n'
      'How to train: Cast spells in combat.',
  SkillId.DEFENCE:
      'Defence is how well you avoid and soften hits.\n\n'
      'What it does: Your defence is measured against the monster\'s attack. '
      'The higher it is, the less often you get hit, and the less damage '
      'each hit does. Armour adds defence.\n\n'
      'Good to know: It helps most against monsters near your level. The '
      'defensive stance adds strength to your defence. Defence potions and '
      'fires built with Tree Bark raise it. Getting hit less means eating '
      'less food.\n\n'
      'How to train: Fight in the defensive stance, which gives 1 xp for each '
      'point of damage you deal. The fast stance gives half. The offensive '
      'stance gives none.',
  SkillId.WOODCUTTING:
      'Woodcutting is how you chop trees. Every log comes from here.\n\n'
      'What it does: Equip an axe and chop. Trees have health, and you wear '
      'it down with each hit. When a tree falls you get its logs. Better '
      'trees give better logs.\n\n'
      'Good to know: A better axe hits harder but needs a higher level. '
      'Nearly every log comes with a reagent for fires. Now and then you '
      'find a bird\'s nest with extra rewards inside. The strong stance '
      'makes you chop harder, and the fast stance makes you chop more '
      'often.\n\n'
      'How to train: Chop trees. You earn 1 xp for each point of damage you '
      'do to a tree.',
  SkillId.MINING:
      'Mining is how you break ore and gems out of rock. Smiths need it for '
      'every bar.\n\n'
      'What it does: Equip a pickaxe and strike a vein. When its health runs '
      'out, you get the ore. Tougher veins hold better ore, so you will find '
      'copper first. Exploration decides which veins you can find.\n\n'
      'Good to know: A better pickaxe hits harder but needs a higher level. '
      'Veins sometimes give gems too. Now and then you find a geode with '
      'extra rewards inside. The strong stance makes you strike harder, and '
      'the fast stance makes you strike more often.\n\n'
      'How to train: Mine veins. You earn 1 xp for each point of damage you '
      'do to a vein.',
  SkillId.FISHING:
      'Fishing is how you catch fish for cooking. The deep water hides '
      'treasure too.\n\n'
      'What it does: Equip a rod and cast at a fishing spot. Each spot needs '
      'its own fishing level. Spots never run dry. You can catch several '
      'fish in one cast.\n\n'
      'Good to know: Your level decides which fish will bite. Gear and '
      'potions help you catch more, but they cannot let a better fish bite. '
      'Now and then you reel in junk, a reagent, or a sunken cache. The '
      'strong stance makes your cast stronger.\n\n'
      'How to train: Catch fish. Each fish pays its own xp, and better fish '
      'pay more.',
  SkillId.HERBALISM:
      'Herbalism is how you pick herbs. Every potion starts with one.\n\n'
      'What it does: You pick herbs by hand, no tool needed. Each herb needs '
      'its own level, starting with Guam Leaf at level 1. A pick gets up to '
      'six herbs, and sometimes none.\n\n'
      'Good to know: The higher your Herbalism, the more you get per pick. '
      'The best herbs are hard to pick at first, so grow into them. Gear and potions can let you pick an herb early. A '
      'patch runs out eventually, so explore the zone to find more.\n\n'
      'How to train: Pick herbs. Each herb pays its own xp, and better herbs '
      'pay more.',
  SkillId.FIREMAKING:
      'Firemaking is how you build fires. Fires cook your food and can boost '
      'your stats.\n\n'
      'What it does: Build fires at a firepit, no tool needed. A cookfire '
      'uses two logs. It lets you cook and gives a small boost to cooking '
      'and hitpoints. A bonfire uses five logs and one reagent. The reagent '
      'picks which stat it boosts, and the wood decides how much. Better wood '
      'gives a bigger boost.\n\n'
      'Good to know: Fire boosts only work in the zone where the fire is, '
      'and end when it burns out. Each firemaking level above a fire\'s '
      'requirement makes it burn 1% longer.\n\n'
      'How to train: Build fires. Each one pays xp, and better wood pays '
      'more.',
  SkillId.LEATHERWORKING:
      'Leatherworking turns monster hides into armour.\n\n'
      'What it does: Monsters drop hides when you defeat them. Stronger '
      'monsters drop better hides. Tan a hide at a tannery to make leather, '
      'then stitch leather into armour. Each type of leather needs its own '
      'level, from Rough at level 1 up to Mythic at level 99.\n\n'
      'Good to know: Leather armour is built to hit well and protect a '
      'little. Plate armour protects more. Each piece comes out with a '
      'rarity, and a better rarity means better stats. Tanning can give '
      'bonus leather.\n\n'
      'How to train: Tan hides and stitch armour. Better leather pays more '
      'xp.',
  SkillId.BLACKSMITHING:
      'Blacksmithing turns ore into metal bars, and bars into tools, weapons '
      'and armour.\n\n'
      'What it does: Smelt ore into bars, then forge bars into gear. Each '
      'metal needs its own level, from copper at level 1 up to dragon at '
      'level 90. Gold makes the rings and necklaces that jewelcrafters '
      'use.\n\n'
      'Good to know: Each piece comes out with a rarity. A higher level '
      'gives you better odds at rare pieces, and rarer pieces have better '
      'stats. Bars have no rarity, so a good roll gives you extra bars '
      'instead.\n\n'
      'How to train: Smelt and forge. Better metals pay more xp, and big '
      'pieces pay more than small ones.',
  SkillId.TAILORING:
      'Tailoring is how you weave cloth armour for magic fighters at a '
      'loom.\n\n'
      'How to train: Craft cloth gear.',
  SkillId.ENCHANTING:
      'Enchanting breaks gear down into magic, and uses that magic to add '
      'bonus stats to gear you keep.\n\n'
      'What it does: At an enchanting bench you work on one piece of gear at '
      'a time, worn or in your bag. Disenchanting destroys the piece and '
      'gives you materials. The rarer the piece, the better the materials. '
      'Enchanting spends materials to add bonus stat points to a piece. '
      'The stats are random. Enchanting again replaces the old enchant.\n\n'
      'Good to know: Better enchants need a higher level. Disenchanting '
      'gives more materials the higher your level is.\n\n'
      'How to train: Enchant and disenchant gear.',
  SkillId.JEWELCRAFTING:
      'Jewelcrafting sets gems into gold jewellery, so the wearer gets the '
      'gem\'s power.\n\n'
      'What it does: Set one gem into a gold ring or necklace. You make the '
      'gold jewellery with blacksmithing. The type of gem picks the stat: '
      'topaz for speed, sapphire for stamina, emerald for recovery, ruby for '
      'strength, diamond for defence and dragonstone for attack. Onyx gives '
      'extra xp from everything you do.\n\n'
      'Good to know: Gems come in six cuts. A fancier cut gives a stronger '
      'piece but needs a higher level. Gems come from mining. Each piece '
      'comes out with a rarity, and a higher level gives better odds.\n\n'
      'How to train: Set gems. Fancier cuts pay far more xp.',
  SkillId.FLETCHING:
      'Fletching is how you craft bows and staves from logs at a fletching '
      'station.\n\n'
      'How to train: Craft ranged weapons and staves.',
  SkillId.COOKING:
      'Cooking turns raw fish and meat into food. Food heals you in a '
      'fight.\n\n'
      'What it does: Cook at a firepit with a cookfire burning. If none is '
      'lit, it lights your chosen one first. Each food needs its own level. '
      'Fish need the fishing level that catches them, and meat needs the '
      'level of the monster it came from. Better food heals more.\n\n'
      'Good to know: Food can burn, and burnt food is wasted. At a recipe\'s '
      'level half of it burns. The more levels above it you are, the less '
      'burns, but a little always can. A cookfire\'s cooking bonus, potions '
      'and gear all help.\n\n'
      'How to train: Cook. You earn xp even when the food burns.',
  SkillId.ALCHEMY:
      'Alchemy turns herbs and reagents into potions. A potion gives you a '
      'short boost wherever you go.\n\n'
      'What it does: At an alchemy station, one herb and one reagent make '
      'a potion. The herb sets how strong it is, and the reagent picks the '
      'stat. Guam Leaf makes minor potions from level 1, and better herbs '
      'make stronger ones. Reagents come from monsters, veins and '
      'water.\n\n'
      'Good to know: A potion lasts 3 minutes. Drinking another of the same '
      'kind adds time instead of restarting it. Auto-drink keeps your chosen '
      'potions up while you work. A good brew can give extra potions.\n\n'
      'How to train: Brew potions. Stronger potions pay more xp.',
};

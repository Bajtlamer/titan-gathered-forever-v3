# Titan Gathered Forever 0.6.45

Update from 0.6.44. This text is the changelog for the release page.

This version records every chest and object you open and every lock you pick, with the place, the loot and your Lockpicking skill.

## Added

- **Chests and locks picked** (core). Every chest or other object you open and every lock you pick is recorded for each character:
  - when and where: the zone and coordinates; inside instances only the zone;
  - the object (name and ID) or the lockbox in your bags;
  - the spell that opened it (Pick Lock or Opening);
  - your Lockpicking skill before the pick and the skill gained;
  - the Lockpicking the lock requires;
  - the items and the money inside.

  A failed pick is kept with the game's reason, when the game gives one. Herbs, ore, skinning and fishing keep their own records and are not counted here.
- **Journal view Chests.** One row per opening: when, object, zone, coordinates, opened with, skill with the gain, items, money and character. Hover a row for the loot and the skill details; click it to show the place on the world map. The footer sums the locks picked, the Lockpicking gained and the money.
- **Map pins for opened chests.** One chest pin per object and place, from every character of the realm, showing how often it was opened and the Lockpicking its lock requires. Show opened chests (in the map pin settings, on the Options page and in the minimap menu) hides the pins; recording goes on.
- **Lock requirements from a Classic database.** WoW Forever does not show the lock's skill in the object's tooltip, so it comes from a Classic lock database: 84 chests and doors, and 23 lockboxes. The tooltip marks it as Classic data until it is confirmed in game.

## Upgrading

Install the core and the modules together; all must be 0.6.45. Restart WoW after installing, because the core has new files. Nothing recorded is lost; the Chests view starts empty and fills as you open chests.

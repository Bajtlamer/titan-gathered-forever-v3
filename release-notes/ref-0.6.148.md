# Titan Gathered Forever 0.6.148

Update from 0.6.144. This text is the changelog for the release page.

This version opens every window on the character you play: its own data, its own professions and content up to its own level, and every value the addon does not know reads "n/a". Crafting profit gains a Gathered materials view that tells which herbs, ores, hides and fish pay best on the auction house.

It also fixes three bugs: My professions listed every trainer and recipe on a character with no profession, a profession switched off stopped the recording of its trainers, recipe vendors and auction prices, and Crafting profit priced every recipe on opening (a lag) for a character with nothing read. Each fix is described under Fixed below.

## Added

- **Gathered materials in Crafting profit.** The scope choice offers My recipes, All recipes and Gathered materials. Gathered materials lists every herb, ore, stone, hide and fish of the installed gathering modules that no recipe makes (a smelted bar stays a recipe): its profession, the lowest Herbalism or Mining skill of a node that gives it, the auction price after the fee, the number of auctions, what a vendor pays, where it sells better, the value of one gather (what a node, corpse or catch gave on average in your observations, at the best price) and the count in your bags. Best price first; every column sorts; My professions, the thin-market rule and the search work as for recipes.
- **Up to my level and Up to my skill.** Creatures, Rare creatures and Quests have a level filter, Unlearned recipes a skill filter. A row without a known level stays; a list the filter alone empties says so.

## Changed

- **This character by default.** Every character choice opens on This character and lists it first: the Journal (levels, deaths, reputation, chests, creatures, creature drops, rare creatures), Quests, Instances and Economy now too. A list that is empty only for this character says "Nothing recorded for this character. Choose All characters."
- **My professions and My recipes by default.** Trainers, Unlearned recipes and Crafting profit open on My professions: only the professions the character has; none gives an empty list with a note. Crafting profit opens on My recipes. Creatures, Rare creatures and Quests open on Up to my level, Unlearned recipes on Up to my skill.
- **Profession switches per character.** The switches of the profession modules (material list and reports), the gathering spots, the trainer and vendor pins and the sparkle belong to each character. Without a hand choice a switch follows the professions the character has learned, and a profession learned later turns on by itself. A switch you had turned off before stays off on every character. The Options panel and the Titan menu change the switches of the character playing; the settings export carries them.
- **Switches hide display only.** A profession switched off no longer leaves the catalogue: item tooltips, the crafting plan, Unlearned recipes, Trainers, Crafting profit and the auction reagents keep every installed profession.
- **n/a for unknown values.** Prices, counts, recipe skills, quest titles, sale dates, boss totals, the Economy window ("Unavailable" before), Crafting profit and the reagent window ("-" before), Lifetime materials and Profession statistics ("No price" before) read "n/a". Chat answers to a mistyped command and the statistics export file are unchanged.

## Fixed

- **My professions listed everything on a character with no profession.** The Trainers list showed every trainer, and Unlearned recipes and Crafting profit every recipe, because an empty list of professions was taken for "not reported yet". My professions now uses exactly the professions the game lists for the character; with none the list is empty and says "This character has no profession learned. Choose All professions."
- **A profession switched off stopped recording.** Its trainers and recipe vendors were not recorded when their window opened, and the auction scan kept only a short price for its reagents. Recording no longer depends on any switch.
- **Crafting profit lagged on opening.** For a character with no profession read it showed All recipes and priced every recipe of every profession. It opens on My recipes and My professions now and prices only those.

## Known limitations

- The level filter of Creatures uses the lowest level a creature was seen at; Instances have no level filter, because the addon holds no level range of the instances.
- Per gather needs recorded gathers of the material; until then it reads n/a.

## Upgrading

Install the core and the modules of the same version. This version adds a new file: restart WoW fully (a /reload is not enough). Titan Panel stays optional.

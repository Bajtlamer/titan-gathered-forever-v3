# Titan Gathered Forever 0.6.168

Update from 0.6.152. This text is the changelog for the release page.

This version brings the new Groups module, a buff counter in the Journal, the Adventures window that Instances and Groups share, and a much stricter Gear upgrades list in the Equip Assistant: it offers only real upgrades, follows your choice of melee or spell damage, hides items that cost more and gain less, and always says what it hid and why.

It also fixes seven bugs: Gear upgrades listed weapons weaker than yours, it offered items that lower your damage stat, the Groups module recorded nothing on WoW Forever, the Gear upgrades header raised a Lua error for a caster set to melee, the Buyout column cut off prices in gold, the melee header did not fit, and a worn tool limited the weapon search to tools. Each fix is described under Fixed below.

## Added

- **Groups module (TitanGatheredForever_Groups, new).** Every group from joining to leaving, whether you were invited or did the inviting, in the open world and in dungeons and raids, with each member's time in it; open-world zones, kills, deaths, experience and money; links to the Instances runs it made. A people list per realm, shared by your characters: your star rating and memo, an automatic familiarity (New, Met, Regular, Trusted), the time together and the runs, bosses, wipes and deaths you shared. It is the Groups tab of the Adventures window (`/tgf groups`, or History and sources > Groups); right-click a player to invite, whisper, add a friend, rate or write a memo. Battlegrounds and arenas are not recorded. It has its own CurseForge project.
- **Buff counter.** Every buff you cast on a player outside your group in the open world (cities included) is counted when the cast succeeds: per buff, per player, per zone and per day, with failed casts apart. The Journal has a new Buffs view; hover a row for the players you buffed most. Casts on group members, on yourself, on creatures and inside instances, battlegrounds and arenas are not counted.
- **Damage from (Gear upgrades Options).** Auto, Melee or Spells. Auto guesses from your worn main hand and off hand (spell power, or more Intellect than Strength and Agility, means Spells; Strength, Agility or attack power means Melee) and falls back to the class; hunters stay on ranged damage. Your choice always wins.
- **Hide items that cost more and gain less (Gear upgrades).** An upgrade is hidden when another costs the same or less and gains the same or more, so each step down the cheapest-first list costs more and gains more. The status line says how many were hidden ("1 hidden: dearer, less gain."), hovering it explains every rule the list applies, and Options turns it off.

## Changed

- **Adventures window.** The Instances window is now the Instances tab of the Adventures window, shared with the Groups tab. The core keeps its tab strip empty; the window exists only with a module that adds a tab.
- **Gear upgrades compares a weapon by damage first.** A weapon needs at least the weapon DPS of the one you wear before its stats count, except for spell damage (Spells, or Auto for a mage, priest or warlock), where weapon DPS does not matter. A spell caster is ranked by spell power, and the same spell power with more Intellect is an upgrade too; the wand slot is ranked by wand DPS.
- **An empty Gear upgrades list says why.** It shows how many items were checked and why they failed, one reason a line, and how close the best one came, for example "354 with less spell power (the most for sale: 8, yours: 18)".
- **Short Gain column.** Spell gains read "+3 SP +2 Int"; the row tooltip keeps the full words.
- **Groups artwork** in the painted style of the Quests and Instances icons.

## Fixed

- **Gear upgrades listed weapons weaker than yours.** A weapon with less weapon DPS was offered for one more point of the primary stat (a 7.3 DPS mace in place of an 11.9 DPS staff for +1 Intellect).
- **Gear upgrades offered items that lower your damage stat.** In any slot, an item with less spell power (casters), attack power (melee classes) or ranged attack power (hunters) was offered when it had more of the primary stat. Such items are no longer offered, weapons included.
- **The Groups module recorded nothing on WoW Forever.** The client gives an empty realm name, which the module took for an unknown character. An empty realm now counts as your realm, as in the Instances module.
- **A Lua error in the Gear upgrades header for a caster set to melee.** A mage, priest or warlock with Damage from on Melee, or holding a Strength weapon, raised an error when searching a weapon slot.
- **The Buyout column cut off prices in gold** ("29g 20s 37..."). A price of a gold or more is shown without its copper in the list; the tooltip keeps the exact buyout.
- **The melee header did not fit its three lines** ("Nothing with..."). It now reads "that adds damage (weapon DPS + attack power / 14)".
- **A worn tool limited the weapon search to tools.** With a skinning knife or mining pick (Miscellaneous weapons) or a fishing pole worn, "Like the worn one" found only other tools. A tool names no weapon type, so every learned type is searched, as for an empty hand.

## Known limitations

- Recording groups and counting buffs pass the automated tests and the Groups module starts correctly on WoW Forever, but neither has yet recorded a group or a buff in the game. Please report what you see; with Debug mode on (Options), the debug log notes why a group or a cast was or was not recorded.
- Holy and shadow spell damage on items ("of Holy Wrath", "of Shadow Wrath") is not counted as spell power in Gear upgrades.
- Gear upgrades compares a one-hand weapon on its own: it does not add an off-hand item when it replaces a two-hand weapon.

## Upgrading

Install the core and the modules of the same version; Instances and Groups need the core 0.6.168 for the Adventures window. Restart WoW once, as the Groups module and its artwork are new files. Titan Panel stays optional.

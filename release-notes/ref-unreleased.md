# Unreleased development updates

Updated 2026-12-27. Versions up to 0.6.168 are published (released 2026-12-27) in release-notes/ref-0.6.168.md, with module notes for Equip Assistant, Groups and Instances (0.6.152 in release-notes/ref-0.6.152.md, with module notes for Auction house; 0.6.150 in release-notes/ref-0.6.150.md; 0.6.148 in release-notes/ref-0.6.148.md, with module notes for Quests, Instances and Auction house; 0.6.144 in release-notes/ref-0.6.144.md, 0.6.119 in release-notes/ref-0.6.119.md, 0.6.116 in release-notes/ref-0.6.116.md, 0.6.111 in release-notes/ref-0.6.111.md, 0.6.99 in release-notes/ref-0.6.99.md, 0.6.70 in release-notes/ref-0.6.70.md, 0.6.65 in release-notes/ref-0.6.65.md, 0.6.46 in release-notes/ref-0.6.46.md, 0.6.45 in release-notes/ref-0.6.45.md, 0.6.44 in release-notes/ref-0.6.44.md, 0.6.42 in release-notes/ref-0.6.42.md) (0.6.0 in release-notes/ref-0.6.0.md) (Discovery 0.1.8 in release-notes/ref-discovery-0.1.8.md); the sections below up to 0.6.0 are its history. These changes describe source candidates since the latest published versioned notes.

## Release 0.6.168 (released 2026-12-27; notes in release-notes/ref-0.6.168.md and ref-0.6.168-TitanGatheredForever_EquipAssistant.md, ref-0.6.168-TitanGatheredForever_Groups.md, ref-0.6.168-TitanGatheredForever_Instances.md; versions 0.6.153 to 0.6.167 below were internal steps)

Owner's decision: release now although Groups and the buff counter have not yet recorded anything in the game; the notes say so. Groups gets its own CurseForge project (1909773).

### Changed

- **Groups artwork matches the painted module icon set.** Replaced the flat procedural party placeholder with a detailed three-companion emblem in the same beveled gold frame and painterly navy style as Quests and Instances. Updated the master, logo, avatar, 64px icon and in-game addon icon.

## Source 0.6.167

Owner decision: hide items that cost more and gain less, and always say what is applied and why.

### Added

- **Gear upgrades hides items that cost more and gain less.** When another upgrade costs less (or the same) and gains more (or the same), the dearer one is never the better buy and is left out; the same gain at the same price stays. The list stays cheapest first, so each step down costs more and gains more. Example from the owner's hunter: Ranger Bow (+2.4 DPS, 4g 95s) is hidden behind Double-barreled Shotgun (+3.3 DPS, 4g 20s).
- **The status line says what was hidden and why** ("4 upgrades, cheapest first. 1 hidden: dearer, less gain."), and hovering it explains every rule applied to the list: the order, the items hidden as dearer with less gain (or that the rule is off), the Max buyout limit, and where to change each.
- **Options: Hide items that cost more and gain less**, on by default, saved per character.

## Source 0.6.166

### Fixed

- **A tool in the weapon hand limited the search to tools.** With a skinning knife (a Miscellaneous weapon) worn, "Like the worn one" searched only Miscellaneous weapons, so Gear upgrades offered nothing but other tools (owner screenshot: Arclight Spanner, Blacksmith Hammer, Mining Pick, Skinning Knife; no upgrade). A tool or a fishing pole names no weapon type, so "Like the worn one" now searches every learned type, as for an empty hand; the option reads "Like the worn one (a tool: any type)" and the header "Any learned weapon".

## Source 0.6.165

### Fixed

- **A Lua error in the Gear upgrades header for a caster on Melee.** A mage, priest or warlock with Damage from set to Melee, or guessed as melee from a Strength weapon (0.6.162), had no entry in the class wording table, so searching a weapon slot raised an error. The header no longer needs one.
- **The Buyout column cut off prices in gold** ("29g 20s 37..."). A price of a gold or more is shown without its copper in the column (rounded to the silver); the tooltip keeps the exact buyout.
- **The melee header did not fit its three lines** ("Nothing with..."). It now reads "that adds damage (weapon DPS + attack power / 14)"; how each stat turns into attack power stays in the row tooltip. Owner screenshot from a level 30 rogue.

## Source 0.6.164

Owner decision: undo the Intellect exception of 0.6.161.

### Changed

- **No weapon that lowers spell power is offered again.** 0.6.161 let a weapon trade spell power for Intellect; on the live Auction House that listed 60 weapons for a level 18 priest, each losing all 18 spell power of the staff for one or two points of Intellect (the tooltip's own estimate: about -14% spell damage). Intellect gives mana and spell crit, not spell damage, so it cannot make up for it. The header again reads "Nothing with less spell power." and the empty list shows the most spell power for sale against yours. The short Gain column of 0.6.163 stays ("+3 SP +2 Int").

## Source 0.6.163

### Fixed

- **The Gain column showed only "-18 spell po...".** A weapon trading spell power for Intellect had its gain cut off before the Intellect. The column now uses short words with what is gained first: "+5 Int -18 SP", the gain green and the loss red. The tooltip keeps the full words. Owner screenshot: 60 upgrades, each gain cut off.

## Source 0.6.162

Owner decision: Auto guesses from the worn weapon; the player's choice is final. No talent reading.

### Changed

- **Auto in Damage from guesses from the worn weapons.** The main hand and off hand together: spell power, or more Intellect than Strength and Agility, means Spells; Strength, Agility or attack power means Melee. A paladin, shaman or druid with a spell weapon is now ranked by spell power, a priest with a Strength staff by melee damage. Without such stats (or an empty hand) Auto falls back to the class as before; hunters stay on ranged damage. The option reads "Auto (Spells, from your weapon)" and the header "as your worn weapon suggests". Melee or Spells chosen in Options always wins.

## Source 0.6.161

Owner decision: a weapon may lower spell power when it raises Intellect.

### Changed

- **Gear upgrades offers a weapon that trades spell power for Intellect.** In the main hand, off hand and ranged slot, a weapon with less spell power than the worn one is now offered when it has more Intellect; its gain reads like "-8 spell power, +5 Intellect", and it is ranked below every weapon that keeps the spell power. Armor, rings, neck, back and trinkets still may not lower spell power. The header says "Nothing with less spell power unless it adds Intellect." for a weapon slot, and the empty list counts "with less spell power and no more Intellect".

## Source 0.6.160

Owner decision: compare only the chosen weapon with the worn one.

### Removed

- **Off-hand pairs in Gear upgrades (added in 0.6.157).** Owner: pairing a one-hand weapon with an off-hand item in place of a two-hand weapon is too complicated for players to follow. Find upgrades again searches only the chosen slot, and a one-hand weapon is compared on its own with the worn weapon; no second search of the off hand, no "Weapon + Off-hand" rows. The empty-list note keeps the most damage stat for sale against yours, without the off-hand figure.

## Source 0.6.159

Owner decision: Auto ranks a spell caster by spell power.

### Changed

- **Auto ranks a mage, priest or warlock by spell power.** As with Spells in Damage from, every slot is ranked by spell power, and the same spell power with more Intellect is an upgrade too; the Stat option reads "Auto (spell power)". The wand slot is still ranked by wand DPS. Melee classes keep their primary stat.
- **The empty list shows how far off the items are.** "338 with less spell power" now adds the most spell power for sale, with the best off-hand item too, and yours: "(the most for sale: 12, with an off-hand item: 16, yours: 18)". Owner report: the list stayed empty after 0.6.158, every one of 338 main-hand items below the +18 spell power of the staff.

## Source 0.6.158

Owner decisions: a one-hand weapon with an off-hand item needs no minimum weapon DPS, and neither does Auto for a spell caster.

### Changed

- **Auto in Damage from needs no minimum weapon DPS for a spell caster.** For a mage, priest or warlock, Auto means spell damage, so weapon DPS is not checked, as with Spells; the damage stat that must not drop is still spell power (0.6.159 also ranks by spell power). Melee, and Auto for every other class, keep the minimum.

- **A one-hand weapon paired with an off-hand item skips the weapon DPS minimum.** In place of a two-hand weapon, one-hand weapons of the same level have far less DPS, so the minimum rejected almost every pair (on the live Auction House 309 of 343 main-hand items for a level 18 priest with an 11.9 DPS staff). The pair is now judged on its stats and the damage stat that must not drop; a one-hand weapon alone still needs the minimum. The Gear upgrades header says so when a two-hand weapon is worn.

## Source 0.6.157

Owner request: count an off-hand item with a one-hand weapon, and let the player choose melee or spell damage.

### Fixed

- **The Groups module records groups on WoW Forever.** The client gives an empty realm name, and the module took that for an unknown character and recorded nothing (the debug log said "no realm, character or saved data" at every login). An empty realm now counts as the character's realm, as in the Instances module, so the group links to its runs still match; a player of your own realm is listed by name alone.

### Added

- **Gear upgrades pairs a one-hand weapon with an off-hand item.** When the main hand holds a two-hand weapon, Find upgrades searches the main hand and then the off-hand items the character can use (held items, shields, off-hand weapons for a dual-wielder), and compares each one-hand weapon together with the off-hand item that makes the best pair. The row names both ("Face Smasher + Lesser Orb") with the price of both; the tooltip's gain and stats are for both items.
- **Damage from in the Gear upgrades options.** Auto (by class), Melee (weapon DPS and attack power, also for a caster: 1 attack power per Strength) or Spells (every slot ranked by spell power, then Intellect; no minimum weapon DPS). The damage stat that must not drop follows the choice.

## Source 0.6.156

Owner report: Gear upgrades listed main-hand weapons with less damage than the worn one, only because they had one more point of the primary stat.

### Fixed

- **Gear upgrades lists no weapon weaker than yours.** A weapon now needs at least the weapon DPS of the one worn in the slot before its stats count; a priest with a 11.9 DPS staff no longer sees 7.3 DPS maces for +1 Intellect. The header says so: "with at least 11.9 weapon DPS (yours) and more Intellect". Off-hand items, shields and relics have no weapon DPS and skip that step.
- **Gear upgrades offers nothing that lowers your damage stat.** Every item's stats are compared with the worn item first: in any slot, an item with less spell power (casters), attack power (melee classes) or ranged attack power (hunters) is left out, even with more of the primary stat. The header ends with "Nothing with less spell power." (or attack power).
- **An empty Gear upgrades list says why.** Under "No upgrades for your Main hand right now" the empty list shows what was checked and why the items failed, one reason a line, for example "Checked 57 items:", "3 without more Intellect", "20 with less spell power", "34 below 11.9 weapon DPS".

## Source 0.6.155

Owner request: remember the groups and the players you enjoyed (or did not enjoy) playing with, in the open world as well as in instances (design in plans/plan-groups-module-design.md, Phase 3).

### Added

- **Groups module (TitanGatheredForever_Groups).** Every group from joining to leaving, with each member's time in it; open-world zones, kills, deaths, experience and money; links to the Instances runs it made; battlegrounds and arenas are not recorded. A people list per realm, shared by your characters: your star rating and memo, an automatic familiarity (New, Met, Regular, Trusted), the time together, and the instance runs, bosses, wipes and deaths you shared. It is the Groups tab of the Adventures window (`/tgf groups`, History and sources > Groups, the Options panel); right-click a player to invite, whisper, add a friend, rate or write a memo.

## Source 0.6.154

Owner request: know how often the character buffs players met while traveling (design in plans/plan-groups-module-design.md, Phase 1).

### Added

- **Buff counter.** Every buff the character casts on a player outside its group, in the open world (cities included), is counted when the cast succeeds: per buff, per player (with the realm of a player from another realm), per zone and per day. Failed casts are counted apart. Casts on group members, on the character, on creatures, and inside dungeons, raids, battlegrounds and arenas are not counted. The Journal has a new Buffs view with casts, players, failed casts, the zone used most and the last cast; hover a row for the players buffed most.

## Source 0.6.153

Owner request: a Groups module next to Instances, sharing one window (design in plans/plan-groups-module-design.md). This version prepares the window.

### Changed

- **Adventures window.** The Instances window is now the Instances tab of the Adventures window. The window has its own tab strip, separate from the main window; the core keeps it empty and each module adds its tab, so the window works with any of them installed and does not exist without them. It opens where the Instances window was left.

## Release 0.6.152 (released 2026-12-19; notes in release-notes/ref-0.6.152.md and ref-0.6.152-TitanGatheredForever_AuctionItems.md; version 0.6.151 below was an internal step)

Owner's decision after the live check of 0.6.151: the best sale of the market history is the character's own, like the rest of the panel.

### Changed

- **Best sale of this character.** Best sale net / unit in the market history showed the best sale of any character of the realm, while the chart, the units sold, the averages and the last sale are the character's own. It now shows the character's own best sale, kept apart from the ledger per character like the realm-wide one. A character's sales older than the ledger, recorded before this version, are known only realm-wide and do not count.

## Source 0.6.151

Owner's live check of the market history of the auction house (Ruined Leather Scraps: 18.06c then 18.05c a unit). It fixes two bugs, described under Fixed below: a price that barely moved filled the chart from top to bottom, and an unchanged price read a red "-0.0%".

### Fixed

- **A flat price drew a steep line.** The scale of Your sales net / unit ran from the lowest to the highest point, so a change of a hundredth of a copper filled the whole chart while both axis labels read the same price. The scale now spans at least a tenth of the price (and 2 copper), so such a price stays a flat line, and the axis labels show the two ends of the scale.
- **"-0.0%" in red.** The trend is rounded to the tenth it shows first: a change that rounds to zero reads "0.0%" in white.

## Release 0.6.150 (released 2026-12-19; notes in release-notes/ref-0.6.150.md; version 0.6.149 below was an internal step)

Owner request: the time of the level that was under way when recording began should be exact, not "at least".

### Changed

- **Exact time from /played.** The game's /played answer (time at the current level) replaces the measured lower bound of a level that was under way when recording began, so it no longer reads "at least". The Journal uses the answer Titan Panel asks for at login; without one it asks once itself after ten seconds, and the chat line is not shown. The experience of such a level stays a lower bound, and levels already left keep "at least".

## Source 0.6.149

Owner's live check of the Journal. It fixes one bug, described under Fixed below: the first recorded level showed no date.

### Fixed

- **The first recorded level had no date in Levels.** A level that was already under way when recording began (level 1 of a new character, or the level at install) had no Reached time, so the column read n/a. Such a level now records when it was first seen. Older records get the first day of the daily records at that level; without one, the next level's date minus the time played (shown in the tooltip as "Began about"), and the current level is dated at login. The tooltip says "First seen" for these levels.

## Release 0.6.148 (released 2026-12-15; notes in release-notes/ref-0.6.148.md; versions 0.6.145 to 0.6.147 below were internal steps)

Owner request: Crafting profit should also tell which herbs, ores, hides and fish pay best (design in plans/plan-gathering-profit.md). It also fixes one bug, described under Fixed below: "No price" was still shown where a price is not known.

### Added

- **Gathered materials in Crafting profit.** The scope choice offers My recipes, All recipes and Gathered materials. Gathered materials lists every herb, ore, stone, hide and fish of the installed gathering modules that no recipe makes (a smelted bar stays a recipe): its profession, the lowest Herbalism or Mining skill of a node that gives it, the auction price after the fee, the number of auctions, what a vendor pays, where it sells better, the value of one gather (what a node, corpse or catch gave on average in your observations, at the best price) and the count in your bags. Best price first; every column sorts. My professions is the default (only your gathering professions; none gives an empty list with a note), the thin-market rule and the search work as for recipes.

### Fixed

- **"No price" instead of n/a.** Lifetime materials and Profession statistics read "n/a" for a price that is not known.

## Source 0.6.147

Owner's live check of 0.6.146 on a character with no profession. It fixes one bug, described under Fixed below: My professions still listed every recipe and trainer, and Crafting profit read every recipe (a lag) on opening. It also opens Crafting profit on My recipes.

### Changed

- **My recipes by default in Crafting profit.** It opens on My recipes whether or not a profession was read; a profession not read yet is named in the note.

### Fixed

- **My professions listed everything on a character with no profession.** 0.6.146 told such a character from one whose skills were not loaded yet through the skill list, which WoW Forever 1.60.1 does not have (GetNumSkillLines is missing, as the saved weapon probe shows). My professions and the profession switches now use exactly the professions the game lists for the character: with none, nothing of a profession is listed or shown, and the lists say "This character has no profession learned. Choose All professions." An empty answer is asked again after a second, so skills that load after login are seen. Crafting profit no longer prices recipes of professions the character does not have, which removes the lag on opening.

## Source 0.6.146

Owner's live check of 0.6.145 on a character with no profession. It fixes two bugs, both described under Fixed below: My professions listed every recipe and trainer on a character with no profession, and several windows still showed "Unavailable" or "-" for a value that is not known.

### Fixed

- **My professions on a character with no profession listed everything.** WoW Forever answers nothing for a profession the character has not learned, so a character with none looked like one whose professions were not reported yet. The loaded skill list (languages, weapons) now tells the two apart: Crafting profit, Unlearned recipes and Trainers list nothing for such a character and say "This character has no profession learned. Choose All professions."
- **"Unavailable" and "-" for unknown values.** The Economy window, the auction undercut and price history lines, Crafting profit (materials, craft count, auction, vendor, profit), the reagent window (auction price, bank count) and a hidden kill's creature ID read "n/a" now. A dash still marks a known zero (nothing missing).

## Source 0.6.145

Every window opens on the character you play: its own data, its own professions and content up to its own level, and unknown values read n/a. It also fixes two bugs: My professions in the Trainers list showed every trainer to a character without a profession, and a profession switched off stopped the recording of its trainers, recipe vendors and auction prices. Each fix is described under Fixed below.

### Changed

- **This character by default.** Every character choice opens on This character and lists it first: Journal (levels, deaths, reputation, chests, creatures, creature drops, rare creatures), Quests, Instances and Economy now too; Trends, the statistics windows, Export and Profession statistics already did. All characters is one click away; the choice is not kept between sessions.
- **n/a for unknown values.** Prices, reagent counts, recipe skills, quest titles, sale dates, boss totals and the instance type of a source read "n/a" instead of "unknown" or "?". Chat answers to a mistyped command and the statistics export file are unchanged.
- **Profession switches per character.** The switches of the profession modules (material list and reports), the gathering spots, the trainer and vendor pins and the sparkle belong to each character. Without a hand choice a switch follows the professions the character has learned: only those are on at a character's first login with this version, and a profession learned later turns on by itself. A switch you had turned off before stays off on every character. The Options panel and the Titan menu change the switches of the character playing; the settings export carries them to the character that imports them.
- **Switches hide display only.** A profession switched off no longer leaves the catalogue: item tooltips (uses, recipe counts, chances), the crafting plan, Unlearned recipes, Trainers, Crafting profit and the auction reagents keep every installed profession.
- **Up to my level by default.** Creatures, Rare creatures and Quests open on "Up to my level" (All levels beside it), Unlearned recipes on "Up to my skill" (All skills). A row without a known level stays; a list the filter alone empties says so.
- **My professions by default.** Trainers, Unlearned recipes and Crafting profit open on My professions (Unlearned recipes and Crafting profit gain the choice).

### Fixed

- **My professions listed every trainer to a character without a profession.** An empty list of professions was taken for "not reported yet". The two are told apart now: before the game reports the professions every trainer is listed, and a character with no profession sees none, with a note.
- **A profession switched off stopped recording.** Its trainers and recipe vendors were not recorded when their window opened, and the auction scan kept only a short price for its reagents. Recording no longer depends on any switch.
## Tooling: installer backups

### Changed

- **The local installer keeps three backups.** `tools/install.py` keeps the three newest earlier installs in `Interface/.tgf-v3-backups` and removes older ones after a successful install (431 old copies, about 720 MB, were removed once).

## Release 0.6.144 tooling (release files)

### Changed

- **Release files in one place.** `tools/package.py` builds only the release folder `dist/releases/<version>/`: every ZIP, the download index, the checksums and now the changelogs (`CHANGELOG.md`, `CHANGELOG-<module>.md`). It no longer writes loose ZIPs into `dist/` or copies into `dist/modules/`; `--addon` builds one ZIP into the same folder, and the standalone Discovery builds go to `dist/releases/TitanGatheredForever_Discovery-<version>/`. The GitHub release attaches the downloads only. Unused build copies, never-released build folders, old archives and an empty work folder were removed; the two design notes of `docs/` moved to `plans/`.
- **Instances changelog for CurseForge**: `release-notes/ref-0.6.144-TitanGatheredForever_Instances.md`.

## Release 0.6.144 (released 2026-12-14; notes in release-notes/ref-0.6.144.md; versions 0.6.120 to 0.6.143 below were internal steps)

### Fixed

- **The minimap button shows the Equip Assistant icon, 0.6.144.** In the list of modules (pointing at the minimap button) Equip Assistant had no icon; it now has a plate chestpiece, like its own artwork, whether installed or not.

## Source 0.6.143

### Fixed

- **A /reload inside a dungeon no longer splits the run, 0.6.143.** Right after a /reload the client reports a 5-player dungeon as difficulty 1 (Normal) where it otherwise reports 0, and the run took it for another difficulty: one solo clear of The Hall of Thanes showed as three runs (1/4, 0/4 and 3/4). Both values now count as the same normal difficulty. Runs already split this way are joined once at load, by the rules of a continued run (the same character and instance, back within 30 minutes, no reset, no boss killed twice), and a joined full clear confirms the boss total.

## Source 0.6.142

### Changed

- **Instances artwork.** The AddOns list uses a painted dungeon gate with a violet portal and the same gold frame as the other modules. The matching CurseForge avatar and project description are ready.

## Source 0.6.141

### Removed

- **The live check for an ID of the dungeon copy is removed, 0.6.141.** Its answer: the client tells nothing about which copy of a normal dungeon the player is in. The instance info carries the map only, a normal dungeon has no saved lock, the identities of creatures are hidden inside, and the lock lists the bosses (The Hall of Thanes, 2026-12-13) but marks none as killed, not even right after a kill. The records it kept in the saved data are deleted. A new copy is still told by the reset message, by a boss of the run dying again, and by being away more than 30 minutes.

## Source 0.6.140

### Added

- **The copy check also reads the bosses of the copy, 0.6.140.** The Gnomeregan run of 2026-12-13 showed no copy ID in the instance info, no saved lock for a normal dungeon and identities of players only. The lock reports the number of bosses (4) but no killed boss at the re-entry after three kills, perhaps read too early. The check now records, per boss, its name and whether it is killed, at the entry, after each boss kill and when the server updates the instance info (at most 20 reads per entry). If the killed bosses hold at a re-entry, they tell the same copy from a new one.

## Source 0.6.139

### Changed

- **A run is split by the dungeon, not by the group, 0.6.139.** The rule of 0.6.138 (a group that falls apart ends the run) is withdrawn: the copy of a dungeon stays with the group leader even when the group falls apart, players come and go while it keeps its state, and a player may enter and finish alone. Back within 30 minutes is again the same run, whatever happened in the group. The proof of a new copy is a boss of the run dying again; the new run now starts at the last entry into the dungeon, not at that boss, and the kills, loot, money, experience, rolls and time since that entry move to it.

### Added

- **A live check for an ID of the dungeon copy, 0.6.139.** Each entry into an instance records what the client tells about it (its info, the saved locks, the lock time, the identities of the player, the pet and the party; the last 30 entries in the saved data). It is to find an ID that tells a new copy of a dungeon from the same one or a reset one; until then a boss dying again is the proof.

## Source 0.6.138

### Changed

- **A group that falls apart ends the run, 0.6.138.** Leaving a dungeon and coming back within 30 minutes still continues the run (a wipe, a corpse run, a quest turned in outside). When the group disbands, or you leave it or are removed, the run ends for good: the next entry is a new copy of the dungeon with everything alive again, so it is a new run even within 30 minutes. A player leaving a group that stays together, and solo play, change nothing.

## Source 0.6.137

- **Instances branch with the 0.6.136 Trends fix, 0.6.137.** The dates under the Trends chart centred under their bars (Source 0.6.136 below) merged into the Instances candidate.

## Source 0.6.136

### Fixed

- **Trends dates under their bars, 0.6.136.** The three dates under the chart had fixed places, so over 30 days the last date stood about two bars left of its own bar. Each date is now centred under its bar.

## Source 0.6.135

### Fixed

- **Entrance portal icons at a readable size, 0.6.135.** The game's portal swirl fills only the middle of its image, so at the pin size it was much smaller than the other pins. It is now drawn 1.8 times the pin size on the same spot.

## Source 0.6.134

### Changed

- **Entrance pins use the game's portal icons, 0.6.134.** Dungeon and raid entrance pins on the world map and the minimap show the game's own blue (dungeon) and orange (raid) portal swirl instead of a skull and a dragon head. A client without those icons keeps the old ones.

## Source 0.6.133

### Changed

- **Entrance pin tooltip: blue loot and the visit, 0.6.133.** The loot list of a dungeon or raid pin shows only blue and better items, mostly boss loot; cloth and grey or green drops crowded them out (an item whose quality the client has not loaded yet is left out). The note about where the entrance comes from (the Classic database) is replaced by whether it was visited: "Visited, the entrance is confirmed." after a run there, "Not visited yet." before.

## Source 0.6.132

- **Instances branch with the 0.6.131 experience fix, 0.6.132.** The group and rested bonus as kill experience (Source 0.6.131 below) merged into the Instances candidate, and a run keeps its group and rested bonus: the run tooltip shows them under the experience.

## Source 0.6.131

### Fixed

- **The group bonus is kill experience, 0.6.131.** In a group the game adds the experience of a kill in two steps: the base, then the group (or rested) bonus. The second step found no kill waiting and was counted as other; in a Stockade run that was 965 of 4604 experience. A gain right after a kill now counts as kill experience, and the creature gets both parts as one kill. Two gains that both arrive just before the kill event are kept too, instead of the first one becoming other.

### Added

- **Group and rested bonus apart, 0.6.131.** The experience message ("Hamhock dies, you gain 120 experience. (+30 group bonus)") gives the bonus; the day keeps it apart (part of the kill experience) and the Trends experience tooltip shows "of it group bonus" and "of it rested bonus". A kill named by the message gets its whole experience, bonus included.

### Removed

- **The creature identity check inside instances, 0.6.131.** It answered its question: in the Stockade all 1413 creatures seen had a hidden identity, so inside instances a kill is named by the experience message only.

## Source 0.6.130

- **Instances branch with the 0.6.129 kill fixes, 0.6.130.** The hidden kills inside instances and their names (Source 0.6.129 below) merged into the Instances candidate, and a run now counts its kills: the Instances window has a Kills column and the run tooltip lists the kills.

## Source 0.6.129

### Fixed

- **Kills inside instances count, 0.6.129.** Inside a dungeon the game hides who killed which creature, so those kills were only counted as hidden in the Kills window and were missing from the day's kills. Every such kill now counts in the day, and the experience it gives counts as kill experience instead of other.
- **Hidden kills get a name, 0.6.129.** The experience message ("Hamhock dies, you gain 120 experience.") names the hidden kill it follows. When exactly one known creature has that name, the kill goes to that creature in the Kills window; otherwise it is listed by the name alone, without a creature ID. A kill without experience (a grey creature) stays unnamed. The Kills window shows these kills in the Group kills column and as "Killer hidden by the game" in the tooltip, since the game hides the killer too.

### Added

- **A live check of creature identities inside instances, 0.6.129.** The saved data counts how many creatures seen inside instances had a readable identity and how many a hidden one (kills, instanceUnits), to tell how often a hidden kill can be matched to a creature ID.

## Source 0.6.128

- **Instances branch with the 0.6.127 daily record fixes, 0.6.128.** The group coin share as loot income, the group kills and the looted items of the daily record (Source 0.6.127 below) merged into the Instances candidate.

## Source 0.6.127

### Fixed

- **Coin shared by a group counts as loot income, 0.6.127.** In a group the game splits the coin of a corpse and says "Your share of the loot is ..."; that share was not matched with the amount on the corpse, so it ended up as unnamed income in the daily record. The share message is now read and counted as loot income.
- **Daily kills include the group, 0.6.127.** A kill finished by a group member now counts in the day's kills, so dungeon days are no longer undercounted. The levels journal still counts only your own killing blows.
- **Daily items include looted items, 0.6.127.** The day's items come from the "You receive loot" messages: corpse loot, won rolls, chests and every gathering kind. Bought, rewarded and crafted items are not counted. Trends shows them as Looted instead of Gathered.

## Source 0.6.126

- **Instances branch with the 0.6.125 fixes, 0.6.126.** The ranged weapon choice and the Scan prices fix (Source 0.6.125 below) merged into the Trends and Instances candidate for the local test build.

## Source 0.6.124

- **Instances branch with the Gear upgrades fix, 0.6.124.** The 0.6.123 fix (every slot in Gear upgrades, a weapon type choice for the main and off hand; see Source 0.6.123 below) merged into the Trends and Instances candidate, so the local test build has all three.

## Source 0.6.122

### Added

- **Instances module, 0.6.122.** A new optional module, Titan Gathered Forever: Instances (folder TitanGatheredForever_Instances). It records every dungeon and raid run from entering to leaving (coming back within 30 minutes, after a corpse run or a disconnect, continues the run): the bosses killed with the time into the run, wipes, deaths, the group size, experience, money gained and spent inside, your loot, the items offered for a roll and the rolls you won (need or greed and the number). The Instances window (History and sources > Instances, the Options panel or /tgf instances) lists the runs, newest first, with filters for character and instance and a tooltip with the details. Boss totals come from the client's own boss list (DungeonEncounter of WoW Forever 1.60.1), split into wings for Scarlet Monastery, Dire Maul, Blackrock Spire and Stratholme, without optional (summoned or rare) bosses; a total stays marked until a full clear confirms it, and a boss the list does not know is kept and marked.
- **Dungeon and raid entrance pins, 0.6.122.** Pins at the entrances on the world map (Classic instances from the Classic database, Forever's own instances once you have entered them). Hover: the bosses or wings, how often the instance was run (all characters and this one), the last run, the fastest full clear and the loot. Options > Map pins > Show dungeon and raid entrances.

## Source 0.6.121

### Added

- **Trends window, 0.6.121.** A separate window (History and sources > Trends, the Trends button in the Options panel, or /tgf trends) draws the daily records as a chart and a table. Choose the character (all characters together, this character or another one of the realm), what to draw (gold, experience, time played or gathered materials) and the period (7, 30 or 90 days, a year, or the lifetime). Gold shows the money gained above the line, the money spent below it and the balance as a gold line; experience is split into kills, quests and other. Periods longer than 120 days have one bar per week, longer than two years one bar per month. Days without play are gaps. Hovering a bar shows that day in detail (income by source, repairs, level-ups, the gathered items), and the table under the chart lists the days, newest first, with the totals of the period below it.

### Changed

- **Daily records are kept for the lifetime trends, 0.6.121.** The 400-day limit of 0.6.120 is removed; only malformed records are cleaned up.

## Source 0.6.120

### Added

- **Daily records for the trends, 0.6.120.** Every character now gets one record per day (the computer's date) in the saved data, the start of the planned Trends window: the gold balance at the start and end of the day, gold gained and spent while logged in, the change found at login since the last session (kept apart), the known sources of income (loot, quests, vendor sales, auction sales) and repairs, experience by source (kills, quests, other), the level, time played (split at midnight), kills, quests turned in, deaths and the gathered items. Days are kept for 400 days. Nothing is filled in for the days before the update, and there is no window yet.
## Source 0.6.125 (Gear upgrades and Scan prices fixes)

### Added

- **Gear upgrades: the weapon type choice for the ranged slot too, 0.6.125.** The same list as for the main and off hand: like the worn one, any learned type, or one of the learned bows, crossbows, guns, thrown weapons and wands (wands with the Wands skill or for a mage, priest or warlock), and the relic of the class (librams for paladins, idols for druids, totems for shamans).

### Fixed

- **Auction house: Scan prices covered the price in the listings of one item, 0.6.125.** In the listings of an item or a commodity the game shows the price and the Buyout button in the bottom strip, and the Scan prices button with its status sat over the price. The button and its status now hide there and come back on the Buy list and the other tabs; a running scan goes on.

## Source 0.6.123 (Gear upgrades fix)

### Added

- **Gear upgrades: a weapon type choice for the main and off hand, 0.6.123.** Beside the slot, a second list picks the weapon type to search: like the worn one (the default, as before), any learned type, or one type among those the character has learned (read from the spell book and skill lines, as for the weapon master pins). A rogue with a dagger can now look for swords, maces, axes or fist weapons. The off hand offers one-handed types only to a character who can dual wield, shields only with the Shield skill, and held-in-off-hand items always. The choice is saved per character and hand.

### Fixed

- **Gear upgrades: Head (and Neck, Trinkets) missing from the slot list, 0.6.123.** The list offered only slots the character wore something in, so an empty Head, Neck or Trinket slot was left out. Every slot is listed now; an empty one is marked "(empty)" and any item that adds the compared stat counts as an upgrade.

## Release 0.6.119 (released 2026-12-12; notes in release-notes/ref-0.6.119.md)

### Changed

- **Auction house: Scan prices sits in the bottom strip of the window, 0.6.119.** The button and its status moved from below the auction house window into its bottom strip, left of Gear upgrades on the Buy tab (left of the game's own button at the right end on other tabs, or in the corner). The status and the progress bar are short: "Last scan: 10 min ago." when idle, and during a scan the step it is on ("Obtaining data... 7 s", "Queued", "Sent", "Receiving", "Reading 15%"); the full text (auction and item counts) is in their tooltip.

## Source 0.6.118 (internal step, never released; its notes became release-notes/ref-0.6.119.md)

### Removed

- **Gathering sparkle: the Other objects switch, 0.6.118.** The sparkle marks only herbs, ore veins and skinnable corpses, each only for a character with the profession. The saved switch (sparkleObjects) is dropped.

### Fixed

- **Gathering sparkle: a second game icon over quest objects and other world objects, 0.6.118.** With the sparkle on, a quest barrel showed two question marks although the Other objects switch was off and no sparkle was drawn (live log 0.6.117: objects off at every change), so both icons were the game's own. The sparkle no longer turns on the client setting SoftTargetLowPriorityIcons, the main suspect, and puts the player's own value back once. Confirmed live on 2026-12-11: one icon over a Food Crate, and a skinnable corpse showed only the sparkle.

## Source 0.6.117 (internal step, never released; its notes became release-notes/ref-0.6.119.md)

### Changed

- **Gathering sparkle: no name, health bar or level over a skinnable corpse, 0.6.117.** For a character with Skinning (and the skinning sparkle on), the label the game draws over the soft-targeted skinnable corpse keeps only the skinning icon in the sparkle; the creature's name, its empty health bar and its level are hidden while the sparkle marks it and come back when it leaves.
- **Gathering sparkle: the live log shows what the player sees, 0.6.117.** TitanGatheredForeverDB.herbSparkleLog records, after each change, whether the sparkle shows and the alpha of the game icon.

## Release 0.6.116 (released 2026-12-11; notes in release-notes/ref-0.6.116.md)

### Fixed

- **Discovery: the in-game recipe comparison used only the recipes tied to gathered materials, 0.6.116.** It looked recipes up in the core's gathered-material table, not in the recipe books of the installed professions, so 36 known recipes of the owner's data showed as new, and it compared only the profession. It now uses Catalog.Book() and compares the product and the reagents like tools/read_discovery.py. On the owner's 196 recipes the game and the offline tool now agree: 8 new (Skinning, Fishing and Cooking recipes of WoW Forever), 2 different (Skywall Souffle, Pincer Bites), 160 unchanged, 26 without baseline.
- **Discovery: poisons counted as new recipes, 0.6.116.** A profession without a recipe book in the catalogue (Poisons, or a profession whose module is not installed) has no baseline. Skinning, Fishing and Herbalism had no recipes in Classic, so their recipes stay new.
- **Discovery: the Spirit Healer was recorded as "Unknown", 0.6.116.** The client's placeholder name (UNKNOWNOBJECT) is no longer recorded or compared, and a stored one is cleared when the creature is seen again. The offline tool ignores it as well.

## Source 0.6.115 (internal step, never released; its notes became release-notes/ref-0.6.116.md)

### Added

- **Discovery: every operation is timed, 0.6.115.** The saved file keeps, under timings, how long each handled game event, login step and window opening took (count, total, longest and its zone), every run of a long operation (wall time, the time really spent working, frames, the longest frame, the frame rate at the start and the lowest during the run), the last single events of 2 ms or more with their zone, and the last logins. `/tgfd timings` prints a summary, `/tgfd timings reset` starts again. These measurements decide later when and how to collect and compare.
- **Discovery: Compare and Scan maps buttons, 0.6.115.** The window has a Compare button and a Scan maps button; both show the progress window. Until Compare is clicked, the header gives the counts of the last comparison and how many records were seen since.
- **Discovery: recipes read when a profession window opens, 0.6.115.** Once per profession and client build, quietly (no chat lines, no progress window). `/tgfd scan recipes` still reads the open window at any time. The notice says so (notice version 4, shown once again at the next login).

### Changed

- **Discovery: the window no longer compares by itself when it opens, 0.6.115.** The comparison runs only from the Compare button or `/tgfd compare`.
- **Discovery: "not seen again on the current client build" replaces "seen on another build than the target build", 0.6.115.** The old mark compared with the build of the catalogue source (70790) and so marked every record.

### Fixed

- **Discovery: a reputation discount counted as a price difference, 0.6.115.** Recipes in Darnassus showed as Different at exactly 10 percent below the seed price (Honored). Seed prices and training costs now allow the reputation discount (up to 20 percent lower), as the Classic price comparison already did. Offline, 6 of the 34 Different vendors of the owner's data were only this.
- **Discovery: summoned creatures compared by level, 0.6.115.** Totems, wards, minions and warlock demons take the level of their summoner, so Voidwalker Minion, Imp Minion, Searing Totem II, Healing Ward and others showed as Different by level. They are no longer compared by level (7 of the 12 Different NPCs of the owner's data).
- **Discovery: pets and units with secret player flags could be recorded, 0.6.115.** A unit whose player-controlled flag the client keeps secret now counts as player controlled and is skipped, and the player's own pet and other players' pets are skipped explicitly.

## Source 0.6.114 (internal step, never released)

### Added

- **Discovery minimap button, 0.6.112.** Discovery has its own minimap button next to the main one: left click opens the Discovery window, right click the Titan Gathered Forever menu, drag moves it around the minimap. Without Titan Panel the window no longer needs the chat command. The button is on by default and is switched in the right-click menu (Display, Show the Discovery minimap button) and on the General page of the game's Options window (both only while Discovery is loaded). Its position is saved apart from the main button.

### Changed

- **Discovery minimap button at the same distance as the other buttons, 0.6.114.** 0.6.113 moved it closer to the minimap border than the main button and the buttons of other addons; it is back at their distance.
- **The Discovery entry of the menu stands out, 0.6.112.** Titan Gathered Forever: Discovery in the right-click menu is green and carries the module icon.

## Release 0.6.111 (published 2026-12-08)

### Fixed

- **Herb icon missing from the sparkle, 0.6.106.** In 0.6.105 the game icon was hidden but its copy in the sparkle stayed empty. The copy is now always the herb gathering icon (a herb item icon when that is missing), greyed like the game icon when out of reach. What the game icon reports is kept for the live check.
- **Herb sparkle drew a square box, 0.6.103.** The glow used the square action button border; it is now a soft round glow, centred on the herb icon with five stars around it (the client gives no position of the plant itself).
- **Herb sparkle Lua error on the herb label, 0.6.102.** Walking up to a herb raised "Can't measure restricted regions" (NamePlate GetTop) from the live check log, which also stopped the sparkle from showing. The label frame is no longer measured, the log can no longer stop the sparkle, and the label of the targeted herb is also found through its nameplate token.

### Added

- **Gathering sparkle live check, 0.6.111.** The soft-target log also records whether the game reports the target as a world object, the texture of its game icon and whether Other objects is on, to check the mailbox case.
- **Gathering sparkle: other objects, 0.6.110.** A new switch, Other objects (off by default), marks every world object the interact key would use: chests, mailboxes, quest objects and the like, never characters. The sparkle carries the game's own icon for that object, or a gear when it cannot be drawn. Herbs, ore and corpses keep their own rules.
- **Skinning sparkle needs enemy nameplates, 0.6.109.** The game gives a corpse its label (which the sparkle hangs on) only while Enemy Unit Nameplate is on; NodeIcons has the same limit. The addon leaves that setting to you: a note under Skinnable corpses says so, and a chat line at login reminds you when the skinning sparkle is on and enemy nameplates are off.
- **Gathering sparkle: skinnable corpses, 0.6.108.** A corpse you can skin gets the sparkle with the skinning icon, for characters with Skinning. It is recognised from the game's own icon over it (its texture names the action), which also marks herbs and ore veins whose names are not in the gathering list.
- **Gathering sparkle: ore veins, 0.6.107.** The herb sparkle becomes the gathering sparkle and also marks the ore vein in front of you, with the mining icon in its middle. It marks only what your character can gather: herbs with Herbalism, ore with Mining. Options, Gathering spots has a switch per type (Herbs, Ore, Skinnable corpses) under the main switch. Skinnable corpses are recorded for a live check first and get the sparkle in a later version.
- **Herb icon moves down with the sparkle, 0.6.105.** Below the icon, the game's herb icon is made invisible and a copy of it (same image, grey when out of reach like the game's) sits in the middle of the sparkle, so icon and sparkle mark the plant together. On the icon keeps the game's own icon. The default height is now A bit lower (40 pixels); the 80 saved by 0.6.104 as its default becomes 40 once.
- **Herb sparkle height, 0.6.104.** The sparkle sits lower, nearer the plant: 80 pixels below the herb icon by default. Options, Gathering spots, Sparkle height picks On the icon, A bit lower, Lower or Lowest; the gap between icon and plant changes with distance and camera zoom.
- **Herb sparkle, 0.6.101.** With the Herbalism module, the herb the game targets for the interact key (the nearest in front of you) gets an animated gold sparkle under its icon, so herbs can be found at night and in dark zones. While the switch is on (Options, Gathering spots, on by default) the addon keeps the game's soft-target settings on: interact targeting, a 15-yard reach all around the player, the label frame and the icon over world objects. Your own values are saved and put back when you switch it off, a graphics preset that changes them is undone, and nothing is changed in combat. When NodeIcons is loaded it keeps those settings and the sparkle still shows. One herb at a time: the game labels only the object it targets.
- **Herb sparkle live check, 0.6.100.** A first step towards marking the herb in front of you in dark zones. The core records what the client does when its soft target (the object the interact key would use) changes: the object name, whether it is a herb, whether the client shows a label frame over it, and the soft-target client settings. The last ten changes are kept in the SavedVariables; `/tgf sparkle` prints the last one. Nothing is shown on screen yet. Needs a full restart of the game (new file).

### Changed

- **Discovery is part of the complete collection and has the core version.** The TitanGatheredForever_Discovery manifest moves from its own line (0.1.10) to 0.6.99, the same version as the core. The complete collection ZIP and the individual downloads include it. The release step refuses a set whose manifests differ. Discovery starts recording at the first login after the collection is installed, with its one-time notice.

## Release 0.6.99 (published 2026-12-04)

### Changed

- **Gear upgrades shows item names in their quality color.** Most names were white: the row took its color from the item link, and only the old |cffRRGGBB form was read, while this client writes |cnIQ2: quality tags. The name now uses the quality of the exact item (from its item data), else the link's color in either form. Live check 2026-12-04: the owner confirmed the colors in game.
- **Gear upgrades compares the primary stat on armor and DPS on weapons.** A chest, gloves or ring showed its gain as DPS (+0.4 DPS on a tunic), converted from attack power, which read as weapon damage and listed items that only added the other stat. Now the class's primary stat is detected (Agility for rogues and hunters, Strength for warriors, paladins, shamans and druids, Intellect for mages, priests and warlocks): armor, neck, rings, trinkets and back list only items with more of it, shown as +3 Agility, and weapons keep the DPS score, shown as +1.2 DPS. A weapon whose DPS does not count for the class (a caster's staff, a hunter's melee weapon, a melee class's ranged weapon) is compared by the primary stat; the hunter's melee weapon header no longer claims weapon DPS. The tooltip line is Gain and still lists every other stat change.
- **The upgrade tooltip sums up the effect on the character.** The addon's lines start under a divider and the title Gathered Equip Assistant (Style.Section, as in the other tooltips), so they are told apart from the game's item text. The block shows only on the rows of the Gear upgrades panel (no hook on the game's item tooltips), and the tooltip closes with the panel when the Auction House closes under the mouse. Under the stat changes, Effect on your character lists what that means for your character, each with its share of your current total: Melee damage +0.5 DPS (+1.2%) and Ranged damage when you carry a ranged weapon (both in the larger font), Attack power and Ranged attack power by class, Spell damage, Health, Mana, Armor, crit chance at level 60, Spirit (regeneration) as its share of your Spirit, dodge chance from Agility (marked about: a rate measured on your character when your Agility changes at the same level, from a gear swap or a buff, else at level 60 the class table), the parry, dodge, block, block value, hit, crit and Defense bonuses of green Equip lines (which the game's stat list leaves out), and any other stat the item lists itself. A last line shows your dodge, parry and block chances now, from the character sheet. Parry and block do not come from Agility in this game: only from Defense and Equip bonuses (block with a shield). The class rules are those of Titan Approx DPS (10 health per Stamina and 15 mana per Intellect above the first 20 points; a warrior gets 2 ranged attack power per Agility, a druid melee attack power from Agility only in Cat Form, paladins and shamans none). Losses are red. Totals come from the character sheet (UnitHealthMax, UnitPowerMax for mana, UnitStat, UnitArmor, UnitAttackPower, UnitDamage, UnitRangedDamage, GetSpellBonusDamage); a share is left out when a total cannot be read.
- **Gear upgrades has Options**, saved for each character and applied at once: Stat (Auto, the primary stat with DPS on weapons, or Agility, Strength, Intellect, Stamina or Spirit compared in every slot, weapons included), Levels ahead (+0 to +5: the search reaches that many levels above the character without the game's usable-only filter, the wearable check skips only the red required-level line, and such rows show Lv 26; a search made for fewer levels asks for Find upgrades again) and Max buyout in gold (dearer items are hidden and counted in the status line). The header names the level range, the limit and whether the stat is the primary one or your choice.
- The Equip Assistant keeps no test records: the search log (equipAssistantLog) and the comparison record (equipAssistantCheck) of 0.6.80 to 0.6.89 are no longer written, and existing ones are removed at start. The learned links (equipLinks) stay.
- The Equip Assistant has its own emblem (a steel breastplate with a green arrow pointing up); it replaced a copy of the Auction house icon. The emblem in artwork/v1/TitanGatheredForever_EquipAssistant/ is the owner's painted version; tools/generate_equip_art.py drew the first procedural draft and now writes to a separate procedural/ folder so it cannot overwrite the painted one.
- tools/curseforge_upload.py knows the module's display name, its dependency on the Auction house module and its CurseForge project 1848907 (created 2026-12-03, approved 2026-12-04), so the module is uploaded with the others.

## Gathered Equip Assistant ranks gear by damage, 0.6.89

### Changed

- **One damage score instead of a chosen stat.** A listed item adds damage over the worn one: weapon DPS plus attack power from Strength and Agility by class, 14 attack power = 1 DPS, the rules of Titan Approx DPS (a rogue gets 1 attack power from each point of Agility and Strength, a warrior, paladin, shaman or druid 2 from Strength, a hunter 2 ranged attack power from Agility). The off hand weapon counts half its DPS, a melee class's ranged weapon only its stats. Mages, priests and warlocks count spell damage, a wand its DPS. Crit and hit are not counted. The gain shows as +0.4 DPS, and the row tooltip lists every other stat change, losses in red. The stat list is gone.
- **Same weapon type.** A weapon slot compares the kind worn there only (a dagger with daggers, a shield with shields, a two-handed weapon with two-handed ones), as armor slots keep the worn armor type, and the search asks the Auction House for that kind alone.
- **Only worn slots.** The slot list shows the slots you wear something in.
- **A header that explains.** The panel is titled Gathered Equip Assistant, then Gear upgrades, then one line of what the search looks for, set from the character and the worn item, such as Leather Shoulder for level 24 that adds damage, with how damage is counted for that slot.

## Gear upgrades sorts by its column headers, 0.6.88

### Added

- The Gear upgrades list has the column headers Item, Gain and Buyout. A click sorts by that column with the rules of the other lists (a number column starts from the highest, a second click reverses it, an arrow marks the column) and the order is remembered. Buyout starts cheapest first; the status line names the order, such as most expensive first or biggest gain first.

## Gear upgrades shows when the list goes on, 0.6.87

### Changed

- When there are more upgrades than rows, a scrollbar shows on the right of the Gear upgrades list and the status line says which part is shown (Showing 1-20 of 28 upgrades, cheapest first). The mouse wheel and the scrollbar move together; with everything in view the scrollbar stays hidden.

## Gear upgrades leaves the Buyout button free, 0.6.86

### Fixed

- **Buyout button covered.** On the listings of one item the Gear upgrades button sat over the game's Buyout button in the bottom right corner, so an upgrade could not be bought. The button now shows on the Buy list only; the panel stays open beside the listings.

### Changed

- The Gear upgrades panel runs the full height of the Auction House and shows as many rows as fit (about 20 instead of 12).

## Gear upgrades finds items you can wear, 0.6.85

### Fixed

- **No upgrades found.** Gear upgrades said No upgrades for your Shoulder although Dervish Spaulders of the Monkey adds 5 Agility over Hillman's Shoulders with none. The saved comparison showed every listing, even the worn shoulders, marked not usable: the module asked the game IsUsableItem, which tells whether an item can be clicked and is false for armor. It decided only when the Auction House filter Usable only returned nothing, which it does on WoW Forever. Whether the character can wear an item now comes from its tooltip: the game prints the armor or weapon type, level or class that blocks it in red, so an item without a red line is wearable.

## Gear upgrades saves what each comparison saw, 0.6.84

### Changed

- For the live check of a missing upgrade (Dervish Spaulders of the Monkey was not listed although it adds Agility), each comparison saves equipAssistantCheck: the character level, the worn item and up to 80 listings with the stat read, how many stats the client reported, the required level, armor type, usability and why the listing was or was not shown.

## Gear upgrades in a small panel beside the Auction House, 0.6.83

### Changed

- **Small panel instead of a large window.** Gear upgrades opens a panel about 360 pixels wide docked to the right of the Auction House: a stat, a slot, Find upgrades, a one-line status in plain words and a list of item, gain (such as +4 Agility) and lowest buyout, cheapest first. Pointing at a row shows what it replaces and the stat before and after; clicking opens the item in Buy.
- **Fewer choices.** The level comes from your character and the armor type from the item you wear. Only items with more of the chosen stat than the worn one are listed. The All gear mode, All slots, the armor type list, Search more (the search goes on by itself), the eight columns and the technical counters are gone; the counters stay in equipAssistantLog.
- **The price scan no longer collects gear.** Search live is fast now, so the full Auction House scan is back to prices only, as in 0.6.70.

## Gear Upgrades logs stopped searches, 0.6.82

### Changed

- equipAssistantLog also records a live search that stops before the end (Cancel search, the Auction House closing or busy, a full price scan starting), with the reason and what it had checked. In 0.6.81 only finished searches were logged, so an interrupted test left no trace.

## Gear Upgrades Search live learns random item bonuses, 0.6.81

### Changed

- **Search live learns what it has seen.** The live check of 0.6.80 showed that WoW Forever gives a random item (such as of the Monkey) its stats through a bonus ID in the listing link, not through the suffix number of the browse row, so a link built from the row read 0 Agility where the listing had 5. Every listing the search opens now teaches which bonus its row stands for, and the pairs are saved: a row seen before is read straight from the browse list with its lowest buyout. A suffix number is shared with other items only after a second item showed the same bonus; one seen with different bonuses is never shared. Before any of this is used, the stats of a built bonus link are compared once with the listing, and the stats of a plain item's base link once with its listing; a row without a checked link keeps its item group request, so no result rests on a guess. Searches get faster the more you search. equipAssistantLog records the checks, the rows known and the requests sent.

## Gear Upgrades Search live reads the browse list, 0.6.80

### Changed

- **Search live is fast.** It used to open every item group of the slot with its own throttled request, 24 per batch, so a slot with hundreds of groups took minutes and stopped at Partial results. Each browse row already names the item, its random suffix and the lowest buyout, so the stats now come from that row: items without a random suffix right away, and suffix items (such as of the Monkey) once one real listing in the session confirmed that the row gives the same stats. If that check disagrees, suffix items keep the item group requests as before. Browsing reads up to 10 pages. Each search writes what it checked and the result of the suffix check to equipAssistantLog for the live check.

### Fixed

- **PvP deaths missing.** Only the first death to another player was counted; later ones were dropped. Every death got a session number (1, 2, 3...) and the numbers were saved to stop counting one death twice, but the numbers start again at 1 after every login or /reload, so each new death looked like one already counted. The guard now lives only for the session and the saved numbers are removed. Honorable kills had the same flaw with chat line numbers and are fixed the same way. Deaths missed before 0.6.80 cannot be recovered: the Journal keeps the killer's name but not whether it was a player.

## Gear Upgrades selected stat and live coverage, 0.6.79

- Continue the live search through the returned item groups, publishing matches as each batch finishes.
- Prioritize verified likely upgrades from sample links or plain base items and confirm all results using their exact auction links.
- Require a positive selected-stat bonus and show its name next to the comparison. The native Buy pane continues to show the underlying category search.

## Gear Upgrades armor and buyout filters, 0.6.78

- Match equipped armor type by default, with choices for Cloth, Leather, Mail, Plate and any usable type. Apply armor type and character level before comparing the chosen stat.
- Show a Type column and sort upgrades by lowest buyout by default.
- Continue through the remaining browsed item groups with Search more and preserve earlier results.

## Gear Upgrades required level filter, 0.6.77

- Bound live browse and listing queries to the character's current level.
- Use the higher required character level from the listing's auction group and the item link when checking and displaying an upgrade.

## Gear Upgrades empty live browse recovery, 0.6.76

- When the Auction House returns zero groups, retry without its usability filter, then with the corresponding broader armor or weapon subclasses. Apply equipment eligibility locally to those results.
- Retain earlier browse pages and use them if a later page fails to arrive.

## Gear Upgrades live result handling, 0.6.75

- Match the native Classic Auction House armor and weapon category filters, including armor subclasses and robes.
- Use the live Usable Only filter for eligibility. Keep checking required character level, occupied slots and legal replacements before showing upgrades.
- Accept both item result event forms and allow later groups to be checked after a missing response. Show the checked group and variant counts and distinguish an empty browse from missing listing links.

## Targeted live Gear Upgrades search, 0.6.74

- Choose a stat and a specific slot, then click **Search live** to use the normal Auction House browse filters and listing queries.
- Compare exact item links from up to 24 item groups. Label partial coverage and show the live search timestamp.
- The full price scan remains available for All slots and All gear. Targeted requests use the normal Auction House throttle.

## Gear comparison progress, 0.6.73

- Show the percentage and processed variant count while comparing equipped gear with the scanned auctions.
- Finish the current comparison before refreshing newly loaded item data so the count can reach completion.

## Auction House Gear Upgrades button, 0.6.72

- Place the button in the Buy footer above Scan prices and keep it visible on the Buy screens.
- Add `/tgf gear` to open the panel or identify the optional addon that needs enabling.

## Equip Assistant, 0.6.71

- Optional Buy-tab Gear Upgrades panel with one-stat and direct-stat all-gear searches, equipment eligibility, gain and buyout sorting.
- Reuses the Auction house scan with a session-only gear snapshot keyed by full item variant. Compares ring and trinket slots and accounts for the off-hand item displaced by a two-handed weapon.
- Native Auction House search remains the source for purchase-time prices and availability. Confirm live random suffix stats, eligibility, scan performance and Buy search routing before release.

## The map options button says Gathered Forever, 0.6.70

### Changed

- The map options button in the title bar of the map is a red button with the addon icon and the name Gathered Forever, so every player spots it at once; the small square icon of 0.6.68 was too easy to miss. It stays left of the maximize button in both map sizes, and its tooltip says Map options.

## The map options button above the title bar, 0.6.69

### Fixed

- **Map options button missing.** The new square button of 0.6.68 was a child of the map frame and was drawn under the title bar, which belongs to the border frame. It now joins the frame of the maximize and close buttons, one level above them. Where it went is saved in mapButtonLog for the live check.

## Repair vendors on the maps and a map options button that stays clear, 0.6.68

### Added

- **Repair vendors on the maps.** Every NPC who repairs equipment is a pin on the world map and the minimap, with the game's repair icon: 288 from the Classic data (NpcFlags repair, continents only), only those your side can use. A merchant visit records whether the merchant repairs: it confirms a Classic repairer, corrects one that does not repair on WoW Forever and adds new ones. The tooltip gives the name, Repairs equipment and whether a visit confirmed it. Show repair vendors is in Map options, in the Trainers, vendors and other pins menu and on the Map pins page of Options (on by default; it only hides the pins).

### Fixed

- **Map options button over the quest log search.** In the small world map the wide Map options button covered the search box of the quest log. It is now a small square button with the addon icon in the title bar, left of the maximize button, in the same place in both map sizes; its tooltip says Map options.

## Auction sales without an item ID count again, 0.6.67

### Fixed

- **Market history missed sales.** A sale read from the mailbox is saved with its item ID only when the game already knew the item name; otherwise only the name was kept, and the Sell tab chart, the trend and the best sale skipped it (53 Medium Leather sold on 1 December showed as never sold). Showing an item in the Sell tab now gives its ID to the saved sales of the same name, and on login every such sale is named again once the game knows the item.

## Crafting profit rows centred, 0.6.66

### Fixed

- **Crafting profit rows out of line with their band.** The text of each row sat at the top of the row, so the green and gold craftable bands looked shifted below the recipe they mark. The cells are now centred in the row height.

## The junk coin on the right as the sell mark, 0.6.65

### Changed

- The sell to vendor mark is the small gold coin of the game's junk mark (the same picture and size, copied from the slot), in the top right corner instead of the top left, so the side tells the reason. Poor quality items are never marked, so the junk coin and the sell coin never share a slot. The coin stack, the vendor bag and the addon icon stay as choices.

## Gold coins as the sell mark, 0.6.64

### Changed

- The sell to vendor mark is a bright stack of gold coins (a little larger) instead of the addon icon, which was too quiet to see at a glance. Options > Sell mark icon chooses Gold coins, Vendor bag or Addon icon.

## Sell marks as an icon, also in Bagnon, 0.6.63

### Changed

- The sell to vendor mark is the addon icon in the top right corner of the bag slot instead of a green border, which ran together with the green quality border of uncommon items. The note under the merchant window shows the same icon.

### Fixed

- The sell marks did not show with Bagnon: they were drawn on the game's own bag frames, which Bagnon replaces. Bagnon's item buttons now get the mark when Bagnon updates them (Bagnon.Item.Update), and are repainted when the merchant window opens or closes.

## Vendor-ready recipes count the bank, 0.6.62

### Changed

- Vendor-ready recipes (the +n in the profession window, the Craft column and filter of Crafting profit, the Vendor-ready button) count the materials in the bank as well as in the bags: a recipe is ready when bags and bank hold every material no vendor sells and the rest can be bought from a vendor, or nothing at all is missing. The tooltip lists what to take from the bank, then what to buy (the bank amounts are no longer bought). The game's own count stays the bags only.

## Sell to vendor marks in the bags, 0.6.61

### Added

- While a merchant window is open, a green border marks every bag item that sells better to the vendor than on the auction house: the lowest buyout of the last scan after the 5 % fee is no more than the vendor price plus a margin (0, 2, 5 or 10 %, default 5 %). Bound items, items without a vendor price and items missing from the scan are not marked. A line under the merchant window gives the count, the margin and the scan age, or asks for an auction scan when there is none (also once per session in the chat). SellMarks.lua; the bag frames found are logged in sellMarksLog for the live check.

## Book vendors and quest givers in the Trainers tab, 0.6.60

### Changed

- The ranks that no trainer teaches are rows of the Trainers tab instead of a footer line: the vendors of the Expert Cooking, First Aid and Fishing books (Expert (225), book) and the givers of the Artisan quests (Artisan (300), quest), of the character's side, green when it is the next rank. Hovering names the book or the quest and the skill and character level it needs; a click marks the NPC on the map. They are visited once any window of the NPC was recorded.

## Rank quests and ranks of visited trainers, 0.6.59

### Added

- Artisan Cooking, First Aid and Fishing are taught by a quest in Classic (Clamlette Surprise from Dirge Quikcleave, Triage from Doctor Gustaf VanHowzen or Doctor Gregory Victor, Nat Pagle, Angler Extreme). The NPC seed lists these quests with their givers (rankQuests, from quest_template and creature_questrelation of the pinned dump), and the next rank hint names the quest and its giver. With one profession chosen, the Trainers tab footer says how each rank that no trainer teaches is learned (a book or a quest).

### Fixed

- A visited trainer showed Recipes only in Teaches up to: the trainer window lists only what the character has not learned, so a learned Journeyman rank was missing from the visit. The ranks of the Classic seed now count as well.

## Where to learn the next profession rank, 0.6.58

### Added

- Trainers tab: a Teaches up to column (the highest rank a trainer teaches with its cap, green when it is the character's next rank, gray Recipes only otherwise), sortable; My professions in the profession filter lists the trainers of every profession the character has now.
- Next rank hint: from 90 % of the cap the summary tooltip shows under the profession where the next rank is learned (the nearest trainer of the character's side, or for Expert Cooking, First Aid and Fishing the book and a vendor selling it, or the character level it needs). The first time per character, profession and rank a chat line and an on-screen message say it. Option: Show where to learn the next profession rank (RankHint.lua).
- The Classic NPC seed carries the side of every NPC (s: 1 Alliance, 2 Horde, 3 both, 0 neither) from the FactionTemplate table of the Classic Era client 1.15.9.70576 (tools/generate_npc_seed.py --tables); a visited trainer records the side it shows, like a merchant.

### Fixed

- The Trainers tab listed trainers of the other faction (Orgrimmar and Thunder Bluff trainers for an Alliance character).

## Craftable rows marked in the profession window, 0.6.57

### Changed

- The recipe rows of the game's profession window get the same soft background bands as Crafting profit: green when the bags allow a craft now, gold when only a vendor trip is missing. The band lies under the text, so the recipe name keeps the game's difficulty colour; a row frame the list reuses while scrolling drops its band. The option Show vendor-ready numbers and craftable rows in the profession window hides both the +n and the bands.

## Craftable recipes stand out in Crafting profit, 0.6.56

### Changed

- The recipe name in Crafting profit no longer takes the colour of its profit, so a craftable Cooking or First Aid recipe sold at a loss no longer reads red; the name is white and the Profit per craft column keeps green, red or gray. A row the bags allow now has a soft green background and its Craft number is green; a row that needs only a vendor trip has a soft gold background. The window note says so.

## Unlearned professions no longer count as known, 0.6.55

### Fixed

- My recipes in Crafting profit, the vendor-ready numbers and the Vendor-ready filter listed the recipes of a profession the character had unlearned (Leatherworking after switching to Herbalism), because the recipes read from its window stay saved. A recipe now counts as learned for the logged-in character only while the character has the profession (Profit.Learned against the professions of the skill lines); the old records stay saved and count again if the profession is learned again. Right after login, before the game reports the professions, the records decide as before. Such a profession is no longer named in the footer as not read yet.

## Vendor-ready rows show the added crafts, 0.6.54

### Changed

- The number on a vendor-ready recipe row is now the crafts the vendor trip adds, with a plus (Linen Bandage [1] +4, Minor Healing Potion +28), instead of the total in parentheses, which looked like the game's own count. The row tooltip and the Craft column of Crafting profit keep the total.

## Required skill in the tooltip of an herb or ore in the world, 0.6.53

### Added

- Pointing at an herb or an ore vein in the world shows its tooltip with the name in the colour of its difficulty only; the skill it needs is said only when gathering fails. The tooltip now gets a line Requires Herbalism 70, you have 50 (or Mining), green when the character has the skill and red when not, from the Classic gathering seed (GatherTooltip.lua: the game's callback for world object tooltips, and tooltips in the default place as a fallback). The name is read only when it is a public value, so the secret minimap tracking tooltip is left alone. The last ten different tooltips are kept in ns.db.gatherTooltipLog for the live check.

Seen in game before this version (0.6.51 log): the world tooltip of Peacebloom and Earthroot had a public name and the owner UIParent.

## Minimap tracking tooltip hook removed, 0.6.52

### Fixed

- Hovering a tracked herb or ore on the minimap raised a Lua error in GatherTooltip.lua ("attempt to index local 'text' (a secret string value, while execution tainted by 'TitanGatheredForever')"). WoW Forever fills the minimap tooltip through a protected path (GameTooltip:SetMinimapMouseover) and the node name is a secret value that an addon may not read, so the skill line of 0.6.49 to 0.6.51 could never work there. The hook and GatherTooltip.lua are removed; the required skill stays in the tooltips of the addon's own ore and herb spots (0.6.48).
- The vendor-ready label on the profession window rows (0.6.47) no longer computes with the width of the recipe name, and the row tooltip no longer reads the name text, unless they are public values: both can be secret.

## Minimap tooltip from any minimap frame, 0.6.51

### Fixed

- The skill line of a tracked herb or ore was added only when the tooltip belonged to the frame named Minimap; on WoW Forever the minimap tooltip may come from another minimap frame. Any frame named Minimap..., the minimap cluster or a frame inside the minimap now counts. Every tooltip that names a known herb or ore node is logged with its owner (ns.db.gatherTooltipLog), and ns.db.gatherTooltipHooked records that the hooks were set, for the live check.

## A /reload before the restart keeps the core running, 0.6.50

### Fixed

- After installing 0.6.47 to 0.6.49 a /reload (instead of a full restart, which new files need) stopped the core's start where it set up the new parts (GatherTooltip, RecipeRows), so the minimap tracking tooltip got no skill line and later parts of the core did not start. The core now skips a part whose file is not loaded yet.

## Required gathering skill in the minimap tracking tooltip, 0.6.49

### Added

- The game's own minimap tooltip of a tracked herb or ore (the golden dots of Find Herbs and Find Minerals) gets a line with the Herbalism or Mining skill the node needs, green when the character has it, red when not, with the character's skill (GatherTooltip.lua). Matched by the node name the tooltip shows; several nodes under the cursor each get a line with the name. The gathering seed now records whether a node is an herb or an ore. The last ten different minimap tooltips are kept in ns.db.gatherTooltipLog for the live check.

Not yet seen in game: how the WoW Forever minimap writes the names (icons, colors, several names), and whether its node names match the Classic ones.

## Required gathering skill in spot tooltips, 0.6.48

### Added

- The tooltip of an ore or herb spot on the minimap and the world map names the Mining or Herbalism skill it needs, for each node that always yields that item (Thorium Ore: Small Thorium Vein 245, Rich Thorium Vein 275), green when the character has the skill, red when not, with the character's own skill (PinStyle.SkillLines). From the new Classic gathering seed (Data/GatherSeed.lua, tools/generate_gather_seed.py: 37 ores and herbs from the pinned CMaNGOS dump, its gathering nodes, their certain loot and the Lock table of the Classic Era client 1.15.9.70576); marked Classic data.

## Vendor-ready recipes, 0.6.47

### Added

- Recipes ready after a vendor trip (VendorReady.lua): for every learned recipe whose other materials are in the bags and which lacks only goods a vendor sells, the crafts possible after buying them. Shown as a gold (n) on the recipe rows of the profession window with what to buy in the row tooltip (RecipeRows.lua), a Vendor-ready: n header button that opens them in Crafting profit, a Craft column and a Craft filter (All recipes, Craftable, Vendor-ready) in Crafting profit, and a Buy from vendor line in the reagent window. Two display switches on the Options page.
- Merchants record their side (Alliance, Horde or Neutral) with their goods; a good counts only for the character's side. A merchant recorded before 0.6.47 counts again after the next visit.
- Classic vendor seed (Data/VendorSeed.lua, tools/generate_vendor_seed.py, catalogue/vendor-faction-table.json): 56 profession goods sold by Classic vendors in unlimited stock, with the side and the buy price, from the pinned CMaNGOS dump and the FactionTemplate table of the Classic Era client 1.15.9.70576. Used when no merchant of the side was seen selling a good; marked Classic data and without a price, because WoW Forever vendors ask other prices (Coarse Thread 100c, Classic 10c).

Not yet seen in game: the rows and the button of the profession window (DebugLog stages rows-attached, rows-no-data in ns.db.professionLog).

## Game quest tracker hidden in combat, 0.6.46

### Fixed

- The game's own quest tracker (ObjectiveTrackerFrame) appeared over the Quests tracker partway through a fight, when a kill updated a quest objective: hiding it waited for the end of combat because Hide is blocked there. In combat it is now made invisible at once (alpha 0, allowed in combat) and hidden after the fight, its alpha restored; turning off Replace the game's quest tracker restores it. Until the fight ends its quest item buttons can still take clicks where they sit.

## Chests and locks picked, 0.6.45

### Added

- Every chest or other game object opened (a loot window whose source is a game object, not a gathering node or fishing) and every lock picked is recorded per character (Chests.lua, ns.db.chests): the time, the object ID and name (cast target or the object's tooltip), the zone and coordinates (inside instances only the zone), the character level, the spell that opened it (Pick Lock 1804 or another), the Lockpicking skill when the cast began (skill line 633) and the rank after it when it rose, the Lockpicking the lock requires when the object's tooltip shows it, the items with their quantities and the money. A lockbox picked in the bags is recorded without loot; a failed pick keeps the game's error message. Recording does not depend on any view or pin setting.
- Journal view Chests: one row per opening (When, Object, Zone, Coordinates, Opened with, Skill with the gain, Items, Money, Character), the loot and the skill details in the tooltip, a click shows the place on the world map. The footer sums the locks picked, the Lockpicking gained and the money.
- The Lockpicking a lock requires: the object's tooltip does not show it on WoW Forever (none of the first twenty openings had the line), so it comes from a Classic lock seed (Data/LockSeed.lua, tools/generate_lock_seed.py): the lock of each chest, door and lockbox from the pinned CMaNGOS dump and its skill from the Lock table of the Classic Era client 1.15.9.70576 (catalogue/lock-client-table.json); 84 objects and 23 items. The tooltip marks it Classic database. A lockbox picked in the bags is found by its name, so its requirement is known too.
- Map pins for opened chests (a chest icon, one per object and spot, from every character of the realm), with the times opened, the lock requirement and the last opening. Show opened chests in the map pin settings, the Options page and the minimap menu hides them.

Seen in game (20 openings in Ashenvale and Darkshore): WoW Forever casts Pick Lock (1804) on a locked chest, UNIT_SPELLCAST_SENT names the object, the skill and its gains (95 to 110), the money and the items are recorded; a chest without a lock opens with spell 22810 Opening - No Text, shown as Opening. A failed pick at full skill gave no error message (most likely an interrupted cast). Not yet seen: a lockbox picked in the bags.

## Discovery 0.1.10: automatic comparison and quests compared

See release-notes/ref-discovery-0.1.10.md. A Classic baseline of its own (Data/ClassicSeed.lua: creatures, objects, items, vendor goods) makes NPCs, objects, loot and vendors new or different against Classic; the comparison runs when the window opens; quests are compared with the Classic quest database of the Quests module (new: not in it; different: giver or taker); the quest taker is recorded; an empty list says why.

## Turn-in pins for quests the addon never recorded, 0.6.44

### Fixed

- A quest ready to turn in had no turn-in pin on the world map when it was accepted before the addon recorded it, or when it is one of WoW Forever's own quests taken back by an NPC the addon knew only as a vendor or trainer (Khara Deepwater in Thelsamar; the game's minimap showed its own question mark). The quest pins now go through every quest of the game's quest log as well as the records (JournalPins.OwnQuests), and the NPC named in the quest text is also looked for among the NPCs the addon observed (ns.db.npcs), with the place where it was seen (QuestIncome.NameIn, QuestIncome.NpcSpot).

## Quests icon in the minimap button, 0.6.43

### Fixed

- The minimap button tooltip showed the Quests module without an icon. It has a scroll (INV_Scroll_03), as the Auction house module has a coin and Discovery a spyglass.

## Quest right-click menu, 0.6.42

### Added

- A right-click on a quest in the Quests tab or in the quest tracker opens a menu with the quest name as its title: Show turn-in place on map, Show quest giver on map, Track or Untrack (the game's quest watch, also what Watched quests of the tracker shows), Share with party, Link in chat (the game's quest link into the chat box) and Wowhead link (the classic Wowhead address in a box to copy; the game cannot open a browser). An action that does not apply is left out: no turn-in place or giver known, a quest not in this character's log (no track or share), sharing outside a group, in combat (the game blocks it) or for a quest the game does not let push. The tracker's menu starts with Show in the Quests tab, its former right-click.

## No right-click in the Quests tab for now, 0.6.41

### Changed

- A right-click on a row of the Quests tab does nothing, on the owner's request, until it gets a useful action. The place of a quest in progress on the map is not reachable from the tab meanwhile (its click opens the game's quest log).

## Quests tab click opens the game quest log, 0.6.40

### Changed

- In the Quests tab a click on a quest of this character in progress (in progress or ready to turn in) opens it in the game's quest log, as the tracker does; a right-click shows where it is turned in on the map (the former click). A completed or abandoned quest, or one of another character, still shows its place or giver on the map with a click. The row tooltip says which. ListWindow passes a right-click to a view's rightClick when it has one; the other lists ignore it.

## Tracker right-click opens the Quests tab, 0.6.39

### Changed

- A right-click on a quest in the tracker opens the Quests tab of this addon at that quest: every status, the search set to the quest name (shown in the search box, Escape clears it). A left-click still opens the game's quest log. The map place of the turn-in stays a click on the row in the Quests tab.

## Shorter ready note, 0.6.38

### Changed

- The ready note of the tracker title is shorter: 7, the small yellow question mark, ready to turn in.

## Ready note with the question mark, 0.6.37

### Changed

- The ready note of the tracker title starts with the small yellow question mark and reads 7 quests ready to turn in (1 quest ready to turn in); it ends before the gear and is cut with an ellipsis when the window is narrow.

## Ready count in the quest tracker title, 0.6.36

### Added

- The tracker title shows the quests ready to turn in after the count, in the smaller game font (Quests 28 of 40  5 ready: the number green, the word gold); nothing when no quest is ready. It counts every quest of the log, also those a search hides.

## Quest tracker height, 0.6.35

### Added

- Height of the quest tracker: Short (12 lines), Normal (24, as before) or Long (36), scrolled beyond. A three-step slider in the gear panel, like the opacity; a choice on the Options page and in the right-click menu.

## Narrower quest tracker without counts, 0.6.34

### Changed

- With Counts hidden, the progress column narrows to the width of the check (18 pixels instead of 44) and the window narrows with it; a failed quest then shows the game's red cross instead of the word Failed.

## Quest tracker counts setting, 0.6.33

### Added

- Counts (Show or Hide, Show by default) in the gear panel, on the Options page and in the right-click menu: hides the objective counts of the quests (0/20, 3/4) and the quest counts of the zones. The green check of a quest ready to turn in and Failed stay.

## Quest colors as the game quest log, 0.6.32

### Fixed

- Quest colors in the tracker differed from the game's quest log (Journey to Stonetalon Peak green in the log, yellow in the tracker): GetQuestDifficultyColor uses other level thresholds on WoW Forever. The tracker now colors a quest as the log does, by C_PlayerInfo.GetContentDifficultyQuestForPlayer in the game's difficulty colors (GetDifficultyColor, else QuestDifficultyColors); GetQuestDifficultyColor remains the fallback, also for a quest whose data is not loaded yet.

## Zone headings in the gold system font, 0.6.31

### Changed

- Zone headings of the quest tracker and their counts use the game's gold system font (GameFontNormal), the font of the title Quests 28 of 40.

### Fixed

- Quest names have their difficulty color again: 0.6.30 made them white by mistake, the owner asked only for the zone headings.

## White quest names in the tracker, 0.6.30

### Changed

- Quest names in the tracker are white; only the level tag ([18]) keeps the difficulty color. The yellow of a quest at the player's level looked like the gold of the zone headings.

## Gold zone headings in the tracker, 0.6.29

### Changed

- Zone headings of the quest tracker and their quest counts are gold, the gold of the title (Quests 28 of 40), instead of bright yellow and white.

## Tracker settings panel takes the mouse, 0.6.28

### Fixed

- The quests under the tracker settings panel reacted to clicks, hover and the mouse wheel through the panel. The panel now takes the mouse itself, so nothing under it reacts, and Escape closes it.

## Quest tracker rewards, 0.6.27

### Added

- Rewards in the quest tracker, optional: a Rewards setting (Hide, Experience, Money, Experience and money; Hide by default) in the gear panel, on the Options page and in the right-click menu adds columns before the progress with the experience (370 xp) and the money (game coin format) each quest gives. The window widens by the shown columns, so the quest names keep their room. The quest tooltip always lists both. Read with GetQuestLogRewardXP and GetQuestLogRewardMoney by quest ID on WoW Forever (the probe had seen 370 experience for a quest in progress), by the selected log entry on a classic client (the selection is restored). A quest without experience (the level cap) or money shows nothing in that column.

## Quest tracker click opens the game quest log, 0.6.26

### Changed

- A click on a quest in the tracker opens it in the game's quest log (QuestMapFrame_OpenToQuestDetails of the Map and Quest Log, else QuestLog_OpenToQuest, else the log opened with the quest selected); a right-click shows the turn-in place on the map, the former left-click. The tooltip says so. questTrackerProbe saves which of these calls the client has.

## Folded quest tracker as a slim bar, 0.6.25

### Fixed

- The folded framed tracker still looked broken: the game's template cannot be cut down to its title (its parts overlap and hang below the band). Folded, the template is now hidden and a slim bar of its own is shown (dark background, thin tooltip border, 26 pixels) with the quest count, the gear and the arrow; unfolded, the template comes back. The trimming of 0.6.23 and 0.6.24 is removed. The plain style folds to its background as before.

## Folded quest tracker without the hanging streaks, 0.6.24

### Fixed

- The folded tracker still showed a dark band under the title bar: a template part held by the top edge (the streaks under the title band) hangs below the bar. Folded, every part whose bottom on the screen is more than four pixels under the title bar is hidden as well, after the height is set.

## Folded quest tracker without the bottom edge, 0.6.23

### Fixed

- The folded tracker still showed a strip of the window under the title bar: the framed template draws its bottom corners, bottom border, sides and background however low the window is. Folded, every template part anchored to the bottom edge is hidden (Tracker.FoldChrome) and comes back when unfolded; the folded height is 24 pixels.

## Folded quest tracker shows only its title bar, 0.6.22

### Changed

- A tracker folded to its title shows only the title bar (quest count, gear and arrow), 26 pixels high; the empty inset strip under it is hidden while folded.

## Quest tracker title and zone button placement, 0.6.21

### Changed

- The quest count in the tracker title is aligned left, and the button that expands or folds every zone sits at the left of the search box instead of in the title.

## Quest tracker zones, dropdowns and status icons, 0.6.20

### Added

- Expand or collapse every zone of the tracker with one button: the plus or minus at the left of the title expands all zones when one is folded and folds them all otherwise (the tracker only, the game's quest log is untouched). The button at the right that folds the whole tracker to its title is now an up or down arrow, so the two are told apart; both explain themselves on hover.
- Status icons before each quest, the game's marks: the yellow question mark of a quest ready to turn in, the silver one of a quest in progress, the red cross of a failed one. A setting (Status icons: Show or Hide), on by default.

### Changed

- A quest ready to turn in shows the game's green check in the progress column instead of the word Ready.
- The settings that choose between two options are dropdowns in the gear panel and on the Options page: Quests (All quests or Watched quests), Objectives (When they change or Always), Status icons (Show or Hide), Window style (Framed window or No frame, background only). They keep their saved values. Replace the game's tracker stays a check box, the opacity a slider in the panel.

## Quest tracker log reading, styles and fitting text, 0.6.19

### Fixed

- Quest tracker: every quest was listed under Other quests, with no zone and sometimes no level, because WoW Forever fails on GetQuestLogTitle (the quest probe had saved "error") and the tracker then fell back to the records. The log is now read through C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo (zone headers, level from difficultyLevel or level, hidden entries skipped, failed from C_QuestLog.IsFailed), with GetQuestLogTitle only as the fallback. QuestIncome.Level reads GetInfo first too, so the Quests tab shows the log level of Forever-only quests.
- Quest tracker texts did not fit: the font is 12 points again with 16-pixel lines and 24 visible lines, a long quest name is cut with an ellipsis before the progress column, and the search hint is short and gray.
- The settings panel of the tracker showed the values of the moment it was built: it now reads the settings each time it opens and after every change, also changes made on the Options page or in the right-click menu. Escape in the search box clears the search.

### Added

- Window style: Framed window (the game's framed template, as before) or No frame, background only (no border at all, a dark background). The background opacity goes from 0 to 100 percent in both styles; in the framed style it changes only the background textures, the border stays. In the gear panel, on the Options page and in the right-click menu.
- questTrackerProbe in the saved data, once per session: which of the game's tracker frames exist and are shown, other frames named like a tracker, and how C_QuestLog.GetInfo and GetQuestLogTitle answer, to verify Replace the game's tracker on this client.

## Quest tracker header spacing, 0.6.18

### Changed

- Removed the corner icon from the tracker, shortened the title band, centered the title like the trainer window and gave the gear and fold buttons clear spacing. Explicitly hide the template close button.

## Quest tracker native header and opaque settings panel, 0.6.17

### Fixed

- Build the tracker and its gear menu with the same `BasicFrameTemplateWithInset` used by the trainer browser. This restores the game's dark textured inset, steel frame and title header; the settings panel now has an opaque in-game window background.

## Quest tracker controls and steel header, 0.6.16

### Changed

- Reworked the tracker header to the game's dark stone and steel style, with the quest icon at left, centered title, collapse control and settings gear.
- Added quest-name and zone search, a scrollbar for long lists, an all-quests or watched-only switch and a persisted background-opacity slider.

## Quest tracker window frame, 0.6.15

### Changed

- Replaced the flat quest tracker panel with the game's gold dialog frame and textured background, added a matching title band and a round Quests icon at the upper-left corner. Increased the content area to fit inside the native frame.

## Quests icon with game question mark, 0.6.14

### Changed

- Updated the Quests module icon to feature the bright gold in-game question mark, keeping the scroll, sword, quill and family frame. Regenerated PNG artwork and the game texture.

## Quests module artwork and tracker styling, 0.6.13

### Added

- Added the Quests module's CurseForge project description and a matching gold-frame scroll, sword and quill icon in PNG and game-ready TGA formats.

### Changed

- Restyled the quest tracker with larger text, zone headers, progress aligned at the right, hover highlighting and a darker panel to better match the game's quest UI.

## Quests module and quest tracker, 0.6.12

### Added

- Quests module (folder TitanGatheredForever_Quests, a fifteenth download): the Quests tab, the quest tracker, the quest database (QuestSeed.lua, moved from the core Data folder), the turn-in evidence (QuestEvidence.lua) and the quest map pins. Its files run on the shared core namespace like the Auction house module; its manifest is generated with MODULE_EXTRAS (kind quests, no catalogue items, no material group toggle). The core keeps recording quests without it, so the Economy tab and the saved data stay complete. It initially shared the core icon; 0.6.13 adds its own matching artwork.
- Quests tab: the former Journal > Quests view as its own tab before the Journal, with the character and status filters. `/tgf quests` and the Quests menu entry open it; without the module they say where it comes from.
- Quest tracker (QuestTracker.lua): every quest of the log (or only watched ones), one line each in one font size (11), grouped by zone with the current zone first, up to 26 lines with mouse wheel scrolling. Level in difficulty color, name and progress (4/10, 1/3, Ready, Failed). Objectives open for eight seconds under a quest whose progress changed (the first reading after a login only remembers), or always. Quests under a header folded in the game log come from the records under Other quests. Left-click shows the turn-in place on the map, right-click opens the quest in the quest log; the tooltip lists the objectives and the turn-in NPC with its certainty. The title is dragged to move it (position saved) and clicked to fold it; zones fold in the tracker only.
- Replacing the game's tracker: QuestWatchFrame, ObjectiveTrackerFrame or WatchFrame, whichever exists, is hidden while the tracker replaces it and shown again (with its update call) when it no longer does; nothing is hidden or shown during combat, it waits for the end of it.
- Settings: Options > Quest tracker and the Quest tracker entry of the right-click menu (show the tracker, replace the game's tracker, all quests or only watched ones, always show objectives). The tracker and the replacement are on by default.

### Changed

- The Journal lists levels, creatures, drops, rares, deaths and reputation; quests left it for their own tab. A saved Journal view of quests opens the first view once.

## Turn-in NPC from several sources, turned in or abandoned, 0.6.11

### Fixed

- A quest turned in was sometimes recorded as abandoned: the removal waited only one second for QUEST_TURNED_IN, which on WoW Forever can come a minute later or not at all. Now a removal the game marks as completed (C_QuestLog.IsQuestFlaggedCompleted) waits 90 seconds for the event and is otherwise counted as a turn-in without amounts (untracked: its experience and money show n/a, not None). Only a removal the game does not mark as completed is an abandon.
- Older records repaired once per character (QuestIncome.Repair, at the first QUEST_LOG_UPDATE with a readable log): a quest recorded only as abandoned that the game marks as completed becomes a turn-in without amounts (repaired), and a quest recorded as open that is no longer in the log is decided by the same mark.

### Added

- QuestEvidence.lua: the turn-in NPC weighed from several sources instead of the first one that answers: seen at a turn-in, listed by the NPC (active quests in GOSSIP_SHOW and QUEST_GREETING, the QUEST_PROGRESS window; saved per realm in questListed with the first time and the place), the Classic quest database, and a known NPC named in the quest text. A source is trusted by its record (right of checked, with a prior worth five turn-ins): the database is measured over all recorded turn-ins, the NPC list and the quest text at each turn-in from what they said before it (a listing of the same visit does not count; saved in questSourceScore). Agreeing sources combine; the quality is Confirmed (seen, or two sources agreeing at 97 percent or more), Likely (75 percent or more) or Estimate, and a disagreement is marked when another NPC is at 50 percent or more and nobody saw the turn-in. The place: recorded by the addon (now also from the NPC lists), else the Classic spawn, else the client's way point.
- Journal > Quests: Turn-in zone is white for Confirmed and Likely, gray for an Estimate and orange when sources disagree; the tooltip shows Certainty with the percentage, each source with its record, and the other NPCs named.

## Escort quests ready to turn in, 0.6.10

### Fixed

- Journal > Quests and the quest pins: an escort quest (Therylune's Escape) that the quest log showed as ready for turn-in stayed In progress and was missing from the Ready to turn in filter. The client keeps its event objective unfinished after the escort, and that objective outranked the log entry. When the log entry is marked complete, event objectives no longer count; kill and item objectives still do, and without the complete mark an event objective still counts as open.

## Zone instead of continent for database places, 0.6.9

### Fixed

- Journal > Quests: Turn-in zone showed Eastern Kingdoms or Kalimdor for a turn-in NPC taken from the quest database, because its world position was converted to the continent map only. NpcSources.WorldPlace now moves the point to the zone under it (NpcSources.ZoneAt: C_Map.GetMapInfoAtPosition, only UI map type 3, never a dungeon or micro map) with the zone's coordinates (GetMapPosFromWorldPos with the zone, else GetMapRectOnMap). Without a zone the continent stays. The same applies to NPC locations from the seed (trainer and vendor tooltips, Trainers list). Not yet confirmed in the client: GetMapInfoAtPosition is guarded and falls back to the continent.

## Turn-in zone without prefix, 0.6.8

### Changed

- Journal > Quests: Turn-in zone of a quest in progress shows only the zone (Darkshore), without the to prefix.

## Journal layout, 0.6.7

### Fixed

- Journal > Quests: the long note ran over the combo boxes, the Showing text and the search box. The note is shorter (the version history stays in the footer) and every Journal list places its combo boxes, search box, column headers, rows and footer 15 px lower, so a three-line note has room.

### Changed

- Journal > Quests: Time taken of a quest in progress shows only the time (2h 10m), without the running prefix.

## n/a for missing information, 0.6.6 (Discovery 0.1.9)

### Changed

- Missing information shows as n/a instead of Unknown everywhere it is displayed, on the owner's request: ListWindow.Unknown (all Journal, Kills, Quests, Economy and similar lists), Trainers and Recipes windows, Reports (chances, completion, values), Profession statistics, Crafting profit, the reagent window (Vendor price n/a, n/a count), item and pin tooltips (Drop chances: n/a), NPC tooltips (price n/a, cost n/a, Location n/a, Recipe n/a), the quest pin status, the turn-in NPC (n/a), the death tooltip (Killer n/a) and the status line version. Discovery 0.1.9: the module version, baseline version and builds in its window, chat and comparison output.
- Not changed: error messages (Unknown dock, Unknown command, Unknown scan), the export file values, internal state keys, and sentences that say a status is unknown.

## Quest database and rows for quests in progress, 0.6.5

### Added

- Data/QuestSeed.lua (287 KB, loaded after NpcSeed): every quest of the pinned CMaNGOS classic-db dump (commit c33f90b8, the trainer seed's source) with its level, minimum level, givers and takers (objects with negative IDs), and the name and first continent spawn of each giver and taker. Generated by tools/generate_quest_seed.py, which reuses the NPC seed parser (load_tables takes the table list); tools/check.py checks its header. NOTICE names it. Validation against the owner's data before building: 15 of 19 quests in progress have a taker in the dump, it agrees with all 39 recorded turn-in NPCs that it covers (5 are Forever-only quests) and with all 15 givers; the 4 missing quests (79008, 97926, 98013, 98461) are Forever-only.
- QuestIncome.TurnInTarget: an earlier turn-in first, then the database taker (QuestIncome.SeedTarget; the place the addon recorded for that NPC wins over the Classic spawn, converted with NpcSources.WorldPlace), then the way point, then a known NPC named in the quest text. QuestIncome.Level: the quest log level (GetQuestLogTitle), else the database level.
- Journal > Quests: a Level column for every quest; for this character's quests in progress Status shows the objectives done (3 of 4 done), Time taken the time since accepting (running 2h 10m) and the renamed Turn-in zone column where the quest goes (to Wetlands). The tooltip adds the quest's objective summary from the quest log. The sort setting key changed (questList), so the list opens sorted by last activity once.
- The probe now saves the build number (GetBuildInfo returned it as the second value, which was dropped), the quest log title values and the reward calls (GetQuestLogRewardMoney, GetQuestLogRewardXP, reward and choice counts).

### Findings

- On 1.60.1 C_QuestLog.GetNextWaypoint, GetNextWaypointText and GetNextWaypointForMap exist but returned nothing for 12 quests; QuestPOIGetIconInfo does not exist. The quest log text names the turn-in NPC and zone.

## Quest objectives in the Quests tooltip, 0.6.4

- A separate Journal view, Quest log (0.6.3, installed locally only, never released), listed the quests of the game's quest log with the giver, turn-in place and history. The owner found it a duplicate of Journal > Quests, so it is removed (view, menu entry, `/tgf questlog`, live redraw).
- Kept from it: the tooltip of a quest of this character in progress in Journal > Quests lists its objectives, done ones green (C_QuestLog.GetQuestObjectives, else the log leaderboard via GetQuestLogIndexByID).

## Quest turn-in place, 0.6.2

### Added

- The Quests list of the Journal tab shows where a quest in progress is turned in (Turn in to, with the zone), and a click opens the map at that NPC instead of the quest giver. The map gets a pin at the turn-in place of every quest ready to turn in (the game's yellow question mark) and of the quest clicked in the list; it replaces the giver pin of the same NPC.
- The place comes from, in this order: an earlier turn-in of the quest by any character of the realm (QuestIncome.LearnedTarget, the new questEnders store); the client's way point (C_QuestLog.GetNextWaypoint, when the client has it); a known NPC (quest givers and turn-in NPCs) named in the quest log text (GetQuestLogQuestText, read with SelectQuestLogEntry and the previous selection restored). Nothing known means no target: the giver is no longer assumed, since 12 of 35 recorded turn-ins went to another NPC.
- QUEST_COMPLETE now keeps the player position next to the turn-in NPC; QUEST_TURNED_IN records the NPC and that place in questEnders.
- questTargetProbe in the saved data keeps, for up to 12 quests per client build, what the client answers (way point, way point text, quest POI, quests on map, the objectives text and list), so the calls that work on 1.60.1 can be read from the saved data.

### Fixed

- The Quests list and its map click showed the quest giver's place as the place to go for every quest in progress, also when the quest is turned in to another NPC.

## Quest ready check, 0.6.1

### Fixed

- The Quests list of the Journal tab showed some quests as Ready to turn in while objectives were still open; the quest giver pin then went away too. On 1.60.1 C_QuestLog.ReadyForTurnIn or IsComplete answered true for such quests. JournalPins.Ready now asks the quest log first: an objective that is not finished (C_QuestLog.GetQuestObjectives, or the log leaderboard via GetQuestLogIndexByID and GetQuestLogLeaderBoard) means not ready, and the complete flag of the log entry (GetQuestLogTitle, 6th value, or C_QuestLog.GetInfo) decides when the entry can be read. The two API answers are only the fallback when the log entry cannot be read. Needs live confirmation with one of the affected quests.

## Auction house module, 0.6.0

- Milestone version requested by the owner: 0.6.0 instead of 0.5.194, for Titan Panel becoming optional (0.5.177 to 0.5.193) and this split.
- AuctionScan.lua, AuctionUndercut.lua, AuctionHistory.lua and Sales.lua moved from the core into TitanGatheredForever_AuctionItems, retitled Titan Gathered Forever: Auction house. Each starts with `local ns = TitanGatheredForever or select(2, ...)`, so it attaches to the core namespace in the game and to the passed table in tests. The generator writes the manifest from MODULE_EXTRAS (title, notes, extra files after Data.lua); the catalogue label stays Auction items.
- The core guards every use: Core start (Initialize calls), `/tgf sales`, the Auction house Options page (one note), the Auction prices menu entry, the Economy auction row (Needs the Auction house module), the Crafting profit footer and the reagent window profit line. Tooltips, Reports, CraftingView and Economy were already guarded.
- ns.AuctionModuleNotice prints once per account (db.auctionModuleNotice) at login when the module is missing or disabled, so a player who updated only the core learns where the features went.
- The generator writes ns.KnownModules (folder, settings id, label, standalone) into Data/Metadata.lua from the catalogue modules and catalogue/standalone-modules.json. MinimapButton.Modules adds every known folder missing from the addon list as state 'missing' (Not installed, gray, listed last with a hint line) and takes the settings id from that list, which fixes Herbalism (id Herbs) never showing Switched off.
- MinimapButton: a module other than Discovery shows its version (GetAddOnMetadata Version) only when it differs from the core's, in orange with an update line; Discovery always shows its own. Button.Icon gives Auction a coin (INV_Misc_Coin_01) and Discovery a spyglass (INV_Misc_Spyglass_02); FOLDER_IDS maps AuctionItems and Herbalism when ns.KnownModules is missing.
- Not installed is red (Disabled stays orange). Style.Separator draws a line after the Titan Panel row; the notes (other version, where to get missing modules) and the click hints follow it.
- Module names in the tooltip are the addon title without the leading Titan (Gathered Forever: Alchemy; Discovery as Gathered Forever: Discovery); missing ones are built the same way from ns.KnownModules.
- Discovery's version is no longer in the minimap list; Discovery 0.1.7 puts it in its window title (ns.env.moduleVersion).
- tools/install.py --skip FOLDER (repeatable) leaves a module folder untouched: not installed, replaced or removed. The core cannot be skipped.
- Discovery 0.1.8 is named Titan Gathered Forever: Discovery everywhere in the game (toc Title, window, LDB label, menu entry, guide, consent and command texts); the LDB object name TitanGatheredForeverDiscovery is unchanged, so Titan Panel keeps the plugin's place.
- Manifests: the core has `## Category: Professions`; every module (generated, and Discovery) has `## Category: Professions` and `## Group: TitanGatheredForever`, which the 1.60.1 AddOns list uses to fold modules under their parent (as Bagnon does with BagBrother). Needs a full client restart.
- Live finding: with OptionalDeps: Titan the AddOns list nested the core under Titan Panel (User Interface), and the modules, whose group parent was itself nested, stayed loose at the top level. OptionalDeps: Titan is removed from the core and Discovery; Titan Panel registers the LDB object through LibDataBroker_DataObjectCreated whenever it is created, and Titan still loads first by folder order.
- The minimap tooltip no longer shows the module as Switched off when the Auction items group is hidden in the material list.
- Data (db.auction, db.sales, mailLog, auctionLog, auctionUndercutLog and the auction settings) stays in the core SavedVariables, so disabling the module keeps it.

## Titan Panel state from the addon list, 0.5.193

- Fixed: the minimap tooltip and the General Options note took the panel entry (ns.Titan.broker) for Titan Panel, but the entry needs only LibDataBroker, which Bagnon (BagBrother/libs) loads too; with Titan Panel disabled the tooltip said Plugin active. Titan.PanelState reads the Titan addon: active (IsAddOnLoaded), disabled (listed by GetAddOnInfo but not loaded) or missing. The tooltip shows Active, Disabled or Not installed.

## Minimap button overview, 0.5.192

- The minimap button tooltip (MinimapButton.Tooltip) shows the core version, the installed TitanGatheredForever_* addons from the game's addon list (C_AddOns.GetNumAddOns, GetAddOnInfo, IsAddOnLoaded) with their profession icon and state: Active, Switched off (settings.categories) or Disabled (not loaded), Discovery last with its version; then the Titan Panel plugin state and the click hints.

## Escape closes the map only, 0.5.191

- Fixed: 0.5.190 reopened the list in the OnHide of the map, inside the same Escape, which then closed every window of UISpecialFrames, the reopened list included; and it hid the list also beside the small map. Nav.ShowMap now takes the list window out of UISpecialFrames while the map is open, hides it only when the map is maximized (WorldMapFrame:IsMaximized), and one frame after the map closed (C_Timer.After 0) puts it back into UISpecialFrames and reopens a hidden list.

## Map round trip, quest state pins and Turned in, 0.5.190

- Fixed: Nav.ShowMap opens the world map for every list (ListWindow.ShowOnMap, Unlearned recipes, Trainers, NpcSources.ShowOnMap, the source menus of the reports). It hides the current tab window and reopens that tab from a WorldMapFrame OnHide hook, so Escape closes the map alone and the tab returns with its state; before, Escape closed the map and the list together.
- Fixed: the giver of a quest clicked in Journal > Quests showed the note icon of QuestGiverPast whatever the state. JournalPins.focus keeps the clicked quest's status and the pin kind follows it: QuestGiverReady (ActiveQuestIcon, with the shadow), QuestGiver, QuestGiverDone (ReadyCheck-Ready), QuestGiverAbandoned (ReadyCheck-NotReady); the tooltip names the state. JournalPins.IsQuestKind covers the kinds.
- The Quests column Turn-ins is renamed Turned in and the note explains it counts the hand-ins of the characters shown.

## Quests ready to turn in, 0.5.189

- QuestsView marks an open quest as ready (status 'ready', label Ready to turn in, yellow) when JournalPins.Ready says so (C_QuestLog.ReadyForTurnIn or IsComplete), only when the list shows this character or all characters, because only the logged-in character's quest log is readable. The status filter gains Ready to turn in; In progress keeps the open ones. The quest name gets the game's mark of its state (GossipFrame ActiveQuestIcon, IncompleteQuestIcon, RaidFrame ReadyCheck-Ready and ReadyCheck-NotReady), drawn whole with Style.Icon(texture, size, true). The Quest column is 235 px and Status 110 px. JournalPins.LogChanged refreshes the list when a quest changes state.

## The Options divider on every list tab, 0.5.188

- The owner accepted the look of 0.5.187. The line is Nav.Divider (moved from ListWindow): every ListWindow tab draws it unless its spec sets divider = false (Journal and My materials), and Unlearned recipes, Trainers and Crafting profit draw it at -125 with their rows, scroll bars and empty texts 8 px lower (-140); the reports (Lifetime materials, Observed chances, PvP Board) start their content at 140 instead of 132. The Crafting profit footer moves from -492 to -500 to stay clear of the last row. Economy keeps its banded table without the line.

## The Options divider between the headers and the rows of My materials, 0.5.187 (trial)

- The divider moves back between the column headers and the rows (centred at -125). The headers keep their original place under the combo boxes (-100) and the rows start 8 px lower (-140).

## The Options window divider in My materials, 0.5.186 (trial)

- The line between the combo boxes and the headers is the divider of the game's Options window (Options_HorizontalDivider) at the height of its art, stretched to the list width; 0.5.183 had forced it to 4 px, which made a thick bar. Without the art, the 1 px gold line of 0.5.185 stays.

## Golden line between the combo boxes and the headers of My materials, 0.5.185 (trial)

- The thin gold line moves up between the row of combo boxes and the column headers (at -97); on a tab with the line the headers and rows sit 6 px lower (headers -106, rows -138) instead of the rows 8 px lower.

## Thin golden line under the headers of My materials, 0.5.184 (trial)

- The divider of 0.5.183 (the Options window art) was a thick brown bar and sat on the rows. It is now the same line as under the list of the professions Statistics: 1 px of gold at 55 %, 12 px under the header text, and the rows start 8 px lower (at -140 instead of -132) on a tab with the line, with the scroll bar and the empty text moved alike.

## Golden divider under the headers of My materials, 0.5.183 (trial)

- ListWindow draws a thin golden line with depth between the column headers and the rows when a tab asks for it (spec.divider): the Options_HorizontalDivider art of the game's Options window, else a gold line over a dark shadow line. Only My materials uses it, as a trial before the other tabs. Release notes renamed to release-notes/ref-0.5.183.md.

## Narrower Statistics combo boxes, 0.5.182

- The profession, character and view combo boxes of the professions Statistics are narrower (140, 140 and 128 px, 6 px apart instead of 164, 174 and 150), so the search box beside them is about 70 px wider. Release notes renamed to release-notes/ref-0.5.182.md.

## Statistics search box inside the panel, 0.5.181

- Fixed: the search box of the professions Statistics (0.5.173) was placed at fixed coordinates and ran past the right edge of the panel, over the profession buttons beside the game window. It is now anchored between the view combo box and the right edge of the panel, with its label to its left. Release notes renamed to release-notes/ref-0.5.181.md.

## Icons in Statistics > Attempts and profession icons, 0.5.180

- Statistics > Attempts shows the crafted item (else the recipe spell) or the gathering profession icon, which 0.5.179 missed. Style.ProfessionIcon gives each profession a game icon (Trade_* and similar, weapon masters a sword): the trainers of the Trainers tab, the Profession columns of Unlearned recipes and Crafting profit, the profession tabs and headings of Statistics > Gathered items, Learned professions and the Titan Panel list. Release notes renamed to release-notes/ref-0.5.180.md.

## Item icons in the lists, 0.5.179

- Style.ItemIcon, Style.SpellIcon and Style.ItemLabel put the icon before the name as inline texture text (14 px, border cropped, nothing when the client gives no icon). Used in My materials, Lifetime materials, Observed chances, Profession actions yields, Crafting profit (product), Unlearned recipes (vendor recipe item, else the trainer spell from the seed, else a scroll icon), Journal Creature drops, Statistics Materials and Gathered items, the reagent window, the auction history header and the Titan Panel list. Sort values and search keep the plain name. Release notes renamed to release-notes/ref-0.5.179.md.

## My materials tab, 0.5.178

- New first tab of the main window, My materials (MaterialsView.lua, a ListWindow): the catalogue materials the character holds with bags, bank snapshot and total, a scope combo box (in bags or bank, or all catalogue materials), a group combo box, search, sortable columns and the item tooltip on hover; the footer sums the items and says how old the bank snapshot is. A second view, Learned professions, lists skill, share of the rank and primary or secondary. It refreshes with the bags. The minimap button is back to its short help on hover (the material list there, added in 0.5.177, is removed) and its left click opens My materials the first time; `/tgf materials` opens it. The Titan Panel entry keeps its list. Release notes renamed to release-notes/ref-0.5.178.md.

## Titan Panel optional and smaller Options text, 0.5.177 (Discovery 0.1.6)

- Titan Panel is optional: the core manifest has OptionalDeps: Titan instead of Dependencies, and the thirteen modules and Discovery depend on the core only. Without a LibDataBroker display the panel entry is not created and nothing is printed (the old "requires Titan Panel" line is gone); the minimap button shows the material list when pointed at (the mouse wheel turns its pages, the hints are its footer), and its right click menu, the world map button and the Options window carry every setting. Any LibDataBroker display (Titan Panel, ChocolateBar, Bazooka) shows the entry. The General Options page says where the list is, also when the minimap button is hidden without a panel display. The Options page Titan Panel list is renamed Material list.
- The text of the Options pages is smaller: titles, headers, labels and buttons by about two points, notes by one, with tighter rows and smaller check boxes.
- Versioned notes prepared for the release: release-notes/ref-0.5.177.md and release-notes/ref-discovery-0.1.6.md.

## Moving the saved data to another computer, 0.5.176

- The Backup page starts with moving or backing up everything: it names the file (TitanGatheredForever.lua, plus TitanGatheredForever_Discovery.lua when Discovery is loaded), shows its folder in a box to copy (default install folder of Windows or macOS; the account folder from the account selected at login, YOUR_ACCOUNT when the client does not give it), tells how to open it in File Explorer or Finder, and lists the steps. It warns that the copied file replaces the data on the other computer. The settings export follows below it. The JSON statistics export is no longer linked from Backup: it is a split developer export, not a backup.

## Settings backup and the Options name, 0.5.175

- The Options entry is named Titan Gathered, with the addon icon before the name.
- New Backup page: Export settings puts every setting in a text box as one text to copy; Import settings reads such a pasted text and replaces the settings, then offers Reload interface. The text is read by a small parser (never run as code) and carries a checksum, so a partial or changed copy is refused with a message. Statistics stay out of it: the game's text boxes hold about 32 KB and the saved data is a few MB, so the page explains how to move everything as the SavedVariables file, and links the JSON statistics export.

## Settings in the game Options, 0.5.174

- The settings are also in the game Options window, AddOns tab, under Titan Gathered Forever, with a page per subject: General (minimap button, movable windows, window positions, icon appearance and buttons that open the windows), Titan Panel list, Professions, Map pins, Gathering spots, Map materials (a combo box picks the gathering profession), Travel routes, Auction house and Diagnostics. Each switch writes the same saved setting as the Titan Panel menu and runs the same update, and a page reads the settings again whenever it is shown, so the two never disagree. The Titan menu starts with Options..., and `/tgf settings` opens the Options page (the menu on a client without the Options window). New file OptionsPanel.lua: a full client restart is needed.

## Reagent use moved to Statistics, 0.5.173

- The Reagent use tab of the main window is removed: it showed the same estimate as Statistics > Materials in the professions window. Materials gains the two columns the tab had (leading profession and its share of the use, both sortable), and Attempts and Materials get a search box (Escape clears it). Titan menu > History and sources > Reagent use estimates opens Statistics > Materials. The main window has eight tabs, leaving room for later ones.

## No double question mark for a finished quest, 0.5.172

- When the objectives of a quest were done, the game showed its own question mark at the turn-in and the addon's silver question mark stayed next to it. The addon pin now disappears as soon as the quest is ready to turn in (C_QuestLog.ReadyForTurnIn or IsComplete), and comes back if the quest counts as open again. The quest log is watched with QUEST_LOG_UPDATE; the pins are redrawn only when a quest entered, left or finished its objectives. The pin tooltip shows such a quest as Ready to turn in.

## Quest pin with a shadow, 0.5.169 to 0.5.171

- The pin of a quest in progress is the game's silver question mark with a small drop shadow, so it reads on light maps. Two looks were tried and dropped: the question mark icon of the icon set (0.5.169, red on black on Forever) and a round badge on a dark disc with a ring (0.5.170).

## Quest pins only for quests in progress, 0.5.168

- Quest giver pins used the game's yellow exclamation mark, so every NPC a quest had ever been taken from looked like an available quest on the map and minimap. The pins now use the game's gray question mark and appear only while the character has a quest from that NPC in progress (checked with the quest log, C_QuestLog.IsOnQuest, and the record when the client gives no answer). They disappear when the quest is turned in or abandoned. The addon never draws the yellow exclamation mark: the game shows the quests that can still be taken.
- The switch is renamed Show quests in progress (world map Map options and the Titan menu). A giver opened from the Quests list whose quests are all done is shown with a plain note icon.
- The pin tooltip lists the quests in progress first.

## One Journal tab and windows that fit every screen, 0.5.167

- Kills and Quests are no longer separate tabs: with eleven tabs the strip reached the right edge of the window. They are views of the Journal tab, chosen in its combo box together with Levels, Deaths and Reputation; one character choice serves every view, the creature type filter shows for the kill views and the status filter for quests. Kills and Quests in the Titan menu, `/tgf kills` and `/tgf quests` open the Journal at those views.
- The tab strip of the main window never runs past the window: when the tab names are wider than the window (another font or language), the strip is scaled down as one piece.
- The main window and its tabs are scaled down when the screen is smaller than the window (low resolution or a large UI scale), refitted after a resolution or UI scale change, and kept on screen including the tabs.
- The sort arrow of a column header is drawn after the header text; on left-aligned number columns ("Last activity") it was drawn over the text.

## Loot per creature, rare creatures, quest givers and the Journal tab, 0.5.166

- Kills tab views, chosen in a combo box: Creatures (now with money per looted corpse and the loot in the row tooltip), Drops (every item a creature had in its loot window the first time it was opened, taken or not, with the chance per looted corpse and the average quantity) and Rare creatures (rare and rare elite creatures seen on the realm by any character, with times seen, kills, zone, coordinates and last sighting; a click shows it on the map). Pickpocketing a living creature is not counted as loot, and loot of gathering casts and fishing is left to the gathering statistics.
- Quests: the NPC a quest was accepted from and its place, the NPC it was turned in to, and the items received with the chosen reward, in the row tooltip. A click on a quest shows its giver on the map.
- New map pins: quest givers (where you accepted a quest from them) and rare creatures (where they came into view). Switches: Show quest givers and Show rare creatures in the world map's Map options and in the Titan menu under Trainers, vendors and other pins (renamed from Trainers and recipe vendors). No pins are recorded inside instances.
- New Journal tab (History and sources > Journal, `/tgf journal`) with three views: Levels (when each level was reached, the time logged in at it, experience from kills, quests and other sources, kills, quests and deaths per level), Deaths (when, where, at which level, in which kind of place and what dealt the lethal blow, from the death recap) and Reputation (gained, lost, today, last 7 days and the number of gains per faction, found by comparing the standings whenever they change).
- All views keep the same layout: combo boxes for the view and filters, a search box, sortable headers and a scroll bar.

## Kills and Quests tabs, 0.5.165

- New Kills tab in the main window (also History and sources > Kills in the Titan menu, and `/tgf kills`). It counts the creatures each character killed, from the killing blows the game reports with PARTY_KILL: your own and your pet's, and those of party and raid members as group kills. Each creature has its level range, type (normal, elite, rare, rare elite, boss), the experience per kill, the zone where it was killed most and the last kill date; the row tooltip adds the first kill and the zones. The combat log stays unused (it is restricted on Forever). A kill whose identity the client hides is counted as hidden in the footer, never guessed. Experience per kill is measured only when exactly one kill met one experience gain and no quest was turned in at that moment.
- New Quests tab (History and sources > Quests, `/tgf quests`). Each quest the character accepted, turned in or abandoned, with status (Completed, In progress, Abandoned or failed), turn-ins, experience, money, the average time from accepting to turning in, the zone of the last turn-in and the last activity. Quest names are not saved: the game provides them by quest ID and the list asks for them when drawn. Turn-ins recorded before this version keep their money; their experience, zone and time stay unknown.
- Both tabs follow the same layout: combo boxes for the character and the type or status, a search box (Escape clears it), sortable column headers, a scroll bar and the mouse wheel, without buttons or pages.
- Recording is always on, like all other data.

## One gathering switch per map, 0.5.164

- The three map switches Gathering spots (Enable gathering map in the Titan menu), On the world map (World map icons) and On the minimap (Minimap icons) are replaced by two that say what they do: Show gathering spots on the world map and Show gathering spots on the minimap. They are in the world map's Map options and in the Titan menu under Gathering map. The profession and material submenus are always available.
- Trainer, recipe vendor and weapon master pins are no longer hidden by the world map or minimap switch; they follow only their own switches, now named Show profession trainers, Show recipe vendors and Show weapon masters in the map menu too.
- The first load carries the old state over: a map shows gathering spots only if both the old Gathering spots switch and the old switch of that map were on. The old values stay in the settings unused.

## Data collection is always on, 0.5.163

- Nothing in the settings stops data collection any more: lifetime history, map spots, profession actions, production, PvP, rare loot and trainer and vendor windows are always recorded, and only disabling an addon in the AddOns list stops it. The recording switches are gone from the menus (Record lifetime history, Record profession actions, Record production and their per-profession menus, Record PvP lifetime history, Include rare loot, Record trainers and vendors when I open their window). Values saved by older versions stay in the settings and are ignored.
- Turning a profession off in the Professions menu only hides it: its spots, actions, production and history keep being recorded and show again when it is turned back on. An open recipe plan of a hidden profession is still cleared.
- Map spots are still not recorded inside instances; the statistics there are.

## Hiding map spots keeps recording them, 0.5.162

- The gathering map switches (Enable gathering map, the profession spot switches, the world map and minimap icons and the per-material visibility) only decide which spots are drawn. Gathering, fishing and loot spots are recorded while they are hidden and appear when they are shown again. Only turning a profession off in the Professions menu still stops recording its spots. The diagnostics line shows map visibility and recording separately.

## Warning for a cheap item, 0.5.161

- When even a full sale gains less than the deposit (a very cheap item), the Current listing shows a red "Not worth the risk: the gain is less than the deposit" instead of the number of units that cover the deposit, because a failed auction would cost more than a sale can earn.

## Current listing: units that cover the deposit, 0.5.160

- When the price is at or below what a vendor pays, the Current listing no longer shows what the sale would bring: only the red "Vendor pays more" comparison and the loss of a failed auction remain.
- The break-even percentage is replaced by the number of units that must sell for the gain over the vendor (the net, when no vendor price is known) to cover the deposit: "Units to cover the deposit: 3 of 20", "all 3", or "the item must sell" for a single item.

## Vendor comparison in the Current listing, 0.5.159

- The Current listing shows again what the sale brings against selling the same units to a vendor ("Auction vs vendor", green when the auction pays more, red with "Vendor pays more" when the vendor does). It is left out for an item no vendor buys.

## Current listing shows profit and loss, 0.5.158

- The Current listing of the Market history panel shows what matters for a posting and nothing else: "If sold, you earn" (the price after the 5 percent fee; the deposit comes back), "If unsold, you lose" (the deposit) and "Break-even sales" (the share of auctions that must sell for the earnings to cover the deposits lost on the others). The comparisons with a cost, with the last scan and with your earlier sales are gone.

## Economy counts sales, 0.5.157

- The Sales column of Economy (it was Units sold) counts successful sales: every confirmed auction invoice is one sale, a single item or a stack of a hundred alike, and every sale of a stack or item to a merchant is one sale. The number of items stays in the Market history panel of the auction house (Units sold of the selected item). The coverage text of the auction row mentions only net amounts now.

## Market history from your own sales, 0.5.156

- The chart of the Market history panel is the player's own history. With one or more days of confirmed sales of the item it shows the net price per unit of each day (the best day in green) and the trend from two days. Without a sale it shows one point, the price of the last scan; there is no daily history of scans any more (it would make the saved file large) and the old one is deleted. Without a scan, or when the item is not in the last scan, a short text tells what to do or why.
- The best sale of the item, the highest net price per unit the player ever got on the realm, is shown in the sales section with its date. It is kept in the saved data apart from the bounded sales ledger and counts only the player's own sales.

## Scan prices for every item, 0.5.155

- The auction scan kept only the reagents and the products of the installed professions, although the documentation says it keeps every item. An item outside them, for instance a ring with a random enchantment, had no scanned price, so the Market history in the Sell tab said "No scan prices in this period" even right after a scan. The scan now keeps the lowest buyout per unit and the number of auctions of every item (one packed number each outside the catalogue), so the Sell tab shows the scanned price and the 7 day trend of any item. The saved file grows with the number of different items on the realm. Run a scan once after updating: the earlier scan holds only the catalogue items.

## Weapon masters and the map menu, 0.5.154

- The world map and the minimap show the weapon masters of your faction in the capitals: Woo Ping in Stormwind, Buliwyf Stonehand and Bixi Wobblebonk in Ironforge, Ilyenia Moonfire in Darnassus (Alliance), Hanashi and Sayoc in Orgrimmar, Ansekhwa in Thunder Bluff and Archibald in Undercity (Horde). The tooltip of a pin lists the weapon skills the master teaches and tells for each one whether you know it (the weapon and the word Known in green, found in the spell book, the skill lines or the skill list), can learn it (white), cannot use it with your class, or reach it only from level 20 (polearms). The price is shown only after you have opened that trainer once, from what the game reported; with no known price nothing is written. The places and skills come from the Warcraft Tavern guide for WoW Forever (the place of Woo Ping was also seen in the game); the shared shop coordinates of Buliwyf and Sayoc are those of their shop. They are switched off in the Titan menu (Trainers and recipe vendors, Show weapon masters) or in the map menu.
- The button on the world map is now Map options. It holds every display setting of the map as a switch: gathering spots (on the world map, on the minimap and per profession), profession trainers, recipe vendors, weapon masters, the professions of trainers and vendors, flight points, boat and zeppelin routes and icon appearance, and as its last entry Clear saved spots. It no longer holds notes and nothing that is not about the map.

## Space under the tabs, 0.5.151

- The tabs of the Gathered items view sit a little higher, so the table header is no longer pressed against them.

## Shorter notes under the lists, 0.5.150

- The texts under the Statistics lists are reduced so they fit: the explanation of a profession tab is gone (the tab shows two summary lines), the Overview and Attempts notes are one line, and the "Measured since" date is no longer shown in the profession summary.

## Notes under the lists, 0.5.149

- In every view of the Statistics panel the extra texts are under the list, never between the header and the rows: the counts of Attempts, the summary lines of a profession (completed, items collected, worth, active time, rate per hour) and the explanations. A thin gold line separates them from the "Showing a-b of n" counter.

## Gathered items in tabs, 0.5.148

- The Gathered items view of the Statistics panel has tabs under the pickers: Overview (the summary of every gathering profession: completed, items collected, worth, active time and rate per hour) and one tab for each installed gathering profession, which is one table of its items under one header. The profession picker is replaced by the tabs in this view.
- A change of the order no longer scrolls a list back to its start.

## Sorting by column, 0.5.147

- Every window with columns sorts by a click on a column header: Recipe browser, Profit browser, Trainer browser, the recipe reagent planner, Lifetime materials, Observed chances (also grouped by item), Reagent use, and in the Statistics panel of the Professions window every column of the Attempts, Materials and Gathered items views. A text column starts from A to Z, a number column from the highest, a second click reverses it, an arrow marks the column and a row without a value is always last. Equal values keep a fixed order (name, then identity), so a list never jumps. The chosen order of each window is saved and restored. Until the first click each window keeps the order it had. The Economy window has no list to sort and the PvP Board is a fixed statement, so neither sorts.
- In the Gathered items view the rows of each gathering profession are still limited to the most collected (or the most valuable, when Total value is chosen); the other columns sort those rows inside each profession.
- The Titan panel list of materials can be ordered inside its sections: right click, Display > Sort items, Item ID (as before), Name, Most first or Fewest first. The count is bags plus bank (the bank only when bank counts are shown). The choice is saved.
- The new file ColumnSort.lua needs one full restart of the game after the update.

## Menu entries for modules, 0.5.144

- The menu of the add-on (right click on the minimap button or on the Titan entry) can be extended by other modules with `ns.Titan.AddMenuExtension(function(root) ... end)`; a failing extension never breaks the menu. Titan Gathered Forever: Discovery uses it for "Titan Gathered Discovery".

## Equipment repair costs, 0.5.143

- What repairs cost is recorded for each character (a running total and the number of repairs) and shown in Economy as "Equipment repairs", next to the merchant buybacks, as spending. A repair is recognised at a merchant when the wallet falls by exactly the amount by which the cost of "repair all" (`GetRepairAllCost`) falls, which also covers a single repaired piece; a drop that does not match that (a purchase, for instance) is not a repair, and a client without the cost API records nothing. A repair paid from the guild bank costs the player nothing and is not counted. Repairs made before this version are not known.

## Sell All Junk Items in the vendor statistics, 0.5.142

- The buyback list of a vendor holds 12 stacks, so a sale of more stacks at once (Sell All Junk Items) could not be matched to it and was logged `unmatched`, missing from the Economy statistics. When the list cannot prove a sale, the bags now do: the items that left them, counted per item (a moved stack cancels out) and valued at their vendor price, must add up to exactly the money gained. Then each changed stack is recorded as a sale (diagnostic reason `bags` in `vendorLog`). An item without a known vendor price, a different total or a bag API that cannot be read keeps the old result (`unmatched`), so nothing is guessed. Junk sold before this version stays unrecorded.

## Statistics view combo box and all gathering, 0.5.141

- The three views (Attempts, Materials, Gathered items) are chosen in a combo box on the row of the pickers instead of three buttons, like every other picker.
- The profession picker of the Gathered view has "All gathering" (the first, and the default unless the other views were filtered to one gathering profession): every installed gathering profession one after the other, with a blank line between them, as the Yields data already supports.

## One Statistics panel for crafts and gathering, 0.5.140

- The Statistics panel in Professions has three views, Attempts, Materials and Gathered. Attempts is one sortable list of the crafted recipes and, as one row each, Mining, Herbalism, Skinning, Fishing and Disenchanting (gathering rows are marked "(gathering)"), with attempts, completed and completed %. A click on a gathering row shows its details (failed, interrupted, stopped, unresolved, when recording began, and the note that Fishing completion means a catch window).
- Gathered is what the Profession actions window showed as "Gathered, most items" and "Gathered, most valuable": the items one gathering profession collected with share, unit value, total value and best sale and the summary lines; click Quantity or Total value to sort, click an item for its sources.
- The profession picker has the gathering professions as well, and opening a Skinning, Herbalism or Fishing page in Professions selects that profession.
- The Profession actions tab is gone from the statistics windows and from the Titan menu; `/tgf actions` opens Statistics. The code of that window is not used any more and can be removed in a cleanup; the saved data is untouched.

## Sortable Statistics headers, 0.5.139

- The header of the Statistics list sorts it. A click on a column sorts by it (recipe and material names a to z, the numbers from the highest); a second click on the same column reverses the order, and a small arrow marks the column and direction. Recipes and Materials keep their own choice (Recipes by name, Materials by estimated use, as before). Equal values keep a fixed order, by name, so the list does not jump between refreshes; recipes without attempts sort last by Completed %.

## Statistics columns reduced, portrait free, 0.5.138

- The Statistics list has the columns Recipe, Attempts, Completed and Completed %. Matched, Items, Bonus and Multicraft are gone: across all 1277 recorded crafts none had a matched output or a known bonus or multicraft rate (the client gave no value), so they only ever showed Unknown. The recipe names get the room; the same figures are still in the details menu of a recipe (click it) for when the client provides them.
- The panel background no longer covers the round profession portrait in the top-left corner of the window: the top band of the background starts to the right of it.

## Statistics close with the profession tabs, 0.5.137

- Statistics are shown only after a click on the Statistics button. A click on any tab of a profession (found by their place beside the right edge of the window) closes them and shows the profession; a change of the profession reported by the client does the same, as does the native Book page. The Statistics button still opens and closes the panel.
- While the panel is open the native pages (crafting, book, specializations, orders) are made transparent, so their skill bars no longer draw over it; their alpha is given back when the panel closes. Nothing of the native window is hidden or changed otherwise. `professionLog` records the first openings (stage `stats-tabs`: how many tab buttons were hooked).

## Statistics panel above every native frame, 0.5.136

- A higher frame level alone did not stop the skill bars from drawing over the Statistics panel. When the panel is shown it now measures the frames of the Professions window and the frames of other add-ons anchored to it, and takes a frame strata and level above all of them (strata at most FULLSCREEN, so the menus of the client stay on top; its own controls move up with it). The first three openings are logged in `professionLog` (stage `stats-layer`: how many frames were measured, the strata and level chosen and the five highest frames with their names), so the frames that drew over the panel can be identified from the saved variables.

## Statistics layering and lifetime counts, 0.5.135

- The Statistics panel is drawn far above the native Professions window (frame level plus 500): the skill bars of the professions page (Leatherworking, Skinning, Cooking, Fishing, First Aid) showed through it. The Items column is wider so "Unknown" is not cut.
- The lifetime number of crafts is no longer written beside the recipes in the native list: that list already shows, in square brackets, how many can be made with the materials at hand, and the two numbers were confused. The count is the Completed column of the panel and a "Crafted so far" line in the right click menu of a recipe (shown when it is above zero).

## Statistics columns and button placement, 0.5.134

- The Statistics panel in Professions shows all columns of the removed Crafting and cooking window again: Recipe, Attempts, Completed, Completed %, Matched, Items, Bonus and Multicraft, with the explanation of Completed % and of the readable-field counts under the list. The materials view keeps the material and the estimated use.
- The Recipes and Materials buttons moved to the row of the pickers: the profession portrait and the skill bar of the native window covered them in the top-left corner of the panel.

## Statistics in Professions, 0.5.133

- Move Crafting and cooking to Statistics at the bottom of the native Professions window. Recipes shows tracked crafting outcomes and output details. Materials shows estimated reagent use. Both views have profession and character filters.
- (Replaced in 0.5.135: the count is no longer appended to the native recipe rows.)
- Restart the client to load ProfessionStats.lua.

## Economy with an empty Forever realm name, 0.5.132

- Accept the empty realm name returned by Forever for merchant sales and cash quest rewards. Economy already reads auction and loot records under this key.

## Quest rewards and combined economy, 0.5.131

- Record the cash reported by Forever when turning in a quest, including repeated turn-ins. Economy shows recorded merchant proceeds, net auction proceeds, quest rewards and mob coin pickups across characters on the current realm.
- Exclude overlapping quest and loot wallet changes from merchant attribution. Keep unverified amounts out of the total. Market history and Economy share the confirmed auction mail ledger.
- QuestIncome.lua is a new runtime file. Restart the client to load it.

## Merchant event routing and read diagnostics, 0.5.130

- Send merchant and wallet events to the vendor ledger from the core event handler. The saved vendor log records collector startup, merchant opening and the specific unreadable buyback field. The item-link fallback can recover an item ID when the primary API fails.

## Merchant sales and buybacks, 0.5.129

- Economy records merchant sales when items added to the native buyback list match the wallet credit. The merchant row shows units sold and proceeds, which contribute to Total income.
- Buybacks show units and spending separately. The saved diagnostic log `vendorLog` keeps the latest verified transactions and unmatched merchant changes.

## Mob loot income, 0.5.128

- Economy shows money picked up from mobs and adds the verified amount to the recorded income total. The collector requires a cleared coin slot attributed to a dead creature and a matching wallet increase. Coverage starts with recorded pickups.

## Economy overview in the main window, 0.5.127

- The Economy tab shows quantities and verified net income from confirmed auction invoices recorded on the current realm, with separate auction settlement amounts. Open it from the tab strip or Titan menu > History and sources > Economy.
- Merchant sales and quest rewards show that recording is pending. The combined income is shown as a lower bound when verified auction income is available.

## Compare Sell with settled sales and scanned prices, 0.5.126

- Current listing compares the entered unit buyout with the latest scanned buyout and the estimated net per unit with the weighted net per unit from confirmed sales.
- Your sales shows the actual sale price, net after the invoice fee and the credit attached to the mail, which can include returned deposits. The client invoice supplies the sale amount and quantity when available. Net is shown when the invoice reconciles with the amount in the mail.
- The opened-mail hook follows the native Forever mail frame so a later invoice can complete the existing ledger entry.

## Sell panel layout follow-up, 0.5.125

- Show history sits below the auction title bar, to the right of the Create Auction tab.
- The Current listing section in Market history shows the gains, unsold deposit, break-even rate and vendor floor warning. Removing the old panel below the auction house frees the tabs and Scan prices.

## Sell market history panel, 0.5.124

- The selected item or material in Sell has a collapsible market history panel at the left edge of the auction house. It docks outside the window when space permits and opens on request as an overlay near the screen edge.
- The panel shows the last scanned lowest unit buyout and a seven-day trend from completed scans. It also summarizes 30 days of confirmed sales from the mailbox ledger, with estimated sale dates and unit prices when invoice and quantity data are available.

## Mail log without commands, 0.5.123

- The sales ledger writes its own evidence into `mailLog` at the game events, with no command needed: a row for every reading of the inbox that found something new or a different number of mails (source MAIL_SHOW, MAIL_INBOX_UPDATE or OpenMail_Update, number of mails, sales recorded), a sample of every other mail (subject, sender, money, days left) once per session, the raw invoice values of sales and of skipped auction mails, and a row when the client call fails. The log keeps 120 rows.

## Sales ledger from the mail, 0.5.122

- New `Sales.lua`: when a mailbox is opened (and when a mail is opened, which makes the client load its invoice) the inbox is read and each "Auction successful" mail that holds money is recorded once in the saved variables (`sales.entries`): character, item name and id when the client knows it, stack size when the subject carries it, money received, the estimated sale time, and the price, deposit, fee and buyer when the invoice is readable. Unknown values stay nil. Mails are matched on character, subject, money and estimated expiry (30 seconds tolerance), so rereading never duplicates, identical mails stay separate sales, and a mail emptied later (money 0) neither erases nor repeats its sale. Nothing is opened, taken or changed in the mailbox.
- `/tgf sales` prints the number of recorded sales and the newest five. `mailLog` keeps the last 40 raw readings (new sales and skipped auction mails such as "Sale Pending") to check against the client. Open questions to verify live: the exact subject text and whether it carries the stack size, whether the invoice is readable before the mail is opened, and what the money in the mail contains (proceeds plus the returned deposit).

## Undercut row back in the window, 0.5.121

- The Undercut row (label, combo box, "AH sold" and "Vendor") is back inside the Sell form, in the free line above the Buyout Mode check box (a little higher on the commodity form). Only the gains line, the unsold line and the red warning stay in the panel under the window, which is smaller now. The window is still never resized.

## Posting lines in a panel under the window, 0.5.120

- Closing the auction house with ESC after a price had been filled raised errors in the client's own code (Pool release of nil in the scroll list, GetCommoditySearchResultInfo). With the window height change switched off the errors stopped, so the height is no longer changed at all.
- The Undercut row and the posting lines now sit in a panel that hangs under the auction house window (full width, dark with a gold top edge) and is shown only while a Sell form is shown. The window keeps its size on every form.

## Compact posting rows, 0.5.118

- The Undercut row is at the left edge of the Sell form: the label, a narrow combo box (2, 5, 10 and 15 percent) and, right after it, "AH sold" (what a sale brings after the fee) and "Vendor" (what a vendor pays for the same stack). Below it, from the left edge, come the gains against the cost and against a vendor and the unsold line; the red vendor floor warning is above them. The custom percentage and its text field were removed; a saved custom value that equals a preset becomes that preset, any other falls back to 5 percent.
- 0.5.118: the gains and unsold lines are two separate texts, 32 pixels from the left edge, with a gap between them (a large line spacing in one text made the coin icons rise); the Undercut row is at the same left edge (32 pixels), aligned with the lines above it, and the red warning has a little more room above the gains line.
- (Replaced in 0.5.120: the window is no longer made taller; the rows are in a panel under it.)

## Discovery module 0.1.0 (standalone, separate version line)

- A new folder, TitanGatheredForever_Discovery, with its own version line (0.1.0). It is not part of the published collection and does not change the core, the profession modules or their versions. See [ref-discovery-0.1.0.md](ref-discovery-0.1.0.md) for the full text, [book-discovery-contributors.md](../book-discovery-contributors.md) and [ref-discovery-data-format.md](../ref-discovery-data-format.md).
- Tooling: catalogue/standalone-modules.json lists such modules; tools/package.py --standalone builds its ZIP, index and checksums into dist/standalone/; tools/install.py --standalone-only installs only it; tools/generate_discovery_art.py draws its emblem and tools/generate_brand_icons.py packages the icon; tools/read_discovery.py is the offline reader. The version check of the manifests lets this module keep its own version.
- CurseForge text: [curseforge/ref-titan-gathered-forever-discovery.md](../curseforge/ref-titan-gathered-forever-discovery.md). The CI build also builds the standalone package as a verification artifact; it does not publish it.

## Warning about the old folders, 0.5.108

- The folders were renamed in 0.5.84 (TitanGatheredForeverV3 to TitanGatheredForever, and the modules). A player who unpacks a new download over an old installation has both sets: they share the saved table name TitanGatheredForeverV3DB and the exported namespace, and the new version does not read the old saved file. At login the core now checks whether any of the fourteen old folders is loaded and, if so, prints two chat lines: which folders, and to delete them and copy TitanGatheredForeverV3.lua to TitanGatheredForever.lua to keep the statistics. Nothing is printed when no old folder is loaded. The check cannot stop the start (pcall). The old folders cannot be removed by the add-on itself.

## Profit against the cost of the item, 0.5.107

- The "Sold" line now also shows the profit against what one unit costs to buy again (Economy.UnitCost: the lowest buyout of the last auction scan or a merchant price, whichever is cheaper) next to the gain against a vendor, for example "Sold: 4g 7s net, +3g 2s vs cost, +4g vs vendor". Without a known price the figure is left out. The cost is a replacement cost, not what the player paid; an unsold auction still costs the deposit only, because the item stays with the player. The line says "net" instead of "after fee" to stay short enough for the panel.

## Commodity block as marked by the user, 0.5.106

- On the commodity form the strip moved 32 pixels left and the posting lines 36 pixels right and about 10 pixels lower, with a little more room between the lines, matching a screenshot on which the user marked the wanted position. The form of single items is unchanged.

## Commodity block 8 pixels higher, 0.5.105

- On the commodity form the strip, the posting lines and the warning sit 8 pixels higher, away from the bottom edge of the panel (the red line almost touched it). The form of single items is unchanged.

## Warning moved under the posting lines, 0.5.104

- On the commodity form the red warning sat between the Create Auction button and the strip, touching the button, and its long text ran into the list pane. It now sits under the two posting lines and is shorter ("Vendor floor after fee: Buyout set to" and the price).

## Posting lines follow the form, 0.5.103

- On the commodity form the Create Auction button sits just above the undercut strip, so the posting lines and the red warning overlapped it (screenshot of Linen Cloth). There the two lines now go below the strip, where this form has free room, and the red warning sits under them; on the form of single items nothing changes.

## Posting lines moved up, 0.5.102

- The two posting lines sit 10 pixels higher above the undercut strip, as the user asked after seeing them live (no overlap with the Create Auction button on the single-item form).

## Posting profit lines and a floor after the fee, 0.5.101

- Two lines above the undercut strip show the auction as it stands (price, quantity, duration, deposit as the client has them): "Sold" with the sale after the 5 percent fee and the gain or loss against a vendor, and "Unsold" with the deposit that an expired auction costs and the share of auctions that must sell for posting to pay (deposit divided by gain plus deposit); a sale that does not beat a vendor says so in red. They follow every change of the quantity, duration and price. The fee rate (assumed 5 percent) and the loss of the deposit on expiry are not yet confirmed with a real sale.
- The floor of the fill is now the lowest price whose sale after the fee still brings what a vendor pays (Economy.MinPrice), not the vendor price itself, which would have been a loss against selling to a vendor. The red line says "Vendor floor after fee" (0.5.104: shortened, it ran into the list pane).

## Trace removed, single-item form confirmed, 0.5.100

- The trace of 0.5.99 is removed (and its saved rows are cleared). It showed that the form of single items is filled: the search event arrives, the answer is used and the Buyout goes into PriceInput. Confirmed on screen with Buyout Mode on (Stiletto, 2 percent under a lowest buyout of 5 silver gave 4 silver 90 copper in Buyout Price). The earlier note that this form was not filled was wrong: the items tried then had no other auction. Buyout Mode off (SecondaryPriceInput) is not yet checked.
- Deposit, from the readings of 0.5.98 and the Deposit line of the form: for the whole auction, vendor price times quantity times 2.5 percent per hour, whole copper, independent of the price. Duration 1 is 2 hours on the form (3 and 2 follow as 24 and 8 hours from the ratios).

## Temporary trace for the single-item form, 0.5.99

- The saved deposit readings (0.5.98) showed that the Buyout was never filled on the form of single items: all fills in auctionUndercutLog are from the commodity form. A step trace (auctionUndercutTrace, last 60 steps: selection, search, search events, results, input used) is added to find the cause and will be removed again. The deposit readings also show that the deposit is for the whole auction, follows vendor price times quantity times 2.5 percent per hour (durations 1, 2, 3 are 2, 8 and 24 hours) and does not depend on the price.

## Posting cost: calculation and deposit evidence, 0.5.98

- Economy.Posting works out what one auction brings: the sale after the fee, what an unsold auction costs (the deposit, the item stays with the player), the gain against a vendor and the share of auctions that must sell for posting to pay. Economy.MinPrice gives the lowest price per unit that still beats a vendor after the fee. Nothing is shown in the Sell tab yet.
- The deposit that the client asks is read from the Sell forms (GetDepositAmount) on every update and logged in auctionDepositLog (last 30 readings: deposit, duration, quantity, prices, vendor price). It tells whether the deposit is for one unit or for the whole auction and how it follows the duration; the display and the fix of the vendor floor of the undercut (the fee is not yet counted there) follow once these readings are checked live.

## Undercut debugging trace removed, 0.5.97

- The step trace (auctionUndercutTrace) that found the failures of the first live tests is removed; the fills stay in auctionUndercutLog. Live checked on the commodity form (Clam Meat): fill, combo box, custom value, recalculation after a change and the vendor price floor. The form of single items (Buyout Mode, SecondaryPriceInput) is not yet checked live.

## Undercut sets the vendor price when the percentage is too high, 0.5.96

- A percentage that would put the Buyout below what a vendor pays (for example 80 percent of 25 copper) left the old price in place, which looked like a value that was not recalculated. The Buyout is now set to the vendor price, a red line above the strip says so (with the price in coins), and the line is cleared at the next fill. The chat gets the same message.

## Undercut strip moved up and left, 0.5.95

- The strip is in the row above the Buyout Mode check box and starts further left, so the label, the combo box and the custom value field all fit in the left panel.

## Undercut follows the percentage, 0.5.94

- Changing the percentage in the combo box, or confirming another custom value, prices the selected item again from the last search answer, also over a price typed before. No new search is sent.

## Undercut vendor price fix, 0.5.93

- The vendor price check called the global GetItemInfo, which this client does not have (Lua error at the first answer), so no price was filled. It now uses Economy.VendorSell (C_Item.GetItemInfo), and an error while reading the vendor price can no longer stop the fill.

## Undercut trace of the answer, 0.5.92

- The answer of the client now arrives (52 auctions) but no price was filled. The trace keeps the lowest price, the vendor price and the field names of the first result to find the step that stops the fill.

## Undercut waits for the answer of the client, 0.5.91

- The trace showed that the client reported its message queue as not ready right after an item was chosen, so the fill gave up while the client's own search answered a moment later. A busy queue no longer cancels the fill: no search of our own is sent and the client's answer is used. The price is checked 0.4 s after the fill and put back if the client wrote its own default price over it (the log keeps the value read back and a reapplied flag).

## Undercut trace, 0.5.90

- The first live test did not fill the price and the log stayed empty. The steps of the fill (item selected, search sent, answer received, reason for skipping) are now kept in the saved variables (auctionUndercutTrace, last 40) to find the cause.

## Undercut strip in a fixed row, 0.5.89

- The Create Auction button moves between the Sell forms, so the strip overlapped it. The strip is now in the bottom row of the left panel, right of the Buyout Mode check box, with the shorter label Undercut.

## Undercut strip clear of Buyout Mode, 0.5.88

- The strip overlapped the Buyout Mode check box of the single-item Sell form. It is now higher, in the free place between the Create Auction button and that check box.

## Undercut strip moved into the Sell form, 0.5.87

- The strip with the percentage combo box was below the window of the auction house, where the Buy, Sell and Auctions tabs covered it. It is now in the free place of the left panel under the Create Auction button and is shown only while a Sell form is shown.

## Automatic Buyout undercut in the Sell tab, 0.5.86

- New core file AuctionUndercut.lua (needs a full client restart). Choosing an item in the Sell tab starts a live search; the Buyout is filled with the lowest foreign buyout minus a percentage. A combo box under the auction house window offers 2, 5, 10 and 15 percent and Custom with a text field (0.1 to 90). Own auctions are ignored, the price never goes below the vendor price, and a typed price is left alone. A Titan menu check box switches it off. Fills are logged in auctionUndercutLog.
- Not yet confirmed in the game: which input holds the Buyout in the form of single items (the log records the input used), and the placement of the strip. Live results go to ref-wow-forever-progress.md.

## Auction Sell tab probe, 0.5.85

- The names of the Sell frames were read from the client with a probe (auctionProbe, now removed): CommoditiesSellFrame and ItemSellFrame with SetItem and PriceInput, and the C_AuctionHouse search functions all exist.

## Matching folders and project artwork, 0.5.84

- Runtime folders/manifests and dependencies use TitanGatheredForever and TitanGatheredForever_*; texture paths, addon metadata lookups, generated publishers, packages and tests follow those names. The development directory is titan-gathered-forever. The previous exported namespace remains an alias and the saved table key remains TitanGatheredForeverV3DB.
- The installer backs up and removes old runtime folders, copies previous account/character saved files to the new filenames without executing or changing their contents, and migrates addon enablement. It refuses conflicting saved state, requires a closed client for the real migration and rolls back runtime and state writes together on failure. Original saved files are retained.
- All four projects have their own versioned artwork/ directory in their development root. Gathered's artwork/v1/ contains all fourteen of its addon designs; the other projects each keep their own design. PNG masters, 1024px logos, 400px avatars and 64px icons are preserved byte-for-byte and excluded from runtime ZIPs. Old artwork is retained in the source migration backup.
- Development directories are titan-gathered-forever, titan-command-history, titan-approx-dps and target-ranger. No remote repositories, releases or CurseForge projects are renamed or published.

## Official name and stable version, 0.5.83

- The public product name is Titan Gathered Forever: manifests, Titan Panel, tooltips, status messages and window titles no longer display TG3 or TGF v3. The compact map button says Map spots. Internal folder names, dependencies, namespaces and SavedVariables remain compatible.
- The user requested stable numeric versions for every addon. All fourteen Gathered manifests now use 0.5.83 without a beta suffix. Historical release notes and evidence retain their original version designations.
- The complete artwork collection now covers all four local projects and seventeen addon emblems: Gathered's fourteen, Command History, Approx DPS and Target Ranger. The previously omitted projects have their own large PNG logos, 400px avatars, 64px previews and game textures. No website or CurseForge publication is implied.

## Original addon artwork, 0.5.82-beta

- A coordinated original fantasy emblem for the core, twelve profession modules and Auction Items. Every manifest declares its own IconTexture; each standalone download includes its own 64px uncompressed 32-bit TGA. The core's Titan and minimap buttons use the new core emblem.
- Large artwork, 1024px PNG logos, 400px avatars and 64px PNG previews are kept outside runtime under branding/v1. Includes a companion Titan Command History design and the generation prompts. No CurseForge upload or website deployment is performed.
- Forever's AddonList.lua reads IconTexture and otherwise uses the question mark. Source evidence: https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_AddOnList/AddonList.lua (inspected 2026-11-16). Actual rendering and small-size clarity remain live checks after a full client restart.

## More room before the gathered list, 0.5.81-beta

- The gap between the profession title with its two summary lines and the list of items is 18 pixels (it was 8).

## Normal row spacing in the gathered list, 0.5.80-beta

- Since one profession is shown per page, the items of the gathered views are back to the normal row spacing of the other lists. Only the title and the summary lines keep their tighter layout.

## One gathering profession at a time, 0.5.79-beta

- The gathered views of the Profession actions window show one profession per page. The profession box lists only the installed and switched on gathering professions (no All professions entry there), starts with the first one, and falls back to the first one when the chosen profession is switched off or gone. The Actions summary view keeps All professions.
- A player without any gathering profession gets the message No gathering profession (Mining, Herbalism, Skinning, Fishing) is installed or switched on instead of an empty page, and a test opens every report with no profession addon installed.

## Green dates and a gap before the item list, 0.5.78-beta

- Every date and time of day is green (Style.Date), so it stands out from the gold labels and the white values: Measured since, Recording began, First recorded, the PvP and reagent coverage dates, Bank observed, Last seen on the map, Visited and Confirmed in game (the status words are gold now, only the date is green).
- A small gap separates the two summary lines of a gathering profession from its list of items.

## Summary lines use the full width, 0.5.77-beta

- The two summary lines of each gathering profession run across the whole width of the window instead of the first column, so the Measured since date no longer wraps to a new line.

## One text and price style, 0.5.76-beta

- Informational text is small and gold in every window (notes, footers, empty messages, range lines, the Crafting window note and scope line, the export texts) and the data in it is white, so a label and its value are told apart: Completed: 100, Items collected: 105, Showing 1-18 of 40, Counting: bags, the profit footer counts and the browser footers.
- Every price is in the game money format with gold, silver and copper icons: the gathered views and their summary lines, the profit and recipe windows, the reagent window, the vendor each line of the tooltips (the trainers and the recipe browser used plain 1g 2s text before). Style.Label, Style.Value and Style.Range are the helpers; tests/style_stub.lua gives the test stubs the same text.
- The rule is written in AGENTS.md so new windows follow it from the start.

## Space between professions, 0.5.75-beta

- In place of the removed line, a blank row of 26 pixels separates one profession of the gathered views from the next.

## No separator line, 0.5.74-beta

- The gold line above each profession title is removed (it looked odd). The large gold title stays, and the rows go back to the normal text when the view is switched away from the gathered lists.

## Profession sections, 0.5.73-beta

- Each profession in the gathered views starts with a large gold title and, from the second profession on, a thin gold line above it, so the end of one list and the start of the next is clear at a glance. The summary lines follow the title in the normal text.

## Denser gathered lists, 0.5.72-beta

- The gathered views of the Profession actions window use tighter rows (2 pixels of padding instead of 6, 4 for the summary lines), so more items fit under each other.

## Gathering yield and value, 0.5.71-beta

- The Profession actions window has a view box with three views: Actions summary (as before), Gathered, most items and Gathered, most valuable. The gathered views list for each installed gathering profession (Mining, Herbalism, Skinning, Fishing, Disenchanting) two summary lines and its 40 most collected items (the most caught fish for Fishing) with the quantity, the share, the unit value, the total value and where it sells best.
- The value of an item is the better of the vendor price and the lowest auction buyout of the last scan after the fee; an item without a known price is shown as No price and counted in the summary, never guessed. The summary line gives the collected items, their worth and the number of unpriced items.
- Value per hour: the addon now measures the active gathering time per profession (the gaps of at most 2 minutes between attempts) and counts the items obtained in that same time, so the rate (money and items per hour) divides two things measured over the same period. It needs at least 5 minutes of measured time and starts from this version on; older gathering has items but no time, so it is listed without a rate.
- New file Yields.lua (full client restart needed), Economy.Sale for the best sale of one item, Actions.Yield and the per profession fields active, timedBegan and timedItems in the saved actions.

## Reports follow the installed professions, 0.5.70-beta

- Lifetime materials, Observed chances and Crafting and cooking (and Profession actions) now leave out the data of a profession whose addon is not installed or that is switched off in the Titan menu, the same way the map, the unlearned recipes, the trainers and the crafting profit already did. Items obtained or crafted only through such a profession are hidden, items that other sources or installed professions also provide stay. The profession filters list only the installed professions. Nothing is deleted: switching the profession on shows its data again.

## Game icons for the docks, 0.5.69-beta

- Docks use original game icons found with the atlas search: Islands-AllianceBoat for boats and Vehicle-Air-Horde for zeppelin towers, each only when the client has the atlas, drawn over a dark silhouette for contrast. Neutral boat docks and any dock without a usable atlas keep the tinted anchor. The Dock icon submenu under Boat and zeppelin routes switches between Game icons (default) and Anchor. No new file, a /reload is enough.

## Atlas search saved to a file, 0.5.68-beta

- /tgf atlas <word> now saves every matching atlas name (up to 1500 per word) in the saved variables instead of printing the first 40 in chat, so the list can be read from the file after /reload.

## Atlas search, 0.5.67-beta

- New diagnostic command /tgf atlas <word> lists the Blizzard icon atlas names that contain a word (for example ship or zeppelin), so the dock marker can use an original game icon whose name is confirmed in the client. Nothing else changed.

## Anchor dock markers, 0.5.66-beta

- Docks and towers on the map are marked with a small anchor instead of a dot. It is a new white artwork file (Artwork/RouteAnchor.tga, generated by tools/generate_pin_outlines.py), tinted in the route color and drawn over a dark shadow copy of itself so it stays readable on the parchment. The package and installer include it. New file, so a full game restart is needed.

## Own menu for the sea routes, 0.5.65-beta

- The boat and zeppelin settings have their own Titan menu entry, Boat and zeppelin routes (Show routes on the map, and a Line style submenu with Thickness and Pattern). The Flight points menu keeps only its own switch again.

## Lines submenu, 0.5.64-beta

- The route line choices moved into a Lines submenu under Flight points, in two groups: Thickness (Thin, Clear) and Pattern (Dashed, Dotted, Solid). Flight points itself keeps the two visibility switches.

## Line style choices kept, 0.5.63-beta

- The line style choices stay in the Flight points menu: thickness thin or clear, pattern dashed, dotted or solid. The defaults are thin and dashed, which looked best in testing. This restores the choices that 0.5.62-beta had removed.

## Dotted route lines, 0.5.61-beta

- Route lines have three patterns in the Flight points menu: dashed (default), dotted (small round-looking dots) and solid. They replace the single solid switch of 0.5.60-beta; the earlier choice is carried over.

## Solid route lines, 0.5.60-beta

- The Flight points menu has a new switch, Route lines: solid instead of dashed. It draws each route as one continuous curved line. Dashed stays the default.

## Estimated dock positions, 0.5.59-beta

- A dock that has not been recorded with /tgf dock now gets an estimated position from the flight point of the same town (Menethil Harbor, Southshore, Theramore, Feathermoon, Orgrimmar, Undercity, Grom'gol, Ratchet and Booty Bay), which the client reports and which stands near the harbor or tower. Estimated docks are drawn on the continent and world maps, their tooltip says Estimated position, and /tgf dock lists them as estimated. A position recorded in game always wins. Forgotten Coast, Steamwheedle Port and Powderfuse Port have no flight point and stay unknown until recorded, so routes to them are not drawn.
- Public sources do not publish dock coordinates, so none were typed in by hand.

## Darker blue for Alliance routes, 0.5.58-beta

- Alliance routes and dock markers use a darker blue for better contrast on the light parchment of the world map.

## Two line styles for sea routes, 0.5.57-beta

- The Flight points menu now offers Route lines: thin (one pixel, the default) and Route lines: clear (about 1.6 pixels, full opacity and a slightly brighter color), because the thin line is hard to see on the light parchment of the world map. The choice is saved in the settings.

## Rounder sea routes, 0.5.56-beta

- Routes are drawn as smooth arcs instead of straight lines: one pixel thin, finely dashed, each bending to a stable side by an amount that depends on the two docks, so they read as sea lanes and routes between the same docks do not overlap. This is an illustration only, not the real path of the ship.
- The dock marker is smaller and round, with a thin dark ring. The switch Show boat and zeppelin routes stays in the Flight points menu.

## Boat and zeppelin routes, 0.5.55-beta

- The world map shows dashed colored lines for the boat and zeppelin routes of WoW Forever (blue Alliance, red Horde, gold neutral), for every player, plus a small marker at each dock with a tooltip that lists its routes. A line is drawn on a map that holds both ends of a route (the continent maps and the world map), a marker on every map that holds the dock.
- The client does not report dock positions (the area point query returned nothing in Teldrassil), so each dock is recorded in game: stand at the dock or tower and type /tgf dock <name> (a unique start of the name is enough; /tgf dock lists the 15 docks and which are recorded; /tgf dock forget <name> removes one). Nothing is drawn for a dock that is not recorded.
- Routes (from the Method.gg travel guide): Stormwind Harbour, Auberdine, Menethil Harbor, Southshore, Theramore Isle, Rut'theran Village, Feathermoon Stronghold and Forgotten Coast by boat for the Alliance (the Auberdine, Menethil, Southshore loop is one way in the game, drawn as plain lines), Orgrimmar, Undercity and Grom'gol by zeppelin for the Horde, Ratchet and Booty Bay, Steamwheedle Port and Powderfuse Port by neutral boat. Skyborne routes and the Deeprun Tram are not drawn.
- Menu Flight points has a new Show boat and zeppelin routes switch. New file, so a full game restart is needed.

## Transport probe, 0.5.54-beta

- New diagnostic command /tgf transport lists the area points the client reports on the open world map (name, atlas and position). It is the first step for drawing boat and zeppelin routes: dock positions are taken from what the client knows instead of being typed in by hand. Nothing is drawn yet.

## Modular data: only the installed professions, 0.5.53-beta

- The recipe table (Data/RecipeBook.lua, 123 KB, all professions, in the core) is gone. Each profession addon now carries the recipes of its own profession (product and materials, key book of its Data.lua, generated by tools/generate_catalog.py with the rest of the catalogue; Engineering 245 recipes, Leatherworking 482 and so on, none for Fishing, Herbs, Skinning and the Auction addon). tools/generate_recipe_book.py is removed. The core reads the books through Catalog.Book(), Catalog.ExtraRecipes(), Catalog.IsProduct(), Catalog.Installed(kind) and Catalog.InstalledKinds(), which follow the installed and switched-on professions and rebuild when a module registers or the profession switches change.
- The auction scan still has to read the whole list (the client has no filter), but keeps only the reagents of the installed professions and the products of their recipes (before: every item, 6543 in the second scan). The saved price block shrinks to what the installed professions need, down to nothing when no profession addon is installed. Item tooltips show prices of those items.
- Trainers of a profession whose addon is not installed are not recorded (npcLog: not-installed), recipe merchants record the recipes of installed professions only, and pins, the trainers list, the unlearned recipes list, the profession filters and the Titan menu profession filter list the installed professions only. The profit list and its profession filter take their professions from the installed books; its footer says when none is installed.
- Not modular yet: the seed of trainers and vendors (Data/NpcSeed.lua, about 190 KB, generated from a pinned dump that is not in the repository) is still one file of the core; it is filtered when used, not when loaded. Splitting it over the profession addons needs the dump to regenerate it.
- The profession module files grow by their book (Engineering about 49 KB, Leatherworking about 62 KB), and the core shrinks by 123 KB.

## Footer note only when needed, 0.5.52-beta

- The footer of the profit list explained the star ("assumes one item per craft") even when no row had one. The note is shown only when a priced row still has an assumed number made. Live check of 0.5.51: after the professions were read, the stars were gone and the names showed the number made (x200, x2, x3); the arithmetic of every row checked out, and no recipe had to be added from the profession windows for Engineering.

## The recipe table fills itself, 0.5.51-beta

- Reading a profession (the existing read when its window opens) now also reads the schematic of every recipe in its list, 40 recipes per frame, once per recipe. Two things are kept: the number one craft makes (saved variables key recipeMakes, which removes the star from the profit list: no more assumed one item per craft), and, for a recipe that the recipe table lacks, its product and materials (key recipeExtra: product, profession, materials). The profit list shows such recipes too and its footer says how many came from your profession windows. A recipe that is in the table is never copied, and one that was read is skipped when the window opens again. A recipe with a reagent the planner cannot read (a choice of reagents, a currency) is not added.
- This answers the incomplete recipe table (a mirror of client tables, complete = false): what your professions show is added over time.

## Profit list: rounding, number made and a clearer footer, 0.5.50-beta

- The fee of the auction house is no longer rounded to whole coppers per unit. 95 percent of one copper was rounded down to nothing, so cheap ammunition showed an auction price of 0c after the fee and a profit of +0c. The unit price after the fee is kept as it is and rounded only when it is shown, and the value of a craft is rounded to the nearest copper.
- The name in the profit list shows how many one craft makes when it is not one ("Rough Dynamite x2"), because the profit is for the whole craft and the columns show prices per unit. A range shows its average ("x1.5").
- The footer said "20 of 20 recipes have a profit" when only a few earned one. It now says how many could be priced and how many of those earn a profit.

## Thin markets in the profit list, 0.5.49-beta

- The second real scan priced 1050 of the 1971 recipes (1045 of them completely) and showed the weakness of the lowest buyout: 18 of the 40 best profits rested on one or two auctions, and the best one was a single auction against materials of nearly the same size. One odd offer sets the lowest buyout.
- The profit list has a new column Auctions with the number of auctions behind the price of the product (an orange number below three), and a Markets filter next to the profession filter: 3+ auctions (the default) hides the recipes whose product sells on the auction house on fewer than three auctions, All markets shows them. The footer says how many are hidden. A product that sells better to a vendor than to the auction house is never hidden, because the auction does not decide its profit. The materials are not checked for thin markets.
- The product line of the reagent window marks a price that rests on fewer than three auctions in orange ("1 auction, thin market").
- The scan itself: 287,853 auctions were read in 7.2 seconds (the first scan needed 18.8) and 6543 items were priced, 484 of the catalogue and 6059 others; the saved price block is about 139 KB.

## The Reagents button closes the window again, 0.5.48-beta

- The Reagents button of the profession window works like the minimap button: a second click closes the reagent window when it shows the selected recipe, and a window that shows another recipe is switched to the selected one instead of being closed. The entry in the recipe menu still only opens.

## Reagents button as a child of the screen, 0.5.47-beta

- The professionLog of 0.5.46 showed that the button was created (the recipes page and the close button exist, the maximize button does not) and still never showed, so the cause is the drawing, not the search for the window. The button is now a child of the screen instead of the window or its page, in the HIGH strata and 50 levels above the window, anchored left of the close button (or of the maximize button when that is on screen), and it is shown and hidden with the window and with its recipes page. One second after it is created, the professionLog gets a "placed" line with where the button is (left, top, width), whether it is visible, the state of the window and page, the strata, level and scale, so that the next step does not need a guess.

## Reagents button visible, movable client windows, 0.5.46-beta

- The Reagents button of 0.5.38 to 0.5.45 did not show in the profession window. It hung on the maximize button, which this window has but keeps hidden, so the button was hidden with it. The button is now a child of the recipes page (shown exactly there), placed left of the maximize button when that is on screen and otherwise left of the close button, and the place is chosen again whenever the page is shown. What was found is written to a small log (saved variables key professionLog: whether the window, the page, the close and maximize buttons exist and whether the maximize button is shown), for the case that it still does not show.
- The profession window and the auction house window of the client can be moved now: drag any empty place of the window. The position is kept like the positions of the other windows (also after /reload and a restart) and put back after the client lays its windows out again. Titan menu > Display > Let me move the profession and auction house windows switches this off, and Reset window positions forgets them. New file Movable.lua, so a full game restart is needed. Other windows of the client (trainer, merchant, bank) are not touched.

## Opaque windows, 0.5.45-beta

- The art of the window frame is partly transparent, so a window over another (the reagent window opened from the profit list, for example) showed the window below through it and the texts mixed. Every window now has a solid dark layer behind the frame art, and a click raises a window above the others; the reagent window also opens above the window that opened it. This covers the tabbed window, the reagent window, the export window and the icon appearance window (all go through Nav.Draggable).

## Crafting profit list, 0.5.44-beta

- New tab Crafting profit (also Titan menu > History and sources > Crafting profit). It lists the recipes of the new recipe book with what the materials cost at the cheapest known price, what the product sells for to a vendor and on the auction house after the fee, where it sells better, and the profit of one craft, best first. Green is a profit, red a loss, gray is unknown because a price is missing (a profit is never guessed); a star marks a number made that is assumed to be one until the recipe was opened in the reagent window. A click opens the reagents of the recipe, hovering shows the product.
- Filters: My recipes or All recipes, one profession, and a search over the recipe and profession names. "My recipes" uses the learned recipe IDs of the profession windows (the profession must be read once; professions that were not are named in the footer); records from before this version have names only and are matched by name. If no profession was ever read for the character the list starts with all recipes.
- The recipe book is Data/RecipeBook.lua (about 120 KB, 1971 recipes: product, profession and materials), generated by the new tools/generate_recipe_book.py from catalogue/forever-recipes.json, checked by tools/check.py. It is a mirror of client tables for 1.60.1 and not complete (complete = false); the live schematic of the reagent window stays authoritative. The number a craft makes is read from the schematic and kept (saved variables key recipeMakes) when a recipe is opened in the reagent window.
- New files Data/RecipeBook.lua, Profit.lua and ProfitBrowser.lua, so a full game restart is needed. All 1971 recipes are priced in a few milliseconds.

## Product prices, profit and window positions, 0.5.43-beta

- The auction scan keeps the lowest buyout of every item on the auction house, not only of the profession catalogue: the catalogue items keep quantity and auction count, every other item (the products of recipes included) is stored in one number (lowest buyout times 1000 plus the number of auctions, capped at 999) to keep the saved data small. Run a new scan to fill them; scans from earlier versions have the catalogue items only.
- The reagent window shows the product of the recipe in three lines: what it makes and where one unit sells for more (the vendor price against the lowest buyout after the 5 percent auction fee, which is an assumption and not read from the client), the auction and vendor prices, and the profit of one craft against the materials at the cheapest known price (auction or a merchant that was seen selling it), also for the planned number of crafts. A reagent without a price, or a recipe the window cannot price completely, shows no profit instead of a guess. The window is as tall as its list (at least four rows). The product and the number made come from the recipe schematic (outputItemID, quantityMin and quantityMax); a range counts as its average.
- The last column says "Buy at the auction house" for a reagent that has an auction price but no merchant and no observed source. A merchant is named when it is the cheapest known way to buy the reagent; an observed source comes next.
- The source menu of a reagent shows the auction price with the scan age and what a vendor pays, and names the recipes ("Plan reagents: Rough Copper Bomb") instead of recipe numbers.
- Item tooltips show the auction price of any item that has one (not only profession items) with the worth of what you hold, what a vendor pays and which of the two leaves more after the fee, the number of auctions and the age. Titan menu > Auction prices > Show auction prices in item tooltips switches this off.
- Every window remembers where it was left, also after /reload and a restart: the tabbed window (one position for all tabs), the reagent window, the export window and the icon appearance window. Titan menu > Display > Reset window positions forgets them. New file Economy.lua, so a full game restart is needed.

## Auction price in item tooltips, 0.5.42-beta

- The tooltip of a profession item (the same items the tooltip already knows) shows the price of the last auction scan: "Auction: 12s 50c each" and, when you hold some, "Worth: ... for 3 at this price" (bags, plus the bank when bank counts are shown). A small gray line gives the number of auctions and items behind the lowest buyout and the age of the scan. Nothing is shown for items without a price, for another realm, or before a scan. It follows the existing item tooltip switch.

## Faster auction scan reading, 0.5.41-beta

- The first successful scan read 281,892 auctions in 18.8 seconds: the reading took 250 auctions per frame, so it was limited by the frame rate (1,128 frames at 60 per second), not by the work. The reading now takes as many auctions per frame as fit into 6 milliseconds (looking at the clock every 100 auctions), which should cut the time to a few seconds with a short, small hitch per frame. Without the clock function it keeps the fixed 250 per frame.
- The client repeats REPLICATE_ITEM_LIST_UPDATE dozens of times while the list is read, and every repetition was logged; the 30 line log was full of them. They are now logged once per scan.

## Auction scan: longer wait and the server's own messages, 0.5.40-beta

- The first live scan logged "requested" and, 15 seconds later, "no-answer": no REPLICATE_ITEM_LIST_UPDATE arrived in time. The wait is now 120 seconds, the bar counts the seconds, and the throttled message events of the auction house are shown in the bar and written to auctionLog: AUCTION_HOUSE_THROTTLED_MESSAGE_QUEUED, SENT, RESPONSE_RECEIVED and DROPPED (a dropped request ends the scan with a message to wait a minute). A list that arrives while no scan was asked for is logged as update-ignored with its size, and the log keeps 30 entries and records whether the throttled message system was ready at the request. The status line says when the last scan got no answer instead of "No auction prices scanned yet".
- The line "No auction prices scanned yet" beside the button was correct: nothing had been stored, because the scan had not finished.

## Progress of the auction scan, 0.5.39-beta

- The scan now shows what it is doing. A progress bar appears beside the Scan prices button with the phase: "Waiting for the auction house to send its list..." and then "Reading auctions: 40% (12000 of 30000)". The idle status line returns when the scan ends, fails or the window closes, and the button is disabled while a scan runs.
- The chat gets a line when the list arrives ("The auction house sent N auctions. Reading them..."), at 25, 50 and 75 percent of a list longer than 1000 auctions, and the existing line at the end. An empty list is reported as well.

## Reagents button in the header and a recipe menu entry, 0.5.38-beta

- The Reagents button of 0.5.36 was drawn inside the recipe list and displayed wrongly. It is now in the header of the profession window, left of the maximize button (left of the close button when the window has none), as a child of the maximize button so that it shows only on the recipes tab.
- A right click on a learned recipe in the recipe list has a new entry Reagents that opens the reagent window for that recipe (one craft). It is added to the menu the client opens there (tag MENU_PROFESSIONS_RECIPE_LIST_FAVORITE) with Menu.ModifyMenu, and uses the highest learned rank like the selection does (new Crafting.Resolve).
- The anchors come from the client source of the forever branch (ProfessionsFrame.MaximizeMinimize, CloseButton, the menu tag) and are not yet verified in game.

## Auction prices, 0.5.37-beta

- A Scan prices button appears below the auction house window (and Titan menu > Auction prices > Scan now). It reads the whole auction house with the client's full scan (C_AuctionHouse.ReplicateItems, answered with REPLICATE_ITEM_LIST_UPDATE), in steps of 250 auctions so the game does not stall, and keeps for each item of the profession catalogue the lowest buyout per unit, the quantity on offer and the number of auctions. Bid-only auctions are ignored. The client allows a full scan about every 15 minutes: an early request is refused with the minutes left, and a scan that gets no answer within 15 seconds ends with a message. The prices are saved per realm. The menu can scan automatically when the auction house opens (at most every 30 minutes, off by default) and can clear the prices; an auction scan log with the last 12 outcomes is kept in the saved variables (auctionLog).
- The reagent window has an Auction each column with the lowest buyout per unit, and its line shows what the missing reagents would cost at auction, with how many of them are priced. The reagent window still names merchants first in the last column.
- New file AuctionScan.lua, so a full game restart is needed. The API shape comes from the client documentation of the forever branch (the position of the values returned by GetReplicateItemInfo is covered by a test); it is not yet verified in game, and the button is placed below the window of the auction house (AuctionHouseFrame) without knowing its layout.

## Merchants with reagents and a button in the profession window, 0.5.36-beta

- When a merchant window opens, the goods that belong to the professions of the catalogue (reagents and the like) are recorded with the price of a stack, the stack size and the stock, together with the recipes the merchant sells. Merchants without such goods are not recorded for them, and goods paid with something other than money are marked as special cost. The seed has no reagent goods, so this is observed data only.
- The reagent window names such a merchant in its last column ("Buy 50c each: Name, Zone", cheapest first), and the source menu of a reagent has a Sold by section that opens the map and marks the merchant with the red ring. The pin tooltip of a merchant lists the goods as well. A merchant with goods only gets a pin only while it is marked, so the map is not crowded.
- The profession window of the client has a Reagents button beside the Create buttons. It opens the reagent window for the selected recipe with the number of crafts typed in the profession window, so /tgf recipe is no longer needed. The chat command and the Titan menu entry stay. New file ProfessionButton.lua, so a full game restart is needed. The anchor (CreateAllButton of the crafting page) comes from the client source of the forever branch and is not yet verified in game; the button is simply absent if the frame differs.

## Recipe reagent window redesigned, 0.5.35-beta

- The window of /tgf recipe now has one line per reagent in columns: Need, Bags, Bank, Missing and Where to get it. The reagent name and the last column are green when the bags hold enough, yellow when enough is only in the bank (the line says how many to take) and red when it is missing (the line shows the best observed source, or says that none is recorded). Reagents with a count the client has not given are gray. The missing ones are listed first, then unknown, in the bank and ready; inside a group they follow the item name.
- A headline says whether the planned crafts can be made (ready, enough but in the bank, only some, not yet) and a line counts the missing, in bank and ready reagents.
- Fewer and More are replaced by - and + buttons beside a number box. Typing a number works up to a million, Shift adds or removes five.
- 18 reagents fit on the screen instead of 6, because a reagent is one short line. Click a reagent still opens the observed sources, and hovering shows the item.
- The bank column shows a dash when Display > Show bank counts is off, and the yellow state is not used then. The addon has no data about which reagents vendors sell, so it cannot mark a reagent as something to buy; it shows only sources observed by the player.

## Tab width measurement log removed, 0.5.34-beta

- The tab widths of the first window are confirmed correct live after 0.5.33, so the measurement log (saved variables key navProbe) is removed. Lines already saved under that key stay in the saved variables file until the client rewrites it without them and are harmless.

## Tab widths: measure without the fixed text width, 0.5.33-beta

- The measurement log of 0.5.32 showed the real reason: a new tab has a fixed text width of 52, so GetStringWidth only reports the cut text (about 50 for "Unlearned recipes") and every earlier resize used that wrong number. Re-showing the window repaired the tabs because the template measures again on its own then (text 94, tab 114). The fit now removes the fixed text width first and then measures. The measurement log stays one more version.

## Tab widths: the first show never fired, 0.5.32-beta

- Cause found from the measurement log: a new frame is already shown, so the first Show of a tab window does not fire OnShow, and the tab measuring that 0.5.29 to 0.5.31 attached to OnShow only ran after the window was hidden and shown again (which is why clicking another tab and back repaired the tabs). The tabs are now measured at creation as well, and again after 0.1, 0.5 and 1.5 seconds. The measurement log stays for one more version to confirm the fix.

## Tab width fallback and measurement log, 0.5.31-beta

- 0.5.30 did not fix the first window either (hiding and showing the window repairs it, which no code of ours does). A tab that is still narrower than its own text now gets a width set directly. To find the real cause, every show of a tab window writes the widths of the tab buttons and their texts (button / text / string width, before and after the resize, and again at 0.1, 0.5 and 1.5 seconds) to the saved variables key navProbe, at most 24 lines. This is diagnostic and will be removed once the cause is known.

## Tab widths measured with the string width, 0.5.30-beta

- 0.5.29 did not help: clicking another tab and back repaired the tabs, but the first show did not. The template measures the tab text with GetWidth, which is still 0 before the first layout pass. The tabs are now resized with the exact GetStringWidth passed as the text width, on show and again after 0.1, 0.5 and 1.5 seconds while the window is open.

## Tab widths on the first window, 0.5.29-beta

- The tabs along the bottom of the first window opened after the game starts were too narrow and cut their names ("Unlearn..."); they fixed themselves once other tab windows were created. The tab widths are now measured again when the window is shown, right away and 0.1 seconds later. A /reload is enough.

## Faster first opening of the recipes window, 0.5.28-beta

- The first opening of the window after starting the game lagged for a long time. The recipes list asks the client for the names of about 550 vendor recipe items at once, every answer arrives as its own event, and each event recomputed and redrew the whole list. The redraw now happens once after a burst of answers (0.3 seconds after the first one), and item names are only requested for the professions in view (the profession filter limits the requests). The measured cost of one computation of the list is a few milliseconds on a desktop, so several hundred of them in a row were the lag.

## Trainers tab, 0.5.27-beta

- New tab Trainers in the window (also Titan menu > Trainers and recipe vendors > Trainers...): every profession trainer with zone, coordinates in percent and status. By default only trainers not visited yet are listed; a combo box switches to Visited (with the date) or All trainers, another one filters by profession. The search box matches trainer name, profession and zone. Hovering a row shows what the trainer teaches; clicking opens the world map at the trainer and marks it with the red ring (click again to clear). A trainer counts as visited once its window was opened and recorded, so a visit to the same NPC only as a merchant does not count. Trainers without a known position are counted in the footer.
- New file TrainerBrowser.lua, so a full game restart is needed. The tab strip now has eight tabs; the button fallback shares the width evenly.

## Trainer filters touched only when needed, 0.5.26-beta

- The client always reports an empty trainer list on the opening event and fills it on the update that follows, so the 0.5.25 read switched the player's type filters on for every trainer. They are now switched only when the list is still empty after that update, which is the case of a trainer with nothing left to teach (Bronk Guzzlegear). Other trainers, for example the Mining trainer, are read with the player's own filters as before.

## Fix: C stack overflow when a trainer opens, 0.5.25-beta

- Opening a Mining trainer raised "C stack overflow" in NpcObserver.lua. The client answers SetTrainerServiceTypeFilter with TRAINER_UPDATE from inside the call, so restoring the filters read the trainer again and restored the filters again, without end. A read that is running now ignores such nested events, and the list of changed filters is taken and cleared before the filters are put back. A test now simulates the immediate event. The error appeared from 0.5.24, which restored the filters right after the read.

## Trainer filters restored right after the read, 0.5.24-beta

- Keeping the filters on until the window closed (0.5.23) left the trainer window showing already known services, which is not what the player's filter says. The filters are now restored right after the successful read, in the same handler, so any flash lasts a moment. The close of the window still restores them as a fallback.

## No flashing trainer list, 0.5.23-beta

- For a trainer with nothing left to teach, the trainer window showed the known services for a moment and then emptied, because the filters were put back right after the read. The filters now stay on while that window is open and are restored when it closes.

## Trainers with all services known are recorded, 0.5.22-beta

- Confirmed live: Bronk Guzzlegear is now recorded (11 Engineering services). The client rejects the numbers 1 and 0 in SetTrainerServiceTypeFilter ("Missing on/off parameter") and accepts true and false, so the filters are switched on with true for one delayed read and put back with false. The report field in the NPC recording log is kept.

## Trainer filter diagnostics, 0.5.21-beta

- The live log after 0.5.20 showed the "Already known" filter still off after the addon tried to switch it on, and the delayed read still found no services. The addon now tries the value 1 and then true, reports what the client answered (the "first" field of the filters-on entry in the NPC recording log) and restores the filter whichever value took effect. This is a diagnostic step: if Bronk is still not recorded, the report shows whether the filter call is accepted at all.

## Trainer filters read after the list is rebuilt, 0.5.20-beta

- The 0.5.19 read did not record Bronk Guzzlegear: the live log showed the list was still empty right after the type filters were switched on. The filters are now switched on, the list is read again 0.3 seconds later (log event TRAINER_FILTER, first result filters-on), and the filters are put back after that read or when the trainer window closes. Still once per opened window.

## Trainers with nothing left to learn, 0.5.19-beta

- A trainer whose services are all already known (for example Bronk Guzzlegear for an engineer) stayed "Not yet confirmed in game", because the trainer window hides known services by default and the addon saw an empty list. When the list is empty the addon now switches the three type filters on for the read, records the trainer and puts the filters back. This happens once per opened window. The Diagnostics NPC recording log also shows the filter states. Whether the client applies the filter change immediately awaits live review.

## Combo boxes for every choice, 0.5.18-beta

- The remaining two state buttons are now combo boxes as well: the scope (This character, All characters) in every statistics tab and in the export window, the source filter (All unlearned, Vendor only) of the recipes window, the grouping (All sources, Grouped by item) of the observed chances and the export setting for names and GUIDs. Only action buttons remain buttons (Generate, Select text, Fewer, More, Refresh, Clear, the expand and part buttons).

## Combo boxes and classic tabs, 0.5.17-beta

- The profession filter in the recipes window and in the statistics tabs is now a Blizzard style combo box (a drop down showing the selected choice) instead of a button that opens a menu. It falls back to the previous button and menu when the client has no drop down template.
- The tabs are classic panel tabs hanging below the window. When the client lacks the panel tab template they fall back to the button row used before, so the window always opens. Both the look of the drop down and of the tabs await live review, because the templates could not be checked outside the game.

## Character level for profession ranks, 0.5.16-beta

- Profession rank rows in the unlearned recipes window are hidden until the character reaches the level the trainer requires (Journeyman 10, Expert 20, Artisan 35, Master 50 when the trainer window never reported it).
- The trainer window recording now stores the required character level of each service (the fourth value of GetTrainerServiceInfo in the recorded probe), so visited trainers use the real value. Trainers visited before this version fall back to the classic values above until they are opened again.

## Skill reading shown for rank rows, 0.5.15-beta

- The hover tooltip of the Where column on a profession rank row now starts with "Your <profession> skill is a / b.", the values the addon read from the client, so a wrong choice of rank can be traced to its input.

## Next profession rank in the unlearned window, 0.5.14-beta

- The unlearned recipes window now lists the next profession rank (for example Journeyman Fishing) with the trainers who teach it, their price and the required skill. For every profession the character has, only the lowest rank not yet reached is listed, and only once the skill requirement is met, which covers both "the maximum is reached" and "it can be learned now". Clicking the row opens the map and marks those trainers like any other recipe. Fishing, Herbalism and Skinning were added to the profession filter for this. The vendor only filter hides these rows because they are trainer rows.

## Rank spells in trainer tooltips, 0.5.13-beta

- Fix: the Fishing trainer tooltip said "Learned status unknown: open the profession window once (Fishing)" even after the Fishing window was opened. Fishing has no recipe list, so it can never be read that way, and the trainer only teaches rank spells ("Journeyman Fishing"). Rank spells (Apprentice, Journeyman, Expert, Artisan, Master) are now judged by the profession skill cap (75, 150, 225, 300, 375) and are shown as learned or not without that note. The same applies to the rank rows of every other profession trainer, which were previously shown as not learned.

## Learned status in trainer and vendor tooltips, 0.5.12-beta

- A recipe the character already knows is dimmed (gray name) and tagged "learned" in green, so the white rows are the ones still worth learning. This replaces the earlier small "(known)" tag.
- When the professions of the listed recipes were never read for this character, the tooltip ends with a gray note "Learned status unknown: open the profession window once (Cooking, ...)". Previously such rows looked the same as unlearned ones.

## One window with tabs, scrolling lists, search and grouping, 0.5.11-beta

- The minimap button now opens one window with seven tabs along the bottom: Unlearned recipes, Lifetime materials, Observed chances, Profession actions, Crafting and cooking, Reagent use and PvP Board. Left click opens the last used tab or closes the window; right click still opens the menu. The tabs are the same windows the menu and chat commands already opened, so every existing entry still works. All tabs share one size and one remembered position, and each keeps its own filters and scroll position.
- Previous and Next paging is gone from the statistics windows and the recipe reagent planner. They scroll with the mouse wheel and a scroll bar, with a "Showing a-b of n" line. Rows keep their wrapped height, so a long row is never cut.
- Search box (with Clear) in the recipes window and in every statistics tab; it matches item, recipe or statistic names.
- Observed chances can be grouped by item (button "All sources" / "Grouped by item"): one row per item with its summed quantity, and a + button that expands the individual sources with their chances.
- The export window still shows its JSON in numbered parts, because the client text box cannot hold a larger text.
- New file Navigation.lua, so this update needs a full game restart, not only /reload.

## Red, temporary rings, 0.5.10-beta

- The mark on the NPCs of a clicked recipe is red instead of gold, and more compact: three tight concentric rings forming one thick band, about 1.7 times the pin size and at least 24 pixels (they were two thin rings of about 34 pixels).
- The mark is no longer permanent. It belongs to the map opened from the unlearned recipes window, so closing the world map ends it and reopening the map shows plain pins. Clicking the same row again, choosing another recipe and the five minute limit still end it too. Because the rings are a single shared mark, they also leave the minimap when the world map is closed.

## Gold ring on the NPCs of a clicked recipe, 0.5.9-beta

- Clicking a row in the unlearned recipes window now opens the world map at the zone of the recipe's first source (the continent only as a fallback) and marks every trainer and vendor that provides the recipe with two pulsing gold rings, raised above neighboring pins, on the world map and the minimap. The target is shown even when the trainer or vendor toggles or the profession filter would hide it. Clicking the same row again clears the mark, choosing another recipe replaces it, and it ends by itself after five minutes. It is not saved across a reload.

## Skill colors and a minimap button, 0.5.8-beta

- The unlearned recipes window colors a recipe red (name and skill) when the character's rank in that profession is below the required skill, or when the character does not have the profession. Recipes the character could learn now keep the normal color, and an unknown requirement stays neutral because unknown evidence is never guessed. The skill in brackets in trainer and vendor pin tooltips is red under the same rule.
- A round TG3 button on the minimap edge, styled like the ApproxDPS button: left click opens or closes the unlearned recipes window, right click opens the addon menu, dragging moves it around the minimap, and the angle is saved. Display > Show minimap button hides it. It is a new file, so a full client restart is needed.

## Debug log file and scrolling recipe list, 0.5.7-beta

- Debug mode now writes to a debug log instead of the chat. The log holds the latest 1,000 lines in the saved variables file TitanGatheredForeverV3.lua, which the client writes on /reload and logout (an addon cannot write any other file). It records important events with readable arguments (player spell casts, loot, trainer and merchant windows, profession windows, bank and world changes, honor events), the status messages the addon already produced, NPC recording outcomes and profession recipe reads. Frequent noise such as bag updates is left out. Diagnostics gained Also show debug messages in chat (off by default) and Clear debug log.
- The unlearned recipes window scrolls with the mouse wheel or a scroll bar instead of Previous and Next buttons. The range of visible rows is shown, the window returns to the top when the filter changes, and the scroll bar hides when everything fits.

## Unlearned recipes window: profession filter and NPC tooltip, 0.5.6-beta

- A profession filter button (All professions, then each recipe profession) limits the list. Unread-profession notes follow the filter, and paging restarts when it changes.
- NPC names in the list are green. Hovering the NPC column shows a tooltip for the row: the recipe, then every trainer or vendor that provides it with a green name, its role, the price in coin icons, and the zone with coordinates. Coordinates of NPCs seen in game are exact for where you stood; seed NPCs are converted from the Classic world position and marked not yet confirmed in game. Clicking the column still opens the map.

## Smaller tooltip text, 0.5.5-beta

- The role and confirmation lines, the recipe rows (both columns) and the closing lines of trainer and vendor pin tooltips use the small tooltip font. The NPC name keeps the normal size. A new Style.Small helper shrinks the last tooltip line in both columns and restores the original fonts when the tooltip is recycled, like Style.Note.

## Trainer and vendor tooltip layout, 0.5.4-beta

- The skill is now in brackets right after the recipe name, for example Boiled Clams (50), and the right side shows only the price in the classic format of gold, silver and copper numbers followed by their coin icons. Unknown skills read (?) and unknown prices read price unknown. An extra cost is noted as + extra cost.
- A rule separates the NPC header from the recipe list. Colors separate the three kinds of text: gold is the NPC name, white is the recipe list, gray is additional information (role, confirmation, and N more), and green marks confirmation and known recipes.

## Merchant price and recipe diagnostics, 0.5.3-beta

- Fix from live evidence: this client has no GetMerchantItemInfo (the recording log probe printed info=missing), so merchant recipe prices could never be read. Prices and extended cost now come from C_MerchantFrame.GetItemInfo with the old function as a fallback.
- The merchant probe in the NPC recording log now counts all items by item class and shows the first four recipe items with their raw info and tooltip lines, so the log shows whether a vendor sells recipes and how the required skill reads. Recording rules are otherwise unchanged.

## Trainer and merchant lists read on update, 0.5.2-beta

- Fix from live evidence: the recording log showed TRAINER_SHOW arriving with GetNumTrainerServices returning 0, because the client fills the trainer list a moment later. Trainer and merchant windows are now read again on TRAINER_UPDATE and MERCHANT_UPDATE while they stay open and cleared on TRAINER_CLOSED and MERCHANT_CLOSED. Empty updates are logged once per window and identical repeated saves are not logged again.

## NPC recording log, 0.5.1-beta

- Live test: a trainer window was opened but its pin kept the tooltip line Not yet confirmed in game. Every trainer and merchant recording attempt is now logged with its outcome (saved, no-npc, no-services, no-profession, no-recipes, disabled) and the raw answers of the client trainer and merchant APIs, for the last 12 attempts. Diagnostics > Show NPC recording log prints it. The log is stored in SavedVariables as npcLog and does not affect statistics.
- This is a diagnostic step: it finds why recording failed on Forever 1.60.1. Recording behavior itself is unchanged.

## Beta stage, 0.5.0-beta

- The project leaves alpha. The version is 0.5.0-beta: the feature set (gathering and production history, crafting plans, statistics export, flight points, trainer and recipe vendor pins, unlearned recipes window and a menu that covers every parameterless command) is complete for this stage, and the remaining work is live acceptance and fixes. Several live validation checklists stay open, so beta here means feature complete with unverified client behavior, not verified on every client path.
- Version-only change: no runtime behavior differs from 0.4.13-alpha. Earlier versioned notes and downloads keep their alpha names.

## Menu covers every parameterless command, 0.4.13-alpha

- The right-click menu now offers the functions that were only reachable through chat commands: Refresh inventory and Show status report (Diagnostics), Next and Previous summary page (Display), and Find nearest trainer or vendor pin plus a Swap map axes checkbox (Trainers and recipe vendors, Pin placement).
- Chat commands and the menu share one implementation. /tgf recipe <recipeID> [operations] stays as the documented command because it needs a parameter. The other commands still work as undocumented shortcuts, and the in-game help now points to the menu.

## Trainers and recipe vendors, 0.4.12-alpha

- Optional map pins show profession trainers and recipe vendors on the world map and minimap. The menu has toggles for each, a per-profession filter and a switch for recording NPCs when their window opens. The pins work independently of the gathering map switch.
- Vendor tooltips list recipes with the minimum profession level and price. Trainer tooltips list trainable recipes with skill and cost. Recipes you know are marked once that profession window has been read.
- A new Unlearned recipes window (menu or /tgf recipes) lists unlearned recipes with a Trainer or Vendor source, with a filter for vendor-only recipes. Professions whose recipes were never read for the character are named instead of guessed.
- Seed data comes from CMaNGOS classic-db (GPL-3.0, see NOTICE) and is labelled not yet confirmed in game until you visit the NPC. Observed data replaces seed data. Unknown skills and prices are shown as unknown. Instances never get pins.
- /tgf npc names the nearest pin and /tgf npc swap flips the world axes if pins appear mirrored.
- LICENSE and NOTICE are packaged with the core addon. New files require a full client restart. tools/check.py no longer waits on stdin.

## Learned profession colors, 0.4.10-alpha

- Names under Learned professions match their skill rank color. Section headings use bright gold.

## Bright gold labels, 0.4.9-alpha

- The shared label color is now bright gold (#FFD100), including profession section headings in the Titan hover tooltip.

## Titan label colors, 0.4.8-alpha

- Gold marks Titan headings, section labels and profession names. Skill ranks use their progress colors, and material names use their item rarity colors.

## Titan Panel footer divider, 0.4.7-alpha

- Added a horizontal divider between the material list and the bank, page and controls notes in the Titan Panel hover tooltip.

## Gathering tooltip dividers, 0.4.6-alpha

- A divider separates observed gathering data from the explanatory footer on world veins, world-map pins and minimap pins.

## Skill percentage bands and world-vein tooltips, 0.4.5-alpha

- Supersedes the earlier three-color progress thresholds: below 50% orange, 50% to below 75% yellow, 75% to below 100% green, and capped gray. All colors use current rank / current maximum and refresh with rank/cap changes. Mining 68/75 remains green.
- Added the missing native Object tooltip post-call. Actual world ore veins now show observed complete mining loot samples and each sampled output's quantity, hit/sample percentage and counts for the current character, source, zone and instance context. Map pin enrichment remains available separately.
- Recognizes source IDs only from saved mining observations, including partial history and other characters for identity only. No guessed ore-to-object mapping, external drop table or invented depleted-vein count. Unrecognized objects are unchanged. Identified sources without matching current-character samples display Unknown. History in item tooltips controls this enrichment.
- Registration guards missing Object enums; forbidden/restricted tooltips and mismatched GUID/object IDs are ignored. Regression tests cover registration, source isolation, partial exclusion, clearing/reuse, duplicate suppression, restricted identity, absent enums and skill color boundaries.
- API evidence: [pinned Forever tooltip rules](https://github.com/Gethe/wow-ui-source/blob/9dc84f0d3bbae1768ac3405b3716000bd93eda06/Interface/AddOns/Blizzard_SharedXMLGame/Tooltip/TooltipDataRules.lua) registers an Object post-call; the sibling generated TooltipInfoSharedDocumentation declares Object type 4. Live world-object identity availability and appearance remain to be verified in the client.
- Full checks pass. Installed with backup `Interface/.tgf-v3-backups/candidate-b5wi9ft_`; all 57 installed runtime files match source with no extras.

## Near-cap profession colors, 0.4.4-alpha

- Corrected the skill-progress green threshold from 95% to 90% of the current skill cap. Mining 68/75 now displays green for both the name and rank in the Titan tooltip and Professions submenu.
- Added integration coverage for the reported 68/75 case, including both tooltip and menu output. These remain rank/cap progress colors, not per-recipe difficulty.
- Full checks pass. Installed with backup `Interface/.tgf-v3-backups/candidate-yx5g4e3i`; all 57 installed files match source with no extras. Live appearance needs verification after `/reload`.

## Profession colors and mining pin statistics, 0.4.3-alpha

- Learned profession names share the existing rank/max progress colors; the Professions submenu now includes colored live ranks. These colors describe profession progress, not recipe skill-up difficulty.
- Mining pin hovers list all observed outputs for the matching ore sources and outdoor zone, including stones and gems, with hit/sample percentages and obtained quantities from complete loot samples. Partial loot does not enter the rate denominator; other characters, zones and instance contexts are excluded. Missing evidence remains Unknown.
- Minimap pins now show their saved observation count, matching world-map visibility. Counts describe recorded observations, not unique depleted veins or completed mining casts.
- Regression tests reproduce the missing colors, omitted minimap counts and missing byproduct rates. Full checks pass. Installed with backup `Interface/.tgf-v3-backups/candidate-5ab9ipau`; all 57 installed runtime files match source, without extra files. Live tooltip appearance still requires in-game validation after `/reload`.

## Expandable lifetime sources, 0.4.2-alpha

- Compact material parents show quantity and source count, with a dedicated + / - control for individual source rows.
- Source labels, observed chance and hits/samples have separate columns. All sources are available across pages, with material context repeated on continuation pages.
- Expansion/collapse preserves report scope/filter state, clamps page bounds and anchors the selected material to visible source evidence. Unknown evidence remains explicit.
- All fourteen manifests and generator VERSION are synchronized to 0.4.2-alpha. Each completed update now increments its version under the user's standing instruction.

The 0.4.2-alpha candidate is installed and all 57 runtime files match the package byte-for-byte. Previous folders are backed up at Interface/.tgf-v3-backups/candidate-yndg5ybt. Versioned download packages are rebuilt separately from GitHub release/tag publication.

## Interface refinements, 2026-11-09

- Lifetime materials replaces the last-location column with source-specific observed drop chances and hit/sample counts. Unknown evidence stays unknown; row clicks retain all sources.
- Crafting/cooking uses compact columns for attempts, completions, completion percentage, matched operations, items and bonus/multicraft percentages with readable-field denominators. Output distributions and dates remain in recipe details.
- Removed unnamed numeric source labels. Item tooltips omit totals unless both bags and bank contribute; the panel omits totals entirely and uses compact `/` separators. Caption: TG3 Forever - v0.4.1.
- Supporting tooltip/menu explanations use smaller fonts, restoring native tooltip fonts when cleared. Removed the flight-menu explanatory lines.
- Flight artwork is tinted green for confirmed visits, amber for explicit undiscovered status and gray for unconfirmed discovery. Only opening the taxi map at the current flight master confirms a visit for the current character; false map-wide discovery flags do not. Tracking works before the world map loads. Native interactions and subsequent native tint changes are preserved.
- Added independent Record PvP lifetime history, preserving prior observations and native lifetime totals. Disabling stops new addon PvP kills/deaths and spots.
- User reviews and live acceptance are deferred at the user's request. All 405 automated checks pass (76 Python, 329 Lua), with shipped Lua compilation. Safe installation completed; all 57 installed files match source. Backup: Interface/.tgf-v3-backups/candidate-eqi9ea04.

## Added

- Acquisition occurrence evidence, retained in storage/export after the latest compact report changes: one occurrence per item per observed loot/gather source receipt, separate from total quantity, action casts and rate samples. Partial loot counts once per source/item. Older evidence recovers a marked lower bound; missing older occurrence evidence stays Unknown. Counts and coverage flags are included in acquired-item statistics exports.

- Per-character Mining, Herbalism, Skinning, Fishing and Disenchanting action counters, combined reports and independent recording controls. Fishing launch and confirmed catch are separate outcomes.
- Crafting/cooking production statistics: observed attempts, completed casts, matched result operations, item quantities/distributions and readable bonus/multicraft denominators.
- Live recipe reagent planning with required, available and missing quantities, material-limited estimates, inventory freshness and personal source evidence.
- Schema-1 manual JSON statistics export, identity opt-in, numbered checksum-protected parts and an offline reconstruction tool.
- Faction-aware world-map flight points, including client-exposed undiscovered nodes, with explicit discovery status in tooltips.
- A draggable icon configurator through `/tgf icons` and the Titan menu. World-map materials, minimap materials and flights have separate size, Circle/Full image and optional Thin gold outline settings, with previews, Apply, Cancel and Reset group.
- A safe local installer with preview, retained backups, rollback and runtime-only package allowlisting. Completed updates are installed automatically under the user's project instruction.
- PvP Board with native lifetime honorable kills and rank, plus separately tracked honor-confirmed kills and estimated honor by outdoor, Battleground and arena context. Outdoor honorable kills create persistent PvP markers on the world map and minimap. PvP deaths are tracked from feature activation only.
- Reproducible catalogue reconciliation, pinned mirror provenance and an offline crosscheck of four public tables labelled 1.60.1.70862. All 1,971 base recipe facts match the scoped extraction.

## Corrected

- Applied the zero-count display setting to each Bags, Bank and Total value in Titan summaries and item tooltips. Zero values and their separators no longer leak through when zero display is off; positive values remain visible, and Show bank counts continues to control Bank and Total together.
- Removed the Bags / Bank / Total summary header, which no longer described compact rows consistently.
- Report windows now open one at a time while retaining independent scope, filters and page. Lifetime materials, observed chances and profession actions use compact columns, wrapped rows and height-aware pagination. Acquired/crafted quantities, sample denominators and action outcomes stay distinct; source menus and native item hovers remain available.

- Material visibility is now shared by item across profession menus and both maps. Linen Cloth no longer requires separate First Aid and Tailoring material toggles. Bulk actions affect the submenu’s materials globally; profession switches remain independent. Legacy hidden preferences migrate without deleting observations or statistics.

- Removed gathering-icon backplates, shadows and artificial offsets. Markers remain at recorded/projected positions even when they overlap; the original WoW artwork is retained.
- Added selectable circular cropping and full-image display. Optional outlines have transparent centers and are tinted gold.
- Prevented large square minimap images and outlines from extending beyond the circular map boundary.
- Preserved native flight-marker interactions, avoided duplicate markers, restored temporary styling and cleaned up stale discovery tooltips.
- Mining markers now prefer the primary ore over stones/gems while retaining every output in statistics. Legacy overlapping byproduct pins are hidden where ore is recorded, without deleting saved data. Stone-only partial loot does not create a guessed ore marker.
- Added seven evidenced Fishing memberships, bringing the module to 23 materials, and repaired 128 inherited provenance references. Global counts remain 532 supported items and 1,973 recipe relationships.
- Fixed reviewed attribution, crafting selection, export privacy and audit output-alias defects with regressions.

## Verification and installation

`python3 tools/check.py` passes 408 checks: 76 Python and 332 Lua, plus Lua 5.1 compilation of every shipped Lua file. Generated catalogue and outline data are checked, and deterministic runtime packaging is covered. Individual feature reviews and their regression fixes are recorded in the focused plans.

The current candidate is installed in the local Forever client. All 57 runtime files across fourteen addons were byte-verified against the source package; the prior candidate is backed up at `Interface/.tgf-v3-backups/candidate-yndg5ybt`. User feedback confirms the icon configuration window and shared material visibility work. Compact report rendering and PvP behavior await live acceptance. Automated checks and these observations do not certify every live feature.

## Open issues and release gates

- Shared Linen Cloth visibility is confirmed working in game, and the cloth artwork currently looks correct. Monitor further experience; no speculative crop/offset fix has been deployed.
- The user confirms the compact report list changed. Check Times obtained against quantity and partial source reopenings after /reload, and continue real-client wrapping, page controls and item hover/source acceptance.
- Production event ordering, queued crafts, fishing/disenchant timing, bank readiness, clipboard round trips, native flight styling and full persistence flows still need the live acceptance checklist.
- Catalogue completeness remains false: 456 unresolved legacy IDs, 11 producer-association review candidates, incomplete output-free enchanting, useful-item coverage and live obtainability evidence.
- The mirror extraction build remains unknown. The independent build-labelled base-fact crosscheck does not prove server availability or complete coverage.
- Export transport verification does not certify all statistical semantics. Unsupported complex required reagent choices withhold full crafting estimates.

See [the roadmap](../plans/plan-next-development.md), [progress](../ref-wow-forever-progress.md) and [live validation checklist](../book-wow-forever-validation.md).

# Titan Gathered Forever 0.6.144

Update from 0.6.119. This text is the changelog for the release page.

This version brings the Trends window and a new optional module, Titan Gathered Forever: Instances. Every character now keeps one record per day (gold, income, experience, kills, quests, time played, looted items), and Trends draws them as a chart from the last 7 days to the lifetime. Instances records every dungeon and raid run with its bosses, kills, loot, rolls and money, and marks the entrances on the world map. Gear upgrades can now look for another weapon type.

It also fixes twelve bugs: empty Head, Neck and Trinket slots missing from Gear upgrades, Scan prices covering the price in the listings of one item, the coin share of a group missing from loot income, group kills and looted items missing from the day, kills inside dungeons not counted and not named, the group bonus counted as other experience, Trends dates beside their bars, entrance icons too small, a /reload inside a dungeon splitting the run, and Equip Assistant without an icon in the minimap list. Each fix is described under Fixed below.

## Added

- **Daily records.** Every character keeps one record per day: gold at the first and last moment, gained and spent, income by source (loot, quests, vendor, auction), repairs, experience by source (kills, quests, other) with the group and rested bonus apart, level, time played (split at midnight), kills, quests, deaths and looted items. The records are kept for the lifetime.
- **Trends window.** History and sources > Trends, the Trends button in the Options panel, or `/tgf trends`. Pick the character (all, this one, or another of the realm), the metric (gold, experience, time played, looted items) and the period (7, 30 or 90 days, a year, the lifetime). Bars per day, per week over 120 days and per month over 730 days; gold shows gained above and spent below the line, with the balance as a line. Point at a bar for its details; a table of the days and the period totals sit under the chart.
- **Titan Gathered Forever: Instances, a new optional module.** Every dungeon and raid run from entering to leaving: the bosses with the time of each kill, the kills of the group, wipes, deaths, experience, money, loot, items offered for a roll and the rolls won. Back within 30 minutes is the same run; a reset or a boss of the run dying again starts a new one. The Instances window (History and sources > Instances, or `/tgf instances`) lists the runs with filters and a tooltip per run. Entrance pins on the world map use the game's own portal icons and show your runs there, the fastest full clear and the rare loot recorded. The module has its own CurseForge project; the core runs without it.
- **Gear upgrades: a weapon type choice.** Beside the slot, a second list picks the weapon type: like the worn one (the default), any learned type, or one learned type. For the main and off hand, and for the ranged slot (bows, crossbows, guns, thrown weapons, wands and the relic of the class). Saved per character and hand.

## Fixed

- **Gear upgrades: empty Head, Neck and Trinket slots missing.** The slot list offered only slots you wore something in. Every slot is listed now; an empty one is marked "(empty)" and any item that adds the compared stat is an upgrade.
- **Auction house: Scan prices covered the price.** In the listings of one item the game shows the price and the Buyout button in the bottom strip, under the Scan prices button. The button hides there and comes back on the Buy list and the other tabs; a running scan goes on.
- **The coin share of a group missing from loot income.** "Your share of the loot is ..." now counts as loot income.
- **Group kills missing from the day.** A kill finished by a group member counts in the day's kills.
- **Looted items missing from the day.** The day's items come from the loot messages: corpse loot, won rolls, chests and every gathering kind.
- **Kills inside dungeons not counted.** Inside a dungeon the game hides who killed which creature, so those kills were only counted as hidden. Each one now counts for the day, and its experience as kill experience.
- **Hidden kills without a name.** The experience message ("Hamhock dies, you gain 120 experience.") now names the hidden kill it follows.
- **The group bonus counted as other experience.** The game adds a kill's experience in two steps, the base and then the group or rested bonus; the second step counted as other experience. Both are kill experience now, and the bonus is shown apart.
- **Trends dates beside their bars.** The dates under the chart had fixed places; each now sits under its own bar.
- **Entrance portal icons too small.** The game's portal swirl fills only the middle of its image; it is drawn larger so it reads like the other pins.
- **A /reload inside a dungeon split the run.** Right after a /reload the game reports the dungeon's difficulty differently for a moment, and a new run started. It continues now, and runs already split this way are joined once.
- **Equip Assistant without an icon in the minimap list.** Pointing at the minimap button lists the modules; Equip Assistant now has its icon.

## Known limitations

- The game does not tell one copy of a normal dungeon from another. If the group leader resets a dungeon while you are outside and you come back within 30 minutes, it stays one run until a boss you already killed dies again.
- The daily records and the run history start with this version; earlier days and runs are not known.

## Upgrading

Install the core and the modules of the same version, including the new Instances module if you want it. This version adds new files: restart WoW fully (a /reload is not enough). Titan Panel stays optional.

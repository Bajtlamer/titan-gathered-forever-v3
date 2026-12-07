# Titan Gathered Forever: Equip Assistant

## Summary

Equip Assistant module for Titan Gathered Forever: finds gear upgrades at the Auction House for the slot you choose: more of your primary stat on armor, more DPS on weapons, cheapest first.

## Description

Equip Assistant finds gear upgrades at the Auction House. Open the Buy tab, press **Gear upgrades**, pick a slot and press **Find upgrades**: the panel beside the Auction House lists every item you can wear now that is better than the one you wear, with the gain and the lowest buyout. Click one to open it in Buy and buy it there. It needs the Titan Gathered Forever core and the Auction house module.

### Only real upgrades

- **Only items you can wear now.** The game prints in red what blocks an item: armor or weapon type, level, class. An item with no red line in its tooltip is wearable.
- **The same type as the worn item.** Leather stays leather, a dagger is compared with daggers, a shield with shields, a two-handed weapon with two-handed ones.
- **Only items that are better.** On armor that means more of your primary stat, on a weapon more DPS. An item that only adds Stamina is not listed.
- **Only the slots you wear something in.** An empty slot has nothing to compare with.

### Detected, not chosen

Your level, your class's primary stat and the type of the slot come from your character and the worn item. There is nothing to set up, and Options can change it.

- **Armor, neck, rings, trinkets and back: your primary stat.** Agility for rogues and hunters, Strength for warriors, paladins, shamans and druids, Intellect for mages, priests and warlocks. Only items with more of it than the worn one are listed, and the gain shows as +3 Agility.
- **Weapons: DPS.** Weapon DPS plus attack power from your class (a rogue gets 1 from each point of Agility and Strength, a warrior, paladin, shaman or druid 2 from Strength, a hunter 2 ranged attack power from Agility), where 14 attack power is 1 DPS. In the off hand a weapon counts half its DPS; a wand counts its DPS. The gain shows as +1.2 DPS.
- A weapon whose DPS does not count for your class (a caster's staff, a hunter's melee weapon, a warrior's bow) is compared by the primary stat, like armor.
- Crit and hit are not counted.

### Options

The **Options** button at the top of the panel opens three settings, saved for each character and applied at once:

- **Stat.** Auto is your primary stat, with DPS on weapons. Pick Agility, Strength, Intellect, Stamina or Spirit instead and that stat is compared in every slot, weapons included: Stamina for a tank, Intellect or Spirit for a healer, Intellect for a caster druid or shaman.
- **Levels ahead**, +0 to +5. The list also shows items you can wear only a few levels later, so you can buy them while they are cheap; such a row shows from which level (Lv 26). Press Find upgrades again after raising it.
- **Max buyout** in gold. Dearer items are hidden, and the status line says how many. Empty means no limit.

The header of the panel says what the search looks for, for example: *Leather Chest for level 24 with more Agility, your primary stat.* For a main-hand weapon it says the weapon DPS counts and 14 attack power = 1 DPS.

### The list

- Item in its quality color, gain (+3 Agility on armor, +1.2 DPS on a weapon) and lowest buyout, cheapest first.
- Click Item, Gain or Buyout to sort; click again to reverse. The order is remembered.
- A scrollbar shows when there are more upgrades than rows, and the status line says which part you see.
- The tooltip shows, under a divider and the title Gathered Equip Assistant, what the item replaces, the gain and every other stat change, losses in red, so you can weigh the trade-off yourself.
- Under it, **Effect on your character** says what the change means, with the share of your current total: Melee damage +0.5 DPS (+1.2%) and Ranged damage when you carry a ranged weapon, in a larger font; Attack power and Ranged attack power by class; Spell damage, Health, Mana, Armor; crit chance at level 60; Spirit (regeneration) as its share of your Spirit; dodge chance from Agility, marked about (measured on your character when your Agility changes at the same level, from a gear swap or a buff; at level 60 the class table until then); the parry, dodge, block, block value, hit, crit and Defense bonuses of green Equip lines; and any other stat the item lists. A last line shows your dodge, parry and block chances now. Health is 10 per Stamina and mana 15 per Intellect above the first 20 points. Parry and block do not come from Agility in this game, only from Defense and Equip bonuses.
- Click a row to open the item in the Buy tab.

### Fast after the first search

The search reads the Auction House browse list of the slot. On WoW Forever a random item (of the Monkey, of the Bear) takes its stats from a bonus in its listing, which the browse list does not show, so the first search of a slot opens each random item it has not seen before and takes a little longer. What it learns is saved: later searches read the whole slot at once.

### Requirements and installation

Requires **WoW Forever 1.60.1**, the **Titan Gathered Forever core** and the **Titan Gathered Forever: Auction house** module of the same version. Titan Panel is optional. Install `TitanGatheredForever_EquipAssistant` in `Interface/AddOns/` beside `TitanGatheredForever` and `TitanGatheredForever_AuctionItems`, then restart WoW. In the AddOns list the module appears under Titan Gathered Forever.

### Controls

- **Gear upgrades** button at the bottom right of the Buy list, or `/tgf gear` with the Auction House open.
- The slot list and **Find upgrades** in the panel; **Stop** while a search runs.
- **Options** for the stat, levels ahead and the highest buyout.
- Column headers to sort, the mouse wheel or the scrollbar to scroll, a click on a row to open it in Buy.

### Notes and limitations

- The weapon DPS score is an estimate from the item stats, not a measurement: set bonuses, procs, crit and hit are not part of it.
- Rings, trinkets and off-hand items follow the same rules; their two-slot and dual-wield cases are still to be confirmed in game.
- Prices are those of the Auction House at the time of the search; the Buy tab shows the current listings before you buy.

### Reporting issues

Include the core and module versions, your class and level, the slot, the item you expected (or did not expect) in the list and a screenshot of the panel with the item tooltip.

## Upload reference (local notes)

Use **Summary** for the short project summary and **Description**, including its subsections, for the main project description. The notes below are preparation references and do not need to be pasted into the public description.

- First version: `0.6.99`.
- Intended client: WoW Forever 1.60.1, interface `16001`.
- Runtime folder: `TitanGatheredForever_EquipAssistant`.
- Dependencies: the Titan Gathered Forever core (required) and the Titan Gathered Forever: Auction house module (required, project `titan-gathered-forever-auction-items`). On the CurseForge project page list both as required dependencies; Titan Panel is optional. On the core project, list this module as an optional dependency.
- CurseForge project: created as "Titan Gathered Forever: Equip Assistant", project ID 1848907, created 2026-12-03 and approved 2026-12-04, slug `titan-gathered-forever-equip-assistant` (confirmed in the API). The first file, 0.6.90 (file ID 10009677), was uploaded by hand to create the project. The project is in `PROJECTS` of `titan-gathered-forever/tools/curseforge_upload.py` and in `ref-curseforge-project-ids.md`; the upload tool sends it with the other modules, or alone with `--only TitanGatheredForever_EquipAssistant`, with the changelog `release-notes/ref-0.6.99-TitanGatheredForever_EquipAssistant.md`.
- The emblem is the owner's painted version (a steel breastplate with gold trim and a green arrow pointing up, in the gold frame of the other emblems). `titan-gathered-forever/tools/generate_equip_art.py` drew the first procedural draft and writes only to `artwork/v1/TitanGatheredForever_EquipAssistant/procedural/`.
- [400px PNG avatar](../titan-gathered-forever/artwork/v1/TitanGatheredForever_EquipAssistant/avatar-400.png)
- [1024px PNG logo](../titan-gathered-forever/artwork/v1/TitanGatheredForever_EquipAssistant/logo-1024.png)
- [64px PNG icon preview](../titan-gathered-forever/artwork/v1/TitanGatheredForever_EquipAssistant/icon-64.png)
- [Original rendered PNG](../titan-gathered-forever/artwork/v1/TitanGatheredForever_EquipAssistant/master.png)
- [All artwork versions](../titan-gathered-forever/artwork/)

Suggested screenshots to capture in game: the panel beside the Auction House with a list of upgrades; the tooltip of an upgrade with its stat changes; the header for a main-hand weapon; the Buy tab after clicking a row.

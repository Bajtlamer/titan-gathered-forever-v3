# Titan Gathered Forever: Equip Assistant 0.6.99

First release. Requires the core 0.6.99 and the Auction house module 0.6.99.

## What it does

Equip Assistant finds gear upgrades at the Auction House. In the Buy tab press **Gear upgrades** (or type `/tgf gear`): the Gathered Equip Assistant panel opens beside the Auction House, the full height of it.

- **Pick a slot and press Find upgrades.** The slot list shows only the slots you wear something in.
- **Only real upgrades.** The list shows the items you can wear now (no red line in the item tooltip: armor or weapon type, level, class) of the same armor or weapon type as the worn one, that are better in what counts for the slot.
- **Everything is detected, nothing to choose.** Your level, your class's primary stat and the type of the slot come from your character and the worn item.
- **Armor, neck, rings, trinkets and back: your primary stat.** Agility for rogues and hunters, Strength for warriors, paladins, shamans and druids, Intellect for mages, priests and warlocks. Only items with more of it than the worn one are listed, and the gain shows as +3 Agility.
- **Weapons: DPS.** Weapon DPS plus attack power from Strength and Agility by class, 14 attack power = 1 DPS; the off-hand weapon counts half its DPS, a wand its DPS. The gain shows as +1.2 DPS. A weapon whose DPS does not count for your class (a caster's staff, a hunter's melee weapon, a warrior's bow) is compared by the primary stat like armor. Crit and hit are not counted.
- **Options** (the button at the top of the panel), saved for each character and applied at once:
  - **Stat**: Auto is your primary stat, with DPS on weapons. Pick Agility, Strength, Intellect, Stamina or Spirit instead to compare that stat in every slot, weapons included (+4 Stamina), for example Stamina for a tank or Intellect for a healing druid.
  - **Levels ahead**: +0 to +5. Also lists items you can wear only in a few levels, so you can buy them now; the row shows from which level (Lv 26). Press Find upgrades again after raising it.
  - **Max buyout** in gold: dearer items are hidden, and the status line says how many.
- **The header says what it looks for**, for example: Leather Chest for level 24 with more Agility, your primary stat. For a main-hand weapon: Dagger for level 24 that adds damage. Damage: weapon DPS, plus Agility and Strength give 1 attack power each, 14 attack power = 1 DPS.
- **The list**: item (in its quality color, green, blue or purple), gain (+3 Agility on armor, +1.2 DPS on a weapon) and lowest buyout, cheapest first. Click Item, Gain or Buyout to sort; the order is remembered. A scrollbar shows when there are more upgrades than rows.
- **Tooltip**: under a divider and the title Gathered Equip Assistant, so you can tell it from the game's item text, and only on the rows of the panel (other item tooltips are not changed): what the item replaces, the gain, every other stat change (losses in red) and what that means for your character, each with its share of your current total: Melee damage +0.5 DPS (+1.2%) and Ranged damage when you carry a ranged weapon (both in the larger font), Attack power and Ranged attack power by class, Spell damage, Health, Mana, Armor, crit chance at level 60, Spirit (regeneration) as its share of your Spirit, dodge chance from Agility (marked about: a rate measured on your character when your Agility changes at the same level, from a gear swap or a buff, else at level 60 the class table), the parry, dodge, block, block value, hit, crit and Defense bonuses of green Equip lines (which the game's stat list leaves out), and any other stat the item lists itself. A last line shows your dodge, parry and block chances now, from the character sheet. Parry and block do not come from Agility in this game: only from Defense and Equip bonuses (block with a shield). The class rules are those of Titan Approx DPS (10 health per Stamina and 15 mana per Intellect above the first 20 points; a warrior gets 2 ranged attack power per Agility, a druid melee attack power from Agility only in Cat Form, paladins and shamans none). Losses are red.
- **Click a row** to open the item in Buy and buy it there.

## How the search works

The search reads the Auction House browse list of the slot. On WoW Forever a random item (of the Monkey, of the Bear) takes its stats from a bonus in its listing link, which the browse list does not show, so the first search of a slot opens each random item it has not seen before. What it learns is saved, and later searches read the whole slot at once.

## Known limitations

- Rings, trinkets and off-hand items follow the same rules; their two-slot and dual-wield cases are still to be confirmed in game.
- Set bonuses, procs, crit and hit are not part of the score.

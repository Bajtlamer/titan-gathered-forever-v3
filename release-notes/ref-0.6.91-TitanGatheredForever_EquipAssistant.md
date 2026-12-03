# Titan Gathered Forever: Equip Assistant 0.6.91

First release. Requires the core 0.6.91 and the Auction house module 0.6.91.

## What it does

Equip Assistant finds gear upgrades at the Auction House. In the Buy tab press **Gear upgrades** (or type `/tgf gear`): the Gathered Equip Assistant panel opens beside the Auction House, the full height of it.

- **Pick a slot and press Find upgrades.** The slot list shows only the slots you wear something in.
- **Only real upgrades.** The list shows the items you can wear now (no red line in the item tooltip: armor or weapon type, level, class) of the same armor or weapon type as the worn one, that add damage.
- **One damage score.** Weapon DPS plus attack power from Strength and Agility by class, 14 attack power = 1 DPS: a rogue gets 1 attack power from each point of Agility and Strength, a warrior, paladin, shaman or druid 2 from Strength, a hunter 2 ranged attack power from Agility. The off-hand weapon counts half its DPS. Mages, priests and warlocks count spell damage, a wand its DPS. Crit and hit are not counted. DPS is shown only for a weapon whose DPS counts; armor, rings, trinkets and a weapon that counts only for its stats show the attack power they add, such as +12 attack power.
- **The header says what it looks for**, for example: Leather Shoulder for level 24 that adds attack power. Agility and Strength give 1 attack power each. For a main-hand weapon: Dagger for level 24 that adds damage. Damage: weapon DPS, plus Agility and Strength give 1 attack power each, 14 attack power = 1 DPS.
- **The list**: item, gain (such as +12 attack power on armor or +0.4 DPS on a weapon) and lowest buyout, cheapest first. Click Item, Gain or Buyout to sort; the order is remembered. A scrollbar shows when there are more upgrades than rows.
- **Tooltip**: what the item replaces, the damage gain and every other stat change, losses in red.
- **Click a row** to open the item in Buy and buy it there.

## How the search works

The search reads the Auction House browse list of the slot. On WoW Forever a random item (of the Monkey, of the Bear) takes its stats from a bonus in its listing link, which the browse list does not show, so the first search of a slot opens each random item it has not seen before. What it learns is saved, and later searches read the whole slot at once.

## Known limitations

- Rings, trinkets and off-hand items follow the same rules; their two-slot and dual-wield cases are still to be confirmed in game.
- Set bonuses, procs, crit and hit are not part of the score.

# Titan Gathered Forever: Equip Assistant 0.6.168

Requires the core 0.6.168 and the Auction house module 0.6.168.

Gear upgrades now offers only real upgrades: it compares a weapon by damage first, never offers an item that lowers your damage stat, follows your choice of melee or spell damage, hides items that cost more and gain less, and always says what it hid and why.

It also fixes six bugs: weapons weaker than yours were listed, items that lower your damage stat were offered, the header raised a Lua error for a caster set to melee, the Buyout column cut off prices in gold, the melee header did not fit, and a worn tool limited the weapon search to tools. Each fix is described under Fixed below.

## Added

- **Damage from (Options): Auto, Melee or Spells.** Auto guesses from your worn main hand and off hand (spell power, or more Intellect than Strength and Agility, means Spells; Strength, Agility or attack power means Melee) and falls back to the class; hunters stay on ranged damage. Your choice always wins.
- **Hide items that cost more and gain less**, on by default (Options). The status line says how many were hidden, and hovering it explains every rule the list applies.

## Changed

- **A weapon needs at least your weapon DPS** before its stats count, except for spell damage, where weapon DPS does not matter.
- **Spell casters are ranked by spell power**, then Intellect; the wand slot by wand DPS.
- **An empty list says why**, one reason a line, with how close the best item came.
- **Short Gain column** ("+3 SP +2 Int").

## Fixed

- **Weapons weaker than yours were listed** for one more point of the primary stat.
- **Items that lower your damage stat were offered** (spell power, attack power or ranged attack power), in any slot.
- **A Lua error in the header for a caster set to melee**, when searching a weapon slot.
- **The Buyout column cut off prices in gold.** The list shows a price in gold without its copper; the tooltip keeps the exact buyout.
- **The melee header did not fit its three lines.**
- **A worn tool limited the weapon search to tools.** A skinning knife, mining pick or fishing pole now counts as no weapon type.

## Known limitations

- Holy and shadow spell damage on items is not counted as spell power.
- A one-hand weapon is compared on its own, without an off-hand item.

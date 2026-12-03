# Titan Gathered Forever 0.6.94

Update from 0.6.70. This text is the changelog for the release page.

This version brings a new optional module, Titan Gathered Forever: Equip Assistant, which finds gear upgrades at the Auction House, and fixes the PvP death counter.

## Added

- **Equip Assistant, a new optional module.** It needs the core and the Auction house module. In the Buy tab of the Auction House press Gear upgrades (or type `/tgf gear`): the Gathered Equip Assistant panel opens beside the Auction House. Pick a slot you wear something in and press Find upgrades; the panel lists the items you can wear now that are better than the worn one, cheapest first, with the gain and the lowest buyout. Level, primary stat and slot type are detected: armor, rings and trinkets are compared by your class's primary stat (+3 Agility), weapons by DPS (+1.2 DPS). Options per character choose another stat (Stamina, Spirit and so on), add up to five levels ahead and set a highest buyout. The header says what it looks for. Click a row to open it in Buy. See the module's own changelog for the details.

## Fixed

- **PvP deaths missing.** Only the first death to another player was counted; later ones were dropped. Each death got a number that starts again at 1 after every login or /reload, and the numbers were saved to avoid counting a death twice, so after a relog every new death looked like one already counted. The guard now lasts for the session only and the saved numbers are removed. Honorable kills had the same flaw with chat line numbers and are fixed the same way. Deaths missed before 0.6.94 cannot be recovered: the Journal keeps the killer's name but not whether it was a player.

## Known limitations

- Equip Assistant: rings, trinkets and off-hand items are compared by the same rules as the other slots, but their two-slot and dual-wield cases are still to be confirmed in game.

## Upgrading

Install the core and the modules together; all must be 0.6.94. **Restart WoW fully** when you add the Equip Assistant module (a new addon folder). Nothing recorded changes.

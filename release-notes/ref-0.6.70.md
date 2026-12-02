# Titan Gathered Forever 0.6.70

Update from 0.6.65. This text is the changelog for the release page.

This version puts every repair vendor on the maps, gives the map options a button you cannot miss, and fixes the auction sales history and the row alignment of Crafting profit.

## Added

- **Repair vendors on the maps.** Every NPC who repairs equipment is a pin on the world map and the minimap, with the game's repair icon, and only those your side can use. They start from Classic data (288 repairers on both continents). A merchant visit records whether the merchant repairs: it confirms a repairer, adds one WoW Forever has and Classic did not, and removes one that does not repair. The tooltip gives the name, Repairs equipment and whether a visit confirmed it. Show repair vendors is in the map options, the minimap menu and Options > Map pins.

## Changed

- **Map options button.** The world map has a red Gathered Forever button with the addon icon in its title bar, left of the maximize button, in the small and the large map alike. Its tooltip says Map options and a click opens the same menu as before.

## Fixed

- **Map options button over the quest log.** In the small world map the old Map options button covered the search box of the quest log.
- **Market history missed sales.** A sale read from the mailbox kept its item only by name when the game had not loaded that item yet, and the Sell tab chart, trend and best sale skipped it (a stack of Medium Leather sold the day before showed as never sold). Showing an item in the Sell tab now counts the saved sales of the same name, and every such sale is matched again at login once the game knows the item. This applies to every item, not only leather. Gear with a random bonus (of the Owl, of Stamina) is still matched by its full name only.
- **Crafting profit rows out of line.** The text sat at the top of each row, so the green and gold craftable bands looked shifted under the recipe they mark. The text is now centred in the row.

## How the sales chart works

The Sell tab chart shows your own completed auctions of the last 30 days on this character, net per unit after the fee, one point per day. One day of sales gives one point; the Trend needs sales on two different days. Without sales the chart shows the price of your last auction scan. Your best sale ever is kept apart and stays after the 30 days.

## Options

- Show repair vendors (map options, minimap menu, Options > Map pins). It only hides the pins: the addon keeps recording.

## Known limitations

- Repair vendors come from Classic data until the merchant is visited in game: WoW Forever may differ.
- The repair icon and the place of the new map button are still to be confirmed on every map size; the place of the button is saved for the check.

## Upgrading

Install the core and the modules together; all must be 0.6.70. **Restart WoW fully**: the NPC data changed. Nothing recorded changes.

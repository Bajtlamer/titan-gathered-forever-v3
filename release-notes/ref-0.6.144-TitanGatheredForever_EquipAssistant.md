# Titan Gathered Forever: Equip Assistant 0.6.144

Requires the core 0.6.144 and the Auction house module 0.6.144. This version adds a weapon type choice and fixes one bug: empty Head, Neck and Trinket slots were missing from the slot list. The fix is described under Fixed below.

## Added

- **A weapon type choice.** Beside the slot, a second list picks the weapon type to search: like the worn one (the default, as before), any learned type, or one of the types your character has learned. A rogue with a dagger can look for swords, maces, axes or fist weapons. The off hand offers one-handed weapons only to a character who can dual wield, shields only with the Shield skill, and held-in-off-hand items always. The ranged slot offers the learned bows, crossbows, guns, thrown weapons and wands (wands with the Wands skill or for a mage, priest or warlock), and the relic of the class (librams for paladins, idols for druids, totems for shamans). The choice is saved per character and hand.

## Fixed

- **Empty Head, Neck and Trinket slots missing.** The slot list offered only slots you wore something in. Every slot is listed now; an empty one is marked "(empty)", and any item that adds the compared stat counts as an upgrade.

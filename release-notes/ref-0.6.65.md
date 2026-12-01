# Titan Gathered Forever 0.6.65

Update from 0.6.46. This text is the changelog for the release page.

This version shows what you can craft after one trip to the bank and a vendor, where to learn the next profession rank, which bag items sell better to a vendor than on the auction house, and the skill an herb or ore needs.

## Added

- **Vendor-ready recipes.** A recipe whose materials are in your bags or your bank, and which lacks only goods a vendor sells (thread, vials, flux, spices), gets a gold +n after the game's count in the profession window: the crafts the trip adds. Its tooltip lists what to take from the bank, then what to buy, with the price each, the cheapest known vendor and the total. A Vendor-ready: n button in the profession window opens these recipes in Crafting profit. Only vendors of your side count (merchants you visit, or Classic vendor data); a price comes only from a merchant seen in game.
- **Craftable rows stand out.** In the profession window and in Crafting profit, a soft green band marks the recipes your bags allow now and a soft gold band those ready after a bank and vendor trip. The recipe names keep the game's difficulty colours.
- **Crafting profit: Craft column and filter.** How many crafts the bags allow now and, in gold, after the trip; the filter shows All recipes, Craftable or Vendor-ready. With My recipes and All professions it lists everything you can craft just by buying the vendor goods. The recipe name is white now: the profit column keeps its green or red.
- **Where to learn the next rank.** The Trainers tab has a Teaches up to column (the highest rank a trainer teaches, green when it is your next rank) and My professions in the profession filter. Ranks no trainer teaches are listed with the vendor of their book (Expert Cooking, First Aid, Fishing) or the giver of their quest (Artisan Cooking, First Aid, Fishing). From 90 % of a skill cap, the summary tooltip says under the profession where to learn the next rank, and a chat line and a short message say it once per rank.
- **Sell to vendor marks.** While a merchant window is open, a small gold coin in the top right corner of a bag slot marks every item that sells better to the vendor than on the auction house after its fee (margin 0, 2, 5 or 10 %, default 5 %). It works in the game's bags and in Bagnon. The junk coin of the game stays top left, and poor items are never marked, so the side tells the reason. Without an auction scan the merchant window asks for one.
- **Required gathering skill.** Pointing at an herb or ore vein in the world shows Requires Herbalism 70, you have 50 (or Mining), green or red. The addon's own ore and herb spot tooltips on the minimap and the world map show the same.

## Changed

- The Trainers tab lists only trainers your side can use.

## Fixed

- **Trainers of the other faction.** The Trainers tab listed Orgrimmar, Thunder Bluff and Undercity trainers to an Alliance character (and the other way round).
- **Unlearned professions.** My recipes in Crafting profit kept listing the recipes of a profession the character had unlearned. A recipe counts as learned only while the character has the profession; the old records stay saved and count again when it is learned again.

## Options

- Show vendor-ready numbers and craftable rows in the profession window; Show the Vendor-ready button.
- Show where to learn the next profession rank.
- Mark bag items that sell better to a vendor; Sell mark icon; the margin.

All of them only hide what is shown: the addon keeps recording.

## Known limitations

- Vendor goods, trainer ranks, rank books and rank quests come from Classic data until the vendor or trainer is visited in game: WoW Forever may differ.
- The bank counts once it was opened on the character.
- Other bag addons than Bagnon get no sell marks.

## Upgrading

Install the core and the modules together; all must be 0.6.65. **Restart WoW fully**: this version adds new files, which a /reload does not load. Nothing recorded changes.

# Titan Gathered Forever 0.6.44

Update from 0.6.42. This text is the changelog for the release page. Released with Titan Gathered Forever: Discovery 0.1.10 (release-notes/ref-discovery-0.1.10.md).

## Fixed

- The minimap button tooltip showed the Quests module without an icon. It has a scroll now, as the Auction house module has a coin and Discovery a spyglass.
- A quest ready to turn in had no turn-in pin on the world map when it was accepted before the addon recorded it, or when it is one of WoW Forever's own quests taken back by an NPC the addon knew only as a vendor or a trainer. The quest pins now go through every quest of the game's quest log, and the NPC named in the quest text is also looked for among the vendors and trainers the addon has met, at the place it saw them. A quest whose text names nobody (Silver of the Waves) gets its pin once you talk to the NPC or turn it in; the game's own map has no turn-in place for such quests either.

## Discovery 0.1.10

- The comparison runs by itself when the window opens, so New and Different have rows without typing `/tgfd compare`.
- Everything collected is compared with what Classic already had, from a Classic baseline the module carries (creatures with their rank, objects, items, vendor goods, the zone and map tables of the Classic Era client) and the quest database of the Quests module. An NPC, a rare creature, an item, a vendor, a zone or a quest of WoW Forever's own shows as New; a changed name, level, rank, price, vendor's goods or quest giver or taker shows as Different.
- The NPC that takes a quest back is recorded too, and an empty list says why.
- The offline tool `tools/read_discovery.py` uses the same baseline for the files contributors hand over.

## Upgrading

Install the core and the modules together; all must be 0.6.44. Restart WoW after installing Discovery 0.1.10, because it brings a new data file.

# Plan: gathered materials in Crafting profit

Written 2026-12-15 at version 0.6.147. Status: approved by the owner on 2026-12-15 (approach A).

## Intent

The owner wants to know which herbs, ores, hides and fish pay best on the auction house, to choose what to gather and which gathering profession to learn. Crafting profit lists recipes only, so Herbalism, Skinning and Fishing never appear and Mining only through smelting. Profession actions > Gathered, most valuable covers only what the character has gathered.

## Approaches

- A (picked): a Gathered materials view in the Crafting profit tab. One place for what earns money; the same profession, market and search filters.
- B: a separate Gathering value tab: the same content, one more tab in a long tab row.
- C: extend Gathered, most valuable: least work, but limited to what was already gathered.

## Design

- The scope choice of Crafting profit offers My recipes, All recipes and Gathered materials.
- Gathered materials lists every item of the installed gathering modules (Herbalism, Mining, Skinning, Fishing) that no recipe makes (bars and other products stay recipes).
- Columns: Material, Profession, Skill (the lowest Herbalism or Mining skill of a node that gives it, from the gathering seed; n/a for others), Auction after fee, Auctions, Vendor pays, Sells better to, Per gather (the average quantity one gather of its sources gave, over all characters' observations, times the best unit price; n/a without samples), In bags.
- Sorted by the best unit price, highest first; unknown prices last. The header sorts like the recipe view.
- Filters: the profession filter lists the gathering professions, My professions by default (none: an empty list with the note); the thin-market rule hides a price resting on fewer than 3 auctions; search finds the name or the profession. The craft filter is hidden.
- A row tooltip is the item tooltip; a click does nothing.
- Lifetime materials: "No price" reads n/a (left over from 0.6.145).

## Left to the builder

The layout of the header labels per view, the footer note text, test fixtures.

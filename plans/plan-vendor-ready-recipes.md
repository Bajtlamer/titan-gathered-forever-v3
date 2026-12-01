# Vendor-ready recipes: design

Status: design approved by the owner, 2026-12-01. Implemented in 0.6.47 (plans/plan-vendor-ready-recipes-implementation.md); live checks pending.

## Intent

The game's profession window counts a recipe as craftable only when every reagent is in the bags. Many recipes show
nothing even though the player holds every real material and lacks only something a vendor sells (thread, vials, flux,
dyes, salt, spices). At first glance the window says "nothing to craft" when the opposite is true. The player wants an
index, visible at a glance, of the recipes that are one vendor trip away from being craftable, and what to buy for them.

## Goals

- For every recipe the character has learned: the number of crafts possible after buying the missing vendor goods
  ("vendor-ready count"), shown only when it is higher than what the bags allow today.
- Shown in three places:
  1. On each recipe row of the game's profession window: our own small number, the total crafts possible after the
     vendor trip in gold parentheses, for example `(14)`, right of the game's count (builder's call: no plus sign, so a
     game count of 3 and ours of 14 never read as 17). Hovering the row adds a "Buy from a vendor" section to its tooltip.
  2. A header button in the profession window, "Vendor-ready: 7", that opens the list of those recipes.
  3. The Crafting profit tab of the main window: a column with the vendor-ready count and a filter showing only the
     recipes craftable now or after a vendor trip, across every profession ("what can I craft for every profession,
     just by buying the ingredients").
- The Reagents window gets a "Buy from vendor" summary: the items, quantities and total cost for the entered number of
  crafts.
- Options 1 and 2 are tried side by side; each has its own display switch, so the owner can keep the better one.

## Non-goals

- No buying automation (no auto-purchase at the merchant).
- No change to the game's own count text or recipe list behavior.
- No routing or shopping across several vendors beyond naming the nearest known one.

## Anti-goals

- A number that is a guess. If any missing reagent is not known to be vendor-sold, nothing is shown for that recipe.
- Lua errors or taint in the game's profession window.
- Gating data collection on any of these display switches (collection is always on).

## Data: which items a vendor sells

Two sources, combined:

- **Seen in game** (exists): every merchant visit records the goods that are profession materials, with price, stack,
  stock and extended cost (NpcObserver api.MerchantGoods, ns.db.npcs[npcID].goods; NpcSources.VendorsFor). Exact; it
  carries a price and the vendor's place.
- **Classic data** (new): a core seed of item IDs that a Classic vendor sells in unlimited stock, limited to items of the
  catalogue (profession materials). Generated from the pinned CMaNGOS dump (npc_vendor, as tools/generate_discovery_seed.py
  and tools/generate_lock_seed.py already read it), with provenance and a --check mode, into
  TitanGatheredForever/Data/VendorSeed.lua. Optionally the Classic buy price (item_template BuyPrice) for a cost estimate
  marked as Classic.

Faction (owner's decision, 2026-12-01): a vendor counts only when the character's own faction can use it, that is a
vendor of its faction or a neutral one. The Classic seed therefore records, per item, whether an Alliance, a Horde or a
neutral vendor sells it (from the vendors' faction templates in the pinned dump; the mapping of faction template to
side is the builder's to source and pin). Merchant visits record the vendor's side from now on (UnitFactionGroup of
the merchant unit, or neutral). A vendor seen before this change has no side and the records do not say which character
saw it, so it does not count until it is visited again; the Classic seed covers its usual goods meanwhile, and its
prices are still used for a good the seed or a sided vendor confirms. The rejected alternative was to count any vendor and let the
tooltip name the zone.

An item is vendor-sold when either source says so. Seen-in-game wins for price and vendor; Classic-only items are marked
"Classic data" in tooltips. Goods with limited stock (seen with a stock limit, or negative/limited in npc_vendor) and
goods paid with extended cost do not count as vendor-sold. Classic goods that need reputation (item_template
RequiredReputationFaction) or come from limited stock are left out of the seed (builder's call).

## The calculation

For a learned recipe with complete fixed reagents (the Catalog book records, or the reagents read from the window):

- `now` = min over reagents of floor(bags / perCraft), the game's own rule (bags only).
- `afterVendor` = min over the reagents that are NOT vendor-sold of floor(bags / perCraft). Vendor-sold reagents put no
  limit (they can be bought). If every reagent is vendor-sold, the recipe is excluded (it is a pure vendor recipe, not
  "missing only a vendor item"; showing it would flood the list).
- Shown when `afterVendor > now` and every reagent short for `afterVendor` crafts is vendor-sold.
- To buy for N crafts: for each vendor-sold reagent, max(0, N * perCraft - bags), with the cheapest known unit price and
  vendor; the total cost uses seen prices, else the Classic price marked as estimate, else "price unknown".

Bags only, like the game's count. The tooltip names a bank amount when the bank would cover part of a reagent.
Unknown inventory state (bags not yet scanned) gives no number.

## Display details

- Row number: our own FontString child on the recipe row frame, never the game's text; updated when the list
  scrolls or refreshes and when bags or the merchant data change. Gold, small, per the text style rules.
- Tooltip section: "Buy from a vendor" (gold label), then one line per item: icon, name, quantity for one craft and for
  all N, unit price with coin icons, the nearest known vendor and zone, "Classic data" where the source is the seed.
- Header button: next to the existing Reagents button, "Vendor-ready: n" for the open profession, hidden when n is 0.
  The click opens the Crafting profit tab filtered to that profession and to vendor-ready recipes (reuse, no new list
  window).
- Crafting profit tab: a "Craft" column (now count, plus the vendor-ready total in gold), sortable by the higher of the
  two; a filter with All / Craftable (now or after a vendor trip) / Vendor-ready only (afterVendor > now). Craftable
  with My recipes and all professions is the cross-profession index. The header button opens Vendor-ready only, so its
  count n matches the list (builder's call).
  Row tooltip gets the same "Buy from a vendor" section.
- Reagents window: the existing "Where to get it" stays; a summary line "Buy from vendor: total" for the entered number
  of crafts, counted with the same inventory as the window (bags, plus bank when Show bank is on) so it agrees with the
  Missing column. When the entered number exceeds what the non-vendor materials allow, the summary prices only the
  possible crafts and says so (builder's call).

## Settings

Display only: "Show vendor-ready numbers in the profession window" and "Show the Vendor-ready button", both on by
default, on the Options page. Recording of merchant goods is unchanged and always on.

## Constraints

- WoW Forever 1.60.1 uses the modern ProfessionsFrame (CraftingPage.RecipeList ScrollBox). Hooks must be
  hooksecurefunc/HookScript only and tolerate the frame loading on demand (as ProfessionButton.lua does).
- Text and price style rules of AGENTS.md (Style.Label/Value, coin icons).
- Tests with LuaJIT; the generated seed checked by tools/check.py. A patch version bump and release notes as usual.
- Unknown stays unknown: no number without complete data.

## Approaches considered

1. Own number on each recipe row with a tooltip section (chosen, together with 3).
2. Rewrite the game's count text, `(0) +14`: most native, but the game rewrites the text constantly and changing its
   text risks taint. Rejected.
3. A header button "Vendor-ready: n" opening a list (chosen, together with 1): safest, but not visible on the rows.

The owner picked 1 and 3 to compare them in game; the Crafting profit tab is required in any case.

## Left to the builder

- How to find the row frames and their recipe IDs in the ScrollBox (element data), and which events to refresh on.
- Where the computation lives (a new module such as VendorReady.lua in the core) and caching per bag update.
- Exact column widths in the profit tab and the filter control.
- The seed generator layout, following the existing seed generators.

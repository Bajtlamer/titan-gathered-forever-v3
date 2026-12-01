# Vendor-ready recipes Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Show, for every learned recipe, how many crafts become possible after buying only vendor-sold reagents: on the profession window rows, behind a header button, in the Crafting profit tab and in the Reagents window.

**Architecture:** A new core module `VendorReady.lua` decides which items the character's faction can buy from a vendor (seen merchants with a recorded side, else a generated Classic seed) and computes per recipe `now`, `after` and the shopping list. The profit tab, the Reagents window and a new `RecipeRows.lua` (profession window rows and the header button) only display its results.

**Tech Stack:** Lua 5.1 (WoW Forever 1.60.1, interface 16001), LuaJIT for tests, Python 3.10+ for the seed generator.

**Spec:** plans/plan-vendor-ready-recipes.md

## Global Constraints

- Core runs alone; the profession window loads on demand: every ProfessionsFrame access is guarded and hooked with hooksecurefunc/HookScript/callbacks only, never by replacing game functions or game text.
- Collection is always on: settings `vendorReadyRows` and `vendorReadyButton` (default true) only hide display.
- Unknown stays unknown: no number when bag state is `unknown` or any short reagent is not known vendor-sold.
- A vendor counts only for its side: seen vendor `side == player side` or `side == 'Neutral'`; seen vendors without `side` never count; Classic seed mask bit 1 = Alliance, 2 = Horde.
- Limited stock (`stock ~= nil`) and extended cost (`extendedCost`) goods never count.
- Recipes whose every reagent is vendor-sold are excluded.
- Text style (AGENTS.md): info text small and gold, prices via `ns.Economy.Coin` / `ns.NpcSources.CoinIcons`, `Style.Label`/`Style.Value`; no plain "1g 2s".
- Builds never download; the dump and the FactionTemplate CSV are fetched by hand into an ignored `tmp-` directory, pinned by SHA-256, and deleted after generation.
- Commit messages without AI attribution. Patch version bump (0.6.47) at the end.

## Review Focus

- Bags not scanned yet (login, `bagsState == 'unknown'`): no row numbers, no button count, Craft column shows `-`. Test in Task 3.
- A merchant seen before this change (no `side`) or of the other faction sells the only missing reagent: no number. Test in Task 3.
- A reagent seen with limited stock and absent from the seed: not vendor-sold. Test in Task 3.
- The profession window opens before the core finished loading, or its row layout differs (no `GetElementData`): no Lua error, a DebugLog entry, no numbers. Test in Task 6.
- Bags change while the profession window is open (crafting consumes reagents): numbers refresh on `BAG_UPDATE_DELAYED`. Test in Task 6.

---

### Task 1: Record the merchant's side

**Files:**
- Modify: `TitanGatheredForever/NpcObserver.lua` (`Obs:ReadMerchant`, api table near `api.MerchantGoods`)
- Test: `tests/npc_observer.lua`

**Interfaces:**
- Produces: `ns.db.npcs[npcID].side` = `'Alliance' | 'Horde' | 'Neutral'`, written on every merchant read that saves goods; `api.MerchantSide() -> string|nil`.

- [ ] **Step 1: Failing test** `the merchant side is saved with the goods`: stub `api.MerchantSide = function() return 'Horde' end`, goods with one item; after `ReadMerchant('MERCHANT_SHOW')`, `eq(ns.db.npcs[npc].side, 'Horde')`. Second case: `MerchantSide` returns nil, `eq(side, nil)` (an unreadable side is not guessed).
- [ ] **Step 2: Run** `luajit tests/npc_observer.lua`, expect FAIL on side.
- [ ] **Step 3: Implement** `api.MerchantSide`: `UnitFactionGroup('npc')` when public: `'Alliance'`/`'Horde'` as is, `'Neutral'` for the value `'Neutral'`, and `'Neutral'` when it returns nil while `UnitExists('npc')` is true and `UnitIsFriend('player','npc')` is true; otherwise nil. In `ReadMerchant` add `fields.side = side` when non-nil and goods were found.
- [ ] **Step 4: Run** the test, expect PASS.
- [ ] **Step 5: Commit** `Record the side of every merchant seen`.

### Task 2: Classic vendor seed

**Files:**
- Create: `tools/generate_vendor_seed.py`, `TitanGatheredForever/Data/VendorSeed.lua`, `catalogue/vendor-faction-table.json`, `tests/test_vendor_seed.py`
- Modify: `TitanGatheredForever/TitanGatheredForever.toc` (after `Data/LockSeed.lua`), `tools/check.py` (python test and `--check` run, like the lock seed), `NOTICE` (data source line, as for LockSeed)

**Interfaces:**
- Consumes: `tools/generate_npc_seed.py` (`load_tables`, `to_int`, `PROVENANCE`), as `generate_lock_seed.py` does.
- Produces: `ns.VendorSeed = { source = ..., items = { [itemID] = { mask, buyPrice } } }`; mask bit 1 Alliance, bit 2 Horde.

- [ ] **Step 1: Failing tests** in `tests/test_vendor_seed.py` on `build(tables, factions, catalogue_ids)` with small in-memory rows: an Alliance vendor (faction template FriendGroup 2) selling 2320 gives `{2320: [1, buy]}`; a Horde vendor gives mask 2; both give 3; a neutral template (FriendGroup 0, EnemyGroup 0) gives 3; `maxcount > 0` rows, items with `RequiredReputationFaction > 0`, and item IDs outside `catalogue_ids` are absent; `npc_vendor_template` goods count through `VendorTemplateId`. Only creatures with a spawn on maps 0 or 1 count.
- [ ] **Step 2: Run** `python3 -m pytest tests/test_vendor_seed.py -q` (or the runner `tools/check.py` uses), expect FAIL.
- [ ] **Step 3: Implement** `build(tables, factions, catalogue_ids) -> dict[int, list[int,int]]`. Side of a faction template row: Alliance-usable when `EnemyGroup & 2 == 0` and `FactionGroup & 4 == 0`; Horde-usable when `EnemyGroup & 4 == 0` and `FactionGroup & 2 == 0` (FactionTemplate.csv of build 1.15.9.70576, columns ID, FactionGroup, FriendGroup, EnemyGroup; CSV SHA-256 pinned in `catalogue/vendor-faction-table.json`, same shape as `lock-client-table.json`). Creature side from `creature_template.Faction` (column name as in the dump). `catalogue_ids` = every `itemID` of `catalogue/module-membership.json`. CLI and `--check` exactly as `generate_lock_seed.py` (`--dump`, `--tables DIR`, header-only `--check`).
- [ ] **Step 4: Generate** with the pinned dump and CSV in `tmp-vendor-seed/` (ignored), then spot-check in the output: Coarse Thread 2320 mask 3, Empty Vial 3371 mask 3, Weak Flux 2880 mask 3. Delete `tmp-vendor-seed/`.
- [ ] **Step 5: Run** `python3 tools/check.py`, expect PASS. Commit `Add the Classic vendor seed of profession goods`.

### Task 3: VendorReady computation

**Files:**
- Create: `TitanGatheredForever/VendorReady.lua` (toc after `Profit.lua`), `tests/vendor_ready.lua` (register in `tools/check.py`)

**Interfaces:**
- Consumes: `ns.db.npcs` (goods, side), `ns.VendorSeed.items`, `ns.NpcSources.VendorsFor(itemID)`, `ns.inventory:Get(itemID)`, `ns.Catalog.Book()`, `ns.Catalog.ExtraRecipes()`, `ns.Profit.Learned(character, kind, recipeID, name)`.
- Produces:
  - `VendorReady.Side() -> 'Alliance'|'Horde'|nil` (`UnitFactionGroup('player')`).
  - `VendorReady.Sold(itemID, side) -> nil | { source = 'seen'|'classic', unit = copper|nil, vendor = { npcID, name, zone }|nil }`. Seen (sided, unlimited, no extended cost) wins; else the seed when `mask` has the side's bit (`unit = buyPrice`, estimate).
  - `VendorReady.Recipe(reagents, inventory, side, useBank) -> { now, after|nil, buy = { { itemID, perCraft, have, need, unit, source, vendor } }, cost|nil, estimated }`, `reagents` = `{ { itemID, perCraft } }`. `need` is for `after` crafts. `after` nil unless `after > now`.
  - `VendorReady.Index(character, kind|nil) -> { [recipeID] = result }` for learned recipes, cached until `VendorReady.Invalidate()`; `VendorReady.Count(character, kind) -> int` (recipes with `after`).
  - `VendorReady.TooltipSection(tooltip, result)`: gold label "Buy from a vendor", one line per `buy` row: item icon and name, `need` (and per craft), unit price with coin icons or "price unknown", vendor name and zone, gold "Classic data" for `source == 'classic'`; "N in the bank" when the bank holds part of a needed reagent; a total line.
- [ ] **Step 1: Failing tests** in `tests/vendor_ready.lua` (stubs like `tests/profit.lua`):
  - `now` and `after`: bags 10 cloth (2 per craft), 0 thread (1 per craft, seen sided Alliance vendor, side Alliance): `now = 0`, `after = 5`, buy thread need 5.
  - Other side: vendor side Horde, no seed entry: `after == nil`.
  - Old vendor without side, no seed: `after == nil`. Same with seed mask 1: `after == 5`, `source == 'classic'`.
  - Limited stock seen and no seed: `after == nil`.
  - All reagents vendor-sold: `after == nil`.
  - Bags unknown (`bagsState = 'unknown'`): `now == nil`, `after == nil`.
  - `after` not above `now` (everything in bags): `after == nil`.
  - `useBank = true` counts bank in `have`.
  - Cost: seen unit 10 for 5 thread gives `cost = 50`, `estimated = false`; seed price gives `estimated = true`; a missing price gives `cost = nil`.
  - `Count` counts only recipes with `after`; `Invalidate` drops the cache.
- [ ] **Step 2: Run** `luajit tests/vendor_ready.lua`, expect FAIL.
- [ ] **Step 3: Implement** as specified. Invalidate on `BAG_UPDATE_DELAYED`, `MERCHANT_SHOW`, `MERCHANT_CLOSED`, `TRADE_SKILL_LIST_UPDATE` (one event frame, `if CreateFrame then`).
- [ ] **Step 4: Run** the test, expect PASS.
- [ ] **Step 5: Commit** `Compute recipes ready after a vendor trip`.

### Task 4: Crafting profit tab

**Files:**
- Modify: `TitanGatheredForever/ProfitBrowser.lua`, `TitanGatheredForever/Profit.lua` (`Profit.Rows` option `craft`)
- Test: `tests/profit_browser.lua`, `tests/profit.lua`

**Interfaces:**
- Consumes: `VendorReady.Index`, `VendorReady.TooltipSection`.
- Produces: row fields `row.now`, `row.after`, `row.vendor` (the Recipe result); `Profit.Rows(character, { craft = 'all'|'craftable'|'vendor' })`; `ProfitBrowser.ShowVendorReady(kind)` (opens the tab, My recipes, that profession, filter `vendor`).
- [ ] **Step 1: Failing tests**: `Profit.Rows` with `craft = 'craftable'` keeps rows with `now > 0` or `after`; `'vendor'` keeps only rows with `after`; `Browser.Cells` gives a Craft cell `"3"` for now 3, and `"0 " .. gold "(14)"` for now 0 after 14, `-` when unknown; `SortValue` of the Craft column is `after or now`.
- [ ] **Step 2: Run** `luajit tests/profit.lua && luajit tests/profit_browser.lua`, expect FAIL.
- [ ] **Step 3: Implement**: a "Craft" column of width 55 inserted after Recipe (shrink Recipe to 190 and Profession to 80 so `ROW_WIDTH` stays 910); KINDS gains `'number'` for it; a third dropdown "All / Craftable / Vendor-ready" beside the market dropdown; row tooltip calls `TooltipSection` when `row.after`; `ShowVendorReady(kind)`.
- [ ] **Step 4: Run** both tests, expect PASS.
- [ ] **Step 5: Commit** `Show craftable and vendor-ready recipes in the profit tab`.

### Task 5: Reagents window summary

**Files:**
- Modify: `TitanGatheredForever/CraftingView.lua`
- Test: `tests/crafting_view.lua`

**Interfaces:**
- Consumes: `VendorReady.Recipe(reagents, inventory, side, useBank)` with the window's plan rows and its Show bank setting.
- Produces: `View.VendorLine(plan, operations) -> string|nil`.
- [ ] **Step 1: Failing tests**: entered 5 crafts, thread missing and vendor-sold: line contains Label "Buy from vendor:" and the coin total for 5; entered 20 when the cloth allows 14: the line prices 14 and contains "only 14 crafts possible with your other materials"; nothing missing or a missing non-vendor reagent: `nil`.
- [ ] **Step 2: Run** `luajit tests/crafting_view.lua`, expect FAIL.
- [ ] **Step 3: Implement** the line under the reagent list (gold info text, coin icons).
- [ ] **Step 4: Run**, expect PASS.
- [ ] **Step 5: Commit** `Sum the vendor purchase in the reagents window`.

### Task 6: Profession window rows and header button

**Files:**
- Create: `TitanGatheredForever/RecipeRows.lua` (toc after `ProfessionButton.lua`), `tests/recipe_rows.lua` (register in `tools/check.py`)
- Modify: `TitanGatheredForever/Settings.lua` (defaults `vendorReadyRows = true`, `vendorReadyButton = true`), `TitanGatheredForever/OptionsPanel.lua` (two `check` rows: "Show vendor-ready numbers in the profession window", "Show the Vendor-ready button"), `TitanGatheredForever/ProfessionButton.lua` (place the new button left of Reagents)

**Interfaces:**
- Consumes: `VendorReady.Index`, `VendorReady.Count`, `VendorReady.TooltipSection`, `ProfitBrowser.ShowVendorReady(kind)`, `ns.DebugLog` as `ProfessionButton.lua` logs.
- Produces: `Rows.RecipeOf(frame) -> recipeID|nil` (`frame:GetElementData():GetData().recipeInfo.recipeID`, all in pcall); `Rows.Decorate(frame)` (creates once `frame.tgfVendor` FontString right of `frame.Count` or the label, sets gold `(n)` or hides it); `Rows.Refresh()` (`ScrollBox:ForEachFrame(Rows.Decorate)`); `Rows.KindOfOpen()` (profession of the open window via `C_TradeSkillUI.GetBaseProfessionInfo` / `GetChildProfessionInfo`, mapped with `ns.Catalog.KindOfLabel`); `Rows.ButtonText(n)` = `"Vendor-ready: " .. n`.
- [ ] **Step 1: Failing tests** with a fake ScrollBox and row frames: a row whose recipe has `after = 14` gets a shown gold `(14)`; a row without `after` hides it; a frame without `GetElementData` is skipped without error and logs once; `vendorReadyRows = false` hides every label; `Rows.ButtonText(7)` and the button hidden for 0 or when `vendorReadyButton = false`; a `BAG_UPDATE_DELAYED` after `Invalidate` changes `(14)` to `(13)`; the row's OnEnter hook adds the tooltip section only when `after`.
- [ ] **Step 2: Run** `luajit tests/recipe_rows.lua`, expect FAIL.
- [ ] **Step 3: Implement**: attach on the same events as `ProfessionButton` (frame loads on demand); `ScrollBox:RegisterCallback(ScrollBoxListMixin.Event.OnDataRangeChanged, Rows.Refresh, Rows)` when present, plus `hooksecurefunc(frame.CraftingPage.RecipeList, 'UpdateRecipeList'...)` only if that method exists; tooltip by `HookScript('OnEnter')` once per row frame, adding to `GameTooltip` after the game's lines. Log `attached`/`no-rows` like `ProfessionButton`. The button click calls `ProfitBrowser.ShowVendorReady(Rows.KindOfOpen())`.
- [ ] **Step 4: Run** `python3 tools/check.py`, expect PASS.
- [ ] **Step 5: Commit** `Show vendor-ready numbers in the profession window`.

### Task 7: Version, documents, install

**Files:**
- Modify: `TitanGatheredForever/TitanGatheredForever.toc` and `tools/generate_catalog.py` (0.6.47), generated manifests, `README.md` (profession window and profit tab paragraphs), `release-notes/ref-unreleased.md`, `ref-wow-forever-progress.md`, `plans/plan-vendor-ready-recipes.md` (status implemented)
- [ ] **Step 1:** Bump to 0.6.47, `python3 tools/generate_catalog.py`, `python3 tools/check.py`, `python3 tools/audit_catalog.py --check`, `git diff --check`: all PASS.
- [ ] **Step 2:** Install: preview then `python3 tools/install.py --addons-dir '/Applications/World of Warcraft/_forever_/Interface/AddOns' --apply`; verify installed files equal the source. A full restart is needed (new files).
- [ ] **Step 3:** Commit `Show recipes ready after a vendor trip and release 0.6.47` on a branch; live checks follow (see below), read from SavedVariables DebugLog, not typed output.

Live checks after install (owner plays, then /reload; I read SavedVariables): rows show `(n)` on a Tailoring or Alchemy recipe missing only thread or vials; the header button count matches the profit tab filter; DebugLog shows `attached` with rows found; no Lua errors in combat or when scrolling.

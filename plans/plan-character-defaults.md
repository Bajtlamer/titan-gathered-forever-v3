# Plan: defaults for the current character

Written 2026-12-14 at version 0.6.144. Status: design approved by the owner on 2026-12-14 (with the narrow switch, 4.3). Nothing is implemented yet.

## 1. Intent

The owner wants every window to open on what matters to the character being played: its own data, its own professions, content up to its own level, and "n/a" wherever a value is not known. Today most windows open on all characters, all professions and all levels, and a few places print "Unknown" or "?".

Four changes, all defaults (the player can still switch to the wider view):

1. Every window, dialog or report with a character choice opens on "This character".
2. Every "Unknown" or "?" shown to the player as a value becomes "n/a".
3. The profession switches in the settings are per character. At a character's first initialization only its learned professions are on.
4. Reports and lists open filtered to content up to the character's level (or profession skill), with a filter to show everything.

## 2. Goals, non-goals, anti-goals

Goals:

- One rule everywhere: a window opens on this character, its professions and its level.
- Existing players get the new defaults at the first login with the new version, without losing a choice they made on purpose (see 4.3).

Non-goals:

- No new data collection. Levels and skills come from what the addon already reads.
- No saved memory of the window filters: the character, profession and level choices stay session-only, as today (each window opens on the default again).
- Collection is never affected: a profession switched off only hides display (the collection-always-on rule).

Anti-goals (a failure even if it works):

- An alt opening a window and seeing an empty list with no hint why. Every filtered-empty list says which filter hides the rows (for example "No rows up to level 23. Choose All levels.").
- A character losing access to data recorded by others: "All characters" stays one click away everywhere it exists today.
- Any change to recorded data, SavedVariables history or catalogue completeness.

## 3. Current state (survey of 0.6.144)

- Settings are account-wide: one saved variable, TitanGatheredForeverV3DB; `ns.Settings.Initialize` (Settings.lua) guards every key and writes a default only when it is missing. Per-character data is keyed by `ns.characterID` (UnitGUID). No window filter is saved.
- Character choices (ListWindow.Characters and own builders):
  - already on This character: Trends, the Reports windows, Export, Profession statistics;
  - on All characters: Journal (Levels, Deaths, Reputation, Chests, Creatures, Creature drops, Rare creatures; JournalView.lua:306, KillsView.lua:274), Quests (QuestsView.lua:471), Instances (InstancesView.lua:173), Economy (EconomyView.lua:173).
- "Unknown" and "?" shown to the player: VendorReady.lua:166, CraftingView.lua:83 and 179, NpcSources.lua:528 and 562, Reports.lua:16 (with Core.lua:267), TrainerBrowser.lua:38, RankHint.lua:58, AuctionItems/Sales.lua:360-361, Instances/InstancePins.lua:106, Discovery/Core/View.lua:160, Export.lua:25, 28, 43, 69, 95, 132. The shared form is `ListWindow.Unknown()`, a gray "n/a".
- Profession switches, all account-wide and on unless set to false:
  - `settings.categories[moduleID]` (profession modules: material list, maps, reports, crafting; OptionsPanel.lua:52-77, Titan.lua:262-285);
  - gathering spots `mapMining`, `mapHerbs`, `mapSkinning`, `mapFishing` and `mapProfessions[kind]`;
  - trainer and vendor pins `mapNpcProfessions[kind]`;
  - sparkle per type `sparkleHerbs`, `sparkleMining`, `sparkleSkinning` (also gated on the profession being learned).
  - The learned professions are read live through `ns.Professions.Rows()` (C_SkillInfo); they are not stored.
- Level: no report has a level or skill filter. Levels appear as sortable columns (Quests, Creatures, Rare creatures, Unlearned recipes Skill). Equip Assistant already starts at the current level.

## 4. Design

### 4.1 This character by default

Every character choice starts on This character: Journal (all its views, shared with KillsView), Quests, Instances and Economy change; the others already do. In the character lists, This character moves to the top (ListWindow.Characters order: This character, All characters, the other characters). The choice stays session-only. Economy keeps its fallback for an invalid choice, now to This character.

### 4.2 n/a for unknown values

Every value from section 3 shown on screen that shows "Unknown", "unknown" or a lone "?" shows "n/a", through `ListWindow.Unknown()` (gray) in lists and the same gray "n/a" in tooltips. Sentences change with them: "price unknown" becomes "price n/a", "Count unknown" becomes "Count n/a", "Some counts are unknown" becomes "Some counts are n/a: open your bags and the bank once.", "Learned status unknown" becomes "Learned status n/a". The source "(unknown)" in Lifetime materials and Observed chances becomes "(n/a)".

Not changed (builder's call, accepted by the author): the statistics export file (Export.lua), a machine-readable format (TGFv3-statistics, schemaVersion 1, ref-statistics-export-format.md, tools/read_export.py) whose 'unknown' values stay so that old exports and the reader keep working; chat answers to a mistyped command ("Unknown dock", "Unknown scan", "Unknown command"), which name a wrong input, not a value; internal keys and stored states such as `status = 'unknown'`.

### 4.3 Profession switches per character

Which switches: the profession modules in `categories` (the twelve professions only; Auction, Quests and the other additional item modules stay account-wide), the gathering spots per profession, the trainer and vendor pins per profession, and the sparkle per type. Rare and PvP spots and every other setting stay account-wide.

Storage: a per-character table in the account saved variable, `saved.characterSettings[characterID].professions`, holding the same switches by profession kind. All readers go through one accessor (for example `ns.Settings.ProfessionOn(aspect, kind)`), so the 39 current reads change to one call each.

Each per-character switch holds only a hand choice: true or false when the player set it, nil otherwise. A switch without a hand choice follows the profession: on while the character has it learned, off while not. So:

- at a character's first initialization (first login with this version, or a new character) only its learned professions are on;
- a profession learned later turns on by itself; one the character unlearns turns off;
- a hand choice always wins and stays.

Carry-over (author's call): at a character's first initialization, every old account-wide switch that is off is copied as a hand choice "off" for that character, so a choice the player made on purpose is kept, also for a profession learned later. The old account-wide keys stay in the saved variable unused, as with earlier carry-overs.

The learned professions can only be read once the client answers C_SkillInfo. While they cannot be read, a switch without a hand choice is on (today's behaviour), so nothing disappears during loading.

The Options panel and the Titan Panel menu show and change the switches of the current character, with a line saying so ("Profession switches of this character."). Settings export and import carry the current character's switches; an import sets them for the importing character.

Effect, as intended by the owner: a character without a profession does not see its material list, map spots, pins, sparkle or reports until switched on, even in All characters views.

The switch is narrow (owner's choice, 2026-12-14): it hides only those surfaces. The shared item knowledge stays complete whatever the switches say: item tooltips ("used in", recipe counts, chances), the crafting plan and Crafting view, the Unlearned recipes and Trainers lists, Crafting profit and the auction reagent set. So `Catalog.Rebuild` stops dropping profession modules for a switch (only the additional, non-profession modules keep their account-wide switch), `Catalog.Installed` means installed, and a new `Catalog.Shown(kind)` (installed and the module switch of this character on) is what the material list, the reports, the Profession statistics panel and the minimap module list use.

Collection is not affected (the collection-always-on rule). Today two recorders stop when a profession's `categories` entry is off, through `Catalog.Installed` and the catalogue built by `Catalog.Rebuild`: trainers and recipe vendors (NpcObserver.lua:168 and 455) and the full price records of the auction scan (AuctionScan.lua:297, which reaches the reagent set through `Catalog.Get`). With unlearned professions off by default this would lose data on most alts, so recording is separated from the switch: those recorders check whether the profession module is installed, never the switch. Tests cover both with the switch off.

### 4.4 Up to my level by default

A new level filter, default on, in the lists that carry a level:

- Unlearned recipes: "Up to my skill" (default) and "All skills". Hides recipes whose skill is above the character's current skill in that profession; professions not learned show all (their skill is 0 and the profession switch decides anyway).
- Journal Creatures and Rare creatures: "Up to my level" (default) and "All levels". Hides creatures whose lowest level seen is above the character's level.
- Quests: "Up to my level" (default) and "All levels". Hides quests whose level is above the character's level.
- A row whose level or skill is not known stays shown.
- The level is read live (UnitLevel, the profession skill), so the filter follows a level-up without a reload.

Not changed: Crafting profit, whose default "My recipes" already lists only learned recipes; Instances, for which the addon holds no level range of the instances; Equip Assistant, which already starts at the current level; the Journal Levels, Deaths, Reputation and Chests views, which are history.

### 4.5 My professions by default in the window filters

Added by the owner on 2026-12-14 (screenshot of the Trainers window). Every window profession filter starts on "My professions": Trainers (already has the choice, default today All professions), Unlearned recipes, Crafting profit, the Reports windows (Lifetime materials, Observed chances, Crafting and cooking, Profession actions) and the Profession statistics panel. Windows without the choice get it, between "All professions" and the single professions. The choice stays session-only. In the Reports "Gathered" views that show one profession at a time, the first learned gathering profession is preselected.

Bug found on the way (Fixed): with My professions the Trainers list showed the trainers of every profession whenever the character had no profession learned, because an empty skill list was taken for "not reported yet" (NpcSources.lua:668). My professions now tells the two apart with `Professions.Readable()`: skills not readable yet still show every profession; a character with no profession shows no rows and the hint "This character has no profession learned. Choose All professions."

### 4.6 Version, notes, tests

- Version 0.6.145 for the whole set (core and modules), with release notes in release-notes/ref-unreleased.md: each change under Changed, no Fixed entries unless a bug is found on the way.
- Lua tests for each part: the default of every character choice; the n/a texts; the per-character switches (learned on, unlearned off, old off carried over, learned later on, hand choice wins, on while skills cannot be read); recording with a switch off (trainers, vendors, auction scan); the accessor used by the readers; the level filter (above level hidden, unknown shown, All levels shows all).
- `python3 tools/check.py`, then the automatic local install.
- Live check by the owner on two characters with different professions.

## 5. Approaches considered for the profession switches

- A. Per character, set from the learned professions at each character's first initialization. Picked by the owner on 2026-12-14: each character sees its own professions, which is what "only learned professions" means on an account with alts.
- B. Account-wide, set once from whichever character logs in first. Cheap, but alts with other professions find theirs off.
- C. Switches stay all on; only the window profession filters start on "My professions". Least work, but the map, pins and sparkle keep showing every profession.

## 6. Left to the builder

- The exact accessor name and the shape of the per-character table, as long as every reader uses the accessor.
- The event used to run the first initialization when the skills become readable.
- Where the level filter sits in each window (beside the existing filters) and the wording of the empty-list hints, following the text and price style rules of AGENTS.md.

---

# Character Defaults Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every window opens on this character, its professions and its level, and unknown values read "n/a".

**Architecture:** A new core file `ProfessionSwitches.lua` holds the per-character profession switches (hand choice or follow the learned professions) behind one accessor; the catalogue stops filtering by switch and a new `Catalog.Shown` gates only the display surfaces. The window defaults, the n/a texts and the level filters are local changes in each view.

**Tech Stack:** Lua 5.1 (WoW Forever 1.60.1, interface 16001), LuaJIT test files in `tests/`, `python3 tools/check.py`.

**Spec:** sections 1 to 6 above (plans/plan-character-defaults.md).

## Global Constraints

- Version 0.6.145 for the core and every module (core manifest, generator VERSION, generated manifests, Discovery manifest), synchronized before checks and install.
- No em dashes, no emoji. Informational text small and gold, data white; "n/a" through `ns.ListWindow.Unknown()` (gray) in lists (AGENTS.md text style).
- Collection is never affected by a switch: recording checks `Catalog.Installed`, never `Catalog.Shown`.
- Settings guard pattern: a key gets its default only when missing or invalid; old keys stay in the saved variable unused.
- Commit messages and the PR carry no AI attribution. Work on branch `feature/character-defaults`, one PR.
- Tests that compare styled text use `tests/style_stub.lua`. Every new Lua test file is added to the list in `tools/check.py`.

## Review Focus

1. Professions not readable yet at login (C_SkillInfo answers nothing): every switch without a hand choice reads on, nothing disappears; once readable, the learned set applies without a reload.
2. A character with no profession at all: all profession surfaces off, and the Options and Titan menus still list every profession so they can be switched on.
3. The filters combined: This character plus Up to my level plus a type filter giving zero rows shows the hint naming the level filter, not an empty table.
4. Settings import from an older export without the per-character switches: the importing character keeps its own switches.
5. An "All characters" report still hides a profession switched off for the current character (owner's intent) while tooltips for its items stay complete.

---

### Task 1: Per-character profession switches

**Files:**
- Create: `TitanGatheredForever/ProfessionSwitches.lua` (add to `TitanGatheredForever/TitanGatheredForever.toc` after `Professions.lua`)
- Modify: `TitanGatheredForever/Professions.lua` (add `Readable`), `TitanGatheredForever/Settings.lua` (Initialize creates `saved.characterSettings`), `TitanGatheredForever/Core.lua:207` (call `Init` after Settings.Initialize)
- Test: `tests/profession_switches.lua` (new, add to `tools/check.py`)

**Interfaces:**
- Produces:
  - `ns.Professions.Readable() -> boolean`: true when `C_SkillInfo.GetSkillLineInfoByID` returns a table for at least one of the twelve skill lines.
  - `ns.ProfessionSwitches.ASPECTS = { 'module', 'spots', 'pins', 'sparkle' }`
  - `ns.ProfessionSwitches.Init(saved, characterID, settings)`: creates `saved.characterSettings[characterID] = { professions = { module = {}, spots = {}, pins = {}, sparkle = {} } }` when missing; once per character (flag `carried = true` on that record) copies every old account-wide off as a hand choice `false`: module from `settings.categories[kind]`, spots from `settings.mapMining|mapHerbs|mapSkinning|mapFishing` for those four kinds and `settings.mapProfessions[kind]` for the rest, pins from `settings.mapNpcProfessions[kind]`, sparkle from `settings['sparkle' .. kind]`.
  - `ns.ProfessionSwitches.On(aspect, kind) -> boolean`: the hand choice when it is a boolean; else, when `ns.Professions.Readable()` is false, true; else whether `kind` is in `ns.Professions.Rows()`.
  - `ns.ProfessionSwitches.Set(aspect, kind, value)` (value true, false or nil to follow the learned professions).
  - `ns.ProfessionSwitches.Hand() -> table` and `ns.ProfessionSwitches.ApplyHand(table)` for settings export and import (the `professions` table of the current character).
  - Kinds are the module ids: Alchemy, Blacksmithing, Cooking, Enchanting, Engineering, FirstAid, Fishing, Herbs, Leatherworking, Mining, Skinning, Tailoring.

- [ ] **Step 1: Write the failing tests** in `tests/profession_switches.lua` with a stub `C_SkillInfo` (learned Mining 120 and Herbs 80, info tables with rank 0 for the others):
  - `learned professions are on, others off`: `On('module','Mining') == true`, `On('spots','Herbs') == true`, `On('module','Tailoring') == false`, `On('pins','Alchemy') == false`.
  - `unreadable skills keep everything on`: stub returns nil for every line; `On('module','Tailoring') == true`.
  - `hand choice wins`: `Set('module','Mining',false)` then `On('module','Mining') == false`; `Set('pins','Alchemy',true)` then `On('pins','Alchemy') == true`; `Set('module','Mining',nil)` then `On('module','Mining') == true`.
  - `old account-wide off carries over once`: settings `{ categories = { Alchemy = false }, mapHerbs = false, mapNpcProfessions = { Tailoring = false } }`; after `Init`, `On('module','Alchemy') == false` even after Alchemy becomes learned in the stub, `On('spots','Herbs') == false`, `On('pins','Tailoring') == false`; a second `Init` after `Set('module','Alchemy',nil)` leaves it nil (no second carry-over).
  - `learned later turns on`: Tailoring not learned, `On('module','Tailoring') == false`; stub learns it; `On('module','Tailoring') == true` with no other call.
  - `per character`: two character IDs, a hand choice on one is not seen on the other.
  - `export and import of the hand choices`: `Hand()` returns the current character's table; `ApplyHand({ module = { Mining = false } })` sets it; `ApplyHand(nil)` leaves the switches unchanged.

- [ ] **Step 2: Run** `luajit tests/profession_switches.lua`. Expected: FAIL (module ProfessionSwitches missing).

- [ ] **Step 3: Implement** `Professions.Readable`, `ProfessionSwitches.lua`, the `characterSettings` guard in `Settings.Initialize` (`if type(saved.characterSettings) ~= 'table' then saved.characterSettings = {} end`) and the `Init` call in Core.lua right after `ns.Settings.Initialize`.

- [ ] **Step 4: Run** `luajit tests/profession_switches.lua` and `python3 tools/check.py`. Expected: PASS, all suites.

- [ ] **Step 5: Commit** `Add per-character profession switches`.

### Task 2: Narrow switch: catalogue complete, display surfaces per character

**Files:**
- Modify: `TitanGatheredForever/Catalog.lua:33-40, 96-119` (Rebuild, Installed, Hidden, new Shown), `Crafting.lua:58`, `Sources.lua:36-48`, `NpcSources.lua:211-224` (Npc.Visible), `HerbSparkle.lua:198-205`, `Reports.lua:24`, `Yields.lua:22`, `ProfessionStats.lua:208`, `MinimapButton.lua:46-47`, the material list (Titan.lua list and `MaterialsView.lua` item rows), `OptionsPanel.lua:52-101, 333-335`, `Titan.lua:164-191, 262-285, 376-409`, `Settings.lua:187-258` (Export and Import)
- Test: `tests/profession_switches.lua` (extend), existing `tests/catalog_book.lua`, `tests/options_panel.lua`, `tests/reports.lua`, `tests/npc_observer.lua`, `tests/auction_scan.lua`, `tests/herb_sparkle.lua`, `tests/map.lua`

**Interfaces:**
- Consumes: `ns.ProfessionSwitches.On/Set/Hand/ApplyHand` (Task 1).
- Produces:
  - `Catalog.Rebuild(settings)` includes every installed profession module whatever its switch; an additional (non-profession) module is still left out when `settings.categories[id] == false`.
  - `Catalog.Installed(kind) -> boolean`: module registered (and, for an additional module, its account-wide switch not off). No profession switch.
  - `Catalog.Shown(kind) -> boolean`: `Installed(kind)` and, for a profession kind, `ProfessionSwitches.On('module', kind)`.
  - `Catalog.Hidden(kind)`: a profession kind that is not `Shown` (used by reports and yields display).
  - Item records gain `modules = { [moduleID] = true }` (every module that lists the item), so the material list can show an item when any of its modules is `Shown`.

Which surface uses which check (spec 4.3, narrow):

| Surface | Check |
|---|---|
| Material list (Titan list, My materials), reports (Reports.lua, Yields display), Profession statistics, minimap module list state | `Catalog.Shown` |
| Gathering spots (Sources.Enabled) | `Catalog.Installed` and `On('spots', kind)` (Rare and PvP unchanged) |
| Trainer and vendor pins (Npc.Visible) | `On('pins', kind)` replaces `mapNpcProfessions` |
| Sparkle (Sparkle.Marks) | `On('sparkle', kind)` replaces `settings['sparkle' .. kind]`; the `trained` check stays |
| Tooltips, Crafting.Plan, Crafting view, Unlearned recipes, Trainers list, Crafting profit, auction reagent set, NpcObserver recording, Discovery baseline | `Catalog.Installed` / complete catalogue (Crafting.lua:58 drops its `categories` check) |

- [ ] **Step 1: Write the failing tests:**
  - `catalogue stays complete when a profession is off`: register Alchemy and Herbs modules, `Set('module','Alchemy',false)`, `Rebuild`; `ns.Items[herbID].recipeCounts.Alchemy` still set; `Catalog.Installed('Alchemy') == true`; `Catalog.Shown('Alchemy') == false`.
  - `additional module keeps its account switch`: `settings.categories.Rare = false`; Rare items absent after Rebuild.
  - `recording ignores the switch`: in `tests/npc_observer.lua`, a trainer of a profession whose module switch is off is still recorded; in `tests/auction_scan.lua`, an Alchemy reagent still gets the full price record with Alchemy off.
  - `reports hide a profession not shown`: in `tests/reports.lua`, rows of a kind with `Shown == false` are left out, in both This character and All characters.
  - `spots, pins and sparkle follow the character`: `Sources.Enabled('Mining')` false after `Set('spots','Mining',false)`; `Npc.Visible` false for a Tailoring trainer when Tailoring is not learned; `Sparkle.Marks('Herbs')` false after `Set('sparkle','Herbs',false)`.
  - `options switch writes the character`: in `tests/options_panel.lua`, toggling the Alchemy module row calls through to `ProfessionSwitches.Set('module','Alchemy',false)` and leaves `settings.categories.Alchemy` untouched; the Professions page shows the note "Profession switches of this character."; with no profession learned, every installed profession is still listed (unchecked) and can be switched on
  - `settings export carries the hand choices`: Export then Import on another character applies them through `ApplyHand`; an import text without them leaves the importing character's switches unchanged.

- [ ] **Step 2: Run** the touched test files with `luajit`. Expected: the new cases FAIL.

- [ ] **Step 3: Implement** the Catalog changes, then switch each surface in the table to its check; the Options panel and Titan menu read `On` and write `Set` for the four aspects (the label still shows the skill of a learned profession); Export adds `professionSwitches = ProfessionSwitches.Hand()` to the exported copy, Import passes it to `ApplyHand` and keeps it out of `settings`.

- [ ] **Step 4: Run** `python3 tools/check.py`. Expected: PASS.

- [ ] **Step 5: Commit** `Show only this character's professions; keep the catalogue complete`.

### Task 3: This character by default

**Files:**
- Modify: `TitanGatheredForever/ListWindow.lua:31-45` (order), `JournalView.lua:306`, `KillsView.lua:274`, `TitanGatheredForever_Quests/QuestsView.lua:471`, `TitanGatheredForever_Instances/InstancesView.lua:142-173`, `EconomyView.lua:58-105, 173`, `ProfessionStats.lua:245` (order only)
- Test: `tests/navigation.lua` or the view tests: `tests/kills_quests.lua`, `tests/instances_view.lua`, `tests/economy.lua`

**Interfaces:**
- Produces: `ListWindow.Characters(...)` returns This character first, then All characters, then the other characters by name (This character absent when `ns.characterID` is nil).

- [ ] **Step 1: Write the failing tests:** each view's initial character value equals `ns.characterID` (Journal `View.character`, `ns.KillsView.character`, Quests, Instances, Economy `window.character`); `ListWindow.Characters` first choice label is 'This character'; Economy falls back to `ns.characterID` for an invalid choice; with `ns.characterID == nil` each falls back to All characters (false).
- [ ] **Step 2: Run** the test files. Expected: FAIL.
- [ ] **Step 3: Implement** the defaults (`ns.characterID or false`) and the order.
- [ ] **Step 4: Run** `python3 tools/check.py`. Expected: PASS.
- [ ] **Step 5: Commit** `Open every character choice on This character`.

### Task 4: n/a for unknown values

**Files:**
- Modify: `VendorReady.lua:166`, `CraftingView.lua:83, 179`, `NpcSources.lua:528, 562`, `Reports.lua:16`, `TrainerBrowser.lua:38`, `RankHint.lua:58`, `TitanGatheredForever_AuctionItems/Sales.lua:360-361`, `TitanGatheredForever_Instances/InstancePins.lua:106`, `TitanGatheredForever_Discovery/Core/View.lua:160`
- Test: the matching test files (`tests/crafting_view.lua`, `tests/npc_sources.lua`, `tests/reports.lua`, `tests/rank_hint.lua`, `tests/sales.lua`, `tests/instance_pins.lua`, `tests/discovery_view.lua`), updating any assertion on the old text.

Exact texts: "price n/a", "Count n/a", "Some counts are n/a: open your bags and the bank once.", "Learned status n/a: open the profession window once (...)" (rest of the sentence unchanged), " (n/a)" for the instance type, and "n/a" for every lone "?". Not changed: Transport.lua:379, Discovery/Core/Commands.lua:147 and 226, Export.lua, internal keys.

- [ ] **Step 1: Write the failing tests:** one assertion per listed place on its new text, in the matching test file.
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement** the texts.
- [ ] **Step 4: Run** `python3 tools/check.py`. Expected: PASS.
- [ ] **Step 5: Commit** `Show n/a for unknown values`.

### Task 5: Up to my level by default

**Files:**
- Modify: `TitanGatheredForever/RecipeBrowser.lua:160-175` (filter next to "All unlearned / Vendor only"), `NpcSources.lua` (the unlearned rows builder, around 780-852), `KillsView.lua:270-320`, `TitanGatheredForever_Quests/QuestsView.lua:465-490`
- Test: `tests/recipe_browser.lua`, `tests/kills_quests.lua`

**Interfaces:**
- Produces: a session-only `levelFilter` per window, values `'mine'` (default) and `'all'`; labels "Up to my skill" / "All skills" in Unlearned recipes, "Up to my level" / "All levels" in Creatures, Rare creatures and Quests.

Rules: a recipe is hidden when its skill is above the character's current skill in a learned profession (a profession not learned shows all its recipes); a creature is hidden when its `minLevel` is above `UnitLevel('player')`; a quest when its level is above it. A row with no level or skill, or no readable level, stays shown. The level is read each time the list is built. When the level filter alone empties the list, the empty text names it: "No rows up to level N. Choose All levels." (or "up to your skill" / "All skills").

- [ ] **Step 1: Write the failing tests:** level 20 character: creature minLevel 22 hidden, 20 shown, nil shown; 'all' shows all three; quest level 25 hidden, unknown shown; Mining skill 120: Mining recipe 125 hidden, 120 shown, Tailoring recipe 50 shown (Tailoring not learned); empty-list hint text exact.
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement** the filters and their dropdowns beside the existing filters.
- [ ] **Step 4: Run** `python3 tools/check.py`. Expected: PASS.
- [ ] **Step 5: Commit** `Filter lists up to the character's level by default`.

### Task 6: My professions by default, and its Trainers bug

**Files:**
- Modify: `NpcSources.lua:661-674` (Npc.Trainers 'mine'), `TrainerBrowser.lua:174-180` (default `Browser.kind = 'mine'`), `RecipeBrowser.lua:169-173` and its rows builder in `NpcSources.lua`, `ProfitBrowser.lua:245-251` and `Profit.lua` rows, `Reports.lua:523-538`, `ProfessionStats.lua:244-253, 658, 704-710`
- Test: `tests/npc_sources.lua`, `tests/recipe_browser.lua`, `tests/profit_browser.lua`, `tests/reports.lua`, `tests/profession_button.lua` or the ProfessionStats test that exists

**Interfaces:**
- Consumes: `ns.Professions.Readable()` (Task 1), `ns.NpcSources.Skills()`.
- Produces: one helper `ns.Professions.Mine() -> table|nil`: the set `{ [kind] = true }` of learned kinds when readable (empty table when none learned), nil when not readable. Every 'mine' filter uses it: nil shows all professions, an empty set shows no rows.

- [ ] **Step 1: Write the failing tests:** `Npc.Trainers('all','mine')` with readable skills and nothing learned returns no rows (before: every trainer); with Mining learned only Mining trainers; with unreadable skills every trainer. Each window's initial profession filter is 'mine' (Trainers `Browser.kind`, Unlearned recipes, Crafting profit, each Reports window `w.filter`, ProfessionStats `panel.kind`); the Unlearned recipes, Crafting profit, Reports and Profession statistics lists offer "My professions" second; a Reports Gathered view preselects the first learned gathering profession; the empty hint text is exact.
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement** `Professions.Mine`, the 'mine' value in each filter and the defaults.
- [ ] **Step 4: Run** `python3 tools/check.py`. Expected: PASS.
- [ ] **Step 5: Commit** `Open the profession filters on My professions`.

### Task 7: Version, notes, install

**Files:**
- Modify: `TitanGatheredForever/TitanGatheredForever.toc`, `tools/generate_catalog.py` (VERSION), generated manifests (`python3 tools/generate_catalog.py`), `TitanGatheredForever_Discovery/TitanGatheredForever_Discovery.toc`, `release-notes/ref-unreleased.md`, `README.md` (settings and filters sections), `ref-wow-forever-progress.md`

- [ ] **Step 1:** Bump to 0.6.145 everywhere; regenerate; `python3 tools/generate_catalog.py --check`. Expected: no stale outputs.
- [ ] **Step 2:** Notes under Changed: This character by default, n/a, per-character profession switches (with the carry-over and the narrow effect), the level filters; recording separated from the switch under Fixed only if a test showed lost recording before (it did: trainers, vendors and auction detail stopped with a switch off), named in the intro with the count.
- [ ] **Step 3:** `python3 tools/check.py`, then `python3 tools/install.py --addons-dir '/Applications/World of Warcraft/_forever_/Interface/AddOns'` preview and `--apply`, then the Discovery set with `--standalone-only --apply`; verify installed files equal the source. New file ProfessionSwitches.lua: the owner restarts WoW fully.
- [ ] **Step 4: Commit** `Version 0.6.145`, push, open the PR (behavior, modules, validation, live checks left: two characters with different professions).

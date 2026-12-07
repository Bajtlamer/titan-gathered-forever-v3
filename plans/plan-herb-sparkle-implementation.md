# Herb Sparkle Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A gold sparkle on the herb the client soft-targets, plus the client's object icon and label kept on, so herbs are visible on the main screen in dark zones.

**Architecture:** One new core file, `TitanGatheredForever/HerbSparkle.lua`, with its own event frame. Task 1 records how the 1.60.1 soft-target label behaves (live check, installed and run in game); Tasks 2 to 4 build on what it finds. The sparkle anchors to the soft-target label frame when the client gives one; without it the feature only keeps the client settings on.

**Tech Stack:** WoW Forever 1.60.1 Lua (interface 16001), LuaJIT tests in `tests/`, Python tooling (`tools/check.py`, `tools/install.py`).

**Spec:** `plans/plan-herb-sparkle.md`

## Global Constraints

- Branch `feature/herb-sparkle`, PR #44. Never commit on main. Commit messages and the PR carry no AI attribution.
- Every deployed update bumps the patch version: Task 1 ships 0.6.100, Task 4 ships 0.6.101. Synchronize `VERSION` in `tools/generate_catalog.py`, `TitanGatheredForever/TitanGatheredForever.toc`, `TitanGatheredForever_Discovery/TitanGatheredForever_Discovery.toc`, then run `python3 tools/generate_catalog.py` for the profession manifests.
- The core must run without the Herbalism module: every herb path checks `ns.Catalog.modules.Herbs`. Other modules guard with `if ns.HerbSparkle then`.
- A new file loads only after a full client restart; `/reload` before it must not break the core.
- Client settings are never changed while `InCombatLockdown()` is true, and the player's original values are restored when the feature is off.
- Text style: labels `Style.Label`, values `Style.Value`, no plain-text prices, no em dashes, no emoji.
- Install after `python3 tools/check.py` passes: preview `python3 tools/install.py --addons-dir '/Applications/World of Warcraft/_forever_/Interface/AddOns'`, then the same with `--apply`, then verify installed files match.
- The owner never pastes in-game output: results are read from `/Applications/World of Warcraft/_forever_/WTF/Account/MEDYN/SavedVariables/TitanGatheredForever.lua`.

## Review Focus

- Soft target switches from a herb to a mailbox or player corpse: the sparkle must hide at once, not stay on the old plate.
- The label frame is recycled for another unit (`NAME_PLATE_UNIT_REMOVED` then added for a different unit): no sparkle left attached to a reused frame.
- Toggle switched off during combat: the restore is deferred to `PLAYER_REGEN_ENABLED`, not dropped.
- A `nil` or secret name from `UnitName('softinteract')`: no sparkle, no error (use `ns.IsPublic`).
- Saved originals survive a `/reload` while on, so turning off later restores the player's values, not the addon's.

---

### Task 1: Live check recorder (ships 0.6.100)

Records what the client does when the soft target changes, so Tasks 3 and 4 are built on facts.

**Files:**
- Create: `TitanGatheredForever/HerbSparkle.lua`
- Modify: `TitanGatheredForever/TitanGatheredForever.toc` (add `HerbSparkle.lua` after `GatherTooltip.lua`)
- Modify: `TitanGatheredForever/Core.lua:302` (after the GatherTooltip line: `if ns.HerbSparkle then ns.HerbSparkle.Initialize() end`)
- Modify: `TitanGatheredForever/Core.lua:384-460` (slash command `sparkle`)
- Test: `tests/herb_sparkle.lua`, registered in `tools/check.py` next to `tests/gather_tooltip.lua`

**Interfaces:**
- Produces: `ns.HerbSparkle` table; `HerbSparkle.Record(event: string)` appends to `ns.db.herbSparkleLog` (max 10 entries, oldest dropped, consecutive duplicates skipped like `GatherTooltip` log); `HerbSparkle.Initialize()` creates the event frame; `HerbSparkle.Report()` prints a summary.
- Log entry fields: `at` (time()), `event`, `name` (`'secret'` when not public, `nil` when no target), `herb` (boolean, `GatherTooltip.Names()[name]` with kind `'Herbs'`), `plate` (boolean: `C_NamePlate.GetNamePlateForUnit('softinteract')` returned a frame), `plateTop` / `plateWidth` (numbers when a plate exists), `cvars` (table of the current values of `SoftTargetInteract`, `SoftTargetIconGameObject`, `SoftTargetIconInteract`, `SoftTargetNameplateInteract`, `SoftTargetInteractRange`, `SoftTargetInteractArc`; `nil` per name when `GetCVar` returns nil).

- [ ] **Step 1: Write the failing tests** in `tests/herb_sparkle.lua` (pattern of `tests/gather_tooltip.lua`: stub `ns`, `GatherSeed` with Briarthorn/Herbs and Copper Vein/Mining, stub `UnitName`, `C_NamePlate`, `GetCVar`):
  - `a herb target is logged with its plate`: UnitName returns `'Briarthorn'`, plate stub returns a frame; `Record('PLAYER_SOFT_INTERACT_CHANGED')`; assert `#ns.db.herbSparkleLog == 1`, entry `.herb == true`, `.plate == true`, `.cvars.SoftTargetInteract == '3'`.
  - `ore and unknown objects are not herbs`: `'Copper Vein'` and `'Mailbox'` give `.herb == false`.
  - `no plate API gives plate false`: `C_NamePlate = nil` gives `.plate == false`, no error.
  - `secret names are logged as secret`: `ns.IsPublic` false gives `.name == 'secret'`, `.herb == false`.
  - `the log keeps ten and skips repeats`: 12 different names leave 10 entries; the same name twice in a row adds one.
- [ ] **Step 2:** Run `luajit tests/herb_sparkle.lua`. Expected: FAIL, `HerbSparkle.lua` missing.
- [ ] **Step 3:** Implement `Record`, `Initialize` (frame registers `PLAYER_SOFT_INTERACT_CHANGED`, `NAME_PLATE_UNIT_ADDED`, `NAME_PLATE_UNIT_REMOVED`; each handler calls `Record(event)`; `pcall` around `RegisterEvent` because an unknown event name errors) and `Report` (prints the last entry: name, herb, plate, and the six setting values, styled). Slash: `/tgf sparkle` calls `ns.HerbSparkle.Report()`, guarded.
- [ ] **Step 4:** Run `luajit tests/herb_sparkle.lua` and `python3 tools/check.py`. Expected: PASS.
- [ ] **Step 5:** Bump to 0.6.100 (Global Constraints), add a line under "Unreleased" in `release-notes/ref-unreleased.md`, run `python3 tools/check.py`, commit `Record the soft-target label for the herb sparkle check`, push.
- [ ] **Step 6:** Install (Global Constraints). Tell the owner: fully restart WoW (new file), then walk up to two or three herbs, one mailbox or chest, and a mining vein, then `/reload` or log out so SavedVariables are written.
- [ ] **Step 7:** Read `herbSparkleLog` from SavedVariables and record the findings in `plans/plan-herb-sparkle.md` under a "Live check" heading: plate yes/no for herbs, which events fired, setting values. **Decision gate:** if `plate` was true for herbs, continue with Tasks 2 to 4 as written. If false, report to the owner and drop Task 3 (sparkle) before going on: the feature becomes settings only.

### Task 2: Herb detection and client settings

**Files:**
- Modify: `TitanGatheredForever/HerbSparkle.lua`
- Modify: `TitanGatheredForever/Settings.lua` (defaults)
- Test: `tests/herb_sparkle.lua`

**Interfaces:**
- Consumes: `GatherTooltip.Names()` -> `{ [nodeName] = { skill, kind } }`.
- Produces: `HerbSparkle.IsHerb(name) -> boolean` (false when the Herbs module is not registered, name not public, or kind not `'Herbs'`); `HerbSparkle.Enabled() -> boolean` (`ns.settings.herbSparkle ~= false` and the Herbs module registered); `HerbSparkle.ApplySettings()`; `HerbSparkle.RestoreSettings()`.
- Settings: `ns.settings.herbSparkle` (boolean, default `true`); `ns.settings.herbSparkleSaved` (table name -> original string value, kept only while the addon has changed something).
- Wanted values (live check section of the spec): `SoftTargetInteract = '3'`, `SoftTargetInteractRange = '15'`, `SoftTargetInteractArc = '2'`, `SoftTargetNameplateInteract = '1'`, `SoftTargetIconInteract = '1'`, `SoftTargetIconGameObject = '1'`, `SoftTargetLowPriorityIcons = '1'`.
- When NodeIcons is loaded (`C_AddOns.IsAddOnLoaded('NodeIcons')`, or the global `IsAddOnLoaded`), `ApplySettings` changes nothing. `CVAR_UPDATE` for a managed name re-applies while enabled. `Initialize` restores saved originals when the feature is not enabled (for example the Herbalism module was removed).

- [ ] **Step 1: Write the failing tests:**
  - `IsHerb is false without the Herbs module` and `true for Briarthorn with it`.
  - `apply saves originals once and sets wanted values`: `GetCVar` stub `SoftTargetIconGameObject='0'`; after `ApplySettings()`, `SetCVar` was called with `'1'`, `herbSparkleSaved.SoftTargetIconGameObject == '0'`; a second `ApplySettings()` does not overwrite the saved `'0'`.
  - `a value already wanted is not saved or set`: `SoftTargetInteract='3'` gives no `SetCVar` call and no saved entry.
  - `restore puts originals back and clears the saved table`.
  - `in combat apply and restore wait for PLAYER_REGEN_ENABLED`: `InCombatLockdown` true gives no `SetCVar`; firing the regen handler applies.
  - `NodeIcons loaded: no setting is touched`.
  - `a changed setting is put back on CVAR_UPDATE`.
  - `initialize restores leftovers when the feature is not enabled`.
- [ ] **Step 2:** Run `luajit tests/herb_sparkle.lua`. Expected: new tests FAIL.
- [ ] **Step 3:** Implement. `Initialize` calls `ApplySettings()` when `Enabled()`; register `PLAYER_REGEN_ENABLED` for the deferred call. Add the `herbSparkle` default to `Settings.Initialize`.
- [ ] **Step 4:** Run the test file and `python3 tools/check.py`. Expected: PASS.
- [ ] **Step 5:** Commit `Keep the client herb label on while the herb sparkle is on`.

### Task 3: The sparkle (skip if the decision gate said no plate)

**Files:**
- Modify: `TitanGatheredForever/HerbSparkle.lua`
- Test: `tests/herb_sparkle.lua`

**Interfaces:**
- Consumes: `IsHerb`, `Enabled` from Task 2.
- Produces: `HerbSparkle.Update()` shows or hides the sparkle for the current soft target; `HerbSparkle.frame` (the one reusable sparkle frame, parented to `UIParent`, re-anchored to the plate).

- [ ] **Step 1: Write the failing tests:**
  - `a herb with a plate shows the sparkle anchored to it`: after `Update()`, `frame:IsShown()` and its anchor target is the plate stub.
  - `switching to a mailbox hides it` and `NAME_PLATE_UNIT_REMOVED for softinteract hides it`.
  - `disabled or no Herbs module never shows it`.
- [ ] **Step 2:** Run. Expected: FAIL.
- [ ] **Step 3:** Implement. One frame, created lazily: a glow texture `Interface\Buttons\UI-ActionButton-Border` (blend `ADD`, gold vertex color 1, 0.82, 0.2) and four star textures `Interface\Cooldown\star4` (blend `ADD`), anchored to `plate.UnitFrame.SoftTargetFrame.Icon` when it is shown, else to the plate, with a downward offset placing it under the icon, near the plant. Animation group: glow alpha pulse 0.4 to 1 over 1.2 s, looping; stars drift upward 12 px with fade, staggered 0.3 s. Event handlers from Task 1 call `Update()` after `Record()`. Size and offsets are the builder's call, then tuned live.
- [ ] **Step 4:** Run the test file and `python3 tools/check.py`. Expected: PASS.
- [ ] **Step 5:** Commit `Sparkle on the soft-targeted herb`.

### Task 4: Option, documentation, release to the game (ships 0.6.101)

**Files:**
- Modify: `TitanGatheredForever/OptionsPanel.lua:301-305` (page `gathering`)
- Modify: `README.md`, `release-notes/ref-unreleased.md`, `ref-wow-forever-progress.md`
- Test: `tests/options_panel.lua`, `tests/herb_sparkle.lua`

**Interfaces:**
- Consumes: `ApplySettings`, `RestoreSettings`, `Update`.

- [ ] **Step 1: Write the failing tests:** options panel `gathering` page has a check labelled `Herb sparkle: mark the herb in front of you, in the dark too`; setting it false calls `RestoreSettings` and hides the frame; true calls `ApplySettings`. In `tests/herb_sparkle.lua`: `turning off restores and hides`.
- [ ] **Step 2:** Run. Expected: FAIL.
- [ ] **Step 3:** Add the row with `onUnlessOff('...', 'herbSparkle', function() if ns.HerbSparkle then ns.HerbSparkle.Toggle() end end)`; implement `HerbSparkle.Toggle()` (on: apply + update; off: restore + hide). Add a note row under it (small gold): `Marks one herb at a time: the one the game would gather if you pressed the interact key.`
- [ ] **Step 4:** Run `python3 tools/check.py`. Expected: PASS.
- [ ] **Step 5:** README feature line, release notes (Added), progress entry with the live check result; bump to 0.6.101; `python3 tools/check.py`; commit `Add the herb sparkle option`; push; mark PR #44 ready.
- [ ] **Step 6:** Install, verify the installed files, tell the owner `/reload` is enough (no new file since 0.6.100) and what to look for: gold sparkle under the herb in front of them, none on a mailbox, none after switching the option off.
- [ ] **Step 7:** After the owner's look in game, read SavedVariables again if anything went wrong, tune offsets, and record the live result in `ref-wow-forever-progress.md`.

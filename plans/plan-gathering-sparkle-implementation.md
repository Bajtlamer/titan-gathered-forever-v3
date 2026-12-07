# Gathering Sparkle Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Extend the herb sparkle to ore veins now and to skinnable corpses after a live check, only for professions the character has.

**Architecture:** `TitanGatheredForever/HerbSparkle.lua` gains `Sparkle.Kind(name) -> 'Herbs'|'Mining'|nil` and a per-kind icon table; `Update()` shows the sparkle when the soft target's kind is switched on and trained. A corpse recorder collects the skinning evidence.

**Tech Stack:** WoW Forever 1.60.1 Lua, LuaJIT tests, `tools/check.py`, `tools/install.py`.

**Spec:** `plans/plan-herb-sparkle.md` (section "Extension: gathering sparkle")

## Global Constraints

- Branch `feature/herb-sparkle`, PR #44 (renamed "Gathering sparkle"). No AI attribution in commits or the PR.
- Patch version per deployed update: Task 1 ships 0.6.107, Task 2 ships 0.6.108; synchronize as for 0.6.100.
- Guard every module: a type works only with its catalogue module registered.
- Install after `python3 tools/check.py` passes, verify installed files; Discovery with `--standalone-only`.

## Review Focus

- A character with Herbalism only targets a Copper Vein: no sparkle, the game icon stays.
- Professions unreadable (`Skills()` nil): every switched-on type still marks.
- A per-type switch off while its sparkle shows: hides at once and the game icon comes back.
- The master switch off: settings restored as before, per-type switches untouched.
- A living creature as soft target: no sparkle and no corpse log entry.

---

### Task 1: Ore, per-type switches, corpse recorder (ships 0.6.107)

**Files:** Modify `TitanGatheredForever/HerbSparkle.lua`, `TitanGatheredForever/Settings.lua`, `TitanGatheredForever/OptionsPanel.lua`; Test `tests/herb_sparkle.lua`, `tests/options_panel.lua`.

**Interfaces:**
- Produces: `Sparkle.KINDS = { 'Herbs', 'Mining', 'Skinning' }`; `Sparkle.Kind(name) -> string|nil` (seed kind of a public name, nil otherwise); `Sparkle.Marks(kind) -> boolean` (module registered, `ns.settings['sparkle' .. kind] ~= false`, trained or skills unreadable); `Sparkle.Enabled()` = master on and any of the three modules registered; `Sparkle.IsHerb(name)` kept; `Sparkle.RecordCorpse()` writes `ns.db.herbSparkleCorpse` (last 5).
- Icon table: `Herbs = { 'Cursor_GatherHerbs_64', 'Interface\\Icons\\INV_Misc_Flower_02' }`, `Mining = { 'Cursor_Mine_64', 'Interface\\Icons\\INV_Ore_Copper_01' }`, `Skinning = { 'Cursor_Skin_64', 'Interface\\Icons\\INV_Misc_Pelt_Wolf_01' }`.

- [ ] Tests: `a Copper Vein sparkles with the mining icon for a miner`; `no Mining skill, no sparkle on ore`; `unreadable skills mark every switched-on type`; `a type switched off hides its sparkle`; `no Mining module, no ore sparkle`; `a dead creature soft target is logged with its tooltip lines and icon, a living one is not`; options: master label `Gathering sparkle: mark the herb, ore or corpse in front of you, in the dark too`, switches `Herbs`, `Ore`, `Skinnable corpses` writing `sparkleHerbs`, `sparkleMining`, `sparkleSkinning` and calling `Update`.
- [ ] Run, watch fail; implement; run `luajit tests/herb_sparkle.lua`, `luajit tests/options_panel.lua`, `python3 tools/check.py`: PASS.
- [ ] Docs (README, unreleased notes, progress), bump 0.6.107, commit, push, rename PR, install, verify.
- [ ] Owner: `/reload`, walk to an ore vein and loot then target a skinnable corpse, `/reload`; read `herbSparkleCorpse` and `herbSparkleIcon`.

### Task 2: Skinning detection (ships 0.6.108)

Built from the Task 1 evidence: `Sparkle.Kind` returns `'Skinning'` for a dead creature soft target the evidence shows as skinnable (tooltip line or game icon atlas). Tests pin the exact evidence values; same install and documentation steps.

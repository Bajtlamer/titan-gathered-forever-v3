# Buff Counter Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Count every buff the character casts on a player outside its group in the open world, and show the totals as a Buffs view of the Journal tab.

**Architecture:** A new core collector, TitanGatheredForever/Buffs.lua, follows the Chests.lua pattern: Core.lua hands it UNIT_SPELLCAST_SENT (target name, cast GUID, spell ID) and the UNIT_SPELLCAST_* results; a sent cast that qualifies waits under its cast GUID and is recorded only on SUCCEEDED. The Journal gets a Buffs mode reading Buffs.Rows.

**Tech Stack:** Lua 5.1 semantics (LuaJIT tests), Python 3.10+ tooling.

**Spec:** plans/plan-groups-module-design.md (Phase 1). Evidence: ref-wow-forever-progress.md, "Probe for the Groups module" (2026-12-20).

## Global Constraints

- Client 1.60.1, interface 16001. SENT args: unit, target name (any target, creatures included; nil without one), cast GUID, spell ID. The cast GUID pairs SENT with SUCCEEDED; FAILED and INTERRUPTED mark attempts.
- Scope (owner's decision): only casts on a player who is not in the character's group, outside instances, battlegrounds and arenas. Cities count. Casts on self, group members, NPCs and pets are not counted. A stranger buffed while the character is grouped counts.
- Attempts and completed casts stay distinct: failed casts are kept as their own number, never added to casts.
- Unknown stays unknown: a cast whose target cannot be confirmed as a player is not counted.
- Collection is always on; settings only hide display.
- Data in TitanGatheredForeverV3DB, key `buffs`, per realm and character, guarded, defaults only when missing.
- UI style: Style.Label for words, Style.Value for data, Style.Date for dates and times; small gold notes and footers.
- Every completed update bumps the patch version (core manifest, generator VERSION, generated manifests, Discovery manifest), then check, install with tools/install.py, verify. Feature branch and PR; no AI attribution in commits or PR text.

## Review Focus

- A buff cast with the target selected by mouseover or a click on a unit frame, where `target` is another unit: counted only if one of `target`, `mouseover` matches the name and is a player; otherwise not counted. Pinned in Task 1 test `'a cast whose target unit does not match the name is not counted'`.
- Cross-realm target names ("Stef-Sidors"): stored with the realm, and a same-realm player without a realm part keyed by name alone. Pinned in Task 1 test `'player keys keep the realm of cross-realm players'`.
- A SUCCEEDED for a cast GUID never sent (a self-cast, a /reload between SENT and SUCCEEDED): ignored, no error. Pinned in Task 1 test `'results without a pending cast are ignored'`.
- A rank of a listed buff that is missing from the ID list: counted through its spell name. Pinned in Task 1 test `'an unlisted rank counts by the spell name'`.
- The pending table cannot grow without bound when SUCCEEDED never comes: entries older than 10 seconds are dropped on the next SENT. Pinned in Task 1 test `'stale pending casts are dropped'`.

---

### Task 1: The Buffs collector

**Files:**
- Create: `TitanGatheredForever/Buffs.lua`
- Modify: `TitanGatheredForever/TitanGatheredForever.toc` (Buffs.lua right after Chests.lua), `TitanGatheredForever/Core.lua:579-600` (UNIT_SPELLCAST_SENT and UNIT_SPELLCAST_* branches), `tools/check.py` (add `[runtime, 'tests/buffs.lua']`)
- Test: `tests/buffs.lua`

**Interfaces:**
- Produces:
  - `ns.Buffs` with `Buffs.SPELLS` : `{ [spellID] = true }`, all ranks of: Power Word: Fortitude 1243 1244 1245 2791 10937 10938; Divine Spirit 14752 14818 14819 27841; Shadow Protection 976 10957 10958; Fear Ward 6346; Arcane Intellect 1459 1460 1461 10156 10157; Amplify Magic 1008 8455 10169 10170; Dampen Magic 604 8450 8451 10173 10174; Mark of the Wild 1126 5232 6756 5234 8907 9884 9885; Thorns 467 782 1075 8914 9756 9910; Blessing of Might 19740 19834 19835 19836 19837 19838 25291; Blessing of Wisdom 19742 19850 19852 19853 19854 25290; Blessing of Kings 20217; Blessing of Salvation 1038; Blessing of Light 19977 19978 19979; Blessing of Sanctuary 20911 20912 20913 20914; Unending Breath 5697. Only 1244 is confirmed live; the others are Classic IDs, which is why names back them up.
  - `Buffs.IsBuff(spellID) -> boolean` : listed ID, or its client spell name (C_Spell.GetSpellInfo, else GetSpellInfo) equals the name of a listed ID (names resolved lazily once and cached).
  - `Buffs.Sent(unit, target, castGUID, spellID)`, `Buffs.Cast(event, unit, castGUID, spellID)` : called by Core.lua inside pcall, as Chests is.
  - `Buffs.Rows(realm, character|nil) -> { { character, spellID, name, casts, players (distinct count), failed, topMap, lastAt, entry } }`.
  - Storage: `buffs[realm][character] = { spells = { [spellID] = { casts, failed, lastAt, players = { [key] = { n, lastAt } }, maps = { [mapID] = n } } }, days = { ['YYYY-MM-DD'] = n } }`; days keep the newest 60.
  - `Buffs.PlayerKey(name, realm) -> string` : `name` when realm is nil, empty or the character's own realm, else `name .. '-' .. realm`; a target name that already has `-Realm` is kept as is.

- [ ] **Step 1: Write the failing tests** in tests/buffs.lua (stub `UnitName`, `UnitIsPlayer`, `UnitInParty`, `UnitInRaid`, `IsInInstance`, `GetRealmName`, `C_Map.GetBestMapForUnit`, `C_Spell.GetSpellInfo`, `time`, `date`; load Buffs.lua into an ns with `IsPublic = function() return true end`, `db = {}`, `characterID = 'Player-A'`):
  - `'a buff on a stranger outside the group is counted once it succeeds'`: Sent('player', 'Redbull Coco', 'Cast-1', 1244) with target unit Redbull Coco, a player, not in party; no record yet; Cast('UNIT_SPELLCAST_SUCCEEDED', 'player', 'Cast-1', 1244); assert casts 1, players['Redbull Coco'].n 1, maps[1426] 1, days[today] 1.
  - `'a failed cast is an attempt, not a cast'`: FAILED → failed 1, casts nil.
  - `'casts on group members, self, creatures, and inside instances are not counted'`: four sub-cases (UnitInParty true; target = own name; UnitIsPlayer false; IsInInstance true with 'party', 'pvp', 'arena').
  - `'a cast whose target unit does not match the name is not counted'`: target unit is another player, mouseover is nil.
  - `'player keys keep the realm of cross-realm players'`: UnitName returns 'Stef', 'Sidors' → key 'Stef-Sidors'; own realm → 'Stef'.
  - `'results without a pending cast are ignored'`.
  - `'an unlisted rank counts by the spell name'`: spellID 99999 whose name equals the name of 1244.
  - `'non-buff spells are ignored'`: 591 (Smite) on a player.
  - `'stale pending casts are dropped'`: Sent at t, Sent another at t+11, SUCCEEDED for the first → not counted.
  - `'rows list each buff with distinct players and the zone used most'`.
- [ ] **Step 2: Run** `luajit tests/buffs.lua`. Expected: FAIL (Buffs.lua missing).
- [ ] **Step 3: Implement** Buffs.lua with the interfaces above; wire Core.lua: in the SENT branch call `ns.Buffs.Sent` next to Chests (same IsPublic guard); in the `^UNIT_SPELLCAST_` branch call `ns.Buffs.Cast` next to Chests. Add Buffs.lua to the .toc after Chests.lua and the test to tools/check.py.
- [ ] **Step 4: Run** `luajit tests/buffs.lua` then `python3 tools/check.py`. Expected: all pass.
- [ ] **Step 5: Commit** `git commit -m "Count buffs cast on players outside the group"`.

### Task 2: Buffs view in the Journal

**Files:**
- Modify: `TitanGatheredForever/JournalView.lua` (a `buffs` entry in journalModes, appended after Chests in the modes list; Journal header comment)
- Test: `tests/kills_quests.lua` (the Journal window tests already open the real window; add one test there)

**Interfaces:**
- Consumes: `ns.Buffs.Rows(realm, character)`.
- Produces: Journal mode `{ value = 'buffs', label = 'Buffs' }`, sortKey `journalBuffs`, default sort Casts descending; columns Spell, Casts, Players, Failed, Zone (most casts), Last cast (Style.Date); tooltip: the ten players buffed most with count and last date, then zones with counts; footer: total casts and distinct players of the shown rows; empty text `'No buff cast on another player yet. Buff a player outside your group in the open world and it appears here.'`; note: `'Buffs you cast on players outside your group, in the open world (cities included), since version 0.6.154. Failed casts are counted apart.'`; search over spell name and player names.

- [ ] **Step 1: Write the failing test** `'the Buffs view lists buffs with players, failed casts and the last cast'` in tests/kills_quests.lua: seed `ns.db.buffs` with one spell (1244, casts 5, failed 1, two players), open `ns.Nav.Open('journal')`, `view.SetMode('buffs')`; assert first row cells: spell name, '5', '2', '1'; footer contains '5 casts' and '2 players'; the mode list contains 'Buffs' after 'Chests'.
- [ ] **Step 2: Run** `luajit tests/kills_quests.lua`. Expected: FAIL.
- [ ] **Step 3: Implement** the mode in JournalView.lua (load guard: the mode is added only when `ns.Buffs` exists).
- [ ] **Step 4: Run** `luajit tests/kills_quests.lua`, `python3 tools/check.py`. Expected: pass.
- [ ] **Step 5: Commit** `git commit -m "Show the buff counter in the Journal"`.

### Task 3: Version, docs, install, PR

**Files:** core manifest, `tools/generate_catalog.py` VERSION, Discovery manifest, generated manifests, `README.md` (Journal section: Buffs view), `release-notes/ref-unreleased.md` (Source 0.6.154, Added), `ref-wow-forever-progress.md` (source line, live check pending).

- [ ] **Step 1:** bump to 0.6.154; `python3 tools/generate_catalog.py`; `--check`. Expected: no stale output.
- [ ] **Step 2:** docs as listed.
- [ ] **Step 3:** `python3 tools/check.py`. Expected: pass.
- [ ] **Step 4:** install preview, `--apply`, verify installed core files equal the source; the owner runs `/reload` (new file Buffs.lua in the .toc: a full restart is needed for a new file).
- [ ] **Step 5:** commit, push branch `feature/buff-counter`, open the PR (behavior, core only, validation, live check: buff a stranger, a party member and self; the Journal Buffs view shows one cast and one player).

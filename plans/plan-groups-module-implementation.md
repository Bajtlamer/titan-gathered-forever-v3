# Groups Module: Probe and Shared Adventures Window Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Measure on the live 1.60.1 client which group and buff signals exist (Phase 0), and move the Instances window into a core-owned "Adventures" window with its own tab strip that any module can join (Phase 2).

**Architecture:** Phase 0 is a throwaway probe addon outside the repository; its SavedVariables are read from disk and recorded in ref-wow-forever-progress.md, then work stops for the owner's review. Phase 2 teaches TitanGatheredForever/Navigation.lua to keep named tab strips (the existing one stays "main"); ListWindow.Create accepts `strip`, and the Instances module joins the "adventures" strip instead of being standalone.

**Tech Stack:** Lua 5.1 semantics (WoW client, LuaJIT for tests), Python 3.10+ tooling (tools/check.py, tools/generate_catalog.py, tools/install.py).

**Spec:** plans/plan-groups-module-design.md

**Scope:** This plan covers Phase 0 and Phase 2 of the spec. Phase 1 (buff counter) and Phase 3 (Groups module) depend on the probe results and get their own plans (plans/plan-buff-counter-implementation.md, plans/plan-groups-module-phase3-implementation.md) after the owner reviews those results.

## Global Constraints

- Client WoW Forever 1.60.1, interface 16001. Combat log restricted; no per-caster damage or healing.
- The core runs without any module; guard every ns.InstancesView (and later ns.Groups, ns.GroupsView) use.
- Data stays in TitanGatheredForeverV3DB; window positions in ns.db.windowPositions.
- Window title: "Titan Gathered Forever Adventures".
- Adventures window by installed modules: Instances only, one tab; Groups only, one tab; both, two tabs; neither, no window and no menu entry.
- The main window's tab strip and its behavior must not change.
- Every completed update bumps the patch version (core manifest, generator VERSION, all generated manifests); then check, install with tools/install.py, verify installed files.
- Work on a feature branch and open a PR; no commit or PR attribution to an AI tool (AGENTS.md overrides the default trailer).
- No emoji, decorative glyphs or em dashes in code comments, docs or UI text. Style.Label / Style.Value / Style.Date for UI text.

## Review Focus

- The owner's saved Instances window position (windowPositions key `instances`) must carry over to the Adventures window on first open, not reset to the center. Pinned by the test in Task 2 Step 1.
- Opening a main-strip tab while the Adventures window is open must not hide the Adventures window, and the reverse (strips are independent windows). Pinned by Task 2 Step 1.
- `/tgf instances`, the Titan menu Reports button and the Options panel button must still open the Instances tab. Pinned by Task 3 Step 1.
- A strip with one tab must still draw that tab (not an empty strip). Pinned by Task 2 Step 1.
- Quests module inserting into the main strip keeps working (Nav.tabs remains the main strip table). Pinned by Task 2 Step 1.

---

### Task 1: Phase 0 live probe (throwaway, not committed)

**Files:**
- Create (outside the repo): `/private/tmp/claude-501/s/475487022938/scratchpad/TGF_GroupProbe/TGF_GroupProbe.toc`, `TGF_GroupProbe.lua`
- Install to: `/Applications/World of Warcraft/_forever_/Interface/AddOns/TGF_GroupProbe/` (copy; remove after the probe)
- Modify: `ref-wow-forever-progress.md` (results), on a docs branch

**Interfaces:**
- Produces: SavedVariables `TGF_GroupProbeDB` in `WTF/Account/<account>/SavedVariables/TGF_GroupProbe.lua`, read from disk by the agent (never ask the owner to paste output).

- [ ] **Step 1: Write the probe.** `.toc`: `## Interface: 16001`, `## SavedVariables: TGF_GroupProbeDB`, one Lua file. The Lua records, each entry with `time()` and `GetZoneText()` and `IsInInstance()` results, capped at 400 entries in a ring list `TGF_GroupProbeDB.log`:
  - `UNIT_SPELLCAST_SENT` for unit `player`: every argument raw (`select('#', ...)` and each value via `tostring`), plus `UnitName('target')`, `UnitIsPlayer('target')`, `UnitInParty('target')`, `UnitInRaid('target')`.
  - `UNIT_SPELLCAST_SUCCEEDED`, `UNIT_SPELLCAST_FAILED`, `UNIT_SPELLCAST_INTERRUPTED` for `player`: all arguments raw.
  - `GROUP_ROSTER_UPDATE`, `GROUP_JOINED`, `GROUP_LEFT`, `GROUP_FORMED`, `PARTY_LEADER_CHANGED`, `PARTY_MEMBERS_CHANGED`, `RAID_ROSTER_UPDATE` (register each with `pcall`; log which failed to register): `GetNumGroupMembers()`, `IsInGroup()`, `IsInRaid()`, and for each `party1..4` / `raid1..40` that exists: `UnitName(unit)` (both returns), `UnitClass`, `UnitLevel`, `UnitGUID`, plus `ns.IsPublic`-style check `issecretvalue and issecretvalue(x)` when that global exists.
  - `PLAYER_LOGIN` and `PLAYER_LOGOUT`: the same roster snapshot.
  - A slash command `/tgfprobe invite <name>`, `/tgfprobe friend <name>`, `/tgfprobe whisper <name>` that calls, inside `pcall`, `C_PartyInfo.InviteUnit or InviteUnit`, `C_FriendList.AddFriend`, `ChatFrame_SendTell or ChatFrameUtil.SendTell`, and logs ok/error text and `ADDON_ACTION_BLOCKED` / `ADDON_ACTION_FORBIDDEN` events.
- [ ] **Step 2: Install the probe** by copying the folder into the AddOns directory. Ask the owner to: `/reload`; cast buffs on a stranger, on a party member and on self; join a party in the open world, have a member leave and another join, `/reload` while grouped, convert to raid if possible, enter and leave a dungeon, leave the group; run the three slash commands on a willing player; log out.
- [ ] **Step 3: Read the SavedVariables file from disk** and write a findings table into ref-wow-forever-progress.md: for each spec signal (target name in SENT, cast pairing by cast GUID, roster events and their names, member names readable inside an instance, behavior across /reload, disband/leave event, invite/friend/whisper allowed), state works / fails / partial with the evidence line.
- [ ] **Step 4: Remove the probe** folder from AddOns and its SavedVariables file; delete the scratchpad copy.
- [ ] **Step 5: Commit** ref-wow-forever-progress.md on branch `docs/groups-probe-results`, open the PR, then **stop and report the findings to the owner** (spec review gate). Phase 1 and Phase 3 plans are written only after the owner's review.

### Task 2: Named tab strips in Navigation

**Files:**
- Modify: `TitanGatheredForever/Navigation.lua` (Nav.tabs block lines 9-23, windowOf, Nav.Activate, Nav.Remember, Nav.Frame, panelTabs, buttonTabs, Nav.Tabs)
- Test: `tests/navigation.lua`

**Interfaces:**
- Produces:
  - `Nav.strips` : table, `Nav.strips.main == Nav.tabs` (same table), `Nav.strips.adventures = {}`.
  - `Nav.AddTab(strip: string, tab: { id: string, label: string }, before: string|nil)` : inserts once (no duplicate id), before tab id `before` if present, else at the end; creates the strip if missing.
  - `Nav.StripOf(id: string) -> string` : the strip holding tab id, `'main'` when none.
  - `Nav.PositionKey(strip: string) -> string` : `'nav'` for main, the strip name otherwise.
  - `Nav.Frame(window, id, standalone, strip)` : `strip` optional, default main; draws only that strip's tabs; drag key `Nav.PositionKey(strip)`.
  - `Nav.Activate(id, window)` : hides only other windows of the same strip; sets `Nav.last` only for main and `Nav.lastIn[strip]` for every strip; restores `Nav.PositionKey(strip)`.
  - `Nav.Remember(window, strip)` : saves under `Nav.PositionKey(strip or 'main')`.
  - `Nav.OpenStrip(strip: string, id: string|nil) -> boolean` : opens `id` if it is in the strip, else `Nav.lastIn[strip]` if still present, else the strip's first tab; returns false when the strip is empty.
  - Migration: when the `adventures` position is missing and `instances` exists, `Nav.RestorePosition` for key `adventures` copies the `instances` entry first (one-time, the old key is kept).

- [ ] **Step 1: Write the failing tests** in tests/navigation.lua (reuse its `frame()` stub; no `PanelTemplates_*` globals so the button fallback runs):
  - `'a second strip draws only its own tabs'`: `Nav.AddTab('adventures', {id='instances', label='Instances'})`; `Nav.Tabs(w, 'instances', 'adventures')` (or via `Nav.Frame`); assert `w.tabButtons.instances ~= nil`, `w.tabButtons.materials == nil`, and a one-tab strip has exactly one button.
  - `'AddTab adds a tab once and before the named tab'`: add `groups` twice, then `x` before `groups`; assert order `{'instances','x','groups'}` and no duplicate.
  - `'the main strip is still Nav.tabs'`: `eq(Nav.strips.main, Nav.tabs)`; `table.insert(Nav.tabs, ...)` is visible through `Nav.strips.main`.
  - `'activating a tab hides only windows of its own strip'`: register `Nav.views.instances` and `Nav.views.materials` with shown windows; `Nav.Activate('instances', instancesWindow)`; assert the materials window is still shown; `eq(Nav.last, previousLast)`; `eq(Nav.lastIn.adventures, 'instances')`.
  - `'the Adventures window takes over the saved Instances position'`: `ns.db = { windowPositions = { instances = {'TOP','TOP',10,-20} } }`; `Nav.RestorePosition('adventures', w)` returns true and `w.calls.SetPoint` carries `10, -20`.
  - `'OpenStrip returns false for an empty strip and opens the first tab otherwise'`.
- [ ] **Step 2: Run** `luajit tests/navigation.lua`. Expected: FAIL (`AddTab` is nil).
- [ ] **Step 3: Implement** the interfaces above in Navigation.lua. Keep `Nav.tabs` as the main table; `panelTabs`/`buttonTabs`/`Nav.Tabs` take the strip's list instead of `Nav.tabs`; `Nav.Current` and `Nav.Toggle` stay main-only.
- [ ] **Step 4: Run** `luajit tests/navigation.lua`. Expected: all pass. Then `python3 tools/check.py`. Expected: pass.
- [ ] **Step 5: Commit** `git commit -m "Add named tab strips to the window navigation"` on branch `feature/adventures-window`.

### Task 3: ListWindow strip support and the Instances tab

**Files:**
- Modify: `TitanGatheredForever/ListWindow.lua:124-357` (Create: `spec.strip`)
- Modify: `TitanGatheredForever_Instances/InstancesView.lua:174-198` (spec)
- Modify: `TitanGatheredForever/Core.lua:22-26` (`ns.OpenAdventures`)
- Test: `tests/instances_view.lua`, `tests/navigation.lua`

**Interfaces:**
- Consumes: `Nav.AddTab`, `Nav.Frame(window, id, standalone, strip)`, `Nav.Activate`, `Nav.OpenStrip` (Task 2).
- Produces:
  - `spec.strip` in ListWindow.Create: a non-standalone view on that strip; registered in `ns.Nav.views[spec.id]` like main-strip views.
  - `ns.OpenAdventures(id: string|nil) -> boolean` in Core.lua: `ns.Nav.OpenStrip('adventures', id)`; prints nothing when it fails (callers decide).
  - `ns.OpenInstances()` unchanged in behavior: opens the Instances tab via `ns.OpenAdventures('instances')` when ns.InstancesView exists, else the existing module message.

- [ ] **Step 1: Write the failing tests.**
  - tests/instances_view.lua `'the Instances tab joins the adventures strip'`: after loading InstancesView, `eq(created.strip, 'adventures')`, `eq(created.standalone, nil)`, `eq(created.title, 'Titan Gathered Forever Adventures')`, and `ns.Nav.strips.adventures[1].id == 'instances'` with label `'Instances'` (load Navigation.lua into ns before the module in this test file).
  - tests/navigation.lua `'ListWindow builds a strip window with that strip only'`: Create a spec `{ id='t', strip='adventures', ... }` with the frame stub, Show it, and assert `w.tabButtons.materials == nil` and `ns.Nav.views.t ~= nil`.
- [ ] **Step 2: Run** `luajit tests/instances_view.lua` and `luajit tests/navigation.lua`. Expected: FAIL.
- [ ] **Step 3: Implement.** ListWindow.Create passes `spec.strip` to `Nav.Frame` and treats a strip view as non-standalone. InstancesView: before `List.Create`, `ns.Nav.AddTab('adventures', { id = 'instances', label = 'Instances' })`; spec drops `standalone = true`, adds `strip = 'adventures'`, title `'Titan Gathered Forever Adventures'`; frameName stays `TitanGatheredForeverInstancesWindow`. Core.lua adds `ns.OpenAdventures`. Titan.lua:455 and OptionsPanel.lua:300 keep calling `ns.InstancesView.Show()` / `ns.OpenInstances()` (they already open the tab).
- [ ] **Step 4: Run** both test files, then `python3 tools/check.py`. Expected: pass.
- [ ] **Step 5: Commit** `git commit -m "Show the Instances window as a tab of the Adventures window"`.

### Task 4: Version, docs, install, PR

**Files:**
- Modify: `TitanGatheredForever/TitanGatheredForever.toc`, `tools/generate_catalog.py` (VERSION), generated manifests (via the generator), `README.md` (Instances window section), `release-notes/ref-unreleased.md`, `ref-wow-forever-progress.md`

- [ ] **Step 1: Bump** the patch version to the next free one (0.6.153 if still unused) in the core manifest and the generator VERSION; run `python3 tools/generate_catalog.py`; `python3 tools/generate_catalog.py --check`. Expected: no stale outputs.
- [ ] **Step 2: Docs.** README: the Instances window is now the Instances tab of the Adventures window (later shared with the Groups module). ref-unreleased.md: an entry under Changed. ref-wow-forever-progress.md: source candidate line, automated checks pass, live check pending.
- [ ] **Step 3: Verify** `python3 tools/check.py`. Expected: all suites pass.
- [ ] **Step 4: Install** `python3 tools/install.py --addons-dir '/Applications/World of Warcraft/_forever_/Interface/AddOns'` (preview), then the same with `--apply`; verify installed files match the source. Tell the owner `/reload` is enough (Lua only).
- [ ] **Step 5: Commit, push the branch and open a PR** stating behavior, affected modules (core Navigation/ListWindow/Core, Instances), validation, and the live check left: window opens at the old Instances position, one tab drawn, main window unaffected, both modules disabled in turn.

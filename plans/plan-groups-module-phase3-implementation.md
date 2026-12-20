# Groups Module Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A new optional module, TitanGatheredForever_Groups, that records every group (open-world statistics, a link to the instance runs it made, each member's time in it), keeps a per-realm people list with the owner's stars and memo, an automatic familiarity tier and "together" counters, and shows both as the Groups tab of the Adventures window.

**Architecture:** Three runtime files on the core namespace, like the Instances module: Groups.lua (the recorder, its own event frame), People.lua (the people store, familiarity, rating, memo), GroupsView.lua (the tab, two modes, expandable group rows, row actions). Data in the core SavedVariables under `groups`. The module needs only the core; it reads Instances runs from the saved data when they exist, and does not need the Instances module loaded.

**Tech Stack:** Lua 5.1 semantics (LuaJIT tests), Python 3.10+ tooling.

**Spec:** plans/plan-groups-module-design.md (Phase 3). Evidence: ref-wow-forever-progress.md, "Probe for the Groups module" (2026-12-20). Depends on: PR #80 (Adventures window, Nav.AddTab) merged or this branch cut from it; the buff counter (plans/plan-buff-counter-implementation.md) for the "buffs given" figure, read only when `ns.Buffs` and `ns.db.buffs` exist.

## Global Constraints

- Client 1.60.1. GROUP_ROSTER_UPDATE on every roster change; GROUP_LEFT when the character leaves; PARTY_MEMBERS_CHANGED does not exist. party1..4 / raid1..40 give name and realm (cross-realm), class, level, GUID, also inside instances.
- A group runs from being in a party or raid until the group disbands or the character leaves. /reload, disconnect or relog while grouped continues it. Party to raid is the same group.
- Time counts only while logged in: logout pauses every open stint and the group's active time; a login while still grouped resumes; a group found disbanded at login closes at the last logout time.
- Battlegrounds and arenas: nothing recorded (instance type 'pvp' or 'arena'). Dungeons and raids: no group statistics inside; the group records the visit and links to the Instances run. Open world: kills, deaths, experience, money, zones.
- People list: members of open-world, dungeon and raid groups; never battleground members. Keyed per realm of the character by `Name-Realm` (realm part always present: the member's realm, or the character's realm for same-realm players). Shared by all the owner's characters on that realm.
- Stars 1 to 5 are the owner's only; unrated stays unrated. Familiarity is automatic and separate: Trusted (10+ groups or 10 h together), Regular (4+ groups or 2 h), Met (2+ groups), New (1 group).
- Collection always on. Core must guard every ns.Groups, ns.People, ns.GroupsView use. Data in TitanGatheredForeverV3DB, guarded keys, defaults only when missing.
- UI style rules (Style.Label / Style.Value / Style.Date, small gold notes, coin icons via ns.Economy.Coin). No emoji or decorative glyphs; stars use the game's raid target star texture.
- Version bump per completed update; module manifest generated through MODULE_EXTRAS; feature branch and PR; no AI attribution.

## Review Focus

- A /reload while grouped: PLAYER_LOGOUT fires before the reload. Within 300 s (RESUME_WINDOW) the group and the paused stints reopen as if nothing happened, with no extra stint per member. Pinned in Task 2 test `'a reload while grouped continues the group and the stints'`.
- A member who leaves and comes back: two stints, seconds summed, groups counted once for that group. Pinned in Task 2 test `'a member who returns gets a second stint and is counted once'`.
- Entering a battleground while in a party: the battleground raid is ignored; when back, the party group continues if still grouped. Pinned in Task 2 test `'a battleground raid is not recorded and the home party continues'`.
- A member whose name is hidden (a secret value) or not yet loaded ('Unknown'): skipped until a later roster update names them, never stored as 'Unknown'. Pinned in Task 2 test `'unnamed members are skipped until named'`.
- Long-lived saved data: the group list is capped at 1000 (oldest closed groups dropped), people are never dropped. Pinned in Task 3 test `'the group list keeps the newest 1000'`.

---

### Task 1: Module scaffold and registration

**Files:**
- Create: `TitanGatheredForever_Groups/Groups.lua`, `People.lua`, `GroupsView.lua` (each starting with the Instances header: `local ns = TitanGatheredForever or select(2, ...)`), `TitanGatheredForever_Groups/Artwork/AddonIcon.tga`, `tools/generate_groups_art.py` (a procedural draft emblem modeled on tools/generate_instances_art.py; the owner may replace the art)
- Modify: `tools/generate_catalog.py` (modules['Groups'] like Instances, kind 'groups', no items; MODULE_EXTRAS 'Groups' with title 'Groups', notes `'Optional group module for Titan Gathered Forever: every group with its members and their time in it, open-world statistics, links to the instance runs, and a list of the players you grouped with, with your rating and notes.'`, files `['People.lua', 'Groups.lua', 'GroupsView.lua']`), `catalogue/modules.json` (regenerated), `TitanGatheredForever/MinimapButton.lua:46,49` (add `row.id ~= 'Groups'` to the no-material-group checks)
- Test: `tools/generate_catalog.py --check`, `luajit tests/addon_loading.lua`

- [ ] **Step 1:** add the generator entries and run `python3 tools/generate_catalog.py --check`. Expected: FAIL (stale: the new manifest is missing).
- [ ] **Step 2:** create the files and the art (`python3 tools/generate_groups_art.py`), run `python3 tools/generate_catalog.py`, then `--check`. Expected: pass; `TitanGatheredForever_Groups/TitanGatheredForever_Groups.toc` lists People.lua, Groups.lua, GroupsView.lua with the shared version.
- [ ] **Step 3:** `python3 tools/check.py`. Expected: pass (fix any test that enumerates module folders, such as tests/addon_loading.lua or tests/test_catalog.py, by adding Groups next to Instances).
- [ ] **Step 4: Commit** `git commit -m "Add the Groups module scaffold"`.

### Task 2: Group lifecycle and stints (Groups.lua)

**Files:**
- Modify: `TitanGatheredForever_Groups/Groups.lua`, `tools/check.py` (add `tests/groups.lua`)
- Test: `tests/groups.lua`

**Interfaces:**
- Consumes: `ns.People.Seen(key, info, at)`, `ns.People.Joined(key, groupID)`, `ns.People.AddTime(key, seconds)` (Task 4; Task 2 tests stub ns.People).
- Produces:
  - Storage `groups = { list = { group, ... }, current = { ['realm/character'] = index }, logoutAt = { ['realm/character'] = at } }`; `group = { id (startAt .. ':' .. character), realm, character, startAt, endAt, lastAt, active (seconds), maxSize, raid, zones = { { mapID, at } }, members = { [key] = { class, level, levelEnd, guid, stints = { { from, to, paused } }, seconds } }, visits = { { map, name, kind, at, leftAt } }, kills, deaths, xp, gained, spent }`.
  - `Groups.Handle(event, ...)` (the frame calls it inside pcall and logs to ns.DebugLog, as Instances does); `Groups.Sync(at)`; `Groups.Current() -> group|nil`; `Groups.MemberKey(name, realm) -> string|nil`; constants `Groups.RESUME_WINDOW = 300`, `Groups.MAX = 1000`.
  - Events: GROUP_ROSTER_UPDATE, GROUP_LEFT, PLAYER_ENTERING_WORLD, PLAYER_LOGOUT, ZONE_CHANGED_NEW_AREA (later tasks add ENCOUNTER_END, PARTY_KILL, PLAYER_DEAD, PLAYER_XP_UPDATE, PLAYER_MONEY).

- [ ] **Step 1: Write the failing tests** in tests/groups.lua (stub IsInGroup, IsInRaid, GetNumGroupMembers, UnitExists, UnitName (two returns), UnitClass, UnitLevel, UnitGUID, IsInInstance, GetInstanceInfo, GetRealmName, C_Map.GetBestMapForUnit, time; a controllable roster table):
  - `'joining a party opens a group with a stint per member'`.
  - `'a member who leaves closes the stint and adds the seconds'`.
  - `'a member who returns gets a second stint and is counted once'`.
  - `'the group ends when it disbands or the character leaves'` (roster empty via GROUP_ROSTER_UPDATE; and GROUP_LEFT).
  - `'party to raid is the same group'` (IsInRaid true, raid1..n units; maxSize grows; raid = true).
  - `'a reload while grouped continues the group and the stints'` (PLAYER_LOGOUT at t, PLAYER_ENTERING_WORLD at t+20).
  - `'a logout pauses time and a later login resumes it'` (login after 8 h still grouped: active excludes the 8 h; each member has a paused stint and a new one).
  - `'a group found disbanded at login ends at the logout time'`.
  - `'a battleground raid is not recorded and the home party continues'`.
  - `'unnamed members are skipped until named'` ('Unknown' name and a secret value via `ns.IsPublic` returning false).
  - `'zones are kept in order without repeats'`.
- [ ] **Step 2: Run** `luajit tests/groups.lua`. Expected: FAIL.
- [ ] **Step 3: Implement** Groups.lua as specified.
- [ ] **Step 4: Run** `luajit tests/groups.lua`, `python3 tools/check.py`. Expected: pass.
- [ ] **Step 5: Commit** `git commit -m "Record groups and the time of each member"`.

### Task 3: Statistics, instance visits and together counters

**Files:**
- Modify: `TitanGatheredForever_Groups/Groups.lua`
- Test: `tests/groups.lua`

**Interfaces:**
- Consumes: `ns.People.Together(key, field)` with field in `runs`, `bosses`, `wipes`, `deaths` (Task 4).
- Produces: open-world `kills` (PARTY_KILL), `deaths` (PLAYER_DEAD), `xp` (PLAYER_XP_UPDATE delta with the level rollover rule of Instances.lua:457-469), `gained`/`spent` (PLAYER_MONEY delta), all only when IsInInstance is false; `visits` (a new visit on PLAYER_ENTERING_WORLD into kind 'party' or 'raid' when the map differs from the last visit or more than 1800 s passed since its leftAt); together counters for members present at that moment: a new visit → runs; ENCOUNTER_END success 1 → bosses, other → wipes; PLAYER_DEAD (anywhere except pvp/arena) → deaths. A member who joins during a visit gets runs once for that visit.
  - `Groups.RunOf(visit, group) -> run|nil`: the Instances run in `ns.db.instances.runs` with the same realm, character and map and `startAt` within 120 s of `visit.at`.
  - Trim to `Groups.MAX` when a group closes.

- [ ] **Step 1: Write the failing tests:** `'open-world kills, deaths, experience and money count, inside an instance they do not'`, `'an instance visit counts a run for every member present and links to the Instances run'`, `'boss kills and wipes count for the members present'`, `'a death counts for the members present'`, `'the group list keeps the newest 1000'`.
- [ ] **Step 2: Run** `luajit tests/groups.lua`. Expected: FAIL on the new tests.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `luajit tests/groups.lua`, `python3 tools/check.py`. Expected: pass.
- [ ] **Step 5: Commit** `git commit -m "Count open-world results and shared runs, bosses, wipes and deaths"`.

### Task 4: People store (People.lua)

**Files:**
- Modify: `TitanGatheredForever_Groups/People.lua`
- Test: `tests/groups.lua` (People section; the stub of ns.People in Task 2 tests is replaced by the real file)

**Interfaces:**
- Produces:
  - Storage `groups.people[realm][key] = { name, realm, class, level, guid, firstAt, lastAt, groups, seconds, runs, bosses, wipes, deaths, stars, memo, ratedAt, lastGroup }`.
  - `People.Seen(key, info, at)` (class, level, guid, lastAt, firstAt when new); `People.Joined(key, groupID)` (groups +1 once per groupID via lastGroup); `People.AddTime(key, seconds)`; `People.Together(key, field)`.
  - `People.SetStars(key, stars|nil)` (integer 1 to 5 or nil; sets ratedAt); `People.SetMemo(key, text|nil)` (trimmed, at most 300 characters, empty clears).
  - `People.Familiarity(person) -> 'Trusted'|'Regular'|'Met'|'New'` with the thresholds of Global Constraints (seconds 36000 and 7200).
  - `People.Rows(realm) -> { { key, person, familiarity, buffs } }`; buffs = the sum over `ns.db.buffs[realm][*].spells[*].players[k].n` where k is the key or, for a same-realm player, the bare name (0 when no buff data).
- [ ] **Step 1: Write the failing tests:** `'a person is counted once per group and keeps the time together'`, `'familiarity follows groups and time'` (1, 2, 4, 10 groups; 2 h and 10 h with one group), `'stars and memo are the owner's and can be cleared'` (0 and 6 rejected; memo cut at 300), `'buffs given are read from the buff counter by name'`.
- [ ] **Step 2: Run** `luajit tests/groups.lua`. Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run**, then `python3 tools/check.py`. Expected: pass.
- [ ] **Step 5: Commit** `git commit -m "Keep the people you grouped with, with rating, memo and familiarity"`.

### Task 5: The Groups tab (GroupsView.lua)

**Files:**
- Modify: `TitanGatheredForever_Groups/GroupsView.lua`, `tools/check.py` (add `tests/groups_view.lua`)
- Test: `tests/groups_view.lua` (stub ns.ListWindow.Create to capture the spec, as tests/instances_view.lua does; load Navigation.lua first)

**Interfaces:**
- Consumes: Groups storage, `Groups.RunOf`, `People.Rows`, `People.SetStars`, `People.SetMemo`, `ns.Nav.AddTab`.
- Produces:
  - `ns.Nav.AddTab('adventures', { id = 'groups', label = 'Groups' })`; `List.Create({ id = 'groups', strip = 'adventures', frameName = 'TitanGatheredForeverGroupsWindow', title = 'Titan Gathered Forever Adventures', modes = { groupsMode, peopleMode }, filters = { characterFilter (groups mode), ratingFilter, familiarityFilter (people mode) } })`.
  - Groups mode: one row per group, newest first; columns Date (Style.Date), Where (zones, then visited instances as "Westfall, Deadmines"), Length (active), Members (distinct), Kills, Deaths, Experience, Gold (gained). Click a group row toggles `View.expanded[group.id]`; `View.Rows` then inserts one member row per member after it: indented `Name-Realm`, class and level, joined, left, time. Hover a group: zones with times, each visit with its Instances run (bosses killed / total) when `Groups.RunOf` finds one. Footer: groups shown, total time, distinct players.
  - People mode: columns Name, Class, Level, Stars, Familiarity, Groups, Time together, Runs, Last grouped; sortable by every column (Stars unrated sorts last); search over name and memo. Hover: first and last grouped, runs, bosses, wipes, deaths together, buffs given, memo.
  - Right-click on a people row (and on a member row of the Groups mode): Invite, Whisper, Add friend, Rate (submenu 1 to 5 and Clear), Edit memo. Invite `(C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit`, Add friend `C_FriendList.AddFriend`, Whisper `ChatFrame_SendTell or (ChatFrameUtil and ChatFrameUtil.SendTell)`, each with the `Name-Realm` key inside pcall; a call that errors marks the action blocked for the session, prints once `'This action is not available to addons on this client.'` and is left out of later menus.
  - Memo: StaticPopupDialogs `TGF_GROUPS_MEMO` with an edit box, maxLetters 300, prefilled.
  - Stars: n raid target star textures (`Interface\TargetingFrame\UI-RaidTargetingIcon_1`) at 12 px; unrated: gray 'Unrated'.
  - Note (small gold): `'Every group since version 0.6.155, from joining to leaving. Open-world results are counted here; dungeon and raid runs are in the Instances tab. Time counts while you are logged in. Right-click a player to invite, whisper, add a friend, rate or write a memo.'`
  - Empty texts: groups `'No group recorded yet. Join a party and it appears here.'`; people `'Nobody yet. The players you group with appear here.'`.
- [ ] **Step 1: Write the failing tests** in tests/groups_view.lua: `'the Groups tab joins the adventures strip with two modes'`, `'a group row expands to its members'`, `'group cells show date, places, length, members and results'`, `'the group tooltip links the Instances run'`, `'people rows show stars, familiarity and time together, unrated last'`, `'the row menu rates, writes a memo and drops a blocked action'`, `'search finds a player by memo'`.
- [ ] **Step 2: Run** `luajit tests/groups_view.lua`. Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run**, then `python3 tools/check.py`. Expected: pass.
- [ ] **Step 5: Commit** `git commit -m "Show groups and people in the Groups tab"`.

### Task 6: Entry points in the core

**Files:**
- Modify: `TitanGatheredForever/Core.lua` (`ns.OpenGroups()` like `ns.OpenInstances`, message `'Groups come with the Groups module (TitanGatheredForever_Groups); enable it in the AddOns list.'`; `/tgf groups`; help text), `TitanGatheredForever/Titan.lua:455` (a guarded 'Groups' button next to 'Instances'), `TitanGatheredForever/OptionsPanel.lua:300` (a 'Groups' button)
- Test: `tests/integration.lua`

- [ ] **Step 1: Write the failing test** `'/tgf groups opens the Groups tab, and without the module says where it went'` (mirror of the instances test added in PR #80).
- [ ] **Step 2: Run** `luajit tests/integration.lua`. Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run**, then `python3 tools/check.py`. Expected: pass.
- [ ] **Step 5: Commit** `git commit -m "Open the Groups tab from the menus and /tgf groups"`.

### Task 7: Version, docs, install, PR

**Files:** version files as in earlier plans (0.6.155), `README.md` (Groups section), `release-notes/ref-unreleased.md` (Source 0.6.155, Added), `ref-wow-forever-progress.md`, `AGENTS.md` (the module list in Structure and runtime: Groups module, guard ns.Groups / ns.People / ns.GroupsView).

- [ ] **Step 1:** bump and regenerate; `--check`. Expected: pass.
- [ ] **Step 2:** docs.
- [ ] **Step 3:** `python3 tools/check.py`. Expected: pass.
- [ ] **Step 4:** install preview and `--apply`; verify the new folder and the core against the source. The owner restarts WoW fully (new addon folder) and enables the module.
- [ ] **Step 5:** commit, push `feature/groups-module`, open the PR. State the live checks left: join and leave moments, /reload while grouped, invite / add friend / whisper from the menu, a battleground with a party, the Adventures window with Instances and Groups each disabled in turn. State that a CurseForge project for the module must be created by the owner before its first release (tools/curseforge_upload.py has no entry yet).

# Groups Module, Buff Counter and Shared Adventures Window Design

Status: design discussed with the owner on 2026-12-19, awaiting approval; implementation not started. A live probe (below) comes first.

## Intent

Players spend a lot of time grouped outside instances: quests, elites, travel. The owner wants a record of every group, in the open world as well as in instances, and a memory of the people in it: who was good to play with, who was not, and an easy way to invite the good ones again. Separately, the owner buffs nearly every player met while traveling and wants to know how many buffs were cast on players across the world.

## Goals

- **Buff counter (core).** Count every buff the character casts on a player who is not in the character's group, in the open world (owner's decision: buffs inside a group are expected and not worth counting): per buff spell, per zone, per day, and per target player name where the client names the target.
- **Group history (new Groups module).** One record per group, from forming or joining until it disbands or the character leaves. Each member's stints (joined, left, time in group) are kept, however many players come and go.
- **People list (Groups module).** Every player the character grouped with, per realm, shared by all the owner's characters on that realm: class and level when last seen, the owner's star rating and memo, an automatic familiarity tier, "together" counters, and actions (invite, add friend, whisper, edit rating and memo).
- **One shared window.** A core-owned tab window, "Titan Gathered Forever Adventures", whose tabs are added by the Instances and Groups modules. Each module works whether or not the other is installed or enabled.

## Non-goals

- Healing or damage done per member. Forever restricts the combat-log event for addons (ref-feature-details.md, plans/plan-pvp-board-and-world-spots-design.md); there is no per-caster damage or healing source. The design shows no such column, not even as unknown.
- Adding players to the people list who were only buffed and never grouped; they appear only in the buff counter.
- Any link between the buff counter and Groups (owner, 2026-12-20): the buff counter is a world statistic like hides skinned or ore mined, meant for community statistics such as a contest; the people list does not show buffs given.
- Sharing ratings with other players or any network sync.
- Backfilling groups or buffs from before the feature was installed.

## Anti-goals

- Automatic star ratings. Stars are the owner's judgment only; an unrated player stays unrated (not zero). Frequency is shown as a separate familiarity tier (owner's decision, option A).
- Invented data: a value the client did not give stays unknown, per the project rule.
- Duplicating instance run data inside group records; a group links to the Instances run instead.
- A core that fails or hangs when either module is missing.

## Constraints

- Client WoW Forever 1.60.1, interface 16001. Combat log restricted. Inside instances some unit identities are hidden (0 readable of 1413 in the Stockade probe, ref-wow-forever-progress.md 0.6.131); player names of group members are expected to stay readable, but this is part of the probe.
- Collection is always on (owner rule): settings only hide display; only disabling the addon or module stops recording. Recording of groups lives in the Groups module, so with the module disabled groups are not recorded. The buff counter lives in the core and always records.
- Data stays in the core SavedVariables (TitanGatheredForeverV3DB), as for Instances and Auction house.
- Core must guard every use of ns.Groups and ns.GroupsView, as it does for ns.InstancesView.
- Text and price style rules of AGENTS.md apply (Style.Label, Style.Value, Style.Date, coin icons).
- Version bump per completed update; Groups manifest generated through MODULE_EXTRAS in tools/generate_catalog.py with the shared core version.

## Approaches considered (shared window)

1. **Second tab strip in the core (chosen).** Navigation.lua learns to keep more than one tab set: the existing main strip, and a new "adventures" strip that starts empty. Modules insert their tab the way TitanGatheredForever_Quests/QuestsView.lua already inserts into Nav.tabs. The core holds no group or instance logic, only an empty strip. Cost: a moderate change to shared navigation code; the main window must be re-tested.
2. Whichever module loads first builds the window, the other attaches. No core change, but the window code is duplicated and load order or a disabled module becomes a bug source. Dropped.
3. Groups as a tab on the main strip. The strip is full (ten tabs with Quests) and it would separate Groups from Instances, against the owner's wish. Dropped.

## Phase 0: live probe (before any runtime work)

A temporary probe addon, not committed (like TGF_InstanceProbe), run in the open world and in one instance, writing to its own SavedVariables, which are then read from disk (owner rule: do not ask for pasted output). It records:

- UNIT_SPELLCAST_SENT payload for the player: is the target name present for a buff cast on a non-grouped player, a party member, and with self-cast? Also UNIT_SPELLCAST_SUCCEEDED pairing by cast GUID.
- GROUP_ROSTER_UPDATE (or the client's equivalent), GetNumGroupMembers, IsInRaid, UnitName/UnitClass/UnitLevel/UnitGUID on party1..4 and raid1..40, outside and inside an instance.
- GROUP_LEFT / PARTY_LEADER_CHANGED or the events the client fires on disband and leave; behavior across /reload while grouped.
- Whether C_PartyInfo.InviteUnit or InviteUnit, C_FriendList.AddFriend and ChatFrame whisper opening work from addon code (secure or protected status).
- Whether a buff cast on a player is distinguishable from other friendly spells: spell ID and the aura appearing on the target (UNIT_AURA with source unit) where readable.

Results go into ref-wow-forever-progress.md. Review gate (designer's call): after the probe, work stops and the results go to the owner; any phase whose signals failed is redesigned with the owner before it is built. Phases whose signals all passed go ahead as written. The only fallback settled in advance: without a target name the buff counter keeps per-spell, per-zone and per-day totals only.

## Phase 1: buff counter (core)

- New core collector file (name for the builder, e.g. TitanGatheredForever/Buffs.lua), loaded through the core .toc.
- A cast counts when UNIT_SPELLCAST_SENT names a target other than the player and UNIT_SPELLCAST_SUCCEEDED follows for the same cast. Attempts that fail or are interrupted are not counted as casts (project rule: attempts and completed casts stay distinct; attempts may be kept as a separate number).
- Which spells are buffs: a small curated list of buff spell IDs per class (stamina, spirit, intellect, strength and similar, all ranks), kept in the core. Builder's call how to store it; it must not include heals or offensive spells. A spell outside the list is not counted.
- Scope (owner's decision): only casts on a player outside the character's group, outside instances, battlegrounds and arenas. Cities count as open world. A stranger buffed while the character is grouped counts, since the target is not a group member. Casts on group members, on the character and on NPCs or pets are not counted. Group-wide buffs (Prayer of Fortitude and similar) need a group target and are therefore out of scope.
- Spell list (designer's call, owner may adjust): stat buffs (Fortitude, Divine Spirit, Arcane Intellect, Mark of the Wild, Blessings and similar) plus long-lasting utility buffs cast on others (Thorns, Fear Ward, Unending Breath, Amplify or Dampen Magic). Shields and emergency spells (Power Word: Shield, Blessing of Protection, Innervate, Power Infusion, Soulstone) are left out, as they behave like heals or cooldowns.
- Stored per character: total per spell; per spell per zone; per day; distinct target names per spell (count, plus name and last date for the people list link).
- Display: a view in the core (builder's call: a Journal view "Buffs" is the natural home, since the main strip is full). Columns: spell, casts, distinct players, top zone, last cast.

## Phase 2: shared Adventures window (core)

- Navigation.lua gains named strips: the existing one (default) and "adventures". ListWindow.Create accepts a strip name; the window built for a strip shows only that strip's tabs. The standalone flag stays for windows without tabs.
- Window title "Titan Gathered Forever Adventures", own remembered position (as the Instances window has today, migrated so the owner's saved position carries over if practical).
- Behavior by installed modules: Instances only, one tab that looks like today's window; Groups only, one Groups tab; both, two tabs; neither, the window and its menu entry (Titan menu, /tgf command, minimap or reports button) do not appear.
- The Instances window becomes the Instances tab of this strip. Its existing entry points (Titan.lua reports button, Core.lua /tgf instances) open the Adventures window at the Instances tab; a Groups entry opens it at the Groups tab.

## Phase 3: Groups module

New folder TitanGatheredForever_Groups, dependency on the core only, manifest from MODULE_EXTRAS, listed in catalogue/modules.json like Instances (no catalogue items).

### Group record

- Type (owner's decision): battlegrounds and arenas are not recorded at all (the PvP tab covers them). Dungeons and raids belong to the Instances module: Groups counts nothing inside an instance and only links the group to the Instances run it made. The open world is where Groups records its full statistics (kills, deaths, experience, money, zones).
- Starts when the character is in a party or raid (entering one, or found grouped at login with no open record). Ends when the group disbands or the character leaves. A /reload, disconnect or relog while still grouped continues the same record. A party converted to a raid is the same group.
- Fields: realm, character, start, end, length, largest size, zones visited (in order, with time), member stints, and what is readable while it lasts: kills, deaths, experience and money for the character (reuse the core Kills and money signals), and links to Instances runs that started during the group.
- Time counts only while the character is logged in (designer's call): a logout pauses every open stint and the group length, a login while still grouped resumes them, and a group found disbanded at login is closed at the last logout time. A group left open overnight therefore adds no time to anyone.
- Member stint: name (with realm where the client gives one), class, level at join and at leave, joined, left, seconds. A player who leaves and returns gets another stint; their time adds up.

### People list

- Who is listed (owner's decision): members of open-world groups and of dungeon and raid groups. Instance groups are the most valuable source (a great run, many wipes), so their members are listed with stints and the instance-based together counters; the run statistics themselves stay in the Instances module. Battleground members are never listed.
- Keyed by realm and player name (GUID stored when readable, used to follow renames only if the probe shows it is stable). Shared by all characters of the owner on that realm.
- Manual: star rating 1 to 5 (one click on the row; unrated is shown as unrated) and a memo (small edit dialog, a few hundred characters).
- Automatic: class and level when last seen; first and last grouped; groups shared; total time together; buffs cast on them while not grouped (from Phase 1, matched by name).
- "Together" counters per player (owner request: how often you were in the same situation): groups shared, instance runs shared, boss kills together, wipes together, the character's deaths while they were in the group. Each counted only when both were in the group at that moment.
- Familiarity tier, automatic and separate from stars (owner's decision A). Thresholds are the builder's proposal to the owner: New (1 group), Met (2 to 3), Regular (4 to 9 or 2 hours together), Trusted (10 or more groups or 10 hours together).
- Actions on a row: invite, add friend, whisper, edit rating and memo. Any action the probe shows to be protected is left out rather than half-working.

### Groups tab

- One tab, two views picked by a combo box (as in the Journal): Groups and People.
- Groups view: one row per group, newest first; columns date, zones, length, members, kills, deaths, experience, gold. A row expands to its members with joined, left and time. Hover for zones and the linked instance run.
- People view: name, class, level, stars, familiarity, groups, time together, last grouped; sortable by stars and by familiarity; search by name and memo. Hover for the together counters and the memo.
- Filters: character (as the Instances tab), rating, familiarity.

## Left to the builder

- Exact file split, function names and SavedVariables keys (guarded, defaults only when missing).
- How to migrate the Instances window position and the existing standalone spec.
- Size limits for stored history (a cap and trimming rule, as Instances keeps its run list).
- Text for notes, footers and empty states, following the style rules.

## Validation

- Automated: tests for the group lifecycle (form, join, leave, return, disband, reload while grouped, party to raid), stint arithmetic, the together counters, familiarity tiers, the buff counter cast pairing, and the window with each combination of modules (none, Instances, Groups, both). python3 tools/check.py and generate_catalog --check.
- Live: an open-world group with members joining and leaving, one instance run in a group, buffs cast on strangers while traveling, invite and add-friend from the row, the Adventures window with each module disabled in turn.

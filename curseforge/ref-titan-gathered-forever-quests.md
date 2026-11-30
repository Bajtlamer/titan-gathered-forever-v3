# Titan Gathered Forever: Quests

## Summary

Quests module for Titan Gathered Forever: a quest tracker that can replace the game's, a Quests tab with your quest history, and turn-in places weighed from several sources.

## Description

The Quests module brings the quest features of Titan Gathered Forever. It adds a compact quest tracker that can replace the game's, a Quests tab in the main window with every quest your characters accepted, turned in or abandoned, and map pins for quest givers and turn-in NPCs. Install it next to the core to use them. Disable it in the AddOns list to switch them all off; the core keeps recording your quests.

### Quest tracker

- Every quest of your quest log, or only the watched ones, one line each, grouped by zone with the current zone first.
- Each line shows the game's status mark (yellow question mark ready to turn in, silver in progress, red cross failed), the level and name in the game's quest log difficulty colors, and the progress: 4/10, 1/3, or a green check when the quest is ready to turn in.
- The title shows the number of quests and how many are ready to turn in.
- Objectives stay hidden and open for a few seconds under a quest whose progress changed (an item dropped, a creature killed), or always, as you choose.
- Optional columns with the experience and the money each quest gives.
- Search by quest name or zone. Scroll with the mouse wheel or the scroll bar. Fold a zone by clicking it, or every zone with the button next to the search box. Fold the whole tracker to a slim bar with the arrow in its title.
- Click a quest to open it in the game's quest log. Right-click for a menu: show it in the Quests tab, show the turn-in place or the quest giver on the map, track or untrack it, share it with your party, link it in chat, or copy its Wowhead address.
- The tooltip lists the objectives, the rewards and who takes the quest back, with how sure that is.

### Tracker appearance

From the gear in the tracker's title, the Options page or the right-click menu of the minimap button:

- Window style: the game's framed window, or no frame with only a background.
- Background opacity from 0 to 100 percent.
- Height: short, normal or long (12, 24 or 36 lines at once).
- Show or hide the status icons, the counts and the reward columns.
- Replace the game's quest tracker or keep it beside this one. Nothing is hidden or shown during combat.

### Quests tab

- Every quest your characters accepted, turned in or abandoned, for one character or all of them on the realm.
- Level, status (with the objectives done for a quest in progress), how many times it was turned in, the experience and money it gave, the time from accepting to turning in, the turn-in zone and the last activity.
- Filter by status (completed, ready to turn in, in progress, abandoned or failed) and search by name, zone or NPC.
- The tooltip adds the objectives, the quest giver, who takes it back and the items received with the reward you chose.
- Click a quest in progress to open it in the game's quest log, any other quest to show its place on the map. Right-click for the same quest menu as in the tracker.

### Turn-in places from several sources

The module weighs who takes a quest back instead of trusting the first answer. The sources are a turn-in the addon saw, an NPC that lists the quest among its active quests when you talk to it, a Classic quest database, and a known NPC named in the quest text. Each source is trusted as much as it was right before: at every turn-in the addon checks what the sources said against the NPC that really took the quest. Agreeing sources add up, and a disagreement is shown rather than hidden. Places from the database are shown in their zone, and a turn-in seen by the addon is always preferred.

### Map pins

The givers of quests in progress, and the NPCs that take quests ready to turn in, appear on the world map and the minimap with the game's quest marks. They can be switched off with Show quests in progress in the map pin settings.

### Without this module

The core starts and works normally and keeps recording your quests: accepting, turning in, abandoning, experience and money, so the Economy tab and your saved data stay complete. Only the tracker, the Quests tab, the quest database and the quest map pins are absent. Enabling the module again shows everything recorded meanwhile.

### Requirements and installation

Requires **WoW Forever 1.60.1** and the **Titan Gathered Forever core of the same version**. Titan Panel is optional. Install `TitanGatheredForever_Quests` in `Interface/AddOns/` beside `TitanGatheredForever`, then restart WoW. In the AddOns list the module appears under Titan Gathered Forever.

### Settings

Esc > Options > AddOns > Titan Gathered > Quest tracker, the gear in the tracker's title, and Quest tracker in the right-click menu of the minimap button.

### Notes and limitations

Quest history only includes what was recorded while the core was installed (accepting and abandoning since 0.5.165). Turn-in places from the Classic quest database are not yet confirmed on WoW Forever, and quests of WoW Forever's own are not in it; the addon learns their places from your turn-ins. A turn-in the game reports late or not at all is counted without its experience and money.

### Reporting issues

Include the core and module versions, the client build, the quest ID, the steps to reproduce and the expected result. A screenshot of the tracker, the Quests tab or the map is useful.

## Upload reference (local notes)

Use **Summary** for the short project summary and **Description**, including its subsections, for the main project description. The notes below are preparation references and do not need to be pasted into the public description.

- Current local version: `0.6.42`.
- Intended client: WoW Forever 1.60.1, interface `16001`.
- Runtime folder: `TitanGatheredForever_Quests`.
- Dependencies and integrations: the Titan Gathered Forever shared core is required (0.6.12 or newer, the same version in practice); Titan Panel is optional.
- New CurseForge project needed: title "Titan Gathered Forever: Quests", suggested slug `titan-gathered-forever-quests`. After it exists, add its project ID to `ref-curseforge-project-ids.md` and to `PROJECTS` in `titan-gathered-forever/tools/curseforge_upload.py`. On the core project, list this module as an optional dependency.
- The quest database (QuestSeed.lua) is generated from the CMaNGOS classic-db dump (GPL-3), as the core's NPC seed; NOTICE in the package names it.
- [400px PNG avatar](../artwork/v1/TitanGatheredForever_Quests/avatar-400.png)
- [1024px PNG logo](../artwork/v1/TitanGatheredForever_Quests/logo-1024.png)
- [64px PNG icon preview](../artwork/v1/TitanGatheredForever_Quests/icon-64.png)
- [Original generated PNG](../artwork/v1/TitanGatheredForever_Quests/master.png)
- [All artwork versions](../artwork/)

Suggested screenshots to capture in game: the tracker beside the game's quest log; the tracker settings panel; the Quests tab with the tooltip of a quest in progress; a turn-in place on the world map.

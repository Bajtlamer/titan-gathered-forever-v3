# Titan Gathered Forever: Groups

## Summary

Remember every group you joined in WoW Forever: who was in it, how long you played together and what you did, and keep your own notes on the people you meet.

## Description

Titan Gathered Forever: Groups records every group from joining to leaving, whether you were invited or did the inviting, in the open world and in dungeons and raids. Over time it builds a list of the people you played with, so you can find a good group again and remember who made a run better or worse.

### Groups

- Open **History and sources > Groups** or type `/tgf groups`. Groups are listed newest first; click one to see its members, their class and level, and how long each stayed.
- A party turned into a raid stays the same group, a /reload while grouped continues it, and time counts only while you are logged in. A member who leaves and comes back keeps one total.
- In the open world a group keeps its zones, kills, deaths, experience and money. Dungeon and raid runs stay in the Instances module; the group names the instances it visited and links to their runs.

### People

- Everyone you grouped with on the realm, shared by all your characters there.
- Your own rating (1 to 5 stars) and memo for each player, set from the right-click menu.
- An automatic familiarity (New, Met, Regular, Trusted) from the number of groups and the time together, and the instance runs, bosses, wipes and deaths you shared.
- Right-click a player to invite, whisper, add a friend, rate or write a memo.

### Requirements and installation

Requires **WoW Forever 1.60.1** and the **Titan Gathered Forever core of the same version**. Titan Panel is optional; the Instances module is optional and adds the shared runs. Install `TitanGatheredForever_Groups` in `Interface/AddOns/` beside `TitanGatheredForever`, then restart WoW. Enable Groups under Titan Gathered Forever in the AddOns list.

### Notes and limitations

Recording starts when the module is enabled. Battlegrounds and arenas are not recorded. A player whose name the client has not loaded yet is added when it loads. The data stays in the core's saved variables, on your computer only.

### Reporting issues

Include the core and module versions, whether you joined or invited, where the group formed (open world or inside an instance) and the steps to reproduce. With Debug mode on (Options), the debug log notes why a group was or was not recorded.

## Upload reference (local notes)

Use **Summary** for the short project summary and **Description**, including its subsections, for the main project description.

- Intended client is WoW Forever 1.60.1, interface `16001`.
- Runtime folder is `TitanGatheredForever_Groups`.
- List the Titan Gathered Forever core as a required dependency, and Titan Gathered Forever: Instances as an optional one. The core project can list Groups as optional.
- [400px PNG avatar](../artwork/v1/TitanGatheredForever_Groups/avatar-400.png)
- [1024px PNG logo](../artwork/v1/TitanGatheredForever_Groups/logo-1024.png)
- [64px PNG icon preview](../artwork/v1/TitanGatheredForever_Groups/icon-64.png)
- [Original painted PNG](../artwork/v1/TitanGatheredForever_Groups/master.png)

Suggested screenshots include the Groups list with a group's members shown, and the People view with ratings and familiarity.
- CurseForge project: created by the owner on 2026-12-27 as "Titan Gathered Forever: Groups", project ID 1909773 (author portal https://authors.curseforge.com/#/projects/1909773/files). The slug `titan-gathered-forever-groups` follows the other modules and is not yet confirmed on the public page. The project is in `PROJECTS` of `tools/curseforge_upload.py` and in `ref-curseforge-project-ids.md`; the upload tool sends it with the other modules, or alone with `--only TitanGatheredForever_Groups`. First file: TitanGatheredForever_Groups-0.6.168.zip, file ID 10657549, uploaded by the tool on 2026-12-27.

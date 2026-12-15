# Titan Gathered Forever: Instances

## Summary

Track dungeon and raid runs in WoW Forever, review boss times and loot rolls, and find instance entrances on the world map.

## Description

Titan Gathered Forever: Instances keeps a history of your dungeon and raid runs. See which bosses your group defeated, how long the run took and what you came away with. Entrance pins on the world map help you find your next run and revisit the results of past ones.

### Dungeon and raid history

- Open **History and sources > Instances** or type `/tgf instances`. Runs are listed newest first and can be filtered by character or instance.
- Hover over a run to see when each boss fell, group kills, wipes, deaths, experience and money gained or spent inside.
- Review the items you looted, the items offered for a roll and the rolls you won, including Need or Greed and the winning number when recorded.
- Boss totals use the WoW Forever client’s encounter list, with separate totals for wings of Scarlet Monastery, Dire Maul, Blackrock Spire and Stratholme. Optional bosses are excluded from the total. An asterisk marks a total awaiting confirmation from a full clear.

### World map entrances

Blue and orange portal icons mark dungeon and raid entrances. Hover over a pin to see whether you have visited the entrance, how many runs you have recorded, your last run, your fastest full clear and any rare-quality or better loot you have recorded there. Entrances for WoW Forever’s own instances appear after your first entry.

### Requirements and installation

Requires **WoW Forever 1.60.1** and the **Titan Gathered Forever core of the same version**. Titan Panel is optional. Install `TitanGatheredForever_Instances` in `Interface/AddOns/` beside `TitanGatheredForever`, then restart WoW. Enable Instances under Titan Gathered Forever in the AddOns list.

### Notes and limitations

Run history starts when the module is enabled. Re-entering within 30 minutes normally resumes the same run, such as after a corpse run or disconnect. A reset starts a new run. If a previously defeated boss is killed again, the addon starts a separate run from the most recent entry. The client does not identify individual copies of normal dungeons.

### Reporting issues

Include the core and module versions, the instance and wing, and the steps to reproduce the issue. For an incorrectly grouped run, include when you left and re-entered, whether the instance was reset and which bosses were killed. A screenshot of the run tooltip or entrance pin helps.

## Upload reference (local notes)

Use **Summary** for the short project summary and **Description**, including its subsections, for the main project description.

- Intended client is WoW Forever 1.60.1, interface `16001`.
- Runtime folder is `TitanGatheredForever_Instances`.
- List the Titan Gathered Forever core as a required dependency. The core project can list Instances as optional.
- [400px PNG avatar](../artwork/v1/TitanGatheredForever_Instances/avatar-400.png)
- [1024px PNG logo](../artwork/v1/TitanGatheredForever_Instances/logo-1024.png)
- [64px PNG icon preview](../artwork/v1/TitanGatheredForever_Instances/icon-64.png)
- [Original painted PNG](../artwork/v1/TitanGatheredForever_Instances/master.png)

Suggested screenshots include the Instances window with a filtered run list, the run tooltip showing boss times and loot, and an entrance pin on the world map.
- CurseForge project: created by the owner on 2026-12-13 as "Titan Gathered Forever: Instances", project ID 1873433. Approved on 2026-12-14; the slug `titan-gathered-forever-instances` was confirmed through the CurseForge API on 2026-12-15 (page https://www.curseforge.com/wow/addons/titan-gathered-forever-instances). The project is in `PROJECTS` of `tools/curseforge_upload.py` and in `ref-curseforge-project-ids.md`; the upload tool sends it with the other modules, or alone with `--only TitanGatheredForever_Instances`.

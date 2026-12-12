# Instances module

Status: design approved by the owner on 2026-12-12. Implemented in 0.6.122 (branch feature/instances); live check pending. Ships in one release together with the daily recorder and the Trends window (plans/plan-daily-trends.md), only after both windows are done and tested live.

## Intent

The owner wants a record of every dungeon and raid run with the interesting data of the run, a list of the runs, and pins at the instance entrances on the world map that show on hover how often an instance was run and how the runs went. Instances are an optional module, "Titan Gathered Forever: Instances", like the Quests module.

## Goals

- Record each run: instance, difficulty, group size, start, duration, bosses killed with the time, wipes, deaths, experience, money gained and spent inside, items looted by the player, items offered for a roll, the player's roll wins (need or greed, the number).
- A run starts on entering an instance and ends on leaving it. Entering the same instance again within 30 minutes continues the run (corpse run, disconnect).
- Boss totals: from the client's own DungeonEncounter table (wago.tools, build 1.60.1.70862), split into wings for Scarlet Monastery, Dire Maul and Blackrock Spire, with optional bosses (summoned, rare) not counted in the total. Checked against Wowhead. A killed boss that is not in the table is recorded and marked, so reality corrects the table.
- A window: one row per run, newest first: date, instance, size, duration, bosses (killed of total), wipes, deaths, experience, gold, items, rolls won. Filters: character, instance. The row tooltip lists the bosses with kill times, the loot and the roll wins. A footer with the run count and totals. Opened from the History and sources menu, the Options panel and /tgf instances.
- Pins on the world map at dungeon and raid entrances. Hover: name, dungeon or raid, boss count, runs (all characters and this character), the last run (date, duration, bosses), the fastest full clear, the items it gave. A switch in the options.

## Non-goals

- Other players' rolls and wins (only localized chat lines).
- Pins inside instances (AGENTS.md: no instance map spots).
- Dungeon finder data (the events did not fire).

## Anti-goals

- A wrong boss total presented as fact: totals from the table are marked unconfirmed until a run kills every boss of that instance (or wing).
- A guessed entrance: Forever's own instances get a pin only after the player has entered them.
- Any cost in combat: no per-frame work; events only.

## Approaches

1. A separate module that records and shows everything, its data in the core SavedVariables (chosen, the owner's choice). The core runs without it; every core use is guarded.
2. Recording in the core, view in the module. Rejected by the owner: the feature is one optional module.
3. Boss lists typed from Wowhead. Rejected: the client table is exact for this build (Stormwind Stockade 5 and The Hall of Thanes 4 match the probe runs); Wowhead is used only for wings and optional bosses.

## Data sources

- wago.tools CSV for build 1.60.1.70862: DungeonEncounter (bosses: ID, MapID, DifficultyID, OrderIndex), Map (name, InstanceType 1 dungeon, 2 raid), AreaTrigger (entrance positions: ContinentID, Pos). Pinned by SHA-256 in catalogue/instance-seed-source.json; the CSV files are not committed.
- The pinned CMaNGOS classic-db dump (catalogue/npc-seed-source.json): areatrigger_teleport links an entrance trigger to its instance map.
- catalogue/instance-wings.json (hand-made from Wowhead and warcraft.wiki.gg, sources named): wings, optional bosses, the wing of each entrance trigger.
- Difficulty rule: a run of difficulty 1 (Normal) or 0 counts bosses with DifficultyID 0 or 1; another difficulty counts its own rows, else the rows of 0.
- Forever's own instances: the entrance is learned live from the last outdoor position before the instance loads.

## Store (core SavedVariables)

```
instances = {
  runs = { { realm, character, map, difficulty, wing, name, size, startAt, endAt, inside (seconds),
             bosses = { { id, name, at } }, wipes, deaths, xp, gained, spent,
             items = { [itemID] = quantity }, offered, wins = { { itemID, quantity, kind, roll } } } },
  entrances = { [map] = { mapID (UiMap), x, y, at } },   -- learned live
  open = { run index, leftAt },                           -- the run that may continue
}
```

## Left to the builder

- File names inside the module, the column widths, the pin art (an existing atlas), the placeholder add-on icon (the final painted icon is needed before the release; its prompt goes in artwork/v1/prompts.json).

---

# Instances Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** the Instances module: seed, recorder, window, map pins.

**Architecture:** TitanGatheredForever_Instances (MODULE_EXTRAS in tools/generate_catalog.py): InstanceSeed.lua (generated), Instances.lua (recorder, ns.Instances), InstancesView.lua (ns.InstancesView, a standalone ListWindow), InstancePins.lua (ns.InstancePins). Core: menu, Options button and /tgf instances, all guarded.

## Global Constraints

- Lua 5.1, interface 16001; LuaJIT tests through `python3 tools/check.py`.
- Unknown stays unknown; secret values skipped (ns.IsPublic).
- Text style of AGENTS.md (Style.Label, Style.Value, Style.Date, coins through ns.Economy.Coin).
- No AI attribution, no em dashes, no emoji. Version 0.6.122.

## Review Focus

1. Loading screens inside an instance (PLAYER_ENTERING_WORLD again in the same map) must not end or split the run.
2. Leaving and entering a different instance within 30 minutes starts a new run.
3. A logout inside an instance and a login hours later: the old run is closed at the last known time, not stretched.
4. A wipe (ENCOUNTER_END success 0) followed by a kill of the same boss: one boss, one wipe.
5. A wing instance before any boss kill: total unknown, not the whole map's count.

### Task 1: Instance seed
tools/generate_instance_seed.py (CSV dir + dump + wings JSON -> TitanGatheredForever_Instances/InstanceSeed.lua, --check verifies the header against the pins), catalogue/instance-seed-source.json, catalogue/instance-wings.json, tests/test_instance_seed.py (fixture CSVs and a tiny dump), tools/check.py.

### Task 2: Module shell
MODULE_EXTRAS entry, placeholder icon, generated manifest, core guards (Titan.lua menu, OptionsPanel button, Core.lua /tgf instances), tests/test_package.py and integration expectations.

### Task 3: Recorder
Instances.lua: run lifecycle, bosses, wipes, deaths, xp, money, loot (LOOT_ITEM_SELF global strings), rolls, entrance learning, totals per seed. tests/instances.lua covering the Review Focus.

### Task 4: Window
InstancesView.lua: ListWindow standalone spec, columns, filters, tooltip, footer. tests/instances_view.lua.

### Task 5: Map pins
InstancePins.lua on the existing world map pin code; seed entrances plus learned ones; hover summary; option switch. tests/instance_pins.lua.

### Task 6: Version, docs, install
0.6.122, release notes, README, progress file, local install.

# Discovery data format

Reference for the saved table of Titan Gathered Discovery (folder TitanGatheredForever_Discovery, version 0.6.99). The table is TitanGatheredForeverDiscoveryDB in WTF/Account/<account>/SavedVariables/TitanGatheredForeverDiscoveryDB.lua. It is separate from the saved table of the core. See [the plan](plans/plan-discovery-module.md) for the design and [the contributor guide](book-discovery-contributors.md) for the steps.

Everything below is an observation: a count with times and builds, not a verified fact. Nothing in it changes the catalogue by itself.

## Top level

| Key | Content |
|---|---|
| meta | schemaVersion (1), moduleVersion, createdAt, createdWith, client (version, build, date, interface, locale) and builds (build number to the time it was first seen) |
| consent | accepted, paused, version (of the notice), acceptedAt |
| data | one table per category, see below |
| compare | counts of the last comparison: ranAt, baselineVersion, targetBuild, clientBuild, modules, counts per category, totals, notSeen. Rows are not saved. |
| export | the stamp of the last export: schemaVersion, exportedAt, moduleVersion, client, builds, baselineVersion, counts, total, checksums per category, checksum, session, archived |
| archives | one small entry per archive: archivedAt, exportedAt, total, counts, checksum |
| reviewed | local review marks, "category:key" to the time they were set |

A table whose meta.schemaVersion is higher than the module knows is left untouched and collection is blocked.

## Records

Every record has seen (how often), first and last (time), firstBuild and lastBuild. Keys are numeric IDs unless noted.

| Category | Key | Fields |
|---|---|---|
| loot | item ID | name, quality, offered (quantity), taken, sources ("Creature:ID" or "GameObject:ID" to count), unsourced, areas (area key to count) |
| npcs | creature ID | name, minLevel, maxLevel, classification, creatureType, family, services (gossip, vendor, trainer, quest, flight, bank, repair to count), positions (at most five, outside instances: mapID, x, y), areas, lootSources |
| vendors | creature ID | goods (item ID to price, stack, stock, extendedCost, seen), taught (lesson name to cost, skillName, skillRank, level), scans |
| entities | "GameObject:ID" | kind, id, name, services, lootSources |
| quests | quest ID | title, giver ("Creature:ID" or "GameObject:ID"), accepted, turnedIn, rewards (item IDs), areas |
| areas | "mapID\|real zone\|zone\|subzone\|instance" | mapID, parentMapID, realZone, zone, subZone, instanceName, instanceType |
| skills | profession name | rank, maxRank |
| recipes | recipe ID | name, profession, professionID, parentProfessionID, outputItemID, quantityMin, quantityMax, reagents (list of quantity and items) |
| maps | map ID | name, mapType, parentMapID |

## What is never recorded

Chat, whispers, mail text, gossip text, quest text, player and pet GUIDs, player names, pet names, guild names and anything about the auction house. The privacy check (/tgfd audit, and the first part of /tgfd export) searches every string and key for a player or pet GUID and for the name of the current character, and an export is refused when it finds one.

## Checksums

The export stamp holds one checksum per category and one over all of them. A category checksum is the Adler-32 of a canonical text, written as eight lowercase hexadecimal digits (the high sixteen bits first). The text is the concatenation, for the keys of the category in a fixed order, of key, "=", record and ";". Keys are ordered by value when both are numbers, alphabetically when both are strings and by their text otherwise. Tables are written as "{" and, for every key in that order, key, "=", value and ","; then "}". Strings are written with the Lua %q format and numbers and booleans with tostring. The total checksum is the Adler-32 of the category checksums in category order, joined with commas. It is an integrity check, not a security feature.

## Reading the files offline

tools/read_discovery.py reads one or more saved files (one per contributor), merges them and compares the result with the catalogue files. It never runs the file: a small parser accepts Lua table literals only. Nothing is downloaded and nothing in the game or in catalogue/ is changed.

    python3 tools/read_discovery.py anna.lua ben.lua --output tmp-discovery-report.json

- A file is refused when it has no Discovery table, comes from a newer schema, holds data without an accepted notice, or contains a player or pet GUID. The export stamp is recomputed: "verified", "changed since the export" (a warning, an error with --strict) or "none".
- The file name without its extension is the contributor label. Two files with the same name are refused. Records are merged by category and key: counts add up, times take the extremes, positions are united (at most five), and attributes that differ stay as conflicts with how often each value was seen. Each row lists its contributors and builds and an evidence strength (one contributor, several builds, several contributors, or both).
- The baseline is catalogue/forever-recipes.json, verified-recipes.json, legacy-items.json, module-membership.json, TitanGatheredForever/Data/NpcSeed.lua, the Classic data of the module (TitanGatheredForever_Discovery/Data/ClassicSeed.lua: creatures with name, levels and rank, objects, items with buy prices, vendor goods, Classic Era maps and area names) and the quest database of the Quests module (TitanGatheredForever_Quests/QuestSeed.lua); the report holds their SHA-256 hashes and the counts of the Classic data. Every category follows the rules of the in-game comparison (since Discovery 0.1.10): loot in the catalogue files is compared with the legacy names, other loot with the Classic items (a random suffix is the same item); NPCs outside the seed with the Classic creatures by name, level and rank (a rare NPC of WoW Forever's own is new); vendors outside the seed with the Classic goods and prices (per item, stacks counted, reputation discounts allowed, limited goods never missing); objects, areas, maps and quests with the Classic objects, the Classic Era client tables and the quest database (giver and taker). Recipes are compared by profession, product and reagents, in the game as offline (the in-game comparison uses the recipe books of the installed modules since 0.6.116); the client recipe ID is the spell ID of the catalogue (confirmed live on 2026-12-11: the 160 known recipes of the owner's data matched by ID). A recipe of a profession without catalogue recipes (Poisons, Inscription) has no baseline; Skinning, Fishing and Herbalism had no recipes in Classic, so theirs are new. The placeholder name "Unknown" is never compared. The Classic data files are read as table literals, never run.
- The report is deterministic JSON without timestamps. The tool refuses to write it over an input file or into a runtime folder. Use a tmp- name, which is ignored by Git, or a ref- file for a report worth keeping.

The report lists observations, not facts. Adding anything to catalogue/ stays a manual, reviewed step through tools/generate_catalog.py and its checks, and catalogue completeness stays false until its documented evidence gates are met.

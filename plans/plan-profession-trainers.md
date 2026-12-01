# Plan: where to learn the next profession rank

Status: approved in conversation on 2026-12-01 (Trainers tab part shown as a sketch, "Go ahead"); the rank hint
(option C) is the assistant's call, stated to the owner. Branch `profession-trainers`, stacked on
`vendor-ready-recipes` (PR #35) so the version line stays continuous.

## Intent

Every player needs to know where to learn the next rank of a profession (Journeyman 150, Expert 225, Artisan 300)
before the skill hits the cap, and not every trainer teaches every rank. The addon already knows each trainer's
taught spells (Classic seed plus visited trainers), the trainer positions and the character's rank and cap; it only
does not say it where a player looks.

## Goals

- Trainers tab: a "Teaches up to" column with the highest rank a trainer teaches and its cap (Expert (225)),
  sortable; green when it is the character's next rank of that profession; gray "Recipes only" when the trainer
  teaches no rank.
- Trainers tab: "My professions" in the profession dropdown: the trainers of every profession the character has now
  (the same skill-line check as Profit.Skills).
- Only trainers the character's side can use: Alliance, Horde or neutral. Seed side from the FactionTemplate table
  of the Classic Era client (already pinned in catalogue/vendor-faction-table.json); a visited trainer records its
  side like a merchant. Unknown side counts as usable.
- Rank hint, when the skill reaches 90 % of the cap and a next rank exists:
  - one line under the profession in the Titan / broker tooltip: Next: Expert (225) at Name, Zone x, y (+n more);
  - once per character, profession and rank: a chat line and a short on-screen message;
  - an option to hide the hint (display only; collection is unchanged).
- Ranks that no trainer teaches: Expert Cooking, First Aid and Fishing come from a book (Expert Cookbook 16072,
  Expert First Aid - Under Wraps 16084, Expert Fishing - The Bass and You 16083); the hint names the book and the
  vendors that sell it. When nothing is known: "no known trainer yet".
- A rank needing a higher character level (Classic: Journeyman 10, Expert 20, Artisan 35) says so instead.

## Non-goals

- No map pin highlighting of the next-rank trainers in this version (the row click already marks a trainer on the
  map).
- No quests (Artisan Cooking, First Aid and Fishing in Classic come partly from quests): not in the data.
- No change to what the trainer window records beyond its side.

## Approaches

1. Quiet hint only (rank lines): easy to overlook.
2. One-time alert only: hard to miss, gone afterwards.
3. Both, plus the Trainers tab column and filter (chosen, assistant's call): the alert catches the moment, the
   tooltip line and the tab stay until the rank is learned.

## Parts

- tools/generate_npc_seed.py: side mask `s` per NPC (1 Alliance, 2 Horde, 3 both, 0 neither) with `--tables DIR`
  holding the pinned FactionTemplate.csv; side_mask and read_factions move here from generate_vendor_seed.py, which
  imports them. Data/NpcSeed.lua regenerated from the pinned dump.
- NpcObserver: a trainer read records `side` like a merchant read.
- NpcSources: `Npc.SideOK(npcID, side)`, `Npc.TopRank(record)`, `Npc.NextRank(kind)`, `Npc.NextRankSources(kind)`;
  `Npc.Trainers(status, kind)` filters by side, accepts kind 'mine' and gives each row `top` and `next`.
- TrainerBrowser: the column, the dropdown entry, the note.
- RankHint.lua (core): `Hint(kind)`, the tooltip line, the one-time alert on SKILL_LINES_CHANGED, the option.

## Left to the builder

Column widths, the exact wording of the alert, the order of the sources in the hint (visited first, then the
character's continent, then by name).

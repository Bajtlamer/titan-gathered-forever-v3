# Titan Gathered Forever 0.6.42

Update from 0.6.0. This text is the changelog for the release page.

This version brings a new optional module, **Titan Gathered Forever: Quests**, with a quest tracker that can replace the game's, a Quests tab with your quest history, and turn-in places weighed from several sources. The core keeps recording your quests without it.

## Added

- **Quests module** (folder `TitanGatheredForever_Quests`, a new download). It carries the Quests tab, the quest tracker, a Classic quest database, the turn-in evidence and the quest map pins. Without it the core still records accepting, turning in and abandoning quests with their experience and money, so the Economy tab and your saved data stay complete.
- **Quest tracker** (Quests module):
  - Every quest of your quest log, or only the watched ones, one line each, grouped by zone with the current zone first.
  - The game's status marks (yellow question mark ready to turn in, silver in progress, red cross failed), the level and name in the game's quest log difficulty colors, and the progress: 4/10, 1/3, or a green check when ready to turn in.
  - The title shows the quest count and how many quests are ready to turn in.
  - Objectives open for a few seconds under a quest whose progress changed, or always.
  - Optional columns with the experience and money each quest gives.
  - Search by name or zone, scroll bar and mouse wheel, fold a zone or every zone, fold the tracker to a slim bar.
  - Click a quest to open it in the game's quest log; right-click for a menu: show it in the Quests tab, show the turn-in place or the giver on the map, track or untrack, share with the party, link in chat, Wowhead address.
  - Settings in the gear of its title, on the Options page and in the right-click menu: replace the game's tracker, all or watched quests, objectives, status icons, counts, rewards, window style (framed or no frame), background opacity from 0 to 100 percent, and height (short, normal or long).
- **Quests tab** (Quests module): the quest list moved out of the Journal into its own tab, before the Journal. It shows the level of every quest, and for a quest in progress the objectives done, the time since accepting and where it is turned in. Its tooltip lists the objectives. Click a quest in progress to open it in the game's quest log; right-click for the quest menu.
- **Turn-in places from several sources** (Quests module): a turn-in the addon saw, an NPC that lists the quest when you talk to it, a Classic quest database and a known NPC named in the quest text. Each source is trusted as much as it was right before, checked at every turn-in; agreeing sources add up and a disagreement is shown. The Turn-in zone is white when confirmed or likely, gray for an estimate and orange when the sources disagree.
- Map pins for the NPCs that take your quests ready to turn in (Quests module).

## Changed

- Missing information shows as **n/a** instead of Unknown in every window and tooltip, also in the Discovery module.
- The Journal tab lists levels, creatures, drops, rare creatures, deaths and reputation; quests have their own tab in the Quests module.
- Every Journal list sits a little lower, so its note never runs into the combo boxes.
- Places from the quest database show their zone (Darkshore) instead of the continent (Kalimdor). This also applies to trainer and vendor locations from the NPC database.

## Fixed

- Some quests were shown as Ready to turn in while objectives were still open, because the client answered complete too early. The quest log's objectives now decide.
- The Quests list always showed the quest giver's place as the place to turn a quest in, also when another NPC takes it back.
- The long note of the Quests list ran over its combo boxes and search box.
- The turn-in zone showed Kalimdor or Eastern Kingdoms instead of the zone for places from the quest database.
- An escort quest the quest log showed as ready (Therylune's Escape) stayed In progress and was missing from the Ready to turn in filter: the client keeps an escort objective unfinished after the escort.
- A quest turned in was sometimes recorded as abandoned: the turn-in event can come a minute after the quest leaves the log on WoW Forever, or not at all. The addon now asks the game whether the quest was completed. Older records of this kind are repaired once per character.
- The quest tracker listed every quest under Other quests, without zone and sometimes without level, because WoW Forever reads its quest log differently. The Quests tab now shows the log level of WoW Forever's own quests too.
- Quest tracker texts did not fit its lines, and its settings panel showed old values.
- The folded quest tracker showed broken remains of its window frame under the title.
- The quests under the tracker settings panel reacted to clicks and the mouse wheel through the panel.
- Quest colors in the tracker differed from the game's quest log (a quest the log shows green came out yellow).

## Upgrading

Install the core and the modules together; all must be 0.6.42. Add the new Quests module to get the tracker and the Quests tab. Restart WoW after installing, because files moved between folders and a new module folder was added. Nothing recorded is lost.
